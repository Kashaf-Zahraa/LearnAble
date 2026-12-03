import os
import firebase_admin
from firebase_admin import credentials, auth as fb_auth
from fastapi import Depends, HTTPException
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from sqlalchemy.orm import Session

from database import get_db
from models import User

KEY_PATH = os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "firebase-service-account.json"
)

if not firebase_admin._apps:
    firebase_admin.initialize_app(credentials.Certificate(KEY_PATH))

bearer = HTTPBearer()


def verified_token(cred: HTTPAuthorizationCredentials = Depends(bearer)) -> dict:
    try:
        return fb_auth.verify_id_token(cred.credentials, clock_skew_seconds=10)
    except Exception:
        raise HTTPException(status_code=401, detail="Invalid or expired Firebase token")


def current_user(
    decoded: dict = Depends(verified_token),
    db: Session = Depends(get_db),
) -> User:
    user = db.query(User).filter(User.firebase_uid == decoded["uid"]).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not synced. Call POST /users/sync first")
    return user
