from datetime import datetime, date
from typing import Optional
from pydantic import BaseModel, Field


# --- Company ---

class CompanyOut(BaseModel):
    id: str
    name: str
    created_at: datetime

    model_config = {"from_attributes": True}


# --- User / Auth ---

class UserOut(BaseModel):
    id: str
    email: str
    name: str
    role: str
    company_id: Optional[str]
    created_at: datetime

    model_config = {"from_attributes": True}


class RegisterRequest(BaseModel):
    email: str = Field(..., min_length=1, max_length=255)
    name: str = Field("", max_length=255)
    company_name: str = Field(..., min_length=1, max_length=255)
    firebase_uid: str = Field(..., min_length=1, max_length=128)


# --- Customer ---

class CustomerCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=255)
    phone: Optional[str] = Field(None, max_length=20)
    email: Optional[str] = Field(None, max_length=255)
    address: Optional[str] = Field(None, max_length=500)
    boat_name: Optional[str] = Field(None, max_length=255)
    boat_make: Optional[str] = Field(None, max_length=255)
    boat_model: Optional[str] = Field(None, max_length=255)
    boat_year: Optional[int] = Field(None, ge=1900, le=2100)
    boat_length: Optional[float] = Field(None, ge=0)
    hull_type: Optional[str] = Field(None, max_length=50)
    registration_number: Optional[str] = Field(None, max_length=100)
    notes: Optional[str] = None


class CustomerUpdate(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=255)
    phone: Optional[str] = Field(None, max_length=20)
    email: Optional[str] = Field(None, max_length=255)
    address: Optional[str] = Field(None, max_length=500)
    boat_name: Optional[str] = Field(None, max_length=255)
    boat_make: Optional[str] = Field(None, max_length=255)
    boat_model: Optional[str] = Field(None, max_length=255)
    boat_year: Optional[int] = Field(None, ge=1900, le=2100)
    boat_length: Optional[float] = Field(None, ge=0)
    hull_type: Optional[str] = Field(None, max_length=50)
    registration_number: Optional[str] = Field(None, max_length=100)
    notes: Optional[str] = None


class CustomerOut(BaseModel):
    id: str
    name: str
    phone: Optional[str]
    email: Optional[str]
    address: Optional[str]
    boat_name: Optional[str]
    boat_make: Optional[str]
    boat_model: Optional[str]
    boat_year: Optional[int]
    boat_length: Optional[float]
    hull_type: Optional[str]
    registration_number: Optional[str]
    notes: Optional[str]
    created_at: datetime

    model_config = {"from_attributes": True}


# --- Work Order ---

class WorkOrderCreate(BaseModel):
    customer_id: str = Field(..., min_length=1)
    notes: Optional[str] = None
    haul_date: Optional[date] = None
    launch_date: Optional[date] = None


class WorkOrderUpdate(BaseModel):
    status: Optional[str] = None
    bay_id: Optional[str] = None
    notes: Optional[str] = None
    haul_date: Optional[date] = None
    launch_date: Optional[date] = None
    total_estimate: Optional[float] = None
    total_actual: Optional[float] = None


class WorkOrderLineCreate(BaseModel):
    description: str = Field(..., min_length=1)
    category: str = "general"
    labor_hours: float = 0.0
    labor_rate: float = 85.0
    parts_cost: float = 0.0


class WorkOrderLineUpdate(BaseModel):
    description: Optional[str] = None
    category: Optional[str] = None
    labor_hours: Optional[float] = None
    labor_rate: Optional[float] = None
    parts_cost: Optional[float] = None


class WorkOrderLineOut(BaseModel):
    id: str
    work_order_id: str
    description: str
    category: str
    labor_hours: float
    labor_rate: float
    parts_cost: float
    total: float
    sort_order: int

    model_config = {"from_attributes": True}


class PhotoAssessmentOut(BaseModel):
    id: str
    work_order_id: str
    image_path: str
    ai_analysis: Optional[str]
    damage_type: Optional[str]
    severity: Optional[str]
    suggested_lines: Optional[str]
    created_at: datetime

    model_config = {"from_attributes": True}


class WorkOrderOut(BaseModel):
    id: str
    customer_id: str
    company_id: str
    status: str
    bay_id: Optional[str]
    haul_date: Optional[date]
    launch_date: Optional[date]
    total_estimate: float
    total_actual: float
    notes: Optional[str]
    created_at: datetime
    customer_name: Optional[str] = None
    boat_name: Optional[str] = None
    lines: list[WorkOrderLineOut] = []
    photos: list[PhotoAssessmentOut] = []

    model_config = {"from_attributes": True}


# --- Bay ---

class BayCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=255)
    type: str = "bay"


class BayUpdate(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=255)
    type: Optional[str] = None
    status: Optional[str] = None
    current_work_order_id: Optional[str] = None


class BayOut(BaseModel):
    id: str
    company_id: str
    name: str
    type: str
    status: str
    current_work_order_id: Optional[str]
    created_at: datetime

    model_config = {"from_attributes": True}


# --- Part ---

class PartCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=255)
    part_number: Optional[str] = Field(None, max_length=100)
    supplier: Optional[str] = Field(None, max_length=255)
    category: Optional[str] = Field(None, max_length=50)
    cost: float = 0.0
    quantity_on_hand: int = 0


class PartUpdate(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=255)
    part_number: Optional[str] = Field(None, max_length=100)
    supplier: Optional[str] = Field(None, max_length=255)
    category: Optional[str] = Field(None, max_length=50)
    cost: Optional[float] = None
    quantity_on_hand: Optional[int] = None


class PartOut(BaseModel):
    id: str
    company_id: str
    name: str
    part_number: Optional[str]
    supplier: Optional[str]
    category: Optional[str]
    cost: float
    quantity_on_hand: int
    created_at: datetime

    model_config = {"from_attributes": True}


# --- Dashboard ---

class DashboardStats(BaseModel):
    active_work_orders: int
    bays_occupied: int
    total_bays: int
    upcoming_hauls: int
    total_estimate_value: float


# --- Schedule ---

class ScheduleEntry(BaseModel):
    id: str
    type: str
    title: str
    date: date
    customer_name: Optional[str] = None
    boat_name: Optional[str] = None
    status: Optional[str] = None
