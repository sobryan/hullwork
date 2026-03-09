from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import User, Bay, BayStatus
from app.schemas import BayCreate, BayUpdate, BayOut
from app.auth import get_current_user

router = APIRouter(prefix="/api/bays", tags=["bays"])


@router.get("", response_model=list[BayOut])
def list_bays(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if not user.company_id:
        return []
    return db.query(Bay).filter(Bay.company_id == user.company_id).all()


@router.post("", response_model=BayOut, status_code=201)
def create_bay(
    payload: BayCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if not user.company_id:
        raise HTTPException(status_code=400, detail="No company linked")

    bay = Bay(
        company_id=user.company_id,
        name=payload.name,
        type=payload.type,
    )
    db.add(bay)
    db.commit()
    db.refresh(bay)
    return bay


@router.put("/{bay_id}", response_model=BayOut)
def update_bay(
    bay_id: str,
    payload: BayUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    bay = db.query(Bay).filter(
        Bay.id == bay_id,
        Bay.company_id == user.company_id,
    ).first()
    if not bay:
        raise HTTPException(status_code=404, detail="Bay not found")

    update_data = payload.model_dump(exclude_unset=True)
    for key, value in update_data.items():
        setattr(bay, key, value)

    db.commit()
    db.refresh(bay)
    return bay
