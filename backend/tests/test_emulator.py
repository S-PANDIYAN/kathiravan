import os

import httpx
import pytest
from fastapi.testclient import TestClient

from app.main import app


def signup():
    response = httpx.post(
        "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo",
        json={"returnSecureToken": True}, trust_env=False,
    )
    response.raise_for_status()
    return {"Authorization": "Bearer " + response.json()["idToken"]}


@pytest.mark.skipif(os.getenv("RUN_FIREBASE_EMULATOR_TESTS") != "1", reason="opt-in emulator test")
def test_emulator_isolation():
    assert os.environ["FIREBASE_PROJECT_ID"] == "demo-kathiravan"
    assert os.environ["FIRESTORE_EMULATOR_HOST"] == "127.0.0.1:8080"
    assert os.environ["FIREBASE_AUTH_EMULATOR_HOST"] == "127.0.0.1:9099"
    first, second = signup(), signup()
    url = "/v1/workspace"
    empty = {"revision": 0, "data": {}}
    payload = {"revision": 0, "data": {"mobile": [[1], {"enabled": True}]}}
    updated = {**payload, "revision": 1}
    with TestClient(app) as client:
        assert client.get("/ready").json() == {"status": "ok", "database": "connected"}
        assert client.get(url, headers=first).json() == empty
        assert client.put(url, headers=first, json=payload).json() == updated
        assert client.put(url, headers=first, json=payload).status_code == 409
        assert client.get(url, headers=second).json() == empty
        assert client.put(url, headers=second, json=empty).json() == {**empty, "revision": 1}
        assert client.get(url, headers=first).json() == updated
