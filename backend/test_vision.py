"""Unit/mock tests and dry-run verification for VisionVerifierAgent (T-30)."""

from __future__ import annotations

import logging
import sys
import unittest
from pathlib import Path
from unittest.mock import MagicMock, patch

BACKEND_DIR = Path(__file__).resolve().parent
REPO_ROOT = BACKEND_DIR.parent
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from app.agents import (
    MAX_FRAME_COUNT,
    VisionAgentOutput,
    VisionVerificationResult,
    verify_video_frames,
)
from app.agents.vision import (
    EstimatedQuantityRecord,
    FrameObservation,
    VisualMismatchCandidate,
    _build_content_blocks,
    _detect_image_format,
)
from app.models.recipe import (
    Frame,
    LocalizedText,
    QuantitySource,
    Recipe,
    Stage,
    UncertaintyState,
    UncertaintyType,
    Unit,
)

OUTPUT_RECIPE_PATH = REPO_ROOT / "fixtures" / "output_recipe.json"

# Minimal valid JPEG and PNG header bytes for offline dry-run tests.
FAKE_JPEG = b"\xff\xd8\xff\xe0" + b"\x00" * 32
FAKE_PNG = b"\x89PNG\r\n\x1a\n" + b"\x00" * 32


def _load_fixture_recipe() -> Recipe:
    return Recipe.model_validate_json(OUTPUT_RECIPE_PATH.read_text(encoding="utf-8"))


class TestVisionVerifierAgent(unittest.TestCase):
    def setUp(self) -> None:
        self.recipe = _load_fixture_recipe()
        self.frames = [
            {"t_s": 12.0, "s3_key": "devices/d1/recipes/r1/frames/12_0.jpg"},
            {"t_s": 25.0, "s3_key": "devices/d1/recipes/r1/frames/25_0.jpg"},
        ]
        self.image_bytes = {
            "devices/d1/recipes/r1/frames/12_0.jpg": FAKE_JPEG,
            "devices/d1/recipes/r1/frames/25_0.jpg": FAKE_JPEG,
        }

    def test_planted_mismatch_ghee_3tbsp_vs_2tbsp(self) -> None:
        mock_output = VisionAgentOutput(
            frame_observations=[
                FrameObservation(
                    frame_index=0,
                    t_s=12.0,
                    stage=Stage.heat,
                    observed_ingredients=["ghee"],
                    estimated_quantities=[
                        EstimatedQuantityRecord(
                            ingredient_id="ing_2",
                            text="2 tbsp ghee",  # normalizer ensures hedged prefix
                            estimated_value=2.0,
                            estimated_unit=Unit.tbsp,
                        )
                    ],
                ),
                FrameObservation(
                    frame_index=1,
                    t_s=25.0,
                    stage=Stage.saute,
                    observed_ingredients=["grated carrot", "ghee"],
                    estimated_quantities=[],
                ),
            ],
            mismatches=[
                VisualMismatchCandidate(
                    ingredient_id="ing_2",
                    frame_t_s=12.0,
                    mismatch_reason="quantity",
                    video_value=2.0,
                    video_unit=Unit.tbsp,
                    question=LocalizedText(
                        en=(
                            "Dadi said 3 tbsp ghee, but the video appears to show "
                            "about 2 tbsp. Which one should we use?"
                        ),
                        hi=(
                            "दादी ने 3 चम्मच घी कहा, लेकिन वीडियो में लगभग "
                            "2 चम्मच दिख रहा है। किसे इस्तेमाल करें?"
                        ),
                    ),
                    audio_label=LocalizedText(en="3 tbsp (audio)", hi="3 चम्मच (ऑडियो)"),
                    video_label=LocalizedText(
                        en="About 2 tbsp (video)", hi="लगभग 2 चम्मच (वीडियो)"
                    ),
                    custom_label=LocalizedText(en="My own", hi="अपना मान"),
                )
            ],
        )

        with (
            patch("app.agents.vision.get_bedrock_model", return_value=MagicMock()),
            patch("app.agents.vision._invoke_vision_agent", return_value=mock_output),
        ):
            result = verify_video_frames(self.recipe, self.frames, self.image_bytes)

        self.assertIsInstance(result, VisionVerificationResult)
        self.assertEqual(len(result.frames), 2)
        self.assertEqual(result.frames[0].stage, Stage.heat)
        self.assertEqual(result.frames[1].stage, Stage.saute)
        self.assertEqual(result.frames[0].observed_ingredients, ["ghee"])
        self.assertEqual(
            result.frames[0].estimated_quantities[0].text, "about 2 tbsp ghee"
        )

        self.assertEqual(len(result.uncertainties), 1)
        unc = result.uncertainties[0]
        # Avoids colliding with existing unc_1..unc_3 in output_recipe.json.
        self.assertEqual(unc.id, "unc_4")
        self.assertEqual(unc.type, UncertaintyType.audio_video_mismatch)
        self.assertEqual(unc.state, UncertaintyState.open)
        self.assertEqual(unc.target.kind, "ingredient")
        self.assertEqual(unc.target.id, "ing_2")
        self.assertEqual(unc.evidence.segment_id, "seg_2")
        self.assertEqual(unc.evidence.timestamp_s, 10.5)
        self.assertEqual(unc.evidence.frame_t_s, 12.0)
        self.assertIn("appears to", unc.question.en.lower())
        self.assertTrue(bool(unc.question.hi))
        self.assertIsNone(unc.resolution)

        # Exact 3 options: audio / video / custom
        self.assertEqual(len(unc.options), 3)
        opt_audio, opt_video, opt_custom = unc.options
        self.assertEqual(opt_audio.source, QuantitySource.audio)
        self.assertEqual(opt_audio.value.value, 3.0)
        self.assertEqual(opt_audio.value.unit, Unit.tbsp)
        self.assertTrue(bool(opt_audio.label.hi))

        self.assertEqual(opt_video.source, QuantitySource.video)
        self.assertEqual(opt_video.value.value, 2.0)
        self.assertEqual(opt_video.value.unit, Unit.tbsp)
        self.assertTrue(bool(opt_video.label.hi))

        self.assertEqual(opt_custom.source, QuantitySource.user)
        self.assertIsNone(opt_custom.value)
        self.assertTrue(bool(opt_custom.label.hi))

    def test_no_mismatch_within_25_percent(self) -> None:
        # 2.5 tbsp vs 3.0 tbsp = 16.7% difference -> MUST be dropped deterministically.
        mock_output = VisionAgentOutput(
            frame_observations=[
                FrameObservation(
                    frame_index=0,
                    t_s=12.0,
                    stage=Stage.heat,
                    observed_ingredients=["ghee"],
                    estimated_quantities=[
                        EstimatedQuantityRecord(
                            ingredient_id="ing_2",
                            text="about 2.5 tbsp ghee",
                            estimated_value=2.5,
                            estimated_unit=Unit.tbsp,
                        )
                    ],
                ),
            ],
            mismatches=[
                VisualMismatchCandidate(
                    ingredient_id="ing_2",
                    frame_t_s=12.0,
                    mismatch_reason="quantity",
                    video_value=2.5,
                    video_unit=Unit.tbsp,
                    question=LocalizedText(
                        en="Dadi said 3 tbsp ghee, but the video appears to show about 2.5 tbsp.",
                        hi="दादी ने 3 चम्मच घी कहा, लेकिन वीडियो में लगभग 2.5 चम्मच दिख रहा है।",
                    ),
                )
            ],
        )

        with (
            patch("app.agents.vision.get_bedrock_model", return_value=MagicMock()),
            patch("app.agents.vision._invoke_vision_agent", return_value=mock_output),
        ):
            result = verify_video_frames(self.recipe, self.frames[:1], self.image_bytes)

        self.assertEqual(len(result.uncertainties), 0)

    def test_exact_25_percent_is_not_flagged(self) -> None:
        # 2.25 tbsp vs 3.0 tbsp = exactly 25.0% -> NOT strictly > 25%.
        mock_output = VisionAgentOutput(
            frame_observations=[],
            mismatches=[
                VisualMismatchCandidate(
                    ingredient_id="ing_2",
                    frame_t_s=12.0,
                    mismatch_reason="quantity",
                    video_value=2.25,
                    video_unit=Unit.tbsp,
                    question=LocalizedText(
                        en="Video appears to show about 2.25 tbsp ghee.",
                        hi="वीडियो में लगभग 2.25 चम्मच घी दिख रहा है।",
                    ),
                )
            ],
        )

        with (
            patch("app.agents.vision.get_bedrock_model", return_value=MagicMock()),
            patch("app.agents.vision._invoke_vision_agent", return_value=mock_output),
        ):
            result = verify_video_frames(self.recipe, self.frames[:1], self.image_bytes)

        self.assertEqual(len(result.uncertainties), 0)

    def test_vague_spoken_quantity_is_skipped(self) -> None:
        # ing_4 (Sugar) has qualifier="vague" -> MUST NOT emit audio_video_mismatch.
        mock_output = VisionAgentOutput(
            frame_observations=[],
            mismatches=[
                VisualMismatchCandidate(
                    ingredient_id="ing_4",
                    frame_t_s=12.0,
                    mismatch_reason="quantity",
                    video_value=0.5,
                    video_unit=Unit.cup,
                    question=LocalizedText(
                        en="Video appears to show about ½ cup sugar.",
                        hi="वीडियो में लगभग ½ कप चीनी दिख रही है।",
                    ),
                )
            ],
        )

        with (
            patch("app.agents.vision.get_bedrock_model", return_value=MagicMock()),
            patch("app.agents.vision._invoke_vision_agent", return_value=mock_output),
        ):
            result = verify_video_frames(self.recipe, self.frames[:1], self.image_bytes)

        self.assertEqual(len(result.uncertainties), 0)

    def test_unit_conversion_mismatch_tbsp_vs_tsp(self) -> None:
        # Audio: 3 tbsp (45 ml) vs Video: 6 tsp (30 ml) -> 33.3% > 25% -> FLAG.
        mock_output = VisionAgentOutput(
            frame_observations=[],
            mismatches=[
                VisualMismatchCandidate(
                    ingredient_id="ing_2",
                    frame_t_s=12.0,
                    mismatch_reason="quantity",
                    video_value=6.0,
                    video_unit=Unit.tsp,
                    question=LocalizedText(
                        en="Dadi said 3 tbsp ghee, but the video appears to show about 6 tsp.",
                        hi="दादी ने 3 बड़ा चम्मच घी कहा, लेकिन वीडियो में लगभग 6 छोटा चम्मच दिख रहा है।",
                    ),
                )
            ],
        )

        with (
            patch("app.agents.vision.get_bedrock_model", return_value=MagicMock()),
            patch("app.agents.vision._invoke_vision_agent", return_value=mock_output),
        ):
            result = verify_video_frames(self.recipe, self.frames[:1], self.image_bytes)

        self.assertEqual(len(result.uncertainties), 1)
        self.assertEqual(result.uncertainties[0].options[1].value.unit, Unit.tsp)
        self.assertEqual(result.uncertainties[0].options[1].value.value, 6.0)

    def test_frame_cap_enforced_at_max_8(self) -> None:
        ten_frames = [
            {"t_s": float(i * 10), "s3_key": f"frames/{i}.jpg"} for i in range(10)
        ]
        ten_bytes = {f["s3_key"]: FAKE_JPEG for f in ten_frames}
        mock_output = VisionAgentOutput(frame_observations=[], mismatches=[])

        with (
            patch("app.agents.vision.get_bedrock_model", return_value=MagicMock()),
            patch("app.agents.vision._invoke_vision_agent", return_value=mock_output),
        ):
            result = verify_video_frames(self.recipe, ten_frames, ten_bytes)

        self.assertEqual(len(result.frames), MAX_FRAME_COUNT)

    def test_retry_on_unhedged_validation_error(self) -> None:
        bad_output = VisionAgentOutput(
            frame_observations=[],
            mismatches=[
                VisualMismatchCandidate(
                    ingredient_id="ing_2",
                    frame_t_s=12.0,
                    mismatch_reason="quantity",
                    video_value=2.0,
                    video_unit=Unit.tbsp,
                    question=LocalizedText(
                        en="Dadi used 2 tbsp ghee, not 3 tbsp.",  # NOT hedged
                        hi="दादी ने 2 चम्मच घी डाला।",
                    ),
                )
            ],
        )
        good_output = VisionAgentOutput(
            frame_observations=[],
            mismatches=[
                VisualMismatchCandidate(
                    ingredient_id="ing_2",
                    frame_t_s=12.0,
                    mismatch_reason="quantity",
                    video_value=2.0,
                    video_unit=Unit.tbsp,
                    question=LocalizedText(
                        en="Dadi said 3 tbsp ghee, but the video appears to show about 2 tbsp.",
                        hi="दादी ने 3 चम्मच घी कहा, लेकिन वीडियो में लगभग 2 चम्मच दिख रहा है।",
                    ),
                )
            ],
        )

        with (
            patch("app.agents.vision.get_bedrock_model", return_value=MagicMock()),
            patch(
                "app.agents.vision._invoke_vision_agent",
                side_effect=[bad_output, good_output],
            ) as mock_invoke,
        ):
            result = verify_video_frames(self.recipe, self.frames[:1], self.image_bytes)

        self.assertEqual(mock_invoke.call_count, 2)
        self.assertEqual(len(result.uncertainties), 1)

    def test_safe_fallback_on_bedrock_failure(self) -> None:
        with (
            patch("app.agents.vision.get_bedrock_model", return_value=MagicMock()),
            patch(
                "app.agents.vision._invoke_vision_agent",
                side_effect=RuntimeError("Bedrock temporarily unavailable"),
            ),
        ):
            result = verify_video_frames(self.recipe, self.frames, self.image_bytes)

        self.assertEqual(len(result.frames), 2)
        self.assertEqual(result.frames[0].stage, Stage.other)
        self.assertEqual(result.frames[0].observed_ingredients, [])
        self.assertEqual(result.uncertainties, [])

    def test_missing_bytes_skips_bedrock(self) -> None:
        with patch("app.agents.vision._invoke_vision_agent") as mock_invoke:
            result = verify_video_frames(self.recipe, self.frames, image_bytes_by_key={})

        mock_invoke.assert_not_called()
        self.assertEqual(len(result.frames), 2)
        self.assertEqual(result.uncertainties, [])

    def test_multimodal_content_blocks_and_format_detection(self) -> None:
        self.assertEqual(_detect_image_format(FAKE_JPEG), "jpeg")
        self.assertEqual(_detect_image_format(FAKE_PNG), "png")
        frame = Frame(t_s=12.0, s3_key="frames/12_0.png")
        blocks = _build_content_blocks("Check this frame", [(0, frame, FAKE_PNG)])
        self.assertEqual(blocks[0], {"text": "Check this frame"})
        self.assertEqual(blocks[2]["image"]["format"], "png")
        self.assertEqual(blocks[2]["image"]["source"]["bytes"], FAKE_PNG)


def main() -> None:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )
    suite = unittest.defaultTestLoader.loadTestsFromTestCase(TestVisionVerifierAgent)
    runner = unittest.TextTestRunner(verbosity=2)
    res = runner.run(suite)
    if not res.wasSuccessful():
        sys.exit(1)


if __name__ == "__main__":
    main()
