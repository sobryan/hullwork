from datetime import date, timedelta
from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session, joinedload

from app.database import get_db
from app.models import User, WorkOrder, Customer
from app.schemas import ScheduleEntry
from app.auth import get_current_user

router = APIRouter(prefix="/api/schedule", tags=["schedule"])


@router.get("/calendar", response_model=list[ScheduleEntry])
def get_calendar(
    start: date | None = Query(None),
    end: date | None = Query(None),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if not user.company_id:
        return []

    if not start:
        start = date.today()
    if not end:
        end = start + timedelta(days=90)

    work_orders = db.query(WorkOrder).options(
        joinedload(WorkOrder.customer)
    ).filter(
        WorkOrder.company_id == user.company_id,
    ).all()

    entries = []
    for wo in work_orders:
        if wo.haul_date and start <= wo.haul_date <= end:
            entries.append(ScheduleEntry(
                id=wo.id,
                type="haul",
                title=f"Haul: {wo.customer.boat_name or wo.customer.name}",
                date=wo.haul_date,
                customer_name=wo.customer.name,
                boat_name=wo.customer.boat_name,
                status=wo.status.value if hasattr(wo.status, 'value') else wo.status,
            ))
        if wo.launch_date and start <= wo.launch_date <= end:
            entries.append(ScheduleEntry(
                id=wo.id,
                type="launch",
                title=f"Launch: {wo.customer.boat_name or wo.customer.name}",
                date=wo.launch_date,
                customer_name=wo.customer.name,
                boat_name=wo.customer.boat_name,
                status=wo.status.value if hasattr(wo.status, 'value') else wo.status,
            ))

    entries.sort(key=lambda e: e.date)
    return entries


@router.get("/upcoming", response_model=list[ScheduleEntry])
def get_upcoming(
    days: int = Query(30, ge=1, le=365),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    start = date.today()
    end = start + timedelta(days=days)
    return get_calendar(start=start, end=end, user=user, db=db)
