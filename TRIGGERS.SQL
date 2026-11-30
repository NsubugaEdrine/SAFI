USE safi_transport_db;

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
    IF v_capacity <= 16 OR v_type NOT IN ('MINIBUS_TAXI','DUAL_PURPOSE','PSV','BUS') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Taxi crew shifts require a minibus, PSV, bus or dual-purpose vehicle with capacity above 16.';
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
    IF v_capacity <= 16 OR v_type NOT IN ('MINIBUS_TAXI','DUAL_PURPOSE','PSV','BUS') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Taxi crew shifts require a minibus, PSV, bus or dual-purpose vehicle with capacity above 16.';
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
