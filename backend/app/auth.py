from fastapi import Depends, HTTPException, Request, status
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import User

try:
    import firebase_admin
    from firebase_admin import auth as firebase_auth

    if not firebase_admin._apps:
        firebase_admin.initialize_app()
    FIREBASE_AVAILABLE = True
except Exception:
    FIREBASE_AVAILABLE = False


async def get_current_user(request: Request, db: Session = Depends(get_db)) -> User:
    import os
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.startswith("Bearer "):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Missing or invalid authorization header",
        )

    token = auth_header.split("Bearer ")[1]

    if os.getenv("DEV_MODE", "").lower() == "true":
        user = db.query(User).filter(User.firebase_uid == token).first()
        if not user:
            from app.models import Company
            short_id = token[:8] if len(token) > 8 else token
            email = f"dev-{short_id}@craftloop.dev"
            company = Company(name="HullWork Dev Shop")
            db.add(company)
            db.flush()
            user = User(firebase_uid=token, email=email, name="Dev User", company_id=company.id)
            db.add(user)
            db.commit()
            db.refresh(user)
        return user

    if not FIREBASE_AVAILABLE:
        user = db.query(User).filter(User.firebase_uid == token).first()
        if not user:
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found")
        return user

    try:
        decoded = firebase_auth.verify_id_token(token)
    except Exception:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired token",
        )

    user = db.query(User).filter(User.firebase_uid == decoded["uid"]).first()
    if not user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found")

    return user
