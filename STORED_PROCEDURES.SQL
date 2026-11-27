USE safi_transport_db;

DELIMITER $$

-- ---------------------------------------------------------------------------
-- 10. STORED PROCEDURES: PAYMENT AND TOKENS
-- ---------------------------------------------------------------------------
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
