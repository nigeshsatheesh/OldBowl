
import json
from pathlib import Path

from app.models.recipe import Recipe


def test_recipe_json_validation():
    fixture_path = (
        Path(__file__).parent.parent
        / "fixtures"
        / "recipe_example.json"
    )

    with fixture_path.open("r", encoding="utf-8") as file:
        recipe_data = json.load(file)

    recipe = Recipe.model_validate(recipe_data)

    assert recipe.id == "recipe-test-001"
    assert recipe.title.en == "Chicken Curry"
    assert len(recipe.ingredients) == 1
    assert len(recipe.steps) == 1
