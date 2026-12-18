import json
from hashlib import sha256
from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, Request
from firebase_admin import firestore
from pydantic import BaseModel, ConfigDict, Field

from .firebase import current_uid, database

router = APIRouter(prefix="/v1")
Uid = Annotated[str, Depends(current_uid)]
MAX_BYTES = 512 * 1024


class Workspace(BaseModel):
    model_config = ConfigDict(strict=True, extra="forbid")
    revision: int = Field(ge=0, lt=2**63)
    data: dict[str, Any]


def check_depth(value, depth=0):
    if isinstance(value, (list, dict)):
        if depth >= 32:
            raise ValueError("Too deeply nested")
        for child in value.values() if isinstance(value, dict) else value:
            check_depth(child, depth + 1)


async def parse_workspace(request: Request) -> Workspace:
    if request.headers.get("content-type", "").split(";")[0].strip().lower() != "application/json":
        raise HTTPException(415, "Expected application/json")
    body = bytearray()
    async for chunk in request.stream():
        if len(body) + len(chunk) > MAX_BYTES:
            raise HTTPException(413, "Workspace too large")
        body.extend(chunk)
    try:
        value = Workspace.model_validate(json.loads(body.decode("utf-8")))
        check_depth(value.data)
        encoded = encode(value.data).encode("utf-8")
    except (ValueError, RecursionError) as exc:
        raise HTTPException(422, "Invalid workspace JSON") from exc
    if len(encoded) > MAX_BYTES:
        raise HTTPException(413, "Workspace too large")
    return value


def encode(data):
    return json.dumps(data, ensure_ascii=False, allow_nan=False, separators=(",", ":"))


def document(db, uid):
    # A custom Firebase UID can contain path separators.
    return db.collection("workspaces").document(sha256(uid.encode()).hexdigest())


@router.get("/workspace")
def get_workspace(uid: Uid) -> Workspace:
    try:
        snapshot = document(database(), uid).get(timeout=5, retry=None)
        if not snapshot.exists:
            return Workspace(revision=0, data={})
        return Workspace(revision=snapshot.get("revision"), data=json.loads(snapshot.get("json")))
    except Exception as exc:
        raise HTTPException(503, "Database unavailable") from exc


def replace(transaction, ref, value):
    snapshot = ref.get(transaction=transaction)
    revision = snapshot.get("revision") if snapshot.exists else 0
    if revision != value.revision:
        raise HTTPException(409, "Stale revision")
    updated = Workspace(revision=revision + 1, data=value.data)
    transaction.set(ref, {"revision": updated.revision, "json": encode(updated.data)})
    return updated


@router.put("/workspace", openapi_extra={"requestBody": {
    "required": True, "content": {"application/json": {"schema": Workspace.model_json_schema()}}
}})
def put_workspace(uid: Uid, value: Annotated[Workspace, Depends(parse_workspace)]) -> Workspace:
    try:
        db = database()
        # The SDK wrapper holds retry state; don't share it across requests.
        return firestore.transactional(replace)(db.transaction(), document(db, uid), value)
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(503, "Database unavailable") from exc
