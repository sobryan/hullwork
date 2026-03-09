import os
import json
from fastapi import APIRouter, Depends, HTTPException, UploadFile, File
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import User, WorkOrder, PhotoAssessment
from app.schemas import PhotoAssessmentOut
from app.auth import get_current_user
from app.services.ai_assess import assess_damage
from app.config import get_settings

router = APIRouter(prefix="/api/work-orders", tags=["photos"])


@router.post("/{wo_id}/assess-photo", response_model=PhotoAssessmentOut, status_code=201)
async def assess_photo(
    wo_id: str,
    file: UploadFile = File(...),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    wo = db.query(WorkOrder).filter(
        WorkOrder.id == wo_id,
        WorkOrder.company_id == user.company_id,
    ).first()
    if not wo:
        raise HTTPException(status_code=404, detail="Work order not found")

    image_bytes = await file.read()

    settings = get_settings()
    upload_dir = settings.upload_dir
    os.makedirs(upload_dir, exist_ok=True)

    import uuid
    filename = f"{uuid.uuid4()}.{file.filename.split('.')[-1] if file.filename else 'jpg'}"
    filepath = os.path.join(upload_dir, filename)
    with open(filepath, "wb") as f:
        f.write(image_bytes)

    result = assess_damage(image_bytes)

    photo = PhotoAssessment(
        work_order_id=wo_id,
        image_path=filepath,
        ai_analysis=json.dumps(result),
        damage_type=result.get("damage_type", "unknown"),
        severity=result.get("severity", "minor"),
        suggested_lines=json.dumps(result.get("suggested_lines", [])),
    )
    db.add(photo)
    db.commit()
    db.refresh(photo)
    return photo


@router.get("/{wo_id}/photos", response_model=list[PhotoAssessmentOut])
def list_photos(
    wo_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    wo = db.query(WorkOrder).filter(
        WorkOrder.id == wo_id,
        WorkOrder.company_id == user.company_id,
    ).first()
    if not wo:
        raise HTTPException(status_code=404, detail="Work order not found")

    return db.query(PhotoAssessment).filter(
        PhotoAssessment.work_order_id == wo_id
    ).all()
