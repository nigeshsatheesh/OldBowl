
from datetime import datetime, timezone

from app.core.database import database
from app.models.user import User, UserPreferences, UserUpdate


async def get_or_create_user(device_id: str) -> User:

    users_collection = database["users"]
    now = datetime.now(timezone.utc)

    await users_collection.update_one(
        {"_id": device_id},
        {
            "$setOnInsert": {
                "language": "en",
                "preferences": UserPreferences().model_dump(),
                "created_at": now,
                "updated_at": now
            }
        },
        upsert=True
    )

    user_data = await users_collection.find_one(
        {"_id": device_id}
    )

    return User.model_validate(user_data)


async def update_user(
    device_id: str,
    user_update: UserUpdate
) -> User:

    users_collection = database["users"]

    update_data = user_update.model_dump(
        exclude_unset=True,
        exclude_none=True
    )

    if "preferences" in update_data:
        update_data["preferences"] = (
            user_update.preferences.model_dump()
        )

    if update_data:
        update_data["updated_at"] = datetime.now(timezone.utc)

        await users_collection.update_one(
            {"_id": device_id},
            {"$set": update_data}
        )

    user_data = await users_collection.find_one(
        {"_id": device_id}
    )

    return User.model_validate(user_data)
