import uuid
import enum
from datetime import datetime, timezone

from sqlalchemy import (
    String, Integer, Float, DateTime, ForeignKey, Text, Date,
    Enum as SAEnum, JSON,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base


def utcnow():
    return datetime.now(timezone.utc)


def gen_id():
    return str(uuid.uuid4())


# --- Enums ---

class UserRole(str, enum.Enum):
    OWNER = "owner"
    ADMIN = "admin"
    TECHNICIAN = "technician"


class WorkOrderStatus(str, enum.Enum):
    ESTIMATE = "estimate"
    APPROVED = "approved"
    IN_PROGRESS = "in_progress"
    COMPLETED = "completed"
    INVOICED = "invoiced"


class BayType(str, enum.Enum):
    BAY = "bay"
    SLIP = "slip"
    LIFT = "lift"


class BayStatus(str, enum.Enum):
    AVAILABLE = "available"
    OCCUPIED = "occupied"


class HullType(str, enum.Enum):
    FIBERGLASS = "fiberglass"
    ALUMINUM = "aluminum"
    STEEL = "steel"
    WOOD = "wood"


class DamageSeverity(str, enum.Enum):
    MINOR = "minor"
    MODERATE = "moderate"
    SEVERE = "severe"


class WorkCategory(str, enum.Enum):
    ENGINE = "engine"
    ELECTRICAL = "electrical"
    FIBERGLASS = "fiberglass"
    BOTTOM_PAINT = "bottom_paint"
    RIGGING = "rigging"
    GENERAL = "general"


# --- Models ---

class Company(Base):
    __tablename__ = "companies"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=gen_id)
    name: Mapped[str] = mapped_column(String(255))
    owner_user_id: Mapped[str | None] = mapped_column(String(36))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)

    users: Mapped[list["User"]] = relationship(back_populates="company")
    customers: Mapped[list["Customer"]] = relationship(back_populates="company")
    bays: Mapped[list["Bay"]] = relationship(back_populates="company")
    parts: Mapped[list["Part"]] = relationship(back_populates="company")


class User(Base):
    __tablename__ = "users"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=gen_id)
    email: Mapped[str] = mapped_column(String(255), unique=True)
    firebase_uid: Mapped[str] = mapped_column(String(128), unique=True, index=True)
    company_id: Mapped[str | None] = mapped_column(ForeignKey("companies.id"))
    role: Mapped[UserRole] = mapped_column(SAEnum(UserRole), default=UserRole.OWNER)
    name: Mapped[str] = mapped_column(String(255), default="")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)

    company: Mapped[Company | None] = relationship(back_populates="users")


class Customer(Base):
    __tablename__ = "customers"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=gen_id)
    company_id: Mapped[str] = mapped_column(ForeignKey("companies.id"), index=True)
    name: Mapped[str] = mapped_column(String(255))
    phone: Mapped[str | None] = mapped_column(String(20))
    email: Mapped[str | None] = mapped_column(String(255))
    address: Mapped[str | None] = mapped_column(String(500))
    boat_name: Mapped[str | None] = mapped_column(String(255))
    boat_make: Mapped[str | None] = mapped_column(String(255))
    boat_model: Mapped[str | None] = mapped_column(String(255))
    boat_year: Mapped[int | None] = mapped_column(Integer)
    boat_length: Mapped[float | None] = mapped_column(Float)
    hull_type: Mapped[str | None] = mapped_column(String(50))
    registration_number: Mapped[str | None] = mapped_column(String(100))
    notes: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)

    company: Mapped[Company] = relationship(back_populates="customers")
    work_orders: Mapped[list["WorkOrder"]] = relationship(back_populates="customer")


class WorkOrder(Base):
    __tablename__ = "work_orders"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=gen_id)
    customer_id: Mapped[str] = mapped_column(ForeignKey("customers.id"), index=True)
    company_id: Mapped[str] = mapped_column(ForeignKey("companies.id"), index=True)
    status: Mapped[WorkOrderStatus] = mapped_column(
        SAEnum(WorkOrderStatus), default=WorkOrderStatus.ESTIMATE
    )
    bay_id: Mapped[str | None] = mapped_column(ForeignKey("bays.id"))
    haul_date: Mapped[datetime | None] = mapped_column(Date)
    launch_date: Mapped[datetime | None] = mapped_column(Date)
    total_estimate: Mapped[float] = mapped_column(Float, default=0.0)
    total_actual: Mapped[float] = mapped_column(Float, default=0.0)
    notes: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)

    customer: Mapped[Customer] = relationship(back_populates="work_orders")
    lines: Mapped[list["WorkOrderLine"]] = relationship(
        back_populates="work_order", cascade="all, delete-orphan"
    )
    photos: Mapped[list["PhotoAssessment"]] = relationship(
        back_populates="work_order", cascade="all, delete-orphan"
    )
    bay: Mapped["Bay | None"] = relationship(foreign_keys=[bay_id])


class WorkOrderLine(Base):
    __tablename__ = "work_order_lines"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=gen_id)
    work_order_id: Mapped[str] = mapped_column(ForeignKey("work_orders.id"), index=True)
    description: Mapped[str] = mapped_column(Text)
    category: Mapped[str] = mapped_column(String(50), default="general")
    labor_hours: Mapped[float] = mapped_column(Float, default=0.0)
    labor_rate: Mapped[float] = mapped_column(Float, default=85.0)
    parts_cost: Mapped[float] = mapped_column(Float, default=0.0)
    total: Mapped[float] = mapped_column(Float, default=0.0)
    sort_order: Mapped[int] = mapped_column(Integer, default=0)

    work_order: Mapped[WorkOrder] = relationship(back_populates="lines")


class PhotoAssessment(Base):
    __tablename__ = "photo_assessments"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=gen_id)
    work_order_id: Mapped[str] = mapped_column(ForeignKey("work_orders.id"), index=True)
    image_path: Mapped[str] = mapped_column(String(500))
    ai_analysis: Mapped[str | None] = mapped_column(Text)
    damage_type: Mapped[str | None] = mapped_column(String(100))
    severity: Mapped[str | None] = mapped_column(String(20))
    suggested_lines: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)

    work_order: Mapped[WorkOrder] = relationship(back_populates="photos")


class Bay(Base):
    __tablename__ = "bays"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=gen_id)
    company_id: Mapped[str] = mapped_column(ForeignKey("companies.id"), index=True)
    name: Mapped[str] = mapped_column(String(255))
    type: Mapped[BayType] = mapped_column(SAEnum(BayType), default=BayType.BAY)
    status: Mapped[BayStatus] = mapped_column(SAEnum(BayStatus), default=BayStatus.AVAILABLE)
    current_work_order_id: Mapped[str | None] = mapped_column(String(36))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)

    company: Mapped[Company] = relationship(back_populates="bays")


class Part(Base):
    __tablename__ = "parts"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=gen_id)
    company_id: Mapped[str] = mapped_column(ForeignKey("companies.id"), index=True)
    name: Mapped[str] = mapped_column(String(255))
    part_number: Mapped[str | None] = mapped_column(String(100))
    supplier: Mapped[str | None] = mapped_column(String(255))
    category: Mapped[str | None] = mapped_column(String(50))
    cost: Mapped[float] = mapped_column(Float, default=0.0)
    quantity_on_hand: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)

    company: Mapped[Company] = relationship(back_populates="parts")
