"""Quick end-to-end runner for the Old Bowl agent pipeline (T-25)."""

from __future__ import annotations

import json
import logging
import sys
from pathlib import Path

BACKEND_DIR = Path(__file__).resolve().parent
REPO_ROOT = BACKEND_DIR.parent
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from app.agents.pipeline import run_recipe_agents
from app.models.recipe import Recipe, Transcript

TRANSCRIPT_PATH = REPO_ROOT / "fixtures" / "transcript.json"
OUTPUT_PATH = REPO_ROOT / "fixtures" / "output_recipe.json"


def _hindi_coverage(recipe: Recipe) -> tuple[int, int]:
    """Return (translated_count, total_translatable_count) across LocalizedText fields."""
    total = 1
    translated = 1 if recipe.title.hi else 0

    if recipe.summary is not None:
        total += 1
        translated += 1 if recipe.summary.hi else 0

    for ing in recipe.ingredients:
        total += 1
        translated += 1 if ing.name.hi else 0
        if ing.note is not None:
            total += 1
            translated += 1 if ing.note.hi else 0

    for step in recipe.steps:
        total += 1
        translated += 1 if step.text.hi else 0
        if step.cue is not None:
            total += 1
            translated += 1 if step.cue.hi else 0

    for unc in recipe.uncertainties:
        total += 1
        translated += 1 if unc.question.hi else 0
        for opt in unc.options:
            total += 1
            translated += 1 if opt.label.hi else 0

    if recipe.transcript is not None:
        for seg in recipe.transcript.segments:
            total += 1
            translated += 1 if (seg.translations and seg.translations.hi) else 0

    return translated, total


def main() -> None:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")

    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )

    if not TRANSCRIPT_PATH.exists():
        raise FileNotFoundError(f"Transcript fixture not found: {TRANSCRIPT_PATH}")

    transcript = Transcript.model_validate_json(
        TRANSCRIPT_PATH.read_text(encoding="utf-8")
    )
    print(f"Loaded transcript: {len(transcript.segments)} segments ({transcript.language_code})")

    recipe = run_recipe_agents(transcript)

    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT_PATH.write_text(
        json.dumps(recipe.model_dump(mode="json"), ensure_ascii=False, indent=2),
        encoding="utf-8",
    )

    cues = [step for step in recipe.steps if step.cue is not None]
    hi_done, hi_total = _hindi_coverage(recipe)

    print("\n=== Old Bowl Pipeline Summary ===")
    print(f"Title (EN): {recipe.title.en}")
    print(f"Title (HI): {recipe.title.hi}")
    print(f"Status: {recipe.status.value}")
    print(
        f"Base servings: {recipe.base_servings} "
        f"(assumed={recipe.base_servings_assumed})"
    )
    print(f"Ingredients: {len(recipe.ingredients)}")
    for ing in recipe.ingredients:
        qty = ing.quantity
        qty_str = (
            f"{qty.value} {qty.unit.value} ({qty.qualifier.value})"
            if qty.value is not None
            else f"{qty.vague_text or qty.unit.value} ({qty.qualifier.value})"
        )
        print(f"  - {ing.id}: {ing.name.en} — {qty_str}")

    print(f"Steps: {len(recipe.steps)} | Cues found: {len(cues)}")
    for step in cues:
        cue_type = step.cue_type.value if step.cue_type else "none"
        print(
            f"  - step {step.order} ({step.stage.value}, {cue_type}): {step.cue.en}"
        )

    print(f"Uncertainties: {len(recipe.uncertainties)}")
    for unc in recipe.uncertainties:
        print(
            f"  - {unc.id} [{unc.type.value} | {unc.state.value}] "
            f"-> {unc.target.kind}:{unc.target.id} ({len(unc.options)} options): "
            f"{unc.question.en}"
        )

    print(f"Hindi check: {hi_done}/{hi_total} fields populated")
    print(f"Saved output recipe to: {OUTPUT_PATH}")


if __name__ == "__main__":
    main()
