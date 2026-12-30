from unittest.mock import MagicMock

import pytest
from fastapi.testclient import TestClient

from app import firebase, main, workspace

URL = "/v1/workspace"
client = TestClient(main.app)


def test_probes(monkeypatch):
    db = MagicMock()
    monkeypatch.setattr(main, "database", lambda: db)
    assert client.get("/health").json() == {"status": "ok"}
    db.document.assert_not_called()
    assert client.get("/ready").json() == {"status": "ok", "database": "connected"}
    read = db.document.return_value.get
    read.assert_called_once_with(timeout=3, retry=None)
    read.side_effect = RuntimeError("private")
    response = client.get("/ready")
    assert response.status_code == 503
    assert "private" not in response.text


def test_reject_partial_emulation(monkeypatch):
    monkeypatch.setattr(firebase.firebase_admin, "get_app", MagicMock(side_effect=ValueError))
    monkeypatch.setenv("FIREBASE_PROJECT_ID", "production")
    monkeypatch.setenv("FIREBASE_AUTH_EMULATOR_HOST", "127.0.0.1:9099")
    monkeypatch.delenv("FIRESTORE_EMULATOR_HOST", raising=False)
    with pytest.raises(ValueError):
        firebase.admin_app()


@pytest.mark.parametrize("method", ["GET", "PUT"])
def test_requires_id_token(method, monkeypatch):
    monkeypatch.setattr(firebase, "admin_app", lambda: None)
    verify = MagicMock(side_effect=firebase.auth.InvalidIdTokenError("private"))
    monkeypatch.setattr(firebase.auth, "verify_id_token", verify)
    assert client.request(method, URL).status_code == 401
    response = client.request(method, URL, headers={"Authorization": "Bearer invalid"})
    assert response.status_code == 401
    assert "private" not in response.text
    verify.assert_called_once_with("invalid", app=None, clock_skew_seconds=5)


@pytest.fixture
def authorized(monkeypatch):
    db = MagicMock()
    monkeypatch.setattr(workspace, "database", lambda: db)
    monkeypatch.setattr(firebase, "admin_app", lambda: None)
    monkeypatch.setattr(firebase.auth, "verify_id_token", MagicMock(return_value={"uid": "a/b"}))
    with TestClient(main.app, headers={"Authorization": "Bearer valid"}) as session:
        yield session, db


def test_revision_roundtrip(authorized):
    session, db = authorized
    ref = workspace.document(db, "a/b")
    snapshot = ref.get.return_value
    snapshot.exists = False
    assert session.get(URL).json() == {"revision": 0, "data": {}}
    data = {"__custom__": [[1, None], {"a.b": True}], "notes": "தமிழ்"}
    payload = {"revision": 0, "data": data}
    updated = {"revision": 1, "data": data}
    assert session.put(URL, json=payload).json() == updated
    tx = db.transaction.return_value
    ref.get.assert_called_with(transaction=tx)
    tx._commit.assert_called_once()
    snapshot.exists = True
    snapshot.get.side_effect = tx.set.call_args.args[1].__getitem__
    assert session.get(URL).json() == updated
    assert session.put(URL, json=payload).status_code == 409
    tx.set.assert_called_once()
    assert session.put(URL, json=updated).json() == {"revision": 2, "data": data}


@pytest.mark.parametrize("payload", [
    {"revision": True, "data": {}}, {"revision": -1, "data": {}},
    {"revision": "0", "data": {}}, {"revision": 0, "data": []},
    {"revision": 0, "data": {}, "uid": "other"}, {},
])
def test_invalid_workspace(authorized, payload):
    session, db = authorized
    assert session.put(URL, json=payload).status_code == 422
    db.transaction.assert_not_called()


def test_limits(authorized):
    session, db = authorized
    payload = {"revision": 0, "data": {"x": "a" * workspace.MAX_BYTES}}
    assert session.put(URL, json=payload).status_code == 413
    for body in ["NaN", "1e999", "[" * 33 + "]" * 33]:
        response = session.put(URL, headers={"Content-Type": "application/json"},
                               content='{"revision":0,"data":{"x":' + body + '}}')
        assert response.status_code == 422
    db.transaction.assert_not_called()
