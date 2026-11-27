USE safi_transport_db;

-- ---------------------------------------------------------------------------
-- 16. USEFUL TEST / REPORT QUERIES
-- Run these manually after the script has completed.
-- ---------------------------------------------------------------------------
-- A. List registered vehicles and capacities:
-- SELECT vehicle_id, plate_no, seat_capacity, vehicle_type, status FROM vehicle;

-- B. View passenger payments and their verification states:
-- SELECT * FROM payment ORDER BY payment_date DESC;

-- C. View trip revenue reconciliation:
-- SELECT * FROM vw_trip_revenue;

-- D. Check crew entitlement eligibility:
-- SELECT * FROM vw_crew_entitlement_eligibility;

-- E. View management payroll plus transport allowances:
-- SELECT * FROM vw_management_payroll;

-- F. View vehicle insurance / inspection / service dates:
-- SELECT * FROM vw_vehicle_compliance;

-- G. Verify the sample digital payment after receiving a genuine provider
--    confirmation (use a test reference only in a test environment):
-- CALL sp_verify_digital_payment('PAY-DIG-001','TEST-PROVIDER-REF-001','STF-MGR-001');

-- H. Example entitlement generation after the entitlement trip is completed:
-- CALL sp_generate_crew_entitlement('ENT-001','SHIFT-001','TRIP-ENT-001','SHARE-001');
-- CALL sp_allocate_crew_revenue('ENT-001');


-- Note: the sample entitlement trip must first be operated, boarded, paid,
--       and completed; do not allocate until verified passenger revenue exists.

