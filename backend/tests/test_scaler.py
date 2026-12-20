"""Unit tests for app.lib.scaler (T-10)."""

from __future__ import annotations

import json
from pathlib import Path

import pytest

from app.lib.scaler import scale
from app.models.recipe import Recipe

REPO_ROOT = Path(__file__).resolve().parents[2]
OUTPUT_RECIPE_PATH = REPO_ROOT / "fixtures" / "output_recipe.json"


def _sample_recipe_dict() -> dict:
    return {
        "base_servings": 2,
        "base_servings_assumed": False,
        "ingredients": [
            {
                "id": "ing_exact_kg",
                "quantity": {"value": 1.0, "unit": "kg", "qualifier": "exact", "source": "audio"},
            },
            {
                "id": "ing_exact_tsp_bump",
                "quantity": {"value": 6.0, "unit": "tsp", "qualifier": "exact", "source": "audio"},
            },
            {
                "id": "ing_approx_cup",
                "quantity": {"value": 0.5, "unit": "cup", "qualifier": "approx", "source": "audio"},
            },
            {
                "id": "ing_vague",
                "quantity": {
                    "value": None,
                    "unit": "to_taste",
                    "qualifier": "vague",
                    "source": "audio",
                    "vague_text": "thoda sa",
                },
            },
            {
                "id": "ing_missing",
                "quantity": {
                    "value": None,
                    "unit": "other",
                    "qualifier": "missing",
                    "source": "audio",
                },
            },
        ],
    }


def test_scale_doubles_exact_and_approx_and_bumps_units() -> None:
    recipe = _sample_recipe_dict()
    result = scale(recipe, 4)

    assert result["servings"] == 4
    assert result["base_servings"] == 2
    assert result["base_servings_assumed"] is False

    by_id = {item["id"]: item for item in result["ingredients"]}

    assert by_id["ing_exact_kg"]["quantity"]["value"] == pytest.approx(2.0)
    assert by_id["ing_exact_kg"]["quantity"]["unit"] == "kg"
    assert by_id["ing_exact_kg"]["display_hint"] is None

    # 6 tsp * 2 = 12 tsp -> bumped to 4 tbsp
    assert by_id["ing_exact_tsp_bump"]["quantity"]["value"] == pytest.approx(4.0)
    assert by_id["ing_exact_tsp_bump"]["quantity"]["unit"] == "tbsp"
    assert by_id["ing_exact_tsp_bump"]["display_hint"] is None

    assert by_id["ing_approx_cup"]["quantity"]["value"] == pytest.approx(1.0)
    assert by_id["ing_approx_cup"]["quantity"]["unit"] == "cup"
    assert by_id["ing_approx_cup"]["display_hint"] is None


def test_scale_leaves_vague_and_missing_unchanged() -> None:
    recipe = _sample_recipe_dict()
    result = scale(recipe, 8)
    by_id = {item["id"]: item for item in result["ingredients"]}

    assert by_id["ing_vague"]["quantity"]["value"] is None
    assert by_id["ing_vague"]["quantity"]["unit"] == "to_taste"
    assert by_id["ing_vague"]["quantity"]["vague_text"] == "thoda sa"
    assert by_id["ing_vague"]["display_hint"] == "adjust_to_taste"

    assert by_id["ing_missing"]["quantity"]["value"] is None
    assert by_id["ing_missing"]["quantity"]["qualifier"] == "missing"
    assert by_id["ing_missing"]["display_hint"] == "adjust_to_taste"


def test_scale_accepts_recipe_pydantic_model_from_fixture() -> None:
    recipe = Recipe.model_validate_json(OUTPUT_RECIPE_PATH.read_text(encoding="utf-8"))
    result = scale(recipe, 8)
    by_id = {item["id"]: item for item in result["ingredients"]}

    assert result["base_servings"] == 4
    assert result["servings"] == 8
    assert by_id["ing_1"]["quantity"] == {
        "value": 2.0,
        "unit": "kg",
        "qualifier": "exact",
        "source": "audio",
        "vague_text": None,
    }
    assert by_id["ing_2"]["quantity"]["value"] == pytest.approx(6.0)
    assert by_id["ing_2"]["quantity"]["unit"] == "tbsp"
    assert by_id["ing_3"]["quantity"]["value"] == pytest.approx(2.0)
    assert by_id["ing_3"]["quantity"]["unit"] == "l"
    assert by_id["ing_4"]["display_hint"] == "adjust_to_taste"
    assert by_id["ing_5"]["display_hint"] == "adjust_to_taste"
    assert by_id["ing_6"]["display_hint"] == "adjust_to_taste"


def test_scale_does_not_mutate_input_dict() -> None:
    recipe = _sample_recipe_dict()
    snapshot = json.dumps(recipe, sort_keys=True)
    scale(recipe, 6)
    assert json.dumps(recipe, sort_keys=True) == snapshot


def test_scale_rejects_invalid_servings() -> None:
    recipe = _sample_recipe_dict()
    with pytest.raises(ValueError):
        scale(recipe, 0)
    with pytest.raises(ValueError):
        scale(recipe, -2)
