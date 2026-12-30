"""Explicitly opt in only after publishing this project's Firestore rules."""

import os
import secrets
from contextlib import ExitStack
from uuid import uuid4

import httpx
import pytest
from fastapi.testclient import TestClient

from app.firebase import database
from app.main import app
from app.workspace import document


@pytest.mark.skipif(os.getenv("CHECK_LIVE_STAGE2") != "1", reason="requires explicit live opt-in")
def test_live_email_accounts_and_workspace_isolation():
    project = "kathiravan-7be66"
    assert os.environ["FIREBASE_PROJECT_ID"] == project
    assert not any(os.getenv(k) for k in ("FIREBASE_AUTH_EMULATOR_HOST", "FIRESTORE_EMULATOR_HOST"))
    key = os.environ["FIREBASE_WEB_API_KEY"]
    api = "https://identitytoolkit.googleapis.com/v1/accounts:"

    with TestClient(app) as client, httpx.Client(timeout=15) as cloud, ExitStack() as cleanup:
        assert client.get("/ready").status_code == 200, "Check backend credentials and Firestore IAM"

        def account():
            credentials = {"email": f"stage2-{uuid4().hex}@example.com", "password": secrets.token_urlsafe(32)}
            signup = cloud.post(api + "signUp", params={"key": key}, json={**credentials, "returnSecureToken": True})
            assert signup.status_code == 200, "Email/password test registration failed"
            identity = signup.json()

            def delete_account():
                result = cloud.post(api + "delete", params={"key": key}, json={"idToken": identity["idToken"]})
                assert result.status_code == 200, f"Remove temporary Auth user {identity['localId']} manually"

            cleanup.callback(delete_account)
            login = cloud.post(api + "signInWithPassword", params={"key": key}, json={**credentials, "returnSecureToken": True})
            assert login.status_code == 200, "Email/password sign-in failed"
            headers = {"Authorization": "Bearer " + login.json()["idToken"]}
            ref = document(database(), identity["localId"])
            direct = f"https://firestore.googleapis.com/v1/projects/{project}/databases/(default)/documents/{ref.path}"
            assert cloud.get(direct, headers=headers).status_code == 403, "Direct Firestore read was not denied; check published rules"
            assert client.get("/v1/workspace", headers=headers).json() == {"revision": 0, "data": {}}
            cleanup.callback(ref.delete)
            return headers

        first, second = account(), account()
        for headers, label in ((first, "field A"), (second, "field B")):
            result = client.put("/v1/workspace", headers=headers, json={"revision": 0, "data": {"field": label}})
            assert result.status_code == 200
        for headers, label in ((first, "field A"), (second, "field B")):
            assert client.get("/v1/workspace", headers=headers).json() == {"revision": 1, "data": {"field": label}}
        stale = {"revision": 0, "data": {"field": "outdated local copy"}}
        assert client.put("/v1/workspace", headers=first, json=stale).status_code == 409
        assert client.get("/v1/workspace", headers=first).json() == {"revision": 1, "data": {"field": "field A"}}
