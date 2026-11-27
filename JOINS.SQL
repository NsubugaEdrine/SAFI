USE safi_transport_db;

SELECT s.staff_id, s.full_name, s.role, d.permit_no, d.licence_class, d.permit_expiry
FROM staff s
INNER JOIN driver d ON d.staff_id = s.staff_id;

SELECT s.staff_id, s.full_name, s.role, c.badge_no
FROM staff s
INNER JOIN conductor c ON c.staff_id = s.staff_id;

SELECT r.route_id, r.route_name, op.park_name AS origin_park,
       dp.park_name AS destination_park, r.distance_km, r.standard_fare
FROM route r
INNER JOIN taxi_park op ON op.park_id = r.origin_park_id
INNER JOIN taxi_park dp ON dp.park_id = r.destination_park_id;

SELECT cs.crew_shift_id, cs.shift_start, cs.shift_end, v.plate_no,
       sd.full_name AS driver_name, sc.full_name AS conductor_name, cs.status
FROM crew_shift cs
INNER JOIN vehicle v ON v.vehicle_id = cs.vehicle_id
INNER JOIN staff sd ON sd.staff_id = cs.driver_id
INNER JOIN staff sc ON sc.staff_id = cs.conductor_id;

SELECT t.trip_id, t.trip_type, t.status, cs.crew_shift_id, v.plate_no,
       r.route_name, t.departure_time, t.arrival_time, t.passengers_boarded
FROM trip t
INNER JOIN crew_shift cs ON cs.crew_shift_id = t.crew_shift_id
INNER JOIN vehicle v ON v.vehicle_id = cs.vehicle_id
INNER JOIN route r ON r.route_id = t.route_id;

SELECT t.trip_id, cu.full_name AS passenger, pt.fare_amount, pt.passenger_status,
       p.payment_id, p.payment_method, p.payment_status, p.amount_paid
FROM trip t
INNER JOIN passenger_trip pt ON pt.trip_id = t.trip_id
INNER JOIN customer cu ON cu.customer_id = pt.customer_id
LEFT JOIN payment p ON p.passenger_trip_id = pt.passenger_trip_id;

SELECT p.payment_id, p.payment_method, p.payment_status, p.amount_paid,
       pt.token_value, pt.verification_status,
       ack.staff_id AS acknowledged_by, ack.acknowledgement_type
FROM payment p
LEFT JOIN payment_token pt ON pt.payment_id = p.payment_id
LEFT JOIN payment_acknowledgement ack ON ack.payment_id = p.payment_id;

SELECT ce.entitlement_id, ce.status, cs.crew_shift_id,
       sd.full_name AS driver_name, sc.full_name AS conductor_name,
       ce.driver_minutes, ce.conductor_minutes, ce.gross_revenue,
       csr.driver_percentage, csr.conductor_percentage,
       ca.staff_id AS allocated_staff, ca.allocated_amount, ca.payout_status
FROM crew_entitlement ce
INNER JOIN crew_shift cs ON cs.crew_shift_id = ce.crew_shift_id
INNER JOIN staff sd ON sd.staff_id = cs.driver_id
INNER JOIN staff sc ON sc.staff_id = cs.conductor_id
INNER JOIN crew_share_rule csr ON csr.rule_id = ce.rule_id
LEFT JOIN crew_entitlement_allocation ca ON ca.entitlement_id = ce.entitlement_id;

SELECT a.attendance_id, s.full_name, s.role, a.crew_shift_id,
       a.clock_in, a.clock_out, a.break_minutes, a.qualifying_minutes,
       a.attendance_status
FROM staff_attendance a
INNER JOIN staff s ON s.staff_id = a.staff_id
LEFT JOIN crew_shift cs ON cs.crew_shift_id = a.crew_shift_id;

SELECT mp.payroll_id, mp.staff_id, s.full_name, mp.payroll_month,
       mp.basic_salary, mp.deductions, mp.net_salary,
       COALESCE(ta.allowance_total, 0) AS transport_allowance,
       mp.net_salary + COALESCE(ta.allowance_total, 0) AS total_payable
FROM monthly_payroll mp
INNER JOIN staff s ON s.staff_id = mp.staff_id
LEFT JOIN (
    SELECT staff_id, DATE_FORMAT(allowance_date, '%Y-%m-01') AS allowance_month,
           SUM(amount) AS allowance_total
    FROM transport_allowance
    WHERE payment_status <> 'CANCELLED'
    GROUP BY staff_id, DATE_FORMAT(allowance_date, '%Y-%m-01')
) ta ON ta.staff_id = mp.staff_id
    AND ta.allowance_month = DATE_FORMAT(mp.payroll_month, '%Y-%m-01');

SELECT ren.rental_id, c.full_name AS customer, v.plate_no,
       s.full_name AS assigned_driver, ren.rental_mode, ren.pickup_time,
       ren.expected_return, ren.actual_return, ren.rental_rate,
       ren.payment_status, ren.rental_status
FROM rental ren
INNER JOIN customer c ON c.customer_id = ren.customer_id
INNER JOIN vehicle v ON v.vehicle_id = ren.vehicle_id
LEFT JOIN driver d ON d.staff_id = ren.driver_id
LEFT JOIN staff s ON s.staff_id = d.staff_id;

SELECT i.incident_id, i.incident_type, i.severity, v.plate_no,
       i.trip_id, i.rental_id, s.full_name AS reported_by,
       i.injuries, i.fatalities, i.damage_cost, i.incident_status
FROM incident i
INNER JOIN vehicle v ON v.vehicle_id = i.vehicle_id
INNER JOIN staff s ON s.staff_id = i.reported_by
LEFT JOIN trip t ON t.trip_id = i.trip_id
LEFT JOIN rental ren ON ren.rental_id = i.rental_id;

SELECT v.vehicle_id, v.plate_no, v.status,
       MAX(ip.expiry_date) AS latest_insurance_expiry,
       MAX(insp.next_due_date) AS next_inspection_due,
       MAX(mr.next_service_date) AS next_service_date
FROM vehicle v
LEFT JOIN insurance_policy ip ON ip.vehicle_id = v.vehicle_id AND ip.policy_status = 'ACTIVE'
LEFT JOIN inspection insp ON insp.vehicle_id = v.vehicle_id
LEFT JOIN maintenance_record mr ON mr.vehicle_id = v.vehicle_id
GROUP BY v.vehicle_id, v.plate_no, v.status;

SELECT t.trip_id, t.trip_type, t.status,
       COUNT(DISTINCT pt.passenger_trip_id) AS passenger_count,
       COALESCE(SUM(CASE WHEN p.payment_status = 'VERIFIED' THEN p.amount_paid ELSE 0 END), 0) AS verified_revenue,
       COALESCE(SUM(CASE WHEN p.payment_method = 'CASH' AND p.payment_status = 'RECORDED' THEN p.amount_paid ELSE 0 END), 0) AS cash_awaiting_reconciliation,
       COALESCE(SUM(CASE WHEN p.payment_method = 'DIGITAL' AND p.payment_status = 'PENDING' THEN p.amount_paid ELSE 0 END), 0) AS digital_pending
FROM trip t
LEFT JOIN passenger_trip pt ON pt.trip_id = t.trip_id
LEFT JOIN payment p ON p.passenger_trip_id = pt.passenger_trip_id
GROUP BY t.trip_id, t.trip_type, t.status;
