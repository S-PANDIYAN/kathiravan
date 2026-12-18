from fastapi import FastAPI, HTTPException

from . import advisory, workspace
from .firebase import database

app = FastAPI(title="Kathiravan API", version="0.1.0")
app.include_router(advisory.router)
app.include_router(workspace.router)


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/ready", responses={503: {"description": "Database unavailable"}})
def ready():
    try:
        database().document("probes/readiness").get(timeout=3, retry=None)
    except Exception as exc:
        raise HTTPException(503, "Database unavailable") from exc
    return {"status": "ok", "database": "connected"}
