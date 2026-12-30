import os
from threading import Lock
from typing import Annotated

import firebase_admin
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from firebase_admin import auth, firestore
from google.auth.credentials import AnonymousCredentials

_lock = Lock()


def admin_app():
    with _lock:
        try:
            return firebase_admin.get_app("kathiravan")
        except ValueError:
            pass

        project = os.getenv("FIREBASE_PROJECT_ID") or os.getenv("GOOGLE_CLOUD_PROJECT")
        store = os.getenv("FIRESTORE_EMULATOR_HOST")
        identity = os.getenv("FIREBASE_AUTH_EMULATOR_HOST")
        credential = None
        if store or identity:
            project = project or "demo-kathiravan"
            if project != "demo-kathiravan" or (store, identity) not in {
                ("127.0.0.1:8080", "127.0.0.1:9099"),
                ("host.docker.internal:8080", "host.docker.internal:9099"),
            }:
                raise ValueError("Both local emulators and the demo project are required")
            credential = AnonymousCredentials()
        elif not project or project.startswith("demo-"):
            raise ValueError("Configure a Firebase project or both local emulators")
        return firebase_admin.initialize_app(
            credential, {"projectId": project}, name="kathiravan"
        )


def database():
    return firestore.client(app=admin_app())


def current_uid(
    token: Annotated[HTTPAuthorizationCredentials | None, Depends(HTTPBearer(auto_error=False))],
) -> str:
    unauthorized = HTTPException(401, "Invalid ID token", headers={"WWW-Authenticate": "Bearer"})
    if not token:
        raise unauthorized
    try:
        app = admin_app()
    except Exception as exc:
        raise HTTPException(503, "Authentication unavailable") from exc
    try:
        # A freshly issued token can be a few seconds ahead of the API host.
        uid = auth.verify_id_token(token.credentials, app=app, clock_skew_seconds=5).get("uid")
    except (auth.InvalidIdTokenError, ValueError) as exc:
        raise unauthorized from exc
    except Exception as exc:
        raise HTTPException(503, "Authentication unavailable") from exc
    if not isinstance(uid, str) or not 1 <= len(uid) <= 128:
        raise unauthorized
    return uid
