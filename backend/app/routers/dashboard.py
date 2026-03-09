from datetime import date, timedelta
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from sqlalchemy import func

from app.database import get_db
from app.models import User, WorkOrder, Bay, BayStatus, WorkOrderStatus
from app.schemas import DashboardStats
from app.auth import get_current_user

router = APIRouter(prefix="/api/dashboard", tags=["dashboard"])


@router.get("/stats", response_model=DashboardStats)
def get_stats(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if not user.company_id:
        return DashboardStats(
            active_work_orders=0,
            bays_occupied=0,
            total_bays=0,
            upcoming_hauls=0,
            total_estimate_value=0.0,
        )

    active_statuses = [
        WorkOrderStatus.ESTIMATE,
        WorkOrderStatus.APPROVED,
        WorkOrderStatus.IN_PROGRESS,
    ]
    active_work_orders = db.query(WorkOrder).filter(
        WorkOrder.company_id == user.company_id,
        WorkOrder.status.in_(active_statuses),
    ).count()

    bays_occupied = db.query(Bay).filter(
        Bay.company_id == user.company_id,
        Bay.status == BayStatus.OCCUPIED,
    ).count()

    total_bays = db.query(Bay).filter(
        Bay.company_id == user.company_id,
    ).count()

    upcoming_cutoff = date.today() + timedelta(days=30)
    upcoming_hauls = db.query(WorkOrder).filter(
        WorkOrder.company_id == user.company_id,
        WorkOrder.haul_date != None,
        WorkOrder.haul_date >= date.today(),
        WorkOrder.haul_date <= upcoming_cutoff,
    ).count()

    total_estimate = db.query(func.coalesce(func.sum(WorkOrder.total_estimate), 0.0)).filter(
        WorkOrder.company_id == user.company_id,
        WorkOrder.status.in_(active_statuses),
    ).scalar()

    return DashboardStats(
        active_work_orders=active_work_orders,
        bays_occupied=bays_occupied,
        total_bays=total_bays,
        upcoming_hauls=upcoming_hauls,
        total_estimate_value=float(total_estimate),
    )
