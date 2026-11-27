-- ============================================================================
-- SAFI TRANSPORTATION SERVICES SYSTEM
-- Complete MySQL 8 implementation starter script
-- Target: MySQL 8.0.16+ (CHECK constraints enforced)
-- Engine: InnoDB | Character set: utf8mb4
-- Currency: UGX (amounts stored as DECIMAL, not FLOAT)
--
-- IMPORTANT BUSINESS NOTES
-- 1. Drivers and conductors receive daily wages.
-- 2. A crew entitlement requires BOTH assigned crew members to complete
--    at least 840 qualifying minutes (14 hours) in the same crew shift.
-- 3. One qualifying shift can earn one entitlement trip only.
-- 4. Entitlement-trip passenger fares are allocated using an approved,
--    effective-dated driver/conductor percentage rule.
-- 5. Digital payments remain PENDING until provider confirmation.
-- 6. Cash payments are RECORDED after both crew members acknowledge them;
--    management reconciliation changes them to VERIFIED. The token for a
--    cash payment is a receipt/crew-declaration reference, not bank proof.
-- 7. HR/management staff receive monthly payroll and UGX 10,000 per eligible
--    attendance day as a separately recorded transport allowance.
-- 8. This script creates schema, constraints, indexes, procedures, triggers,
--    views and clearly labelled illustrative seed data.
--
-- Review configuration and sample records before using real operational data.
-- ============================================================================

CREATE DATABASE IF NOT EXISTS safi_transport_db
  CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE safi_transport_db;

SET NAMES utf8mb4;
SET time_zone = '+03:00';

-- ---------------------------------------------------------------------------
-- 1. ORGANIZATION, STAFF AND USER ACCOUNTS
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS staff (
    staff_id            VARCHAR(30) PRIMARY KEY,
    full_name           VARCHAR(120) NOT NULL,
    phone               VARCHAR(25),
    email               VARCHAR(150) UNIQUE,
    role                ENUM('DRIVER','CONDUCTOR','HR','MANAGER','ADMIN','FLEET_OFFICER','CASHIER','OTHER') NOT NULL,
    employee_category   ENUM('OPERATIONAL','MANAGEMENT') NOT NULL,
    employment_date     DATE,
    status              ENUM('ACTIVE','INACTIVE','SUSPENDED','TERMINATED') NOT NULL DEFAULT 'ACTIVE',
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_staff_role_category CHECK (
      (employee_category = 'OPERATIONAL' AND role IN ('DRIVER','CONDUCTOR')) OR
      (employee_category = 'MANAGEMENT' AND role NOT IN ('DRIVER','CONDUCTOR'))
    )
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS driver (
    staff_id        VARCHAR(30) PRIMARY KEY,
    permit_no       VARCHAR(60) NOT NULL UNIQUE,
    licence_class   VARCHAR(30) NOT NULL,
    permit_expiry   DATE NOT NULL,
    CONSTRAINT fk_driver_staff FOREIGN KEY (staff_id) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS conductor (
    staff_id        VARCHAR(30) PRIMARY KEY,
    badge_no        VARCHAR(60) NOT NULL UNIQUE,
    CONSTRAINT fk_conductor_staff FOREIGN KEY (staff_id) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS system_user (
    user_id         BIGINT AUTO_INCREMENT PRIMARY KEY,
    staff_id        VARCHAR(30) UNIQUE,
    username        VARCHAR(80) NOT NULL UNIQUE,
    password_hash   VARCHAR(255) NOT NULL COMMENT 'Store a strong one-way password hash; never plaintext',
    system_role     ENUM('ADMIN','MANAGER','HR','FLEET_OFFICER','CASHIER','DRIVER','CONDUCTOR','READ_ONLY') NOT NULL,
    account_status  ENUM('ACTIVE','LOCKED','DISABLED') NOT NULL DEFAULT 'ACTIVE',
    last_login_at   DATETIME,
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_user_staff FOREIGN KEY (staff_id) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------------
-- 2. CUSTOMERS, VEHICLES, TAXI PARKS AND ROUTES
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS customer (
    customer_id     VARCHAR(30) PRIMARY KEY,
    full_name       VARCHAR(120) NOT NULL,
    national_id     VARCHAR(40) UNIQUE,
    phone           VARCHAR(25) NOT NULL,
    email           VARCHAR(150),
    address         VARCHAR(255),
    registered_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status          ENUM('ACTIVE','INACTIVE','BLOCKED') NOT NULL DEFAULT 'ACTIVE'
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS vehicle (
    vehicle_id          VARCHAR(30) PRIMARY KEY,
    plate_no            VARCHAR(20) NOT NULL UNIQUE,
    make                VARCHAR(60) NOT NULL,
    model               VARCHAR(60),
    year_of_manufacture SMALLINT,
    colour              VARCHAR(40),
    seat_capacity       SMALLINT NOT NULL,
    vehicle_type        ENUM('MINIBUS_TAXI','HIRE','DUAL_PURPOSE') NOT NULL,
    status              ENUM('AVAILABLE','ON_TRIP','RENTED','MAINTENANCE','INSPECTION','INACTIVE') NOT NULL DEFAULT 'AVAILABLE',
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_vehicle_capacity CHECK (seat_capacity > 0),
    CONSTRAINT chk_vehicle_year CHECK (year_of_manufacture IS NULL OR year_of_manufacture BETWEEN 1950 AND 2100)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS taxi_park (
    park_id     VARCHAR(30) PRIMARY KEY,
    park_name   VARCHAR(120) NOT NULL UNIQUE,
    city        VARCHAR(80) NOT NULL,
    address     VARCHAR(255)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS route (
    route_id                VARCHAR(30) PRIMARY KEY,
    route_name              VARCHAR(120) NOT NULL UNIQUE,
    origin_park_id          VARCHAR(30) NOT NULL,
    destination_park_id     VARCHAR(30) NOT NULL,
    distance_km             DECIMAL(8,2),
    standard_fare           DECIMAL(12,2) NOT NULL,
    route_status            ENUM('ACTIVE','INACTIVE') NOT NULL DEFAULT 'ACTIVE',
    CONSTRAINT fk_route_origin FOREIGN KEY (origin_park_id) REFERENCES taxi_park(park_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_route_destination FOREIGN KEY (destination_park_id) REFERENCES taxi_park(park_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_route_fare CHECK (standard_fare >= 0),
    CONSTRAINT chk_route_distance CHECK (distance_km IS NULL OR distance_km > 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------------
-- 3. CREW SHIFTS AND ATTENDANCE
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS crew_shift (
    crew_shift_id   VARCHAR(30) PRIMARY KEY,
    vehicle_id      VARCHAR(30) NOT NULL,
    driver_id       VARCHAR(30) NOT NULL,
    conductor_id    VARCHAR(30) NOT NULL,
    shift_start     DATETIME NOT NULL,
    shift_end       DATETIME,
    status          ENUM('PLANNED','ACTIVE','COMPLETED','CANCELLED') NOT NULL DEFAULT 'PLANNED',
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_shift_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicle(vehicle_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_shift_driver FOREIGN KEY (driver_id) REFERENCES driver(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_shift_conductor FOREIGN KEY (conductor_id) REFERENCES conductor(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_shift_times CHECK (shift_end IS NULL OR shift_end > shift_start),
    INDEX idx_shift_vehicle_time (vehicle_id, shift_start, shift_end),
    INDEX idx_shift_driver_time (driver_id, shift_start, shift_end),
    INDEX idx_shift_conductor_time (conductor_id, shift_start, shift_end)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS staff_attendance (
    attendance_id       BIGINT AUTO_INCREMENT PRIMARY KEY,
    staff_id            VARCHAR(30) NOT NULL,
    crew_shift_id       VARCHAR(30),
    clock_in            DATETIME NOT NULL,
    clock_out           DATETIME,
    break_minutes       INT NOT NULL DEFAULT 0,
    qualifying_minutes  INT NOT NULL DEFAULT 0,
    attendance_status   ENUM('OPEN','CLOSED','APPROVED','REJECTED') NOT NULL DEFAULT 'OPEN',
    approved_by         VARCHAR(30),
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_attendance_staff FOREIGN KEY (staff_id) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_attendance_shift FOREIGN KEY (crew_shift_id) REFERENCES crew_shift(crew_shift_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_attendance_approver FOREIGN KEY (approved_by) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_shift_staff_attendance UNIQUE (crew_shift_id, staff_id),
    CONSTRAINT chk_attendance_times CHECK (clock_out IS NULL OR clock_out > clock_in),
    CONSTRAINT chk_attendance_break CHECK (break_minutes >= 0),
    CONSTRAINT chk_attendance_qualifying CHECK (qualifying_minutes >= 0),
    INDEX idx_attendance_staff_date (staff_id, clock_in)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------------
-- 4. TRIPS, PASSENGER BOARDING, PAYMENTS AND CONFIRMATIONS
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS trip (
    trip_id             VARCHAR(30) PRIMARY KEY,
    crew_shift_id       VARCHAR(30) NOT NULL,
    route_id            VARCHAR(30) NOT NULL,
    trip_type           ENUM('REGULAR','CREW_ENTITLEMENT') NOT NULL DEFAULT 'REGULAR',
    departure_time      DATETIME,
    arrival_time        DATETIME,
    passengers_boarded  SMALLINT NOT NULL DEFAULT 0,
    status              ENUM('SCHEDULED','IN_PROGRESS','COMPLETED','CANCELLED') NOT NULL DEFAULT 'SCHEDULED',
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_trip_shift FOREIGN KEY (crew_shift_id) REFERENCES crew_shift(crew_shift_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_trip_route FOREIGN KEY (route_id) REFERENCES route(route_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_trip_passengers CHECK (passengers_boarded >= 0),
    CONSTRAINT chk_trip_times CHECK (arrival_time IS NULL OR departure_time IS NULL OR arrival_time >= departure_time),
    INDEX idx_trip_shift (crew_shift_id),
    INDEX idx_trip_route_departure (route_id, departure_time),
    INDEX idx_trip_status (status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS passenger_trip (
    passenger_trip_id   BIGINT AUTO_INCREMENT PRIMARY KEY,
    customer_id         VARCHAR(30) NOT NULL,
    trip_id             VARCHAR(30) NOT NULL,
    boarding_time       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fare_amount         DECIMAL(12,2) NOT NULL,
    passenger_status    ENUM('BOARDED','COMPLETED','CANCELLED','NO_SHOW') NOT NULL DEFAULT 'BOARDED',
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_passenger_trip_customer FOREIGN KEY (customer_id) REFERENCES customer(customer_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_passenger_trip_trip FOREIGN KEY (trip_id) REFERENCES trip(trip_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_passenger_fare CHECK (fare_amount >= 0),
    INDEX idx_passenger_trip_trip (trip_id),
    INDEX idx_passenger_trip_customer (customer_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS payment (
    payment_id              VARCHAR(40) PRIMARY KEY,
    passenger_trip_id       BIGINT NOT NULL,
    recorded_by             VARCHAR(30) NOT NULL,
    verified_by             VARCHAR(30),
    amount_paid              DECIMAL(12,2) NOT NULL,
    payment_method           ENUM('CASH','DIGITAL') NOT NULL,
    payment_date             DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    payment_status           ENUM('PENDING','RECORDED','VERIFIED','FAILED','REVERSED') NOT NULL DEFAULT 'PENDING',
    provider_reference       VARCHAR(120) UNIQUE,
    cash_reconciliation_ref  VARCHAR(120) UNIQUE,
    notes                    VARCHAR(500),
    successful_passenger_trip_id BIGINT GENERATED ALWAYS AS
      (CASE WHEN payment_status = 'VERIFIED' THEN passenger_trip_id ELSE NULL END) STORED,
    CONSTRAINT fk_payment_passenger_trip FOREIGN KEY (passenger_trip_id) REFERENCES passenger_trip(passenger_trip_id)
      ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_payment_recorder FOREIGN KEY (recorded_by) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_payment_verifier FOREIGN KEY (verified_by) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_payment_amount CHECK (amount_paid > 0),
    CONSTRAINT uq_one_verified_payment_per_boarding UNIQUE (successful_passenger_trip_id),
    INDEX idx_payment_status_date (payment_status, payment_date),
    INDEX idx_payment_method_status (payment_method, payment_status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS payment_token (
    token_id                    BIGINT AUTO_INCREMENT PRIMARY KEY,
    payment_id                  VARCHAR(40) NOT NULL UNIQUE,
    token_value                 VARCHAR(100) NOT NULL UNIQUE,
    issued_at                   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    passenger_receipt_generated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    crew_confirmation_available_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    verification_status         ENUM('RECORDED','VERIFIED','REVOKED') NOT NULL DEFAULT 'RECORDED',
    CONSTRAINT fk_token_payment FOREIGN KEY (payment_id) REFERENCES payment(payment_id)
      ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS payment_acknowledgement (
    acknowledgement_id  BIGINT AUTO_INCREMENT PRIMARY KEY,
    payment_id           VARCHAR(40) NOT NULL,
    staff_id             VARCHAR(30) NOT NULL,
    acknowledged_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    acknowledgement_type ENUM('CASH_RECEIVED','PAYMENT_SEEN') NOT NULL,
    CONSTRAINT fk_ack_payment FOREIGN KEY (payment_id) REFERENCES payment(payment_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_ack_staff FOREIGN KEY (staff_id) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_payment_staff_ack UNIQUE (payment_id, staff_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS trip_confirmation (
    confirmation_id      BIGINT AUTO_INCREMENT PRIMARY KEY,
    trip_id              VARCHAR(30) NOT NULL,
    confirmed_by         VARCHAR(30) NOT NULL,
    event_type           ENUM('DEPARTURE','ARRIVAL','TRIP_CLOSED','MANAGEMENT_REVIEW') NOT NULL,
    confirmation_time    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    confirmation_status ENUM('CONFIRMED','REJECTED') NOT NULL DEFAULT 'CONFIRMED',
    remarks              VARCHAR(500),
    CONSTRAINT fk_confirmation_trip FOREIGN KEY (trip_id) REFERENCES trip(trip_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_confirmation_staff FOREIGN KEY (confirmed_by) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX idx_confirmation_trip_event (trip_id, event_type)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------------
-- 5. CREW ENTITLEMENT AND REVENUE SHARING
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS crew_share_rule (
    rule_id                 VARCHAR(30) PRIMARY KEY,
    driver_percentage       DECIMAL(5,2) NOT NULL,
    conductor_percentage    DECIMAL(5,2) NOT NULL,
    effective_from          DATE NOT NULL,
    effective_to            DATE,
    approved_by             VARCHAR(30) NOT NULL,
    rule_status             ENUM('DRAFT','APPROVED','INACTIVE') NOT NULL DEFAULT 'DRAFT',
    created_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_share_rule_approver FOREIGN KEY (approved_by) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_share_percentages CHECK (
      driver_percentage >= 0 AND conductor_percentage >= 0 AND
      driver_percentage + conductor_percentage = 100.00
    ),
    CONSTRAINT chk_share_dates CHECK (effective_to IS NULL OR effective_to >= effective_from),
    INDEX idx_share_rule_effective (rule_status, effective_from, effective_to)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS crew_entitlement (
    entitlement_id          VARCHAR(30) PRIMARY KEY,
    crew_shift_id           VARCHAR(30) NOT NULL UNIQUE,
    entitlement_trip_id     VARCHAR(30) UNIQUE,
    rule_id                 VARCHAR(30) NOT NULL,
    driver_minutes          INT NOT NULL,
    conductor_minutes       INT NOT NULL,
    eligible_at             DATETIME NOT NULL,
    gross_revenue           DECIMAL(12,2) NOT NULL DEFAULT 0,
    status                  ENUM('ELIGIBLE','TRIP_ASSIGNED','RECONCILED','ALLOCATED','SETTLED','CANCELLED') NOT NULL DEFAULT 'ELIGIBLE',
    created_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_entitlement_shift FOREIGN KEY (crew_shift_id) REFERENCES crew_shift(crew_shift_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_entitlement_trip FOREIGN KEY (entitlement_trip_id) REFERENCES trip(trip_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_entitlement_rule FOREIGN KEY (rule_id) REFERENCES crew_share_rule(rule_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_entitlement_hours CHECK (driver_minutes >= 840 AND conductor_minutes >= 840),
    CONSTRAINT chk_entitlement_revenue CHECK (gross_revenue >= 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS crew_entitlement_allocation (
    allocation_id       BIGINT AUTO_INCREMENT PRIMARY KEY,
    entitlement_id      VARCHAR(30) NOT NULL,
    staff_id            VARCHAR(30) NOT NULL,
    share_percentage    DECIMAL(5,2) NOT NULL,
    allocated_amount    DECIMAL(12,2) NOT NULL,
    payout_status       ENUM('PENDING','APPROVED','PAID') NOT NULL DEFAULT 'PENDING',
    payout_date         DATETIME,
    CONSTRAINT fk_allocation_entitlement FOREIGN KEY (entitlement_id) REFERENCES crew_entitlement(entitlement_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_allocation_staff FOREIGN KEY (staff_id) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_entitlement_staff UNIQUE (entitlement_id, staff_id),
    CONSTRAINT chk_allocation_percentage CHECK (share_percentage >= 0 AND share_percentage <= 100),
    CONSTRAINT chk_allocation_amount CHECK (allocated_amount >= 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------------
-- 6. PAYROLL AND ALLOWANCES
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS daily_wage (
    wage_id             BIGINT AUTO_INCREMENT PRIMARY KEY,
    staff_id            VARCHAR(30) NOT NULL,
    work_date           DATE NOT NULL,
    crew_shift_id       VARCHAR(30),
    wage_amount         DECIMAL(12,2) NOT NULL,
    payment_status      ENUM('PENDING','APPROVED','PAID','CANCELLED') NOT NULL DEFAULT 'PENDING',
    paid_at             DATETIME,
    approved_by         VARCHAR(30),
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_wage_staff FOREIGN KEY (staff_id) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_wage_shift FOREIGN KEY (crew_shift_id) REFERENCES crew_shift(crew_shift_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_wage_approver FOREIGN KEY (approved_by) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_staff_daily_wage UNIQUE (staff_id, work_date),
    CONSTRAINT chk_wage_amount CHECK (wage_amount >= 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS monthly_payroll (
    payroll_id          BIGINT AUTO_INCREMENT PRIMARY KEY,
    staff_id            VARCHAR(30) NOT NULL,
    payroll_month       DATE NOT NULL COMMENT 'Use first day of payroll month',
    basic_salary        DECIMAL(12,2) NOT NULL,
    deductions          DECIMAL(12,2) NOT NULL DEFAULT 0,
    net_salary          DECIMAL(12,2) NOT NULL,
    payment_status      ENUM('DRAFT','APPROVED','PAID','CANCELLED') NOT NULL DEFAULT 'DRAFT',
    processed_by        VARCHAR(30),
    paid_at             DATETIME,
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_payroll_staff FOREIGN KEY (staff_id) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_payroll_processor FOREIGN KEY (processed_by) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_staff_payroll_month UNIQUE (staff_id, payroll_month),
    CONSTRAINT chk_payroll_month CHECK (DAY(payroll_month) = 1),
    CONSTRAINT chk_payroll_amounts CHECK (basic_salary >= 0 AND deductions >= 0 AND net_salary >= 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS transport_allowance (
    allowance_id        BIGINT AUTO_INCREMENT PRIMARY KEY,
    staff_id            VARCHAR(30) NOT NULL,
    attendance_id       BIGINT NOT NULL UNIQUE,
    allowance_date      DATE NOT NULL,
    amount              DECIMAL(12,2) NOT NULL DEFAULT 10000.00,
    payment_status      ENUM('PENDING','APPROVED','PAID','CANCELLED') NOT NULL DEFAULT 'PENDING',
    paid_at             DATETIME,
    CONSTRAINT fk_allowance_staff FOREIGN KEY (staff_id) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_allowance_attendance FOREIGN KEY (attendance_id) REFERENCES staff_attendance(attendance_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_staff_allowance_date UNIQUE (staff_id, allowance_date),
    CONSTRAINT chk_allowance_amount CHECK (amount = 10000.00)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------------
-- 7. VEHICLE HIRE, MAINTENANCE, INSURANCE, INSPECTION AND INCIDENTS
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS rental (
    rental_id           VARCHAR(30) PRIMARY KEY,
    customer_id         VARCHAR(30) NOT NULL,
    vehicle_id          VARCHAR(30) NOT NULL,
    driver_id           VARCHAR(30),
    handled_by          VARCHAR(30) NOT NULL,
    rental_mode         ENUM('SELF_DRIVE','CHAUFFEUR_DRIVEN') NOT NULL,
    licence_reference   VARCHAR(80),
    pickup_time         DATETIME NOT NULL,
    expected_return     DATETIME NOT NULL,
    actual_return       DATETIME,
    rental_rate         DECIMAL(12,2) NOT NULL,
    payment_status      ENUM('UNPAID','PART_PAID','PAID','REFUNDED') NOT NULL DEFAULT 'UNPAID',
    rental_status       ENUM('BOOKED','ACTIVE','COMPLETED','CANCELLED','OVERDUE') NOT NULL DEFAULT 'BOOKED',
    CONSTRAINT fk_rental_customer FOREIGN KEY (customer_id) REFERENCES customer(customer_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_rental_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicle(vehicle_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_rental_driver FOREIGN KEY (driver_id) REFERENCES driver(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_rental_handler FOREIGN KEY (handled_by) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_rental_times CHECK (expected_return > pickup_time AND (actual_return IS NULL OR actual_return >= pickup_time)),
    CONSTRAINT chk_rental_rate CHECK (rental_rate >= 0),
    INDEX idx_rental_vehicle_dates (vehicle_id, pickup_time, expected_return),
    INDEX idx_rental_status (rental_status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS maintenance_record (
    maintenance_id      VARCHAR(30) PRIMARY KEY,
    vehicle_id          VARCHAR(30) NOT NULL,
    managed_by          VARCHAR(30) NOT NULL,
    service_date        DATE NOT NULL,
    description         VARCHAR(500) NOT NULL,
    cost                DECIMAL(12,2) NOT NULL DEFAULT 0,
    odometer_at_service INT,
    next_service_date   DATE,
    status              ENUM('SCHEDULED','IN_PROGRESS','COMPLETED','CANCELLED') NOT NULL DEFAULT 'COMPLETED',
    CONSTRAINT fk_maintenance_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicle(vehicle_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_maintenance_manager FOREIGN KEY (managed_by) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_maintenance_cost CHECK (cost >= 0),
    CONSTRAINT chk_maintenance_odometer CHECK (odometer_at_service IS NULL OR odometer_at_service >= 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS insurance_policy (
    policy_id           VARCHAR(30) PRIMARY KEY,
    vehicle_id          VARCHAR(30) NOT NULL,
    managed_by          VARCHAR(30) NOT NULL,
    insurer             VARCHAR(120) NOT NULL,
    policy_no           VARCHAR(80) NOT NULL UNIQUE,
    cover_type          VARCHAR(80),
    start_date          DATE NOT NULL,
    expiry_date         DATE NOT NULL,
    premium_amount      DECIMAL(12,2) NOT NULL,
    policy_status       ENUM('ACTIVE','EXPIRED','CANCELLED') NOT NULL DEFAULT 'ACTIVE',
    CONSTRAINT fk_insurance_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicle(vehicle_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_insurance_manager FOREIGN KEY (managed_by) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_insurance_dates CHECK (expiry_date >= start_date),
    CONSTRAINT chk_insurance_premium CHECK (premium_amount >= 0),
    INDEX idx_insurance_expiry (expiry_date, policy_status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS inspection (
    inspection_id       VARCHAR(30) PRIMARY KEY,
    vehicle_id          VARCHAR(30) NOT NULL,
    inspector_id        VARCHAR(30) NOT NULL,
    inspection_date    DATE NOT NULL,
    result              ENUM('PASS','FAIL','CONDITIONAL') NOT NULL,
    next_due_date       DATE,
    remarks             VARCHAR(500),
    CONSTRAINT fk_inspection_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicle(vehicle_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_inspection_staff FOREIGN KEY (inspector_id) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS incident (
    incident_id         VARCHAR(30) PRIMARY KEY,
    vehicle_id          VARCHAR(30) NOT NULL,
    trip_id             VARCHAR(30),
    rental_id           VARCHAR(30),
    reported_by         VARCHAR(30) NOT NULL,
    incident_date       DATETIME NOT NULL,
    incident_type       VARCHAR(100) NOT NULL,
    severity            ENUM('LOW','MEDIUM','HIGH','CRITICAL') NOT NULL,
    injuries            INT NOT NULL DEFAULT 0,
    fatalities          INT NOT NULL DEFAULT 0,
    damage_cost         DECIMAL(12,2) NOT NULL DEFAULT 0,
    description         TEXT,
    incident_status     ENUM('OPEN','UNDER_REVIEW','RESOLVED','CLOSED') NOT NULL DEFAULT 'OPEN',
    resolved_date       DATE,
    CONSTRAINT fk_incident_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicle(vehicle_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_incident_trip FOREIGN KEY (trip_id) REFERENCES trip(trip_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_incident_rental FOREIGN KEY (rental_id) REFERENCES rental(rental_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_incident_reporter FOREIGN KEY (reported_by) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_incident_counts CHECK (injuries >= 0 AND fatalities >= 0 AND damage_cost >= 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------------
-- 8. AUDIT LOG
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS audit_log (
    log_id          BIGINT AUTO_INCREMENT PRIMARY KEY,
    table_name      VARCHAR(64) NOT NULL,
    record_id       VARCHAR(100) NOT NULL,
    action          ENUM('INSERT','UPDATE','DELETE','BUSINESS_EVENT') NOT NULL,
    old_value       JSON,
    new_value       JSON,
    changed_by      VARCHAR(30),
    changed_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_audit_staff FOREIGN KEY (changed_by) REFERENCES staff(staff_id)
      ON UPDATE CASCADE ON DELETE SET NULL,
    INDEX idx_audit_record (table_name, record_id),
    INDEX idx_audit_time (changed_at)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------------
-- 9. TRIGGERS: VALIDATION AND AUDIT
-- ---------------------------------------------------------------------------
DELIMITER $$

DROP TRIGGER IF EXISTS trg_route_distinct_parks$$
CREATE TRIGGER trg_route_distinct_parks
BEFORE INSERT ON route
FOR EACH ROW
BEGIN
    IF NEW.origin_park_id = NEW.destination_park_id THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Origin and destination parks must be different.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_route_distinct_parks_update$$
CREATE TRIGGER trg_route_distinct_parks_update
BEFORE UPDATE ON route
FOR EACH ROW
BEGIN
    IF NEW.origin_park_id = NEW.destination_park_id THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Origin and destination parks must be different.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_crew_shift_vehicle_capacity$$
CREATE TRIGGER trg_crew_shift_vehicle_capacity
BEFORE INSERT ON crew_shift
FOR EACH ROW
BEGIN
    DECLARE v_capacity INT;
    DECLARE v_type VARCHAR(30);
    IF NEW.driver_id = NEW.conductor_id THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Driver and conductor must be different staff members.';
    END IF;
    SELECT seat_capacity, vehicle_type INTO v_capacity, v_type
      FROM vehicle WHERE vehicle_id = NEW.vehicle_id;
    IF v_capacity <= 16 OR v_type NOT IN ('MINIBUS_TAXI','DUAL_PURPOSE') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Taxi crew shifts require a minibus/dual-purpose vehicle with capacity above 16.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_crew_shift_vehicle_capacity_update$$
CREATE TRIGGER trg_crew_shift_vehicle_capacity_update
BEFORE UPDATE ON crew_shift
FOR EACH ROW
BEGIN
    DECLARE v_capacity INT;
    DECLARE v_type VARCHAR(30);
    IF NEW.driver_id = NEW.conductor_id THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Driver and conductor must be different staff members.';
    END IF;
    SELECT seat_capacity, vehicle_type INTO v_capacity, v_type
      FROM vehicle WHERE vehicle_id = NEW.vehicle_id;
    IF v_capacity <= 16 OR v_type NOT IN ('MINIBUS_TAXI','DUAL_PURPOSE') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Taxi crew shifts require a minibus/dual-purpose vehicle with capacity above 16.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_rental_mode_driver$$
CREATE TRIGGER trg_rental_mode_driver
BEFORE INSERT ON rental
FOR EACH ROW
BEGIN
    IF NEW.rental_mode = 'SELF_DRIVE' AND (NEW.driver_id IS NOT NULL OR NEW.licence_reference IS NULL) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Self-drive rentals require a licence reference and no assigned driver.';
    END IF;
    IF NEW.rental_mode = 'CHAUFFEUR_DRIVEN' AND NEW.driver_id IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chauffeur-driven rentals require an assigned driver.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_rental_mode_driver_update$$
CREATE TRIGGER trg_rental_mode_driver_update
BEFORE UPDATE ON rental
FOR EACH ROW
BEGIN
    IF NEW.rental_mode = 'SELF_DRIVE' AND (NEW.driver_id IS NOT NULL OR NEW.licence_reference IS NULL) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Self-drive rentals require a licence reference and no assigned driver.';
    END IF;
    IF NEW.rental_mode = 'CHAUFFEUR_DRIVEN' AND NEW.driver_id IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chauffeur-driven rentals require an assigned driver.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_incident_context$$
CREATE TRIGGER trg_incident_context
BEFORE INSERT ON incident
FOR EACH ROW
BEGIN
    IF NEW.trip_id IS NULL AND NEW.rental_id IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'An incident must be associated with a trip or rental.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_incident_context_update$$
CREATE TRIGGER trg_incident_context_update
BEFORE UPDATE ON incident
FOR EACH ROW
BEGIN
    IF NEW.trip_id IS NULL AND NEW.rental_id IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'An incident must be associated with a trip or rental.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_passenger_capacity_before_insert$$
CREATE TRIGGER trg_passenger_capacity_before_insert
BEFORE INSERT ON passenger_trip
FOR EACH ROW
BEGIN
    DECLARE v_capacity INT;
    DECLARE v_vehicle_id VARCHAR(30);
    DECLARE v_trip_status VARCHAR(30);
    DECLARE v_current_count INT;
    SELECT cs.vehicle_id, t.status INTO v_vehicle_id, v_trip_status
      FROM trip t JOIN crew_shift cs ON cs.crew_shift_id = t.crew_shift_id
      WHERE t.trip_id = NEW.trip_id;
    SELECT seat_capacity INTO v_capacity FROM vehicle WHERE vehicle_id = v_vehicle_id;
    SELECT COUNT(*) INTO v_current_count FROM passenger_trip
      WHERE trip_id = NEW.trip_id AND passenger_status IN ('BOARDED','COMPLETED');
    IF v_trip_status IN ('COMPLETED','CANCELLED') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot add a passenger to a completed or cancelled trip.';
    END IF;
    IF v_current_count >= v_capacity THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Vehicle passenger capacity has been reached.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_attendance_validate_insert$$
CREATE TRIGGER trg_attendance_validate_insert
BEFORE INSERT ON staff_attendance
FOR EACH ROW
BEGIN
    DECLARE v_category VARCHAR(20);
    DECLARE v_role VARCHAR(30);
    DECLARE v_driver VARCHAR(30);
    DECLARE v_conductor VARCHAR(30);
    SELECT employee_category, role INTO v_category, v_role
      FROM staff WHERE staff_id = NEW.staff_id;
    IF v_category = 'OPERATIONAL' AND NEW.crew_shift_id IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Operational staff attendance must reference a crew shift.';
    END IF;
    IF v_category = 'MANAGEMENT' AND NEW.crew_shift_id IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Management attendance must not reference a taxi crew shift.';
    END IF;
    IF NEW.crew_shift_id IS NOT NULL THEN
      IF v_role NOT IN ('DRIVER','CONDUCTOR') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only drivers and conductors may be assigned to crew-shift attendance.';
      END IF;
      SELECT driver_id, conductor_id INTO v_driver, v_conductor
        FROM crew_shift WHERE crew_shift_id = NEW.crew_shift_id;
      IF NEW.staff_id NOT IN (v_driver, v_conductor) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Attendance staff member must be the driver or conductor assigned to this shift.';
      END IF;
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_attendance_validate_update$$
CREATE TRIGGER trg_attendance_validate_update
BEFORE UPDATE ON staff_attendance
FOR EACH ROW
BEGIN
    IF NEW.clock_out IS NOT NULL THEN
      IF NEW.clock_out <= NEW.clock_in THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Clock-out must be later than clock-in.';
      END IF;
      SET NEW.qualifying_minutes = GREATEST(0, TIMESTAMPDIFF(MINUTE, NEW.clock_in, NEW.clock_out) - NEW.break_minutes);
      IF NEW.attendance_status = 'OPEN' THEN
        SET NEW.attendance_status = 'CLOSED';
      END IF;
    END IF;
END$$

CREATE TRIGGER trg_payment_method_status_insert
BEFORE INSERT ON payment
FOR EACH ROW
BEGIN
    IF NEW.payment_method = 'CASH' AND NEW.payment_status = 'PENDING' THEN
      SET NEW.payment_status = 'RECORDED';
    END IF;
    IF NEW.payment_method = 'DIGITAL' AND NEW.payment_status = 'RECORDED' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Digital payments must remain pending until provider verification.';
    END IF;
END$$

CREATE TRIGGER trg_daily_wage_validate
BEFORE INSERT ON daily_wage
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM staff WHERE staff_id = NEW.staff_id
      AND employee_category = 'OPERATIONAL' AND status = 'ACTIVE') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Daily wages are restricted to active operational staff.';
    END IF;
END$$

CREATE TRIGGER trg_monthly_payroll_validate
BEFORE INSERT ON monthly_payroll
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM staff WHERE staff_id = NEW.staff_id
      AND employee_category = 'MANAGEMENT' AND status = 'ACTIVE') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Monthly payroll is restricted to active management staff.';
    END IF;
END$$

CREATE TRIGGER trg_transport_allowance_validate
BEFORE INSERT ON transport_allowance
FOR EACH ROW
BEGIN
    IF NOT EXISTS (
      SELECT 1 FROM staff_attendance a JOIN staff s ON s.staff_id = a.staff_id
      WHERE a.attendance_id = NEW.attendance_id AND a.staff_id = NEW.staff_id
        AND s.employee_category = 'MANAGEMENT'
        AND a.attendance_status IN ('CLOSED','APPROVED')
        AND DATE(a.clock_in) = NEW.allowance_date
    ) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transport allowance requires matching eligible management attendance.';
    END IF;
END$$

CREATE TRIGGER trg_entitlement_allocation_validate
BEFORE INSERT ON crew_entitlement_allocation
FOR EACH ROW
BEGIN
    DECLARE v_driver VARCHAR(30);
    DECLARE v_conductor VARCHAR(30);
    DECLARE v_rule VARCHAR(30);
    DECLARE v_driver_pct DECIMAL(5,2);
    DECLARE v_conductor_pct DECIMAL(5,2);
    SELECT cs.driver_id, cs.conductor_id, ce.rule_id
      INTO v_driver, v_conductor, v_rule
      FROM crew_entitlement ce JOIN crew_shift cs ON cs.crew_shift_id = ce.crew_shift_id
      WHERE ce.entitlement_id = NEW.entitlement_id;
    SELECT driver_percentage, conductor_percentage
      INTO v_driver_pct, v_conductor_pct
      FROM crew_share_rule WHERE rule_id = v_rule;
    IF NEW.staff_id = v_driver THEN
      IF NEW.share_percentage <> v_driver_pct THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Driver allocation percentage does not match the approved share rule.';
      END IF;
    ELSEIF NEW.staff_id = v_conductor THEN
      IF NEW.share_percentage <> v_conductor_pct THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Conductor allocation percentage does not match the approved share rule.';
      END IF;
    ELSE
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Entitlement allocation recipient must be the assigned driver or conductor.';
    END IF;
END$$

CREATE TRIGGER trg_payment_audit_insert
AFTER INSERT ON payment
FOR EACH ROW
BEGIN
    INSERT INTO audit_log(table_name, record_id, action, new_value, changed_by)
    VALUES ('payment', NEW.payment_id, 'INSERT',
      JSON_OBJECT('amount_paid', NEW.amount_paid, 'method', NEW.payment_method,
                  'status', NEW.payment_status, 'passenger_trip_id', NEW.passenger_trip_id),
      NEW.recorded_by);
END$$

CREATE TRIGGER trg_payment_audit_update
AFTER UPDATE ON payment
FOR EACH ROW
BEGIN
    INSERT INTO audit_log(table_name, record_id, action, old_value, new_value, changed_by)
    VALUES ('payment', NEW.payment_id, 'UPDATE',
      JSON_OBJECT('status', OLD.payment_status, 'amount_paid', OLD.amount_paid),
      JSON_OBJECT('status', NEW.payment_status, 'amount_paid', NEW.amount_paid,
                  'verified_by', NEW.verified_by), NEW.verified_by);
END$$

CREATE TRIGGER trg_trip_audit_update
AFTER UPDATE ON trip
FOR EACH ROW
BEGIN
    INSERT INTO audit_log(table_name, record_id, action, old_value, new_value)
    VALUES ('trip', NEW.trip_id, 'UPDATE',
      JSON_OBJECT('status', OLD.status, 'arrival_time', OLD.arrival_time),
      JSON_OBJECT('status', NEW.status, 'arrival_time', NEW.arrival_time));
END$$

DELIMITER ;

-- ---------------------------------------------------------------------------
-- 10. STORED PROCEDURES: PAYMENT AND TOKENS
-- ---------------------------------------------------------------------------
DELIMITER $$

CREATE PROCEDURE sp_record_passenger_payment(
    IN p_payment_id VARCHAR(40),
    IN p_passenger_trip_id BIGINT,
    IN p_recorded_by VARCHAR(30),
    IN p_amount DECIMAL(12,2),
    IN p_method VARCHAR(10),
    IN p_provider_reference VARCHAR(120)
)
BEGIN
    DECLARE v_fare DECIMAL(12,2);
    DECLARE v_status VARCHAR(20);
    SELECT fare_amount INTO v_fare FROM passenger_trip
      WHERE passenger_trip_id = p_passenger_trip_id;
    IF p_amount <= 0 OR p_amount <> v_fare THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment amount must be positive and equal the recorded passenger fare.';
    END IF;
    IF p_method NOT IN ('CASH','DIGITAL') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unsupported payment method.';
    END IF;
    IF p_method = 'DIGITAL' THEN
      INSERT INTO payment(payment_id, passenger_trip_id, recorded_by, amount_paid,
                          payment_method, payment_status, provider_reference)
      VALUES(p_payment_id, p_passenger_trip_id, p_recorded_by, p_amount,
             'DIGITAL', 'PENDING', p_provider_reference);
    ELSE
      INSERT INTO payment(payment_id, passenger_trip_id, recorded_by, amount_paid,
                          payment_method, payment_status, notes)
      VALUES(p_payment_id, p_passenger_trip_id, p_recorded_by, p_amount,
             'CASH', 'RECORDED', 'Cash declared by crew; awaiting both crew acknowledgements and management reconciliation.');
    END IF;
END$$

CREATE PROCEDURE sp_verify_digital_payment(
    IN p_payment_id VARCHAR(40),
    IN p_provider_reference VARCHAR(120),
    IN p_verified_by VARCHAR(30)
)
BEGIN
    DECLARE v_method VARCHAR(10);
    DECLARE v_status VARCHAR(20);
    DECLARE v_token VARCHAR(100);
    SELECT payment_method, payment_status INTO v_method, v_status
      FROM payment WHERE payment_id = p_payment_id FOR UPDATE;
    IF v_method <> 'DIGITAL' OR v_status <> 'PENDING' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only pending digital payments can be provider-verified.';
    END IF;
    IF p_provider_reference IS NULL OR LENGTH(TRIM(p_provider_reference)) = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A provider confirmation reference is required.';
    END IF;
    UPDATE payment SET payment_status = 'VERIFIED', provider_reference = p_provider_reference,
      verified_by = p_verified_by WHERE payment_id = p_payment_id;
    SET v_token = CONCAT('SAFI-', REPLACE(UUID(), '-', ''));
    INSERT INTO payment_token(payment_id, token_value, verification_status)
    VALUES(p_payment_id, v_token, 'VERIFIED');
END$$

CREATE PROCEDURE sp_acknowledge_cash_payment(
    IN p_payment_id VARCHAR(40),
    IN p_staff_id VARCHAR(30)
)
BEGIN
    DECLARE v_method VARCHAR(10);
    DECLARE v_trip_id VARCHAR(30);
    DECLARE v_shift_id VARCHAR(30);
    DECLARE v_driver VARCHAR(30);
    DECLARE v_conductor VARCHAR(30);
    DECLARE v_status VARCHAR(20);
    DECLARE v_ack_count INT;
    DECLARE v_token VARCHAR(100);
    SELECT p.payment_method, p.payment_status, t.trip_id, t.crew_shift_id,
           cs.driver_id, cs.conductor_id
      INTO v_method, v_status, v_trip_id, v_shift_id, v_driver, v_conductor
      FROM payment p JOIN passenger_trip pt ON pt.passenger_trip_id = p.passenger_trip_id
      JOIN trip t ON t.trip_id = pt.trip_id
      JOIN crew_shift cs ON cs.crew_shift_id = t.crew_shift_id
      WHERE p.payment_id = p_payment_id;
    IF v_method <> 'CASH' OR v_status <> 'RECORDED' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only recorded cash payments can receive crew acknowledgements.';
    END IF;
    IF p_staff_id NOT IN (v_driver, v_conductor) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only the assigned driver or conductor can acknowledge this cash payment.';
    END IF;
    INSERT INTO payment_acknowledgement(payment_id, staff_id, acknowledgement_type)
    VALUES(p_payment_id, p_staff_id, 'CASH_RECEIVED');
    SELECT COUNT(*) INTO v_ack_count FROM payment_acknowledgement
      WHERE payment_id = p_payment_id AND staff_id IN (v_driver, v_conductor);
    IF v_ack_count = 2 AND NOT EXISTS (SELECT 1 FROM payment_token WHERE payment_id = p_payment_id) THEN
      SET v_token = CONCAT('SAFI-', REPLACE(UUID(), '-', ''));
      INSERT INTO payment_token(payment_id, token_value, verification_status)
      VALUES(p_payment_id, v_token, 'RECORDED');
    END IF;
END$$

CREATE PROCEDURE sp_reconcile_cash_payment(
    IN p_payment_id VARCHAR(40),
    IN p_reconciliation_reference VARCHAR(120),
    IN p_verified_by VARCHAR(30)
)
BEGIN
    DECLARE v_method VARCHAR(10);
    DECLARE v_status VARCHAR(20);
    DECLARE v_ack_count INT;
    DECLARE v_driver VARCHAR(30);
    DECLARE v_conductor VARCHAR(30);
    SELECT p.payment_method, p.payment_status, cs.driver_id, cs.conductor_id
      INTO v_method, v_status, v_driver, v_conductor
      FROM payment p JOIN passenger_trip pt ON pt.passenger_trip_id = p.passenger_trip_id
      JOIN trip t ON t.trip_id = pt.trip_id JOIN crew_shift cs ON cs.crew_shift_id = t.crew_shift_id
      WHERE p.payment_id = p_payment_id FOR UPDATE;
    SELECT COUNT(*) INTO v_ack_count FROM payment_acknowledgement
      WHERE payment_id = p_payment_id AND staff_id IN (v_driver, v_conductor);
    IF v_method <> 'CASH' OR v_status <> 'RECORDED' OR v_ack_count <> 2 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cash payment requires both crew acknowledgements before management reconciliation.';
    END IF;
    UPDATE payment SET payment_status = 'VERIFIED', verified_by = p_verified_by,
      cash_reconciliation_ref = p_reconciliation_reference
      WHERE payment_id = p_payment_id;
    UPDATE payment_token SET verification_status = 'VERIFIED' WHERE payment_id = p_payment_id;
END$$

-- ---------------------------------------------------------------------------
-- 11. STORED PROCEDURES: TRIP DEPARTURE AND ARRIVAL
-- ---------------------------------------------------------------------------
CREATE PROCEDURE sp_record_trip_departure(
    IN p_trip_id VARCHAR(30),
    IN p_confirmed_by VARCHAR(30)
)
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_driver VARCHAR(30);
    DECLARE v_conductor VARCHAR(30);
    SELECT t.status, cs.driver_id, cs.conductor_id INTO v_status, v_driver, v_conductor
      FROM trip t JOIN crew_shift cs ON cs.crew_shift_id = t.crew_shift_id
      WHERE t.trip_id = p_trip_id FOR UPDATE;
    IF p_confirmed_by NOT IN (v_driver, v_conductor) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Departure must be confirmed by the assigned driver or conductor.';
    END IF;
    IF v_status <> 'SCHEDULED' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only scheduled trips can be departed.';
    END IF;
    UPDATE trip SET status = 'IN_PROGRESS', departure_time = NOW() WHERE trip_id = p_trip_id;
    INSERT INTO trip_confirmation(trip_id, confirmed_by, event_type)
      VALUES(p_trip_id, p_confirmed_by, 'DEPARTURE');
END$$

CREATE PROCEDURE sp_record_trip_arrival(
    IN p_trip_id VARCHAR(30),
    IN p_confirmed_by VARCHAR(30),
    IN p_remarks VARCHAR(500)
)
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_driver VARCHAR(30);
    DECLARE v_conductor VARCHAR(30);
    DECLARE v_passengers INT;
    SELECT t.status, cs.driver_id, cs.conductor_id INTO v_status, v_driver, v_conductor
      FROM trip t JOIN crew_shift cs ON cs.crew_shift_id = t.crew_shift_id
      WHERE t.trip_id = p_trip_id FOR UPDATE;
    IF p_confirmed_by NOT IN (v_driver, v_conductor) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Arrival must be confirmed by the assigned driver or conductor.';
    END IF;
    IF v_status <> 'IN_PROGRESS' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only an in-progress trip can be marked as arrived.';
    END IF;
    SELECT COUNT(*) INTO v_passengers FROM passenger_trip
      WHERE trip_id = p_trip_id AND passenger_status IN ('BOARDED','COMPLETED');
    UPDATE trip SET status = 'COMPLETED', arrival_time = NOW(), passengers_boarded = v_passengers
      WHERE trip_id = p_trip_id;
    UPDATE passenger_trip SET passenger_status = 'COMPLETED'
      WHERE trip_id = p_trip_id AND passenger_status = 'BOARDED';
    INSERT INTO trip_confirmation(trip_id, confirmed_by, event_type, remarks)
      VALUES(p_trip_id, p_confirmed_by, 'ARRIVAL', p_remarks);
    INSERT INTO trip_confirmation(trip_id, confirmed_by, event_type, remarks)
      VALUES(p_trip_id, p_confirmed_by, 'TRIP_CLOSED', 'Trip closed; management reconciliation may proceed.');
END$$

-- ---------------------------------------------------------------------------
-- 12. STORED PROCEDURES: ATTENDANCE AND ENTITLEMENT
-- ---------------------------------------------------------------------------
CREATE PROCEDURE sp_close_attendance(
    IN p_attendance_id BIGINT,
    IN p_clock_out DATETIME,
    IN p_break_minutes INT
)
BEGIN
    IF p_break_minutes < 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Break minutes cannot be negative.';
    END IF;
    UPDATE staff_attendance
      SET clock_out = p_clock_out,
          break_minutes = p_break_minutes,
          qualifying_minutes = GREATEST(0, TIMESTAMPDIFF(MINUTE, clock_in, p_clock_out) - p_break_minutes),
          attendance_status = 'CLOSED'
      WHERE attendance_id = p_attendance_id;
    IF ROW_COUNT() = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Attendance record not found.';
    END IF;
END$$

CREATE PROCEDURE sp_generate_crew_entitlement(
    IN p_entitlement_id VARCHAR(30),
    IN p_crew_shift_id VARCHAR(30),
    IN p_entitlement_trip_id VARCHAR(30),
    IN p_rule_id VARCHAR(30)
)
BEGIN
    DECLARE v_driver VARCHAR(30);
    DECLARE v_conductor VARCHAR(30);
    DECLARE v_driver_minutes INT DEFAULT 0;
    DECLARE v_conductor_minutes INT DEFAULT 0;
    DECLARE v_trip_shift VARCHAR(30);
    DECLARE v_trip_type VARCHAR(30);
    DECLARE v_rule_status VARCHAR(20);
    DECLARE v_rule_date DATE;
    SELECT driver_id, conductor_id INTO v_driver, v_conductor
      FROM crew_shift WHERE crew_shift_id = p_crew_shift_id FOR UPDATE;
    SELECT COALESCE(SUM(qualifying_minutes),0) INTO v_driver_minutes
      FROM staff_attendance WHERE crew_shift_id = p_crew_shift_id AND staff_id = v_driver
        AND attendance_status IN ('CLOSED','APPROVED');
    SELECT COALESCE(SUM(qualifying_minutes),0) INTO v_conductor_minutes
      FROM staff_attendance WHERE crew_shift_id = p_crew_shift_id AND staff_id = v_conductor
        AND attendance_status IN ('CLOSED','APPROVED');
    SELECT crew_shift_id, trip_type INTO v_trip_shift, v_trip_type
      FROM trip WHERE trip_id = p_entitlement_trip_id;
    SELECT rule_status INTO v_rule_status FROM crew_share_rule WHERE rule_id = p_rule_id;
    SET v_rule_date = CURDATE();
    IF v_driver_minutes < 840 OR v_conductor_minutes < 840 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Both driver and conductor must complete at least 840 qualifying minutes.';
    END IF;
    IF v_trip_shift <> p_crew_shift_id OR v_trip_type <> 'CREW_ENTITLEMENT' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Entitlement trip must belong to this crew shift and be marked CREW_ENTITLEMENT.';
    END IF;
    IF v_rule_status <> 'APPROVED' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Revenue-sharing rule must be approved.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM crew_share_rule WHERE rule_id = p_rule_id
       AND effective_from <= v_rule_date AND (effective_to IS NULL OR effective_to >= v_rule_date)) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Revenue-sharing rule is not effective on the current date.';
    END IF;
    INSERT INTO crew_entitlement(entitlement_id, crew_shift_id, entitlement_trip_id,
      rule_id, driver_minutes, conductor_minutes, eligible_at, status)
    VALUES(p_entitlement_id, p_crew_shift_id, p_entitlement_trip_id, p_rule_id,
      v_driver_minutes, v_conductor_minutes, NOW(), 'TRIP_ASSIGNED');
END$$

CREATE PROCEDURE sp_allocate_crew_revenue(
    IN p_entitlement_id VARCHAR(30)
)
BEGIN
    DECLARE v_trip_id VARCHAR(30);
    DECLARE v_shift_id VARCHAR(30);
    DECLARE v_driver VARCHAR(30);
    DECLARE v_conductor VARCHAR(30);
    DECLARE v_driver_pct DECIMAL(5,2);
    DECLARE v_conductor_pct DECIMAL(5,2);
    DECLARE v_gross DECIMAL(12,2);
    DECLARE v_driver_amount DECIMAL(12,2);
    DECLARE v_conductor_amount DECIMAL(12,2);
    DECLARE v_trip_status VARCHAR(20);
    DECLARE v_rule_id VARCHAR(30);
    SELECT entitlement_trip_id, crew_shift_id, rule_id INTO v_trip_id, v_shift_id, v_rule_id
      FROM crew_entitlement WHERE entitlement_id = p_entitlement_id FOR UPDATE;
    SELECT driver_id, conductor_id INTO v_driver, v_conductor
      FROM crew_shift WHERE crew_shift_id = v_shift_id;
    SELECT driver_percentage, conductor_percentage INTO v_driver_pct, v_conductor_pct
      FROM crew_share_rule WHERE rule_id = v_rule_id AND rule_status = 'APPROVED';
    SELECT status INTO v_trip_status FROM trip WHERE trip_id = v_trip_id;
    IF v_trip_status <> 'COMPLETED' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Entitlement trip must be completed before revenue allocation.';
    END IF;
    IF EXISTS (SELECT 1 FROM crew_entitlement_allocation WHERE entitlement_id = p_entitlement_id) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This entitlement has already been allocated.';
    END IF;
    SELECT COALESCE(SUM(p.amount_paid),0) INTO v_gross
      FROM payment p JOIN passenger_trip pt ON pt.passenger_trip_id = p.passenger_trip_id
      WHERE pt.trip_id = v_trip_id AND p.payment_status = 'VERIFIED';
    IF v_gross <= 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No verified passenger revenue is available for allocation.';
    END IF;
    SET v_driver_amount = ROUND(v_gross * v_driver_pct / 100, 2);
    SET v_conductor_amount = v_gross - v_driver_amount;
    INSERT INTO crew_entitlement_allocation(entitlement_id, staff_id, share_percentage, allocated_amount)
      VALUES(p_entitlement_id, v_driver, v_driver_pct, v_driver_amount),
            (p_entitlement_id, v_conductor, v_conductor_pct, v_conductor_amount);
    UPDATE crew_entitlement SET gross_revenue = v_gross, status = 'ALLOCATED'
      WHERE entitlement_id = p_entitlement_id;
END$$

-- ---------------------------------------------------------------------------
-- 13. STORED PROCEDURES: WAGES, PAYROLL AND ALLOWANCES
-- ---------------------------------------------------------------------------
CREATE PROCEDURE sp_record_daily_wage(
    IN p_staff_id VARCHAR(30),
    IN p_work_date DATE,
    IN p_crew_shift_id VARCHAR(30),
    IN p_wage_amount DECIMAL(12,2),
    IN p_approved_by VARCHAR(30)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM staff WHERE staff_id = p_staff_id
      AND employee_category = 'OPERATIONAL' AND status = 'ACTIVE') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Daily wages are restricted to active operational staff.';
    END IF;
    IF p_wage_amount < 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Wage amount cannot be negative.';
    END IF;
    INSERT INTO daily_wage(staff_id, work_date, crew_shift_id, wage_amount, approved_by, payment_status)
    VALUES(p_staff_id, p_work_date, p_crew_shift_id, p_wage_amount, p_approved_by, 'APPROVED');
END$$

CREATE PROCEDURE sp_process_monthly_payroll(
    IN p_staff_id VARCHAR(30),
    IN p_payroll_month DATE,
    IN p_basic_salary DECIMAL(12,2),
    IN p_deductions DECIMAL(12,2),
    IN p_processed_by VARCHAR(30)
)
BEGIN
    DECLARE v_category VARCHAR(20);
    IF DAY(p_payroll_month) <> 1 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payroll month must be represented by its first calendar day.';
    END IF;
    SELECT employee_category INTO v_category FROM staff WHERE staff_id = p_staff_id;
    IF v_category <> 'MANAGEMENT' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Monthly salary payroll is restricted to management employees.';
    END IF;
    IF p_basic_salary < 0 OR p_deductions < 0 OR p_deductions > p_basic_salary THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid salary or deduction amount.';
    END IF;
    INSERT INTO monthly_payroll(staff_id, payroll_month, basic_salary, deductions,
      net_salary, processed_by, payment_status)
    VALUES(p_staff_id, p_payroll_month, p_basic_salary, p_deductions,
      p_basic_salary - p_deductions, p_processed_by, 'APPROVED');
END$$

CREATE PROCEDURE sp_generate_management_transport_allowance(
    IN p_attendance_id BIGINT
)
BEGIN
    DECLARE v_staff_id VARCHAR(30);
    DECLARE v_category VARCHAR(20);
    DECLARE v_attendance_status VARCHAR(20);
    DECLARE v_clock_in DATETIME;
    DECLARE v_clock_out DATETIME;
    DECLARE v_attendance_date DATE;
    SELECT a.staff_id, s.employee_category, a.attendance_status, a.clock_in, a.clock_out
      INTO v_staff_id, v_category, v_attendance_status, v_clock_in, v_clock_out
      FROM staff_attendance a JOIN staff s ON s.staff_id = a.staff_id
      WHERE a.attendance_id = p_attendance_id;
    IF v_category <> 'MANAGEMENT' OR v_attendance_status NOT IN ('CLOSED','APPROVED') OR v_clock_out IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allowance requires a closed or approved management attendance record.';
    END IF;
    SET v_attendance_date = DATE(v_clock_in);
    INSERT INTO transport_allowance(staff_id, attendance_id, allowance_date, amount)
      VALUES(v_staff_id, p_attendance_id, v_attendance_date, 10000.00);
END$$

DELIMITER ;

-- ---------------------------------------------------------------------------
-- 14. REPORTING VIEWS
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_trip_revenue AS
SELECT t.trip_id, t.trip_type, t.status, t.departure_time, t.arrival_time,
       COUNT(DISTINCT pt.passenger_trip_id) AS passenger_count,
       COALESCE(SUM(CASE WHEN p.payment_status = 'VERIFIED' THEN p.amount_paid ELSE 0 END),0) AS verified_revenue,
       COALESCE(SUM(CASE WHEN p.payment_method = 'CASH' AND p.payment_status = 'RECORDED' THEN p.amount_paid ELSE 0 END),0) AS cash_awaiting_reconciliation,
       COALESCE(SUM(CASE WHEN p.payment_method = 'DIGITAL' AND p.payment_status = 'PENDING' THEN p.amount_paid ELSE 0 END),0) AS digital_pending
FROM trip t
LEFT JOIN passenger_trip pt ON pt.trip_id = t.trip_id
LEFT JOIN payment p ON p.passenger_trip_id = pt.passenger_trip_id
GROUP BY t.trip_id, t.trip_type, t.status, t.departure_time, t.arrival_time;

CREATE OR REPLACE VIEW vw_crew_entitlement_eligibility AS
SELECT cs.crew_shift_id, cs.driver_id, sd.full_name AS driver_name,
       cs.conductor_id, sc.full_name AS conductor_name,
       COALESCE(ad.driver_minutes,0) AS driver_minutes,
       COALESCE(ac.conductor_minutes,0) AS conductor_minutes,
       CASE WHEN COALESCE(ad.driver_minutes,0) >= 840
              AND COALESCE(ac.conductor_minutes,0) >= 840
            THEN 'ELIGIBLE' ELSE 'NOT_ELIGIBLE' END AS eligibility_status
FROM crew_shift cs
JOIN staff sd ON sd.staff_id = cs.driver_id
JOIN staff sc ON sc.staff_id = cs.conductor_id
LEFT JOIN (
  SELECT crew_shift_id, staff_id, SUM(qualifying_minutes) AS driver_minutes
  FROM staff_attendance WHERE attendance_status IN ('CLOSED','APPROVED')
  GROUP BY crew_shift_id, staff_id
) ad ON ad.crew_shift_id = cs.crew_shift_id AND ad.staff_id = cs.driver_id
LEFT JOIN (
  SELECT crew_shift_id, staff_id, SUM(qualifying_minutes) AS conductor_minutes
  FROM staff_attendance WHERE attendance_status IN ('CLOSED','APPROVED')
  GROUP BY crew_shift_id, staff_id
) ac ON ac.crew_shift_id = cs.crew_shift_id AND ac.staff_id = cs.conductor_id;

CREATE OR REPLACE VIEW vw_management_payroll AS
SELECT mp.payroll_id, mp.staff_id, s.full_name, mp.payroll_month,
       mp.basic_salary, mp.deductions, mp.net_salary,
       COALESCE(ta.allowance_total,0) AS transport_allowance,
       mp.net_salary + COALESCE(ta.allowance_total,0) AS total_payable_before_other_adjustments,
       mp.payment_status
FROM monthly_payroll mp
JOIN staff s ON s.staff_id = mp.staff_id
LEFT JOIN (
  SELECT staff_id, DATE_FORMAT(allowance_date,'%Y-%m-01') AS allowance_month,
         SUM(amount) AS allowance_total
  FROM transport_allowance WHERE payment_status <> 'CANCELLED'
  GROUP BY staff_id, DATE_FORMAT(allowance_date,'%Y-%m-01')
) ta ON ta.staff_id = mp.staff_id AND ta.allowance_month = DATE_FORMAT(mp.payroll_month,'%Y-%m-01');

CREATE OR REPLACE VIEW vw_vehicle_compliance AS
SELECT v.vehicle_id, v.plate_no, v.status,
       (SELECT MAX(ip.expiry_date) FROM insurance_policy ip
          WHERE ip.vehicle_id = v.vehicle_id AND ip.policy_status = 'ACTIVE') AS latest_insurance_expiry,
       (SELECT MAX(i.next_due_date) FROM inspection i
          WHERE i.vehicle_id = v.vehicle_id) AS next_inspection_due,
       (SELECT MAX(m.next_service_date) FROM maintenance_record m
          WHERE m.vehicle_id = v.vehicle_id) AS next_service_date
FROM vehicle v;

-- ---------------------------------------------------------------------------
-- 15. ILLUSTRATIVE TEST DATA
-- All names, amounts, references and dates below are fictional test data.
-- They are not verified SAFI company records or approved wage rates.
-- ---------------------------------------------------------------------------
INSERT IGNORE INTO staff(staff_id, full_name, phone, email, role, employee_category, employment_date, status) VALUES
('STF-DRV-001','Test Driver One','0700000001','driver1@example.test','DRIVER','OPERATIONAL','2026-01-01','ACTIVE'),
('STF-CND-001','Test Conductor One','0700000002','conductor1@example.test','CONDUCTOR','OPERATIONAL','2026-01-01','ACTIVE'),
('STF-HR-001','Test HR Officer','0700000003','hr@example.test','HR','MANAGEMENT','2026-01-01','ACTIVE'),
('STF-MGR-001','Test Manager','0700000004','manager@example.test','MANAGER','MANAGEMENT','2026-01-01','ACTIVE'),
('STF-CASH-001','Test Cash Officer','0700000005','cashier@example.test','CASHIER','MANAGEMENT','2026-01-01','ACTIVE');

INSERT IGNORE INTO driver(staff_id, permit_no, licence_class, permit_expiry)
VALUES('STF-DRV-001','TEST-PERMIT-001','D1','2028-12-31');
INSERT IGNORE INTO conductor(staff_id, badge_no)
VALUES('STF-CND-001','TEST-BADGE-001');

INSERT IGNORE INTO customer(customer_id, full_name, national_id, phone, email, address)
VALUES('CUS-001','Test Passenger One','TEST-NIN-001','0711111111','passenger@example.test','Test address');

INSERT IGNORE INTO vehicle(vehicle_id, plate_no, make, model, year_of_manufacture, colour, seat_capacity, vehicle_type, status)
VALUES('VEH-001','TEST-001','Toyota','Hiace',2022,'White',18,'MINIBUS_TAXI','AVAILABLE'),
      ('VEH-002','TEST-002','Toyota','Hiace',2021,'Silver',18,'DUAL_PURPOSE','AVAILABLE');

INSERT IGNORE INTO taxi_park(park_id, park_name, city, address)
VALUES('PARK-001','Test Origin Park','Mukono','Test address'),
      ('PARK-002','Test Destination Park','Kampala','Test address');

INSERT IGNORE INTO route(route_id, route_name, origin_park_id, destination_park_id, distance_km, standard_fare)
VALUES('RTE-001','Test Mukono-Kampala Route','PARK-001','PARK-002',25.00,5000.00);

INSERT IGNORE INTO crew_share_rule(rule_id, driver_percentage, conductor_percentage, effective_from, effective_to, approved_by, rule_status)
VALUES('SHARE-001',60.00,40.00,'2026-01-01',NULL,'STF-MGR-001','APPROVED');

INSERT IGNORE INTO crew_shift(crew_shift_id, vehicle_id, driver_id, conductor_id, shift_start, status)
VALUES('SHIFT-001','VEH-001','STF-DRV-001','STF-CND-001','2026-11-01 05:00:00','COMPLETED');

INSERT IGNORE INTO staff_attendance(staff_id, crew_shift_id, clock_in, clock_out, break_minutes, qualifying_minutes, attendance_status)
VALUES('STF-DRV-001','SHIFT-001','2026-11-01 05:00:00','2026-11-01 19:30:00',30,840,'CLOSED'),
      ('STF-CND-001','SHIFT-001','2026-11-01 05:00:00','2026-11-01 19:30:00',30,840,'CLOSED'),
      ('STF-HR-001',NULL,'2026-11-01 08:00:00','2026-11-01 17:00:00',60,480,'CLOSED');

INSERT IGNORE INTO trip(trip_id, crew_shift_id, route_id, trip_type, departure_time, status)
VALUES('TRIP-001','SHIFT-001','RTE-001','REGULAR','2026-11-01 06:00:00','IN_PROGRESS'),
      ('TRIP-ENT-001','SHIFT-001','RTE-001','CREW_ENTITLEMENT',NULL,'SCHEDULED');

INSERT IGNORE INTO passenger_trip(customer_id, trip_id, boarding_time, fare_amount, passenger_status)
VALUES('CUS-001','TRIP-001','2026-11-01 05:55:00',5000.00,'BOARDED');

-- Example digital payment remains PENDING until sp_verify_digital_payment is called.
INSERT IGNORE INTO payment(payment_id, passenger_trip_id, recorded_by, amount_paid, payment_method, payment_status, provider_reference)
SELECT 'PAY-DIG-001', passenger_trip_id, 'STF-CASH-001', 5000.00, 'DIGITAL', 'PENDING', 'TEST-PROVIDER-REF-001'
FROM passenger_trip WHERE customer_id = 'CUS-001' AND trip_id = 'TRIP-001';

-- Example management payroll and daily transport allowance.
INSERT IGNORE INTO monthly_payroll(staff_id, payroll_month, basic_salary, deductions, net_salary, processed_by, payment_status)
VALUES('STF-HR-001','2026-11-01',800000.00,0.00,800000.00,'STF-MGR-001','APPROVED');
INSERT IGNORE INTO transport_allowance(staff_id, attendance_id, allowance_date, amount, payment_status)
SELECT 'STF-HR-001', attendance_id, '2026-11-01', 10000.00, 'APPROVED'
FROM staff_attendance WHERE staff_id = 'STF-HR-001' AND crew_shift_id IS NULL LIMIT 1;

