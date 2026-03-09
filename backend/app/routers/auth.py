from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import User, Company, UserRole
from app.schemas import RegisterRequest, UserOut
from app.auth import get_current_user

router = APIRouter(prefix="/api/auth", tags=["auth"])


@router.post("/register", response_model=UserOut)
def register(payload: RegisterRequest, db: Session = Depends(get_db)):
    existing = db.query(User).filter(User.email == payload.email).first()
    if existing:
        raise HTTPException(status_code=400, detail="Email already registered")

    existing_uid = db.query(User).filter(User.firebase_uid == payload.firebase_uid).first()
    if existing_uid:
        raise HTTPException(status_code=400, detail="Firebase UID already registered")

    company = Company(name=payload.company_name)
    db.add(company)
    db.flush()

    user = User(
        email=payload.email,
        name=payload.name,
        firebase_uid=payload.firebase_uid,
        company_id=company.id,
        role=UserRole.OWNER,
    )
    db.add(user)
    db.flush()

    company.owner_user_id = user.id
    db.commit()
    db.refresh(user)
    return user


@router.get("/me", response_model=UserOut)
def get_me(user: User = Depends(get_current_user)):
    return user
