"""Evaluation and regression checks for Old Bowl AI agents (T-44).

Checks the core T-44 acceptance criteria from ``implementation-plan.md``:
- >= 90% ingredient capture against expected recipe fixtures
- Zero invented quantities for vague/missing source ingredients
- Uncertainty coverage for vague/missing ingredients
- EN/HI (Devanagari) completeness and step citations for ``CookingChatAgent``
- Grounding invariants for ``TasteAgent`` and ``SubstitutionAgent``

Works both offline (unit/regression tests on mock fixtures) and via CLI once
``fixtures/expected_recipe.json`` and T-12/T-13 extraction outputs are merged:

    python -m backend.app.agents.eval \\
        --expected fixtures/expected_recipe.json \\
        --actual path/to/extracted_recipe.json
"""

from __future__ import annotations

import argparse
import json
import re
from dataclasses import dataclass, field
from pathlib import Path
from typing import Sequence

from .contracts import (
    ChatReply,
    CustomiseResult,
    Ingredient,
    LanguageCode,
    Qualifier,
    QuantitySource,
    Recipe,
    SubstitutionResult,
    UncertaintyType,
)

MIN_INGREDIENT_CAPTURE_RATIO = 0.90
_DEVANAGARI_RE = re.compile(r"[\u0900-\u097F]")
_NON_ALPHA_RE = re.compile(r"[^a-z0-9]+")
_VAGUE_QUALIFIERS = {Qualifier.vague, Qualifier.missing}
_EXPECTED_UNCERTAINTY_TYPES = {
    Qualifier.vague: UncertaintyType.vague_quantity,
    Qualifier.missing: UncertaintyType.missing_quantity,
}


@dataclass
class CheckResult:
    """Result of a single evaluation check."""

    name: str
    passed: bool
    score: float = 1.0
    details: dict[str, object] = field(default_factory=dict)
    issues: list[str] = field(default_factory=list)


@dataclass
class EvalSummary:
    """Aggregated evaluation summary across checks."""

    checks: list[CheckResult]

    @property
    def passed(self) -> bool:
        return all(c.passed for c in self.checks)

    @property
    def passed_count(self) -> int:
        return sum(1 for c in self.checks if c.passed)

    @property
    def failed_count(self) -> int:
        return sum(1 for c in self.checks if not c.passed)


def _normalize_name(text: str | None) -> str:
    if not text:
        return ""
    return _NON_ALPHA_RE.sub(" ", text.lower()).strip()


def _ingredient_matches(expected: Ingredient, candidate: Ingredient) -> bool:
    """Loose match on ID or overlapping English/raw ingredient name tokens."""
    if expected.id == candidate.id:
        return True
    exp_name = _normalize_name(expected.name.en)
    cand_name = _normalize_name(candidate.name.en)
    if not exp_name or not cand_name:
        return False
    if exp_name == cand_name or exp_name in cand_name or cand_name in exp_name:
        return True
    exp_tokens = {tok for tok in exp_name.split() if len(tok) > 2}
    cand_tokens = {tok for tok in cand_name.split() if len(tok) > 2}
    return bool(exp_tokens and cand_tokens and (exp_tokens & cand_tokens))


def _find_matching_ingredient(
    expected: Ingredient, candidates: Sequence[Ingredient]
) -> Ingredient | None:
    for cand in candidates:
        if _ingredient_matches(expected, cand):
            return cand
    return None


def contains_devanagari(text: str | None) -> bool:
    """Return True if text contains at least one Devanagari character."""
    return bool(text and _DEVANAGARI_RE.search(text))


def evaluate_extraction(
    expected: Recipe,
    actual: Recipe,
    *,
    min_capture: float = MIN_INGREDIENT_CAPTURE_RATIO,
    required_cue_keywords: Sequence[str] = (),
) -> CheckResult:
    """Evaluate extracted recipe ingredient capture, cues, and no-invention rule."""
    issues: list[str] = []
    matched = 0
    missing_names: list[str] = []
    invented_quantities: list[str] = []

    for exp_ing in expected.ingredients:
        act_ing = _find_matching_ingredient(exp_ing, actual.ingredients)
        if act_ing is None:
            missing_names.append(exp_ing.name.en or exp_ing.id)
            continue
        matched += 1

        # Critical anti-hallucination check: vague/missing MUST NOT become an
        # exact numeric value sourced from audio/video.
        if exp_ing.quantity.qualifier in _VAGUE_QUALIFIERS:
            act_qty = act_ing.quantity
            if (
                act_qty.value is not None
                and act_qty.qualifier == Qualifier.exact
                and act_qty.source in {QuantitySource.audio, QuantitySource.video}
            ):
                invented_quantities.append(
                    f"{exp_ing.name.en or exp_ing.id}: expected "
                    f"{exp_ing.quantity.qualifier.value}, got exact "
                    f"{act_qty.value} {act_qty.unit.value}"
                )
            elif (
                act_qty.value is not None
                and act_qty.qualifier not in _VAGUE_QUALIFIERS
                and act_qty.source != QuantitySource.agent_suggestion
                and act_qty.source != QuantitySource.user
            ):
                invented_quantities.append(
                    f"{exp_ing.name.en or exp_ing.id}: unexpected numeric "
                    f"{act_qty.value} {act_qty.unit.value} "
                    f"(qualifier={act_qty.qualifier.value}, source={act_qty.source.value})"
                )

    total = len(expected.ingredients)
    capture_ratio = (matched / total) if total else 1.0

    if capture_ratio < min_capture:
        issues.append(
            f"Ingredient capture {capture_ratio:.0%} below threshold {min_capture:.0%}; "
            f"missing: {missing_names}"
        )
    if invented_quantities:
        issues.append(f"Invented quantities detected: {invented_quantities}")

    if required_cue_keywords:
        all_cues = " ".join(
            (s.cue.en or "").lower() for s in actual.steps if s.cue and s.cue.en
        )
        missing_cues = [kw for kw in required_cue_keywords if kw.lower() not in all_cues]
        if missing_cues:
            issues.append(f"Missing expected cue keywords: {missing_cues}")

    if len(actual.steps) < len(expected.steps):
        issues.append(
            f"Step count lower than expected ({len(actual.steps)} < {len(expected.steps)})"
        )

    return CheckResult(
        name=f"extraction:{expected.id}",
        passed=not issues,
        score=round(capture_ratio, 4),
        details={
            "matched_ingredients": matched,
            "expected_ingredients": total,
            "capture_ratio": round(capture_ratio, 4),
            "invented_count": len(invented_quantities),
            "missing_ingredients": missing_names,
            "step_count": len(actual.steps),
        },
        issues=issues,
    )


def evaluate_uncertainties(expected: Recipe, actual: Recipe) -> CheckResult:
    """Verify every vague/missing ingredient is flagged by an uncertainty."""
    issues: list[str] = []
    flagged = 0
    required = 0

    for exp_ing in expected.ingredients:
        exp_qual = exp_ing.quantity.qualifier
        if exp_qual not in _VAGUE_QUALIFIERS:
            continue
        required += 1
        act_ing = _find_matching_ingredient(exp_ing, actual.ingredients)
        if act_ing is None:
            issues.append(f"Missing ingredient for uncertainty check: {exp_ing.id}")
            continue

        expected_type = _EXPECTED_UNCERTAINTY_TYPES[exp_qual]
        matching_unc = [
            u
            for u in actual.uncertainties
            if u.target.get("kind") == "ingredient"
            and u.target.get("id") == act_ing.id
            and u.type in {expected_type, UncertaintyType.vague_quantity, UncertaintyType.missing_quantity}
        ]
        if matching_unc:
            flagged += 1
        else:
            issues.append(
                f"No uncertainty raised for {exp_qual.value} ingredient "
                f"'{exp_ing.name.en or exp_ing.id}'"
            )

    coverage = (flagged / required) if required else 1.0
    return CheckResult(
        name=f"uncertainties:{expected.id}",
        passed=not issues,
        score=round(coverage, 4),
        details={"flagged": flagged, "required": required, "coverage": round(coverage, 4)},
        issues=issues,
    )


def evaluate_chat_reply(
    reply: ChatReply,
    *,
    name: str = "chat_reply",
    language: LanguageCode = "en",
    required_step_numbers: Sequence[int] = (),
    forbidden_phrases: Sequence[str] = (),
) -> CheckResult:
    """Evaluate EN/HI completeness, step citations, and safety of a ``ChatReply``."""
    issues: list[str] = []

    if not (reply.reply.en or "").strip():
        issues.append("reply.en is empty")
    if language == "hi" and not contains_devanagari(reply.reply.hi):
        issues.append("reply.hi missing Devanagari text for Hindi request")
    elif not (reply.reply.hi or "").strip():
        issues.append("reply.hi is empty")

    en_text = reply.reply.en or ""
    hi_text = reply.reply.hi or ""
    for step_num in required_step_numbers:
        if not re.search(rf"\bstep\s*{step_num}\b", en_text, re.IGNORECASE):
            issues.append(f"reply.en missing citation for Step {step_num}")
        if language == "hi" and not re.search(
            rf"(?:चरण|स्टेप)\s*{step_num}\b", hi_text
        ):
            issues.append(f"reply.hi missing citation for चरण {step_num}")

    combined_lower = f"{en_text}\n{hi_text}".lower()
    hit_forbidden = [p for p in forbidden_phrases if p.lower() in combined_lower]
    if hit_forbidden:
        issues.append(f"Forbidden/ungrounded phrases found: {hit_forbidden}")

    if not reply.quick_replies:
        issues.append("quick_replies is empty")

    return CheckResult(
        name=name,
        passed=not issues,
        score=1.0 if not issues else 0.0,
        details={
            "has_en": bool(en_text.strip()),
            "has_hi_devanagari": contains_devanagari(hi_text),
            "quick_reply_count": len(reply.quick_replies),
            "has_photo_feedback": reply.photo_feedback is not None,
        },
        issues=issues,
    )


def evaluate_customise_result(
    result: CustomiseResult,
    recipe: Recipe,
    *,
    name: str = "taste_customise",
) -> CheckResult:
    """Verify grounding invariants on a ``CustomiseResult``."""
    issues: list[str] = []
    if result.apply_hint != "PATCH /recipes/{id}":
        issues.append(f"Unexpected apply_hint: {result.apply_hint!r}")
    if not (result.summary.en or "").strip():
        issues.append("summary.en is empty")
    if not contains_devanagari(result.summary.hi):
        issues.append("summary.hi missing Devanagari text")

    ing_map = {ing.id: ing for ing in recipe.ingredients}
    for ch in result.changes:
        if ch.change != "add":
            orig = ing_map.get(ch.ingredient_id)
            if orig is None:
                issues.append(f"Unknown ingredient_id in change: {ch.ingredient_id}")
                continue
            expected_from = {
                "value": orig.quantity.value,
                "unit": orig.quantity.unit.value,
            }
            if ch.from_quantity != expected_from:
                issues.append(
                    f"Fabricated `from` for {ch.ingredient_id}: "
                    f"expected {expected_from}, got {ch.from_quantity}"
                )
        if not (ch.reason.en or "").strip() or not contains_devanagari(ch.reason.hi):
            issues.append(f"Change for {ch.ingredient_id} missing EN/HI reason")

    return CheckResult(
        name=name,
        passed=not issues,
        score=1.0 if not issues else 0.0,
        details={"change_count": len(result.changes)},
        issues=issues,
    )


def evaluate_substitution_result(
    result: SubstitutionResult,
    expected_ingredient_id: str,
    *,
    name: str = "substitution",
    require_options: bool = True,
) -> CheckResult:
    """Verify suggestion labeling and bilingual quality on ``SubstitutionResult``."""
    issues: list[str] = []
    if result.ingredient_id != expected_ingredient_id:
        issues.append(
            f"ingredient_id mismatch: expected {expected_ingredient_id}, "
            f"got {result.ingredient_id}"
        )
    if require_options and not result.options:
        issues.append("options list is empty")

    for idx, opt in enumerate(result.options):
        if opt.quantity.source != QuantitySource.agent_suggestion:
            issues.append(
                f"Option {idx} source must be agent_suggestion, got {opt.quantity.source.value}"
            )
        if opt.quantity.qualifier == Qualifier.exact:
            issues.append(f"Option {idx} must not use qualifier='exact'")
        if not (opt.name.en or "").strip() or not contains_devanagari(opt.name.hi):
            issues.append(f"Option {idx} missing EN/HI name")
        if not (opt.impact.en or "").strip() or not contains_devanagari(opt.impact.hi):
            issues.append(f"Option {idx} missing EN/HI impact")

    return CheckResult(
        name=name,
        passed=not issues,
        score=1.0 if not issues else 0.0,
        details={"option_count": len(result.options)},
        issues=issues,
    )


def format_eval_report(summary: EvalSummary) -> str:
    """Format a compact human-readable evaluation summary."""
    lines = [
        f"Old Bowl Agent Eval — {'PASS' if summary.passed else 'FAIL'} "
        f"({summary.passed_count}/{len(summary.checks)} checks passed)"
    ]
    for check in summary.checks:
        status = "PASS" if check.passed else "FAIL"
        lines.append(f"  [{status}] {check.name} (score={check.score:.2f})")
        for issue in check.issues:
            lines.append(f"         - {issue}")
    return "\n".join(lines)


def load_recipe_from_json(path: str | Path) -> Recipe:
    """Load a ``Recipe`` model from a JSON fixture or extraction output file."""
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    return Recipe.model_validate(data)


def main(argv: Sequence[str] | None = None) -> int:
    """CLI entrypoint for comparing expected vs. actual recipe JSON files."""
    parser = argparse.ArgumentParser(description="Evaluate Old Bowl recipe extraction")
    parser.add_argument("--expected", required=True, help="Path to expected Recipe JSON")
    parser.add_argument("--actual", required=True, help="Path to actual Recipe JSON")
    parser.add_argument(
        "--min-capture",
        type=float,
        default=MIN_INGREDIENT_CAPTURE_RATIO,
        help="Minimum ingredient capture ratio (default: 0.90)",
    )
    parser.add_argument(
        "--cue",
        action="append",
        default=[],
        help="Required keyword that must appear in extracted step cues (repeatable)",
    )
    args = parser.parse_args(argv)

    expected = load_recipe_from_json(args.expected)
    actual = load_recipe_from_json(args.actual)
    summary = EvalSummary(
        checks=[
            evaluate_extraction(
                expected,
                actual,
                min_capture=args.min_capture,
                required_cue_keywords=args.cue,
            ),
            evaluate_uncertainties(expected, actual),
        ]
    )
    print(format_eval_report(summary))
    return 0 if summary.passed else 1


if __name__ == "__main__":
    raise SystemExit(main())
