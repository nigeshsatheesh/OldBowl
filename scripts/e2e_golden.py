"""Golden-path end-to-end verification script for Old Bowl (T-26).

Usage:
    python scripts/e2e_golden.py            # Live run via run_recipe_agents()
    python scripts/e2e_golden.py --offline  # Offline run using fixtures/output_recipe.json
"""

from __future__ import annotations

import argparse
import sys
import time
from pathlib import Path
from typing import Callable

REPO_ROOT = Path(__file__).resolve().parents[1]
BACKEND_DIR = REPO_ROOT / "backend"
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from app.lib.scaler import scale
from app.lib.units import can_convert, convert_quantity
from app.media.captions import generate_captions
from app.models.recipe import Qualifier, Recipe, RecipeStatus, Stage, Transcript, UncertaintyType

DEFAULT_TRANSCRIPT_PATH = REPO_ROOT / "fixtures" / "transcript.json"
DEFAULT_OUTPUT_RECIPE_PATH = REPO_ROOT / "fixtures" / "output_recipe.json"


def _timed(timings: list[tuple[str, float]], name: str, fn: Callable[[], object]) -> object:
    started = time.perf_counter()
    result = fn()
    elapsed_ms = (time.perf_counter() - started) * 1000.0
    timings.append((name, elapsed_ms))
    return result


def _find_ingredient(recipe: Recipe, *keywords: str):
    for ing in recipe.ingredients:
        haystack = f"{ing.name.en} {ing.raw_phrase}".lower()
        if any(kw in haystack for kw in keywords):
            return ing
    return None


def _count_hindi_coverage(recipe: Recipe) -> tuple[int, int]:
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


def check_golden_assertions(recipe: Recipe) -> list[str]:
    """Validate golden-path contract assertions; return a list of failure messages."""
    failures: list[str] = []

    if recipe.status != RecipeStatus.needs_review:
        failures.append(f"Expected status='needs_review', got '{recipe.status.value}'.")

    if recipe.base_servings < 1:
        failures.append(f"Expected base_servings >= 1, got {recipe.base_servings}.")

    if not recipe.ingredients:
        failures.append("Expected non-empty ingredients list.")

    # Golden-path ingredients (backend-schema.md §9)
    carrots = _find_ingredient(recipe, "carrot", "gajar")
    if carrots is None:
        failures.append("Missing ingredient: carrots (gajar).")
    else:
        if carrots.quantity.qualifier != Qualifier.exact:
            failures.append(
                f"Expected carrots qualifier 'exact', got '{carrots.quantity.qualifier.value}'."
            )
        if carrots.quantity.value != 1.0 or carrots.quantity.unit.value != "kg":
            failures.append(
                f"Expected carrots quantity 1.0 kg, got {carrots.quantity.value} {carrots.quantity.unit.value}."
            )

    ghee = _find_ingredient(recipe, "ghee")
    if ghee is None:
        failures.append("Missing ingredient: ghee.")
    else:
        if ghee.quantity.qualifier != Qualifier.exact:
            failures.append(
                f"Expected ghee qualifier 'exact', got '{ghee.quantity.qualifier.value}'."
            )
        if ghee.quantity.value != 3.0 or ghee.quantity.unit.value != "tbsp":
            failures.append(
                f"Expected ghee quantity 3.0 tbsp, got {ghee.quantity.value} {ghee.quantity.unit.value}."
            )

    milk = _find_ingredient(recipe, "milk", "doodh")
    if milk is None:
        failures.append("Missing ingredient: milk (doodh).")
    else:
        if milk.quantity.qualifier != Qualifier.exact:
            failures.append(
                f"Expected milk qualifier 'exact', got '{milk.quantity.qualifier.value}'."
            )
        if milk.quantity.value != 1.0 or milk.quantity.unit.value != "l":
            failures.append(
                f"Expected milk quantity 1.0 l, got {milk.quantity.value} {milk.quantity.unit.value}."
            )

    sugar = _find_ingredient(recipe, "sugar", "cheeni")
    if sugar is None:
        failures.append("Missing ingredient: sugar (cheeni).")
    elif sugar.quantity.qualifier != Qualifier.vague:
        failures.append(
            f"Expected sugar qualifier 'vague', got '{sugar.quantity.qualifier.value}'."
        )

    cardamom = _find_ingredient(recipe, "cardamom", "elaichi")
    if cardamom is None:
        failures.append("Missing ingredient: cardamom (elaichi).")
    elif cardamom.quantity.qualifier != Qualifier.missing:
        failures.append(
            f"Expected cardamom qualifier 'missing', got '{cardamom.quantity.qualifier.value}'."
        )

    nuts = _find_ingredient(recipe, "cashew", "almond", "nut", "kaju", "badam")
    if nuts is None:
        failures.append("Missing ingredient: nuts/cashews/almonds (kaju-badam).")
    elif nuts.quantity.qualifier != Qualifier.vague:
        failures.append(
            f"Expected nuts qualifier 'vague', got '{nuts.quantity.qualifier.value}'."
        )

    # Steps & carrot sauté cue
    if not recipe.steps:
        failures.append("Expected non-empty steps list.")
    orders = [step.order for step in recipe.steps]
    if orders != sorted(orders):
        failures.append(f"Steps are not ordered sequentially: {orders}.")

    saute_steps = [step for step in recipe.steps if step.stage == Stage.saute]
    if not saute_steps:
        failures.append("Expected at least one step with stage='saute'.")
    elif not any(
        step.cue is not None
        and any(term in step.cue.en.lower() for term in ("color", "colour", "smell"))
        for step in saute_steps
    ):
        failures.append("Expected carrot colour/smell cue on the sauté step.")

    # Uncertainties for sugar, cardamom, nuts
    unc_by_target = {unc.target.id: unc for unc in recipe.uncertainties}
    for label, ing, expected_type in (
        ("sugar", sugar, UncertaintyType.vague_quantity),
        ("cardamom", cardamom, UncertaintyType.missing_quantity),
        ("nuts", nuts, UncertaintyType.vague_quantity),
    ):
        if ing is None:
            continue
        unc = unc_by_target.get(ing.id)
        if unc is None:
            failures.append(f"Missing uncertainty targeting {label} ({ing.id}).")
            continue
        if unc.type != expected_type:
            failures.append(
                f"Expected uncertainty type '{expected_type.value}' for {label}, "
                f"got '{unc.type.value}'."
            )
        if not (2 <= len(unc.options) <= 4):
            failures.append(
                f"Expected 2-4 options for {label} uncertainty, got {len(unc.options)}."
            )

    # Hindi translation coverage
    hi_done, hi_total = _count_hindi_coverage(recipe)
    if hi_done < hi_total:
        failures.append(f"Incomplete Hindi translations: {hi_done}/{hi_total} populated.")

    return failures


def check_deterministic_helpers(recipe: Recipe) -> list[str]:
    """Run scaler and WebVTT caption smoke checks on the recipe."""
    failures: list[str] = []

    doubled_servings = recipe.base_servings * 2
    scaled = scale(recipe, doubled_servings)
    scaled_map = {item["id"]: item for item in scaled["ingredients"]}

    for ing in recipe.ingredients:
        item = scaled_map.get(ing.id)
        if item is None:
            failures.append(f"Scaler dropped ingredient '{ing.id}'.")
            continue
        if ing.quantity.qualifier in (Qualifier.vague, Qualifier.missing):
            if item["display_hint"] != "adjust_to_taste":
                failures.append(
                    f"Expected display_hint='adjust_to_taste' for '{ing.id}', "
                    f"got '{item['display_hint']}'."
                )
            if item["quantity"]["value"] is not None:
                failures.append(f"Scaler unexpectedly invented value for '{ing.id}'.")
        elif ing.quantity.qualifier == Qualifier.exact and ing.quantity.value is not None:
            if item["display_hint"] is not None:
                failures.append(
                    f"Expected display_hint=None for exact ingredient '{ing.id}'."
                )
            expected_val = ing.quantity.value * 2
            actual_val = item["quantity"]["value"]
            actual_unit = item["quantity"]["unit"]
            if actual_unit != ing.quantity.unit.value and can_convert(actual_unit, ing.quantity.unit):
                actual_val = convert_quantity(actual_val, actual_unit, ing.quantity.unit)
            if abs(actual_val - expected_val) > max(1e-3, expected_val * 0.05):
                failures.append(
                    f"Expected doubled value {expected_val} {ing.quantity.unit.value} for '{ing.id}', "
                    f"got {item['quantity']['value']} {actual_unit}."
                )

    if recipe.transcript is not None:
        captions = generate_captions(recipe.transcript)
        for lang in ("en", "hi"):
            vtt = captions.get(lang, "")
            if not vtt.startswith("WEBVTT"):
                failures.append(f"Generated {lang}.vtt does not start with WEBVTT header.")
            if "-->" not in vtt:
                failures.append(f"Generated {lang}.vtt contains no timestamp cues.")

    return failures


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Old Bowl golden-path end-to-end verification (T-26)."
    )
    parser.add_argument(
        "--offline",
        action="store_true",
        help="Load fixtures/output_recipe.json instead of calling Bedrock agents.",
    )
    parser.add_argument(
        "--transcript",
        type=Path,
        default=DEFAULT_TRANSCRIPT_PATH,
        help="Path to transcript JSON fixture.",
    )
    parser.add_argument(
        "--fixture",
        type=Path,
        default=DEFAULT_OUTPUT_RECIPE_PATH,
        help="Path to pre-generated output recipe JSON (used with --offline).",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")

    args = parse_args(argv)
    timings: list[tuple[str, float]] = []
    total_start = time.perf_counter()

    transcript = _timed(
        timings,
        "load_transcript",
        lambda: Transcript.model_validate_json(args.transcript.read_text(encoding="utf-8")),
    )
    assert isinstance(transcript, Transcript)

    if args.offline:
        mode = "offline"
        recipe = _timed(
            timings,
            "load_offline_recipe",
            lambda: Recipe.model_validate_json(args.fixture.read_text(encoding="utf-8")),
        )
    else:
        mode = "live"
        from app.agents.pipeline import run_recipe_agents

        recipe = _timed(
            timings,
            "run_recipe_agents",
            lambda: run_recipe_agents(transcript),
        )
    assert isinstance(recipe, Recipe)

    assertion_failures = _timed(
        timings,
        "golden_assertions",
        lambda: check_golden_assertions(recipe),
    )
    helper_failures = _timed(
        timings,
        "deterministic_helpers",
        lambda: check_deterministic_helpers(recipe),
    )
    assert isinstance(assertion_failures, list)
    assert isinstance(helper_failures, list)

    total_ms = (time.perf_counter() - total_start) * 1000.0
    hi_done, hi_total = _count_hindi_coverage(recipe)
    all_failures = assertion_failures + helper_failures

    print(f"=== Old Bowl Golden-Path E2E ({mode}) ===")
    print(f"Title: {recipe.title.en} / {recipe.title.hi}")
    print(
        f"Status: {recipe.status.value} | Ingredients: {len(recipe.ingredients)} | "
        f"Steps: {len(recipe.steps)} | Uncertainties: {len(recipe.uncertainties)} | "
        f"Hindi: {hi_done}/{hi_total}"
    )

    print("\nStage timings:")
    for stage_name, elapsed_ms in timings:
        print(f"  - {stage_name:<24} {elapsed_ms:8.2f} ms")
    print(f"  - {'total':<24} {total_ms:8.2f} ms")

    if all_failures:
        print(f"\nFAIL ({len(all_failures)} assertion(s) failed):")
        for msg in all_failures:
            print(f"  [x] {msg}")
        return 1

    print("\nPASS: All golden-path, Hindi, scaler, and caption assertions succeeded.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
