"""Test configuration and shared fixtures."""
import os
os.environ["TESTING"] = "1"
os.environ["DEV_MODE"] = "true"

import pytest
from datetime import date, timedelta

from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker, Session as SASession
from sqlalchemy.pool import StaticPool
from fastapi import Depends

from app.database import Base, get_db
from app.auth import get_current_user
from app.models import (
    User, Company, Customer, WorkOrder, WorkOrderLine,
    PhotoAssessment, Bay, Part,
    UserRole, WorkOrderStatus, BayType, BayStatus,
)
from app.main import app


@pytest.fixture
def db_engine():
    engine = create_engine(
        "sqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(bind=engine)
    yield engine
    Base.metadata.drop_all(bind=engine)
    engine.dispose()


@pytest.fixture
def db_session(db_engine):
    SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=db_engine)
    session = SessionLocal()
    try:
        yield session
    finally:
        session.close()


@pytest.fixture
def sample_company(db_session):
    company = Company(
        id="company-1",
        name="Marina Bay Boat Works",
    )
    db_session.add(company)
    db_session.commit()
    return company


@pytest.fixture
def sample_user(db_session, sample_company):
    user = User(
        id="user-1",
        email="captain@marinabay.com",
        firebase_uid="firebase-uid-123",
        company_id=sample_company.id,
        role=UserRole.OWNER,
        name="Captain Jack",
    )
    db_session.add(user)
    db_session.commit()
    sample_company.owner_user_id = user.id
    db_session.commit()
    db_session.refresh(user)
    return user


@pytest.fixture
def sample_customer(db_session, sample_company):
    customer = Customer(
        id="customer-1",
        company_id=sample_company.id,
        name="Bob Fisher",
        phone="(555) 123-4567",
        email="bob@fishing.com",
        address="123 Dock Street, Miami, FL 33101",
        boat_name="Sea Breeze",
        boat_make="Boston Whaler",
        boat_model="Montauk 170",
        boat_year=2020,
        boat_length=17.0,
        hull_type="fiberglass",
        registration_number="FL-1234-AB",
        notes="Regular customer",
    )
    db_session.add(customer)
    db_session.commit()
    return customer


@pytest.fixture
def sample_bay(db_session, sample_company):
    bay = Bay(
        id="bay-1",
        company_id=sample_company.id,
        name="Bay A",
        type=BayType.BAY,
        status=BayStatus.AVAILABLE,
    )
    db_session.add(bay)
    db_session.commit()
    return bay


@pytest.fixture
def sample_work_order(db_session, sample_customer, sample_company):
    wo = WorkOrder(
        id="wo-1",
        customer_id=sample_customer.id,
        company_id=sample_company.id,
        status=WorkOrderStatus.ESTIMATE,
        haul_date=date.today() + timedelta(days=7),
        launch_date=date.today() + timedelta(days=14),
        notes="Bottom paint and blister repair",
    )
    db_session.add(wo)
    db_session.commit()
    return wo


@pytest.fixture
def sample_part(db_session, sample_company):
    part = Part(
        id="part-1",
        company_id=sample_company.id,
        name="Antifouling Paint - Blue",
        part_number="AP-BLU-001",
        supplier="West Marine",
        category="bottom_paint",
        cost=89.99,
        quantity_on_hand=12,
    )
    db_session.add(part)
    db_session.commit()
    return part


@pytest.fixture
def client(db_engine, db_session, sample_user):
    SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=db_engine)

    def override_get_db():
        session = SessionLocal()
        try:
            yield session
        finally:
            session.close()

    def override_get_current_user(db: SASession = Depends(get_db)):
        user = db.query(User).filter(User.id == sample_user.id).first()
        return user

    app.dependency_overrides[get_db] = override_get_db
    app.dependency_overrides[get_current_user] = override_get_current_user

    with TestClient(app) as c:
        yield c

    app.dependency_overrides.clear()


@pytest.fixture
def unauthed_client(db_engine, db_session):
    SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=db_engine)

    def override_get_db():
        session = SessionLocal()
        try:
            yield session
        finally:
            session.close()

    app.dependency_overrides[get_db] = override_get_db

    with TestClient(app) as c:
        yield c

    app.dependency_overrides.clear()
