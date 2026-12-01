USE safi_transport_db;

-- ---------------------------------------------------------------------------- 16. REPORTING VIEWS
-- Safe to execute repeatedly: every object uses CREATE OR REPLACE VIEW.
-- ---------------------------------------------------------------------------

-- Core operational views -----------------------------------------------------

CREATE OR REPLACE VIEW vw_trip_revenue AS
SELECT t.trip_id, t.crew_shift_id, t.route_id, r.route_name,
       t.trip_type, t.status, t.departure_time, t.arrival_time,
       COUNT(DISTINCT pt.passenger_trip_id) AS passenger_count,
       COALESCE(SUM(CASE WHEN p.payment_status = 'VERIFIED' THEN p.amount_paid ELSE 0 END),0) AS verified_revenue,
       COALESCE(SUM(CASE WHEN p.payment_method = 'CASH' AND p.payment_status = 'RECORDED' THEN p.amount_paid ELSE 0 END),0) AS cash_awaiting_reconciliation,
       COALESCE(SUM(CASE WHEN p.payment_method = 'DIGITAL' AND p.payment_status = 'PENDING' THEN p.amount_paid ELSE 0 END),0) AS digital_pending
FROM trip t
LEFT JOIN route r ON r.route_id = t.route_id
LEFT JOIN passenger_trip pt ON pt.trip_id = t.trip_id
LEFT JOIN payment p ON p.passenger_trip_id = pt.passenger_trip_id
GROUP BY t.trip_id, t.crew_shift_id, t.route_id, r.route_name,
         t.trip_type, t.status, t.departure_time, t.arrival_time;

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

-- Catalogue views -----------------------------------------------------------

CREATE OR REPLACE VIEW vw_table_row_counts AS
SELECT 'staff' AS table_name, COUNT(*) AS row_count FROM staff
UNION ALL SELECT 'driver', COUNT(*) FROM driver
UNION ALL SELECT 'conductor', COUNT(*) FROM conductor
UNION ALL SELECT 'system_user', COUNT(*) FROM system_user
UNION ALL SELECT 'customer', COUNT(*) FROM customer
UNION ALL SELECT 'vehicle', COUNT(*) FROM vehicle
UNION ALL SELECT 'taxi_park', COUNT(*) FROM taxi_park
UNION ALL SELECT 'route', COUNT(*) FROM route
UNION ALL SELECT 'crew_shift', COUNT(*) FROM crew_shift
UNION ALL SELECT 'staff_attendance', COUNT(*) FROM staff_attendance
UNION ALL SELECT 'trip', COUNT(*) FROM trip
UNION ALL SELECT 'passenger_trip', COUNT(*) FROM passenger_trip
UNION ALL SELECT 'payment', COUNT(*) FROM payment
UNION ALL SELECT 'payment_token', COUNT(*) FROM payment_token
UNION ALL SELECT 'payment_acknowledgement', COUNT(*) FROM payment_acknowledgement
UNION ALL SELECT 'trip_confirmation', COUNT(*) FROM trip_confirmation
UNION ALL SELECT 'crew_share_rule', COUNT(*) FROM crew_share_rule
UNION ALL SELECT 'crew_entitlement', COUNT(*) FROM crew_entitlement
UNION ALL SELECT 'crew_entitlement_allocation', COUNT(*) FROM crew_entitlement_allocation
UNION ALL SELECT 'daily_wage', COUNT(*) FROM daily_wage
UNION ALL SELECT 'monthly_payroll', COUNT(*) FROM monthly_payroll
UNION ALL SELECT 'transport_allowance', COUNT(*) FROM transport_allowance
UNION ALL SELECT 'rental', COUNT(*) FROM rental
UNION ALL SELECT 'maintenance_record', COUNT(*) FROM maintenance_record
UNION ALL SELECT 'insurance_policy', COUNT(*) FROM insurance_policy
UNION ALL SELECT 'inspection', COUNT(*) FROM inspection
UNION ALL SELECT 'incident', COUNT(*) FROM incident
UNION ALL SELECT 'audit_log', COUNT(*) FROM audit_log;

CREATE OR REPLACE VIEW vw_stored_procedure_catalog AS
SELECT routine_name AS procedure_name, parameter_name, data_type, ordinal_position
FROM information_schema.parameters
WHERE specific_schema = DATABASE() AND routine_type = 'PROCEDURE';

-- Vehicle views -------------------------------------------------------------

CREATE OR REPLACE VIEW vw_vehicle_inventory AS
SELECT v.vehicle_id, v.plate_no, v.make, v.model, v.year_of_manufacture,
       YEAR(CURDATE()) - v.year_of_manufacture AS vehicle_age_years,
       v.colour, v.seat_capacity, v.vehicle_type, v.status, v.created_at
FROM vehicle v;

CREATE OR REPLACE VIEW vw_vehicle_compliance_flags AS
SELECT vc.vehicle_id, vc.plate_no, vc.status,
       vc.latest_insurance_expiry, vc.next_inspection_due, vc.next_service_date,
       CASE WHEN vc.latest_insurance_expiry IS NULL THEN 'MISSING'
            WHEN vc.latest_insurance_expiry < CURDATE() THEN 'EXPIRED'
            WHEN vc.latest_insurance_expiry <= DATE_ADD(CURDATE(), INTERVAL 30 DAY) THEN 'DUE_SOON'
            ELSE 'CURRENT' END AS insurance_status,
       CASE WHEN vc.next_inspection_due IS NULL THEN 'MISSING'
            WHEN vc.next_inspection_due < CURDATE() THEN 'OVERDUE'
            WHEN vc.next_inspection_due <= DATE_ADD(CURDATE(), INTERVAL 30 DAY) THEN 'DUE_SOON'
            ELSE 'CURRENT' END AS inspection_status,
       CASE WHEN vc.next_service_date IS NULL THEN 'MISSING'
            WHEN vc.next_service_date < CURDATE() THEN 'OVERDUE'
            WHEN vc.next_service_date <= DATE_ADD(CURDATE(), INTERVAL 30 DAY) THEN 'DUE_SOON'
            ELSE 'CURRENT' END AS service_status
FROM vw_vehicle_compliance vc;

CREATE OR REPLACE VIEW vw_vehicle_insurance_register AS
SELECT ip.policy_id, ip.vehicle_id, v.plate_no, ip.insurer, ip.policy_no,
       ip.cover_type, ip.start_date, ip.expiry_date, ip.premium_amount,
       ip.policy_status, s.full_name AS managed_by
FROM insurance_policy ip
JOIN vehicle v ON v.vehicle_id = ip.vehicle_id
LEFT JOIN staff s ON s.staff_id = ip.managed_by;

CREATE OR REPLACE VIEW vw_vehicle_inspection_register AS
SELECT i.inspection_id, i.vehicle_id, v.plate_no, i.inspector_id,
       s.full_name AS inspector_name, i.inspection_date, i.result,
       i.next_due_date, i.remarks
FROM inspection i
JOIN vehicle v ON v.vehicle_id = i.vehicle_id
LEFT JOIN staff s ON s.staff_id = i.inspector_id;

CREATE OR REPLACE VIEW vw_vehicle_maintenance_register AS
SELECT m.maintenance_id, m.vehicle_id, v.plate_no, m.managed_by,
       s.full_name AS managed_by_name, m.service_date, m.description,
       m.cost, m.odometer_at_service, m.next_service_date, m.status
FROM maintenance_record m
JOIN vehicle v ON v.vehicle_id = m.vehicle_id
LEFT JOIN staff s ON s.staff_id = m.managed_by;

CREATE OR REPLACE VIEW vw_vehicle_service_due AS
SELECT maintenance_id, vehicle_id, plate_no, service_date,
       next_service_date, description, cost, status,
       DATEDIFF(next_service_date, CURDATE()) AS days_until_service
FROM vw_vehicle_maintenance_register
WHERE next_service_date IS NOT NULL
  AND next_service_date <= DATE_ADD(CURDATE(), INTERVAL 30 DAY);

CREATE OR REPLACE VIEW vw_vehicle_trip_usage AS
SELECT v.vehicle_id, v.plate_no, v.vehicle_type,
       COUNT(t.trip_id) AS trip_count,
       SUM(CASE WHEN t.status = 'COMPLETED' THEN 1 ELSE 0 END) AS completed_trips,
       SUM(CASE WHEN t.status = 'IN_PROGRESS' THEN 1 ELSE 0 END) AS active_trips
FROM vehicle v
LEFT JOIN crew_shift cs ON cs.vehicle_id = v.vehicle_id
LEFT JOIN trip t ON t.crew_shift_id = cs.crew_shift_id
GROUP BY v.vehicle_id, v.plate_no, v.vehicle_type;

CREATE OR REPLACE VIEW vw_vehicle_rental_usage AS
SELECT v.vehicle_id, v.plate_no, v.vehicle_type,
       COUNT(r.rental_id) AS rental_count,
       SUM(CASE WHEN r.rental_status = 'COMPLETED' THEN 1 ELSE 0 END) AS completed_rentals,
       COALESCE(SUM(r.rental_rate),0) AS total_rental_value
FROM vehicle v
LEFT JOIN rental r ON r.vehicle_id = v.vehicle_id
GROUP BY v.vehicle_id, v.plate_no, v.vehicle_type;

CREATE OR REPLACE VIEW vw_vehicle_utilization AS
SELECT v.vehicle_id, v.plate_no, v.vehicle_type, v.status,
       (SELECT COUNT(*) FROM crew_shift cs WHERE cs.vehicle_id = v.vehicle_id) AS shift_count,
       (SELECT COUNT(*) FROM rental r WHERE r.vehicle_id = v.vehicle_id) AS rental_count,
       CASE WHEN v.status = 'AVAILABLE' THEN 'AVAILABLE'
            WHEN v.status = 'ON_TRIP' THEN 'ON_TRIP'
            WHEN v.status = 'RENTED' THEN 'RENTED'
            ELSE v.status END AS utilization_status
FROM vehicle v;

-- Park and route views ------------------------------------------------------

CREATE OR REPLACE VIEW vw_taxi_park_directory AS
SELECT p.park_id, p.park_name, p.city, p.address,
       (SELECT COUNT(*) FROM route r
          WHERE r.origin_park_id = p.park_id OR r.destination_park_id = p.park_id) AS route_count
FROM taxi_park p;

CREATE OR REPLACE VIEW vw_route_directory AS
SELECT r.route_id, r.route_name, r.distance_km, r.standard_fare, r.route_status,
       po.park_name AS origin_park, pd.park_name AS destination_park
FROM route r
JOIN taxi_park po ON po.park_id = r.origin_park_id
JOIN taxi_park pd ON pd.park_id = r.destination_park_id;

CREATE OR REPLACE VIEW vw_route_revenue AS
SELECT r.route_id, r.route_name, r.standard_fare,
       COUNT(t.trip_id) AS trip_count,
       COUNT(pt.passenger_trip_id) AS passenger_count,
       COALESCE(SUM(CASE WHEN p.payment_status = 'VERIFIED' THEN p.amount_paid ELSE 0 END),0) AS verified_revenue
FROM route r
LEFT JOIN trip t ON t.route_id = r.route_id
LEFT JOIN passenger_trip pt ON pt.trip_id = t.trip_id
LEFT JOIN payment p ON p.passenger_trip_id = pt.passenger_trip_id
GROUP BY r.route_id, r.route_name, r.standard_fare;

-- Staff and access views ----------------------------------------------------

CREATE OR REPLACE VIEW vw_staff_directory AS
SELECT s.staff_id, s.full_name, s.phone, s.email, s.role,
       s.employee_category, s.employment_date, s.status,
       CASE s.role WHEN 'DRIVER' THEN d.permit_no
                   WHEN 'CONDUCTOR' THEN c.badge_no
                   ELSE NULL END AS role_reference
FROM staff s
LEFT JOIN driver d ON d.staff_id = s.staff_id
LEFT JOIN conductor c ON c.staff_id = s.staff_id;

CREATE OR REPLACE VIEW vw_operational_staff AS
SELECT staff_id, full_name, phone, email, role, employment_date, status
FROM staff WHERE employee_category = 'OPERATIONAL';

CREATE OR REPLACE VIEW vw_management_staff AS
SELECT staff_id, full_name, phone, email, role, employment_date, status
FROM staff WHERE employee_category = 'MANAGEMENT';

CREATE OR REPLACE VIEW vw_driver_register AS
SELECT s.staff_id, s.full_name, s.phone, d.permit_no, d.licence_class, d.permit_expiry,
       CASE WHEN d.permit_expiry IS NULL THEN 'UNKNOWN'
            WHEN d.permit_expiry < CURDATE() THEN 'EXPIRED'
            WHEN d.permit_expiry <= DATE_ADD(CURDATE(), INTERVAL 90 DAY) THEN 'DUE_SOON'
            ELSE 'VALID' END AS permit_status
FROM staff s
JOIN driver d ON d.staff_id = s.staff_id;

CREATE OR REPLACE VIEW vw_conductor_register AS
SELECT s.staff_id, s.full_name, s.phone, c.badge_no
FROM staff s
JOIN conductor c ON c.staff_id = s.staff_id;

CREATE OR REPLACE VIEW vw_system_user_directory AS
SELECT u.user_id, u.staff_id, s.full_name, u.username, u.system_role,
       u.account_status, u.last_login_at, u.created_at
FROM system_user u
JOIN staff s ON s.staff_id = u.staff_id;

-- Attendance and roster views ----------------------------------------------

CREATE OR REPLACE VIEW vw_staff_attendance_detail AS
SELECT a.attendance_id, a.staff_id, s.full_name, s.role, a.crew_shift_id,
       a.clock_in, a.clock_out, a.break_minutes, a.qualifying_minutes,
       a.attendance_status, a.approved_by
FROM staff_attendance a
JOIN staff s ON s.staff_id = a.staff_id;

CREATE OR REPLACE VIEW vw_attendance_summary AS
SELECT s.staff_id, s.full_name, s.role,
       COUNT(a.attendance_id) AS attendance_records,
       SUM(CASE WHEN a.attendance_status = 'CLOSED' THEN 1 ELSE 0 END) AS closed_records,
       COALESCE(SUM(a.qualifying_minutes),0) AS total_qualifying_minutes
FROM staff s
LEFT JOIN staff_attendance a ON a.staff_id = s.staff_id
GROUP BY s.staff_id, s.full_name, s.role;

CREATE OR REPLACE VIEW vw_crew_shift_roster AS
SELECT cs.crew_shift_id, cs.shift_start, cs.shift_end, cs.status,
       v.plate_no, v.vehicle_type, v.seat_capacity,
       d.full_name AS driver_name, c.full_name AS conductor_name
FROM crew_shift cs
JOIN vehicle v ON v.vehicle_id = cs.vehicle_id
JOIN staff d ON d.staff_id = cs.driver_id
JOIN staff c ON c.staff_id = cs.conductor_id;

CREATE OR REPLACE VIEW vw_crew_shift_capacity_check AS
SELECT cs.crew_shift_id, v.vehicle_id, v.plate_no, v.vehicle_type, v.seat_capacity,
       CASE WHEN v.seat_capacity > 16
                 AND v.vehicle_type IN ('MINIBUS_TAXI','DUAL_PURPOSE','PSV','BUS')
             THEN 'VALID' ELSE 'INVALID' END AS capacity_status
FROM crew_shift cs
JOIN vehicle v ON v.vehicle_id = cs.vehicle_id;

-- Trip views ----------------------------------------------------------------

CREATE OR REPLACE VIEW vw_trip_schedule AS
SELECT t.trip_id, t.trip_type, t.status, t.departure_time, t.arrival_time,
       t.crew_shift_id, cs.shift_start, cs.shift_end, r.route_name,
       po.park_name AS origin_park, pd.park_name AS destination_park,
       d.full_name AS driver_name, c.full_name AS conductor_name
FROM trip t
JOIN crew_shift cs ON cs.crew_shift_id = t.crew_shift_id
JOIN route r ON r.route_id = t.route_id
JOIN taxi_park po ON po.park_id = r.origin_park_id
JOIN taxi_park pd ON pd.park_id = r.destination_park_id
JOIN staff d ON d.staff_id = cs.driver_id
JOIN staff c ON c.staff_id = cs.conductor_id;

CREATE OR REPLACE VIEW vw_trip_timeline AS
SELECT t.trip_id, t.trip_type, t.status, t.departure_time, t.arrival_time,
       TIMESTAMPDIFF(MINUTE, t.departure_time, t.arrival_time) AS duration_minutes,
       t.passengers_boarded
FROM trip t;

CREATE OR REPLACE VIEW vw_trip_passenger_summary AS
SELECT t.trip_id, t.trip_type, t.status,
       COUNT(pt.passenger_trip_id) AS passenger_records,
       SUM(CASE WHEN pt.passenger_status = 'COMPLETED' THEN 1 ELSE 0 END) AS completed_passengers,
       COALESCE(SUM(pt.fare_amount),0) AS total_fare
FROM trip t
LEFT JOIN passenger_trip pt ON pt.trip_id = t.trip_id
GROUP BY t.trip_id, t.trip_type, t.status;

CREATE OR REPLACE VIEW vw_passenger_manifest AS
SELECT pt.passenger_trip_id, pt.trip_id, t.trip_type,
       c.customer_id, c.full_name AS customer_name, c.phone,
       pt.boarding_time, pt.fare_amount, pt.passenger_status,
       p.payment_id, p.payment_status, p.amount_paid
FROM passenger_trip pt
JOIN trip t ON t.trip_id = pt.trip_id
JOIN customer c ON c.customer_id = pt.customer_id
LEFT JOIN payment p ON p.passenger_trip_id = pt.passenger_trip_id;

-- Customer and payment views ------------------------------------------------

CREATE OR REPLACE VIEW vw_customer_directory AS
SELECT c.customer_id, c.full_name, c.national_id, c.phone, c.email, c.address,
       c.registered_at, c.status,
       (SELECT COUNT(*) FROM passenger_trip pt WHERE pt.customer_id = c.customer_id) AS trip_count,
       (SELECT COUNT(*) FROM rental r WHERE r.customer_id = c.customer_id) AS rental_count
FROM customer c;

CREATE OR REPLACE VIEW vw_customer_trip_history AS
SELECT c.customer_id, c.full_name, pt.passenger_trip_id, pt.trip_id,
       t.trip_type, t.departure_time, t.arrival_time,
       pt.boarding_time, pt.fare_amount, pt.passenger_status
FROM customer c
JOIN passenger_trip pt ON pt.customer_id = c.customer_id
JOIN trip t ON t.trip_id = pt.trip_id;

CREATE OR REPLACE VIEW vw_payment_register AS
SELECT p.payment_id, p.passenger_trip_id, pt.trip_id,
       c.customer_id, c.full_name AS customer_name,
       p.amount_paid, p.payment_method, p.payment_status,
       p.provider_reference, p.cash_reconciliation_ref,
       p.payment_date, p.recorded_by, p.verified_by
FROM payment p
JOIN passenger_trip pt ON pt.passenger_trip_id = p.passenger_trip_id
JOIN customer c ON c.customer_id = pt.customer_id;

CREATE OR REPLACE VIEW vw_payment_status_summary AS
SELECT payment_method, payment_status,
       COUNT(*) AS payment_count, COALESCE(SUM(amount_paid),0) AS total_amount
FROM payment
GROUP BY payment_method, payment_status;

CREATE OR REPLACE VIEW vw_payment_verification_trail AS
SELECT p.payment_id, p.payment_method, p.payment_status,
       tok.token_value, tok.issued_at, tok.verification_status AS token_status,
       (SELECT COUNT(*) FROM payment_acknowledgement pa
          WHERE pa.payment_id = p.payment_id) AS acknowledgement_count,
       (SELECT GROUP_CONCAT(pa.staff_id ORDER BY pa.staff_id SEPARATOR ',')
          FROM payment_acknowledgement pa
         WHERE pa.payment_id = p.payment_id) AS acknowledging_staff
FROM payment p
LEFT JOIN payment_token tok ON tok.payment_id = p.payment_id;

CREATE OR REPLACE VIEW vw_payment_token_register AS
SELECT t.token_id, t.payment_id, p.payment_method, p.payment_status,
       t.token_value, t.issued_at, t.verification_status,
       t.passenger_receipt_generated_at, t.crew_confirmation_available_at
FROM payment_token t
JOIN payment p ON p.payment_id = t.payment_id;

CREATE OR REPLACE VIEW vw_cash_acknowledgement_register AS
SELECT pa.acknowledgement_id, pa.payment_id, pa.staff_id,
       s.full_name AS staff_name, pa.acknowledgement_type, pa.acknowledged_at
FROM payment_acknowledgement pa
JOIN staff s ON s.staff_id = pa.staff_id;

CREATE OR REPLACE VIEW vw_trip_confirmation_register AS
SELECT tc.confirmation_id, tc.trip_id, t.trip_type, tc.confirmed_by,
       s.full_name AS confirmed_by_name, tc.event_type,
       tc.confirmation_time, tc.confirmation_status, tc.remarks
FROM trip_confirmation tc
JOIN trip t ON t.trip_id = tc.trip_id
JOIN staff s ON s.staff_id = tc.confirmed_by;

-- Revenue-share, wage and payroll views ------------------------------------

CREATE OR REPLACE VIEW vw_crew_share_rule_register AS
SELECT r.rule_id, r.driver_percentage, r.conductor_percentage,
       r.effective_from, r.effective_to, r.approved_by, r.rule_status,
       CASE WHEN r.rule_status = 'APPROVED'
                 AND r.effective_from <= CURDATE()
                 AND (r.effective_to IS NULL OR r.effective_to >= CURDATE())
             THEN 'EFFECTIVE' ELSE 'NOT_EFFECTIVE' END AS effective_status
FROM crew_share_rule r;

CREATE OR REPLACE VIEW vw_crew_entitlement_register AS
SELECT ce.entitlement_id, ce.crew_shift_id, ce.entitlement_trip_id,
       ce.rule_id, r.driver_percentage, r.conductor_percentage,
       ce.driver_minutes, ce.conductor_minutes, ce.eligible_at,
       ce.gross_revenue, ce.status, ce.created_at
FROM crew_entitlement ce
JOIN crew_share_rule r ON r.rule_id = ce.rule_id;

CREATE OR REPLACE VIEW vw_crew_entitlement_settlement AS
SELECT ce.entitlement_id, ce.status, ce.gross_revenue,
       COUNT(cea.allocation_id) AS allocation_count,
       COALESCE(SUM(cea.allocated_amount),0) AS allocated_amount,
       ce.gross_revenue - COALESCE(SUM(cea.allocated_amount),0) AS unallocated_amount
FROM crew_entitlement ce
LEFT JOIN crew_entitlement_allocation cea ON cea.entitlement_id = ce.entitlement_id
GROUP BY ce.entitlement_id, ce.status, ce.gross_revenue;

CREATE OR REPLACE VIEW vw_crew_allocation_detail AS
SELECT cea.allocation_id, cea.entitlement_id, ce.crew_shift_id,
       ce.entitlement_trip_id, cea.staff_id, s.full_name AS staff_name,
       cea.share_percentage, cea.allocated_amount, cea.payout_status, cea.payout_date
FROM crew_entitlement_allocation cea
JOIN crew_entitlement ce ON ce.entitlement_id = cea.entitlement_id
JOIN staff s ON s.staff_id = cea.staff_id;

CREATE OR REPLACE VIEW vw_daily_wage_register AS
SELECT dw.wage_id, dw.staff_id, s.full_name, s.role, dw.work_date,
       dw.crew_shift_id, dw.wage_amount, dw.payment_status, dw.paid_at,
       dw.approved_by
FROM daily_wage dw
JOIN staff s ON s.staff_id = dw.staff_id;

CREATE OR REPLACE VIEW vw_daily_wage_summary AS
SELECT s.staff_id, s.full_name, s.role,
       COUNT(dw.wage_id) AS wage_records,
       COALESCE(SUM(dw.wage_amount),0) AS total_wages,
       SUM(CASE WHEN dw.payment_status = 'PAID' THEN 1 ELSE 0 END) AS paid_records
FROM staff s
LEFT JOIN daily_wage dw ON dw.staff_id = s.staff_id
GROUP BY s.staff_id, s.full_name, s.role;

CREATE OR REPLACE VIEW vw_monthly_payroll_register AS
SELECT mp.payroll_id, mp.staff_id, s.full_name, mp.payroll_month,
       mp.basic_salary, mp.deductions, mp.net_salary,
       mp.payment_status, mp.processed_by, mp.paid_at
FROM monthly_payroll mp
JOIN staff s ON s.staff_id = mp.staff_id;

CREATE OR REPLACE VIEW vw_transport_allowance_register AS
SELECT ta.allowance_id, ta.staff_id, s.full_name, ta.attendance_id,
       ta.allowance_date, ta.amount, ta.payment_status, ta.paid_at
FROM transport_allowance ta
JOIN staff s ON s.staff_id = ta.staff_id;

CREATE OR REPLACE VIEW vw_staff_compensation_summary AS
SELECT staff_id, 'DAILY_WAGE' AS compensation_type, work_date AS compensation_date,
       wage_amount AS amount, payment_status FROM daily_wage
UNION ALL
SELECT staff_id, 'MONTHLY_PAYROLL', payroll_month, net_salary, payment_status FROM monthly_payroll
UNION ALL
SELECT staff_id, 'TRANSPORT_ALLOWANCE', allowance_date, amount, payment_status FROM transport_allowance;

-- Rental, compliance and audit views ---------------------------------------

CREATE OR REPLACE VIEW vw_rental_register AS
SELECT r.rental_id, r.customer_id, c.full_name AS customer_name,
       r.vehicle_id, v.plate_no, v.vehicle_type,
       r.driver_id, d.full_name AS driver_name, r.handled_by,
       r.rental_mode, r.licence_reference, r.pickup_time,
       r.expected_return, r.actual_return, r.rental_rate,
       r.payment_status, r.rental_status
FROM rental r
JOIN customer c ON c.customer_id = r.customer_id
JOIN vehicle v ON v.vehicle_id = r.vehicle_id
LEFT JOIN staff d ON d.staff_id = r.driver_id;

CREATE OR REPLACE VIEW vw_rental_summary_by_vehicle AS
SELECT v.vehicle_id, v.plate_no, v.vehicle_type,
       COUNT(r.rental_id) AS rental_count,
       COALESCE(SUM(r.rental_rate),0) AS total_rental_value,
       SUM(CASE WHEN r.rental_status = 'ACTIVE' THEN 1 ELSE 0 END) AS active_rentals
FROM vehicle v
LEFT JOIN rental r ON r.vehicle_id = v.vehicle_id
GROUP BY v.vehicle_id, v.plate_no, v.vehicle_type;

CREATE OR REPLACE VIEW vw_rental_status_summary AS
SELECT rental_status, payment_status,
       COUNT(*) AS rental_count, COALESCE(SUM(rental_rate),0) AS total_rental_value
FROM rental
GROUP BY rental_status, payment_status;

CREATE OR REPLACE VIEW vw_incident_register AS
SELECT i.incident_id, i.vehicle_id, v.plate_no, i.trip_id, i.rental_id,
       i.reported_by, s.full_name AS reported_by_name, i.incident_date,
       i.incident_type, i.severity, i.injuries, i.fatalities,
       i.damage_cost, i.description, i.incident_status, i.resolved_date
FROM incident i
JOIN vehicle v ON v.vehicle_id = i.vehicle_id
LEFT JOIN staff s ON s.staff_id = i.reported_by;

CREATE OR REPLACE VIEW vw_incident_summary_by_vehicle AS
SELECT v.vehicle_id, v.plate_no,
       COUNT(i.incident_id) AS incident_count,
       COALESCE(SUM(i.damage_cost),0) AS total_damage_cost,
       SUM(CASE WHEN i.incident_status IN ('OPEN','UNDER_REVIEW') THEN 1 ELSE 0 END) AS open_incidents
FROM vehicle v
LEFT JOIN incident i ON i.vehicle_id = v.vehicle_id
GROUP BY v.vehicle_id, v.plate_no;

CREATE OR REPLACE VIEW vw_audit_log_register AS
SELECT al.log_id, al.table_name, al.record_id, al.action AS action_taken,
       al.old_value, al.new_value, al.changed_by, al.changed_at
FROM audit_log al;

-- Dashboard and analysis views ---------------------------------------------

CREATE OR REPLACE VIEW vw_financial_summary_by_payment_method AS
SELECT p.payment_method,
       COUNT(*) AS payment_count,
       SUM(CASE WHEN p.payment_status = 'VERIFIED' THEN 1 ELSE 0 END) AS verified_payments,
       COALESCE(SUM(CASE WHEN p.payment_status = 'VERIFIED' THEN p.amount_paid ELSE 0 END),0) AS verified_revenue,
       COALESCE(SUM(CASE WHEN p.payment_status <> 'VERIFIED' THEN p.amount_paid ELSE 0 END),0) AS pending_amount
FROM payment p
GROUP BY p.payment_method;

CREATE OR REPLACE VIEW vw_financial_summary_by_vehicle_type AS
SELECT v.vehicle_type,
       COUNT(DISTINCT t.trip_id) AS trip_count,
       COUNT(DISTINCT p.payment_id) AS payment_count,
       COALESCE(SUM(CASE WHEN p.payment_status = 'VERIFIED' THEN p.amount_paid ELSE 0 END),0) AS verified_revenue
FROM vehicle v
LEFT JOIN crew_shift cs ON cs.vehicle_id = v.vehicle_id
LEFT JOIN trip t ON t.crew_shift_id = cs.crew_shift_id
LEFT JOIN passenger_trip pt ON pt.trip_id = t.trip_id
LEFT JOIN payment p ON p.passenger_trip_id = pt.passenger_trip_id
GROUP BY v.vehicle_type;

CREATE OR REPLACE VIEW vw_operational_dashboard AS
SELECT
  (SELECT COUNT(*) FROM staff) AS total_staff,
  (SELECT COUNT(*) FROM system_user) AS total_system_users,
  (SELECT COUNT(*) FROM customer) AS total_customers,
  (SELECT COUNT(*) FROM vehicle) AS total_vehicles,
  (SELECT COUNT(*) FROM crew_shift) AS total_shifts,
  (SELECT COUNT(*) FROM trip) AS total_trips,
  (SELECT COUNT(*) FROM passenger_trip) AS total_passenger_trips,
  (SELECT COUNT(*) FROM rental) AS total_rentals,
  (SELECT COUNT(*) FROM trip WHERE status = 'IN_PROGRESS') AS active_trips,
  (SELECT COUNT(*) FROM rental WHERE rental_status = 'ACTIVE') AS active_rentals;

CREATE OR REPLACE VIEW vw_compliance_dashboard AS
SELECT
  (SELECT COUNT(*) FROM vw_vehicle_compliance_flags WHERE insurance_status = 'EXPIRED') AS expired_insurance,
  (SELECT COUNT(*) FROM vw_vehicle_compliance_flags WHERE inspection_status = 'OVERDUE') AS overdue_inspection,
  (SELECT COUNT(*) FROM vw_vehicle_compliance_flags WHERE service_status = 'OVERDUE') AS overdue_service,
  (SELECT COUNT(*) FROM vw_driver_register WHERE permit_status = 'EXPIRED') AS expired_driver_permits,
  (SELECT COUNT(*) FROM vw_crew_shift_capacity_check WHERE capacity_status = 'INVALID') AS invalid_shift_vehicles,
  (SELECT COUNT(*) FROM incident WHERE incident_status IN ('OPEN','UNDER_REVIEW')) AS open_incidents;

CREATE OR REPLACE VIEW vw_data_quality_issues AS
SELECT 'PAYMENT_VERIFIED_WITHOUT_TOKEN' AS issue_type, p.payment_id AS record_id
FROM payment p
WHERE p.payment_status = 'VERIFIED'
  AND NOT EXISTS (SELECT 1 FROM payment_token t WHERE t.payment_id = p.payment_id)
UNION ALL
SELECT 'TRIP_BOARDING_MISMATCH', t.trip_id
FROM trip t
WHERE t.passengers_boarded <> (
  SELECT COUNT(*) FROM passenger_trip p
  WHERE p.trip_id = t.trip_id AND p.passenger_status IN ('BOARDED','COMPLETED')
)
UNION ALL
SELECT 'ENTITLEMENT_ZERO_REVENUE', ce.entitlement_id
FROM crew_entitlement ce WHERE ce.gross_revenue = 0
UNION ALL
SELECT 'DUPLICATE_USERNAME', u.username
FROM system_user u GROUP BY u.username HAVING COUNT(*) > 1
UNION ALL
SELECT 'DUPLICATE_PLATE', v.plate_no
FROM vehicle v GROUP BY v.plate_no HAVING COUNT(*) > 1
UNION ALL
SELECT 'INVALID_SHIFT_VEHICLE', cs.crew_shift_id
FROM crew_shift cs
JOIN vehicle v ON v.vehicle_id = cs.vehicle_id
WHERE v.seat_capacity <= 16
   OR v.vehicle_type NOT IN ('MINIBUS_TAXI','DUAL_PURPOSE','PSV','BUS');

-- ---------------------------------------------------------------------------
-- 17. QUICK REPORT QUERIES
-- Run any of these manually after the views have been created.
-- ---------------------------------------------------------------------------
-- SELECT * FROM vw_table_row_counts;
-- SELECT * FROM vw_stored_procedure_catalog;
-- SELECT * FROM vw_vehicle_inventory;
-- SELECT * FROM vw_vehicle_compliance_flags;
-- SELECT * FROM vw_vehicle_insurance_register;
-- SELECT * FROM vw_vehicle_inspection_register;
-- SELECT * FROM vw_vehicle_maintenance_register;
-- SELECT * FROM vw_vehicle_service_due;
-- SELECT * FROM vw_vehicle_trip_usage;
-- SELECT * FROM vw_vehicle_rental_usage;
-- SELECT * FROM vw_vehicle_utilization;
-- SELECT * FROM vw_taxi_park_directory;
-- SELECT * FROM vw_route_directory;
-- SELECT * FROM vw_route_revenue;
-- SELECT * FROM vw_staff_directory;
-- SELECT * FROM vw_operational_staff;
-- SELECT * FROM vw_management_staff;
-- SELECT * FROM vw_driver_register;
-- SELECT * FROM vw_conductor_register;
-- SELECT * FROM vw_system_user_directory;
-- SELECT * FROM vw_staff_attendance_detail;
-- SELECT * FROM vw_attendance_summary;
-- SELECT * FROM vw_crew_shift_roster;
-- SELECT * FROM vw_crew_shift_capacity_check;
-- SELECT * FROM vw_trip_schedule;
-- SELECT * FROM vw_trip_timeline;
-- SELECT * FROM vw_trip_passenger_summary;
-- SELECT * FROM vw_passenger_manifest;
-- SELECT * FROM vw_trip_revenue;
-- SELECT * FROM vw_customer_directory;
-- SELECT * FROM vw_customer_trip_history;
-- SELECT * FROM vw_payment_register;
-- SELECT * FROM vw_payment_status_summary;
-- SELECT * FROM vw_payment_verification_trail;
-- SELECT * FROM vw_payment_token_register;
-- SELECT * FROM vw_cash_acknowledgement_register;
-- SELECT * FROM vw_trip_confirmation_register;
-- SELECT * FROM vw_crew_share_rule_register;
-- SELECT * FROM vw_crew_entitlement_eligibility;
-- SELECT * FROM vw_crew_entitlement_register;
-- SELECT * FROM vw_crew_entitlement_settlement;
-- SELECT * FROM vw_crew_allocation_detail;
-- SELECT * FROM vw_daily_wage_register;
-- SELECT * FROM vw_daily_wage_summary;
-- SELECT * FROM vw_monthly_payroll_register;
-- SELECT * FROM vw_management_payroll;
-- SELECT * FROM vw_transport_allowance_register;
-- SELECT * FROM vw_staff_compensation_summary;
-- SELECT * FROM vw_rental_register;
-- SELECT * FROM vw_rental_summary_by_vehicle;
-- SELECT * FROM vw_rental_status_summary;
-- SELECT * FROM vw_vehicle_compliance;
-- SELECT * FROM vw_incident_register;
-- SELECT * FROM vw_incident_summary_by_vehicle;
-- SELECT * FROM vw_audit_log_register;
-- SELECT * FROM vw_financial_summary_by_payment_method;
-- SELECT * FROM vw_financial_summary_by_vehicle_type;
-- SELECT * FROM vw_operational_dashboard;
-- SELECT * FROM vw_compliance_dashboard;
-- SELECT * FROM vw_data_quality_issues;

-- ---------------------------------------------------------------------------
-- 18. STORED PROCEDURE CALL EXAMPLES
-- All CALL statements are commented out so this file is safe to execute.
-- Uncomment only the scenario needed on a test copy; most procedures write data.
-- ---------------------------------------------------------------------------

-- A. Record passenger payments ---------------------------------------------
-- CALL sp_record_passenger_payment('PAY-DEMO-CASH-001',1,'STF-CASH-001',5000.00,'CASH',NULL);
-- CALL sp_record_passenger_payment('PAY-DEMO-CASH-002',2,'STF-CASH-001',5000.00,'CASH',NULL);
-- CALL sp_record_passenger_payment('PAY-DEMO-CASH-003',3,'STF-CASH-001',5000.00,'CASH',NULL);
-- CALL sp_record_passenger_payment('PAY-DEMO-CASH-004',4,'STF-CASH-002',55000.00,'CASH',NULL);
-- CALL sp_record_passenger_payment('PAY-DEMO-CASH-005',5,'STF-CASH-002',10000.00,'CASH',NULL);
-- CALL sp_record_passenger_payment('PAY-DEMO-DIG-001',6,'STF-CASH-002',45000.00,'DIGITAL','TEST-PROV-DEMO-001');
-- CALL sp_record_passenger_payment('PAY-DEMO-DIG-002',7,'STF-CASH-003',14000.00,'DIGITAL','TEST-PROV-DEMO-002');
-- CALL sp_record_passenger_payment('PAY-DEMO-DIG-003',8,'STF-CASH-003',6000.00,'DIGITAL','TEST-PROV-DEMO-003');

-- B. Verify pending digital payments ---------------------------------------
-- CALL sp_verify_digital_payment('PAY-DIG-001','TEST-PROVIDER-REF-001','STF-MGR-001');
-- CALL sp_verify_digital_payment('PAY-EXT-101','TEST-PROV-101','STF-MGR-001');
-- CALL sp_verify_digital_payment('PAY-EXT-103','TEST-PROV-103','STF-MGR-001');
-- CALL sp_verify_digital_payment('PAY-EXT-105','TEST-PROV-105','STF-CASH-001');
-- CALL sp_verify_digital_payment('PAY-EXT-107','TEST-PROV-107','STF-CASH-001');
-- CALL sp_verify_digital_payment('PAY-EXT-109','TEST-PROV-109','STF-CASH-002');
-- CALL sp_verify_digital_payment('PAY-EXT-11','TEST-PROV-011','STF-CASH-002');
-- CALL sp_verify_digital_payment('PAY-DEMO-DIG-001','TEST-PROV-DEMO-001','STF-MGR-002');

-- C. Acknowledge cash payments from both crew members ----------------------
-- CALL sp_acknowledge_cash_payment('PAY-DEMO-CASH-001','STF-DRV-001');
-- CALL sp_acknowledge_cash_payment('PAY-DEMO-CASH-001','STF-CND-001');
-- CALL sp_acknowledge_cash_payment('PAY-DEMO-CASH-002','STF-DRV-001');
-- CALL sp_acknowledge_cash_payment('PAY-DEMO-CASH-002','STF-CND-001');
-- CALL sp_acknowledge_cash_payment('PAY-DEMO-CASH-003','STF-DRV-001');
-- CALL sp_acknowledge_cash_payment('PAY-DEMO-CASH-003','STF-CND-001');
-- CALL sp_acknowledge_cash_payment('PAY-DEMO-CASH-004','STF-DRV-002');
-- CALL sp_acknowledge_cash_payment('PAY-DEMO-CASH-004','STF-CND-003');

-- D. Reconcile cash payments after both acknowledgements ------------------
-- CALL sp_reconcile_cash_payment('PAY-DEMO-CASH-001','CASH-REC-DEMO-001','STF-MGR-001');
-- CALL sp_reconcile_cash_payment('PAY-DEMO-CASH-002','CASH-REC-DEMO-002','STF-MGR-001');
-- CALL sp_reconcile_cash_payment('PAY-DEMO-CASH-003','CASH-REC-DEMO-003','STF-MGR-002');
-- CALL sp_reconcile_cash_payment('PAY-DEMO-CASH-004','CASH-REC-DEMO-004','STF-MGR-002');
-- CALL sp_reconcile_cash_payment('PAY-DEMO-CASH-005','CASH-REC-DEMO-005','STF-MGR-003');

-- E. Record trip departures (requires SCHEDULED trips) ---------------------
-- CALL sp_record_trip_departure('TRIP-ENT-001','STF-DRV-001');
-- CALL sp_record_trip_departure('TRIP-DEMO-002','STF-CND-002');
-- CALL sp_record_trip_departure('TRIP-DEMO-003','STF-DRV-003');
-- CALL sp_record_trip_departure('TRIP-DEMO-004','STF-CND-004');
-- CALL sp_record_trip_departure('TRIP-DEMO-005','STF-DRV-005');

-- F. Record trip arrivals and close trips ----------------------------------
-- CALL sp_record_trip_arrival('TRIP-001','STF-DRV-001','Demo arrival; all passengers accounted for.');
-- CALL sp_record_trip_arrival('TRIP-DEMO-002','STF-CND-002','Demo arrival; no issues.');
-- CALL sp_record_trip_arrival('TRIP-DEMO-003','STF-DRV-003','Demo arrival; traffic delay.');
-- CALL sp_record_trip_arrival('TRIP-DEMO-004','STF-CND-004','Demo arrival; fuel stop.');
-- CALL sp_record_trip_arrival('TRIP-DEMO-005','STF-DRV-005','Demo arrival; completed.');

-- G. Close attendance records ----------------------------------------------
-- CALL sp_close_attendance(4,'2026-11-02 18:10:00',45);
-- CALL sp_close_attendance(5,'2026-11-02 18:15:00',40);
-- CALL sp_close_attendance(6,'2026-11-02 18:20:00',30);
-- CALL sp_close_attendance(7,'2026-11-02 18:25:00',35);
-- CALL sp_close_attendance(8,'2026-11-02 18:30:00',50);
-- CALL sp_close_attendance(50,'2026-11-02 17:30:00',60);

-- H. Generate entitlements (requires unused shift/trip/rule combinations) --
-- CALL sp_generate_crew_entitlement('ENT-DEMO-001','SHIFT-002','TRIP-ENT-002','SHARE-001');
-- CALL sp_generate_crew_entitlement('ENT-DEMO-002','SHIFT-003','TRIP-ENT-003','SHARE-001');
-- CALL sp_generate_crew_entitlement('ENT-DEMO-003','SHIFT-004','TRIP-ENT-004','SHARE-002');
-- CALL sp_generate_crew_entitlement('ENT-DEMO-004','SHIFT-005','TRIP-ENT-005','SHARE-002');
-- CALL sp_generate_crew_entitlement('ENT-DEMO-005','SHIFT-006','TRIP-ENT-006','SHARE-001');
-- CALL sp_generate_crew_entitlement('ENT-DEMO-006','SHIFT-007','TRIP-ENT-007','SHARE-001');

-- I. Allocate verified crew revenue ----------------------------------------
-- CALL sp_allocate_crew_revenue('ENT-002');
-- CALL sp_allocate_crew_revenue('ENT-003');
-- CALL sp_allocate_crew_revenue('ENT-004');
-- CALL sp_allocate_crew_revenue('ENT-005');
-- CALL sp_allocate_crew_revenue('ENT-006');
-- CALL sp_allocate_crew_revenue('ENT-007');
-- CALL sp_allocate_crew_revenue('ENT-008');
-- CALL sp_allocate_crew_revenue('ENT-009');
-- CALL sp_allocate_crew_revenue('ENT-010');
-- CALL sp_allocate_crew_revenue('ENT-011');
-- CALL sp_allocate_crew_revenue('ENT-012');
-- CALL sp_allocate_crew_revenue('ENT-013');

-- J. Record daily wages -----------------------------------------------------
-- CALL sp_record_daily_wage('STF-DRV-001','2026-12-01','SHIFT-001',85000.00,'STF-MGR-001');
-- CALL sp_record_daily_wage('STF-CND-001','2026-12-01','SHIFT-001',65000.00,'STF-MGR-001');
-- CALL sp_record_daily_wage('STF-DRV-002','2026-12-01','SHIFT-002',85000.00,'STF-MGR-001');
-- CALL sp_record_daily_wage('STF-CND-002','2026-12-01','SHIFT-002',65000.00,'STF-MGR-001');
-- CALL sp_record_daily_wage('STF-DRV-003','2026-12-02','SHIFT-003',85000.00,'STF-MGR-002');
-- CALL sp_record_daily_wage('STF-CND-003','2026-12-02','SHIFT-003',65000.00,'STF-MGR-002');
-- CALL sp_record_daily_wage('STF-DRV-004','2026-12-02','SHIFT-004',85000.00,'STF-MGR-002');
-- CALL sp_record_daily_wage('STF-CND-004','2026-12-02','SHIFT-004',65000.00,'STF-MGR-002');

-- K. Process monthly payroll for management -------------------------------
-- CALL sp_process_monthly_payroll('STF-HR-001','2026-12-01',1800000.00,150000.00,'STF-MGR-001');
-- CALL sp_process_monthly_payroll('STF-MGR-001','2026-12-01',2500000.00,250000.00,'STF-MGR-001');
-- CALL sp_process_monthly_payroll('STF-CASH-001','2026-12-01',1400000.00,100000.00,'STF-MGR-001');
-- CALL sp_process_monthly_payroll('STF-HR-002','2026-12-01',1750000.00,140000.00,'STF-MGR-002');
-- CALL sp_process_monthly_payroll('STF-MGR-002','2026-12-01',2400000.00,200000.00,'STF-MGR-002');
-- CALL sp_process_monthly_payroll('STF-CASH-002','2026-12-01',1350000.00,90000.00,'STF-MGR-002');

-- L. Generate management transport allowances -----------------------------
-- CALL sp_generate_management_transport_allowance(50);
-- CALL sp_generate_management_transport_allowance(51);
-- CALL sp_generate_management_transport_allowance(52);
-- CALL sp_generate_management_transport_allowance(60);
-- CALL sp_generate_management_transport_allowance(61);
-- CALL sp_generate_management_transport_allowance(62);

-- ---------------------------------------------------------------------------
-- Note: sample entitlement trips must be operated, boarded, paid and
--       completed before allocation. Do not allocate until verified revenue
--       exists. All IDs and amounts above are fictional test values.
-- ---------------------------------------------------------------------------
rified passenger revenue exists.

