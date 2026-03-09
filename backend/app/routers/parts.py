from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import User, Part
from app.schemas import PartCreate, PartUpdate, PartOut
from app.auth import get_current_user

router = APIRouter(prefix="/api/parts", tags=["parts"])


@router.get("", response_model=list[PartOut])
def list_parts(
    q: str | None = Query(None),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if not user.company_id:
        return []
    query = db.query(Part).filter(Part.company_id == user.company_id)
    if q:
        search = f"%{q}%"
        query = query.filter(
            (Part.name.ilike(search)) |
            (Part.part_number.ilike(search)) |
            (Part.supplier.ilike(search))
        )
    return query.all()


@router.post("", response_model=PartOut, status_code=201)
def create_part(
    payload: PartCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if not user.company_id:
        raise HTTPException(status_code=400, detail="No company linked")

    part = Part(
        company_id=user.company_id,
        name=payload.name,
        part_number=payload.part_number,
        supplier=payload.supplier,
        category=payload.category,
        cost=payload.cost,
        quantity_on_hand=payload.quantity_on_hand,
    )
    db.add(part)
    db.commit()
    db.refresh(part)
    return part


@router.get("/{part_id}", response_model=PartOut)
def get_part(
    part_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    part = db.query(Part).filter(
        Part.id == part_id,
        Part.company_id == user.company_id,
    ).first()
    if not part:
        raise HTTPException(status_code=404, detail="Part not found")
    return part


@router.put("/{part_id}", response_model=PartOut)
def update_part(
    part_id: str,
    payload: PartUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    part = db.query(Part).filter(
        Part.id == part_id,
        Part.company_id == user.company_id,
    ).first()
    if not part:
        raise HTTPException(status_code=404, detail="Part not found")

    update_data = payload.model_dump(exclude_unset=True)
    for key, value in update_data.items():
        setattr(part, key, value)

    db.commit()
    db.refresh(part)
    return part


@router.delete("/{part_id}", status_code=204)
def delete_part(
    part_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    part = db.query(Part).filter(
        Part.id == part_id,
        Part.company_id == user.company_id,
    ).first()
    if not part:
        raise HTTPException(status_code=404, detail="Part not found")

    db.delete(part)
    db.commit()
