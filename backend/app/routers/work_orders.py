from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session, joinedload

from app.database import get_db
from app.models import User, Customer, WorkOrder, WorkOrderLine, WorkOrderStatus
from app.schemas import (
    WorkOrderCreate, WorkOrderUpdate, WorkOrderOut,
    WorkOrderLineCreate, WorkOrderLineUpdate, WorkOrderLineOut,
)
from app.auth import get_current_user

router = APIRouter(prefix="/api/work-orders", tags=["work-orders"])


def _enrich_wo(wo: WorkOrder) -> dict:
    """Add customer_name and boat_name to work order for API response."""
    data = WorkOrderOut.model_validate(wo).model_dump()
    if wo.customer:
        data["customer_name"] = wo.customer.name
        data["boat_name"] = wo.customer.boat_name
    return data


@router.get("")
def list_work_orders(
    status: str | None = Query(None),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if not user.company_id:
        return []
    q = db.query(WorkOrder).options(
        joinedload(WorkOrder.lines),
        joinedload(WorkOrder.photos),
        joinedload(WorkOrder.customer),
    ).filter(WorkOrder.company_id == user.company_id)
    if status:
        q = q.filter(WorkOrder.status == status)
    return [_enrich_wo(wo) for wo in q.order_by(WorkOrder.created_at.desc()).all()]


@router.post("", status_code=201)
def create_work_order(
    payload: WorkOrderCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if not user.company_id:
        raise HTTPException(status_code=400, detail="No company linked")

    customer = db.query(Customer).filter(
        Customer.id == payload.customer_id,
        Customer.company_id == user.company_id,
    ).first()
    if not customer:
        raise HTTPException(status_code=404, detail="Customer not found")

    wo = WorkOrder(
        customer_id=payload.customer_id,
        company_id=user.company_id,
        notes=payload.notes,
        haul_date=payload.haul_date,
        launch_date=payload.launch_date,
    )
    db.add(wo)
    db.commit()
    db.refresh(wo)
    # Attach customer for enrichment
    wo.customer = customer
    return _enrich_wo(wo)


@router.get("/{wo_id}")
def get_work_order(
    wo_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    wo = db.query(WorkOrder).options(
        joinedload(WorkOrder.lines),
        joinedload(WorkOrder.photos),
        joinedload(WorkOrder.customer),
    ).filter(
        WorkOrder.id == wo_id,
        WorkOrder.company_id == user.company_id,
    ).first()
    if not wo:
        raise HTTPException(status_code=404, detail="Work order not found")
    return _enrich_wo(wo)


@router.put("/{wo_id}")
def update_work_order(
    wo_id: str,
    payload: WorkOrderUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    wo = db.query(WorkOrder).options(
        joinedload(WorkOrder.lines),
        joinedload(WorkOrder.photos),
        joinedload(WorkOrder.customer),
    ).filter(
        WorkOrder.id == wo_id,
        WorkOrder.company_id == user.company_id,
    ).first()
    if not wo:
        raise HTTPException(status_code=404, detail="Work order not found")

    update_data = payload.model_dump(exclude_unset=True)
    for key, value in update_data.items():
        setattr(wo, key, value)

    db.commit()
    db.refresh(wo)
    return _enrich_wo(wo)


@router.delete("/{wo_id}", status_code=204)
def delete_work_order(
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

    db.delete(wo)
    db.commit()


# --- Work Order Lines ---

@router.post("/{wo_id}/lines", response_model=WorkOrderLineOut, status_code=201)
def add_line(
    wo_id: str,
    payload: WorkOrderLineCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    wo = db.query(WorkOrder).filter(
        WorkOrder.id == wo_id,
        WorkOrder.company_id == user.company_id,
    ).first()
    if not wo:
        raise HTTPException(status_code=404, detail="Work order not found")

    total = (payload.labor_hours * payload.labor_rate) + payload.parts_cost
    max_sort = db.query(WorkOrderLine).filter(
        WorkOrderLine.work_order_id == wo_id
    ).count()

    line = WorkOrderLine(
        work_order_id=wo_id,
        description=payload.description,
        category=payload.category,
        labor_hours=payload.labor_hours,
        labor_rate=payload.labor_rate,
        parts_cost=payload.parts_cost,
        total=total,
        sort_order=max_sort,
    )
    db.add(line)

    # Update work order total estimate
    wo.total_estimate = (wo.total_estimate or 0) + total
    db.commit()
    db.refresh(line)
    return line


@router.put("/{wo_id}/lines/{line_id}", response_model=WorkOrderLineOut)
def update_line(
    wo_id: str,
    line_id: str,
    payload: WorkOrderLineUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    wo = db.query(WorkOrder).filter(
        WorkOrder.id == wo_id,
        WorkOrder.company_id == user.company_id,
    ).first()
    if not wo:
        raise HTTPException(status_code=404, detail="Work order not found")

    line = db.query(WorkOrderLine).filter(
        WorkOrderLine.id == line_id,
        WorkOrderLine.work_order_id == wo_id,
    ).first()
    if not line:
        raise HTTPException(status_code=404, detail="Line not found")

    old_total = line.total
    update_data = payload.model_dump(exclude_unset=True)
    for key, value in update_data.items():
        setattr(line, key, value)

    line.total = (line.labor_hours * line.labor_rate) + line.parts_cost
    wo.total_estimate = (wo.total_estimate or 0) - old_total + line.total

    db.commit()
    db.refresh(line)
    return line


@router.delete("/{wo_id}/lines/{line_id}", status_code=204)
def delete_line(
    wo_id: str,
    line_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    wo = db.query(WorkOrder).filter(
        WorkOrder.id == wo_id,
        WorkOrder.company_id == user.company_id,
    ).first()
    if not wo:
        raise HTTPException(status_code=404, detail="Work order not found")

    line = db.query(WorkOrderLine).filter(
        WorkOrderLine.id == line_id,
        WorkOrderLine.work_order_id == wo_id,
    ).first()
    if not line:
        raise HTTPException(status_code=404, detail="Line not found")

    wo.total_estimate = (wo.total_estimate or 0) - line.total
    db.delete(line)
    db.commit()
