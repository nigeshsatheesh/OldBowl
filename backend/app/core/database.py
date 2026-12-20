
import os
from pathlib import Path
from dotenv import load_dotenv
from pymongo import AsyncMongoClient

# Locate backend/.env
env_path = Path(__file__).resolve().parents[2] / ".env"
load_dotenv(env_path, override=True)

MONGODB_URI = os.getenv("MONGODB_URI")
MONGODB_DB = os.getenv("MONGODB_DB", "oldbowl")

if not MONGODB_URI:
    raise ValueError("MONGODB_URI is missing from backend/.env")

# Create asynchronous MongoDB client
client = AsyncMongoClient(MONGODB_URI)

# Select database
database = client[MONGODB_DB]
