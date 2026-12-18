
from fastapi import FastAPI

app = FastAPI(title="Old Bowl API")

@app.get("/api/v1/health")
def health():
    return {"status": "ok"}
