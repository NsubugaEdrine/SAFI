USE safi_transport_db;

-- ---------------------------------------------------------------------------
-- SECURITY AND PRIVILEGES
-- MySQL accounts below mirror the system_user.system_role enum:
--   ADMIN, MANAGER, HR, FLEET_OFFICER, CASHIER, DRIVER, CONDUCTOR, READ_ONLY
-- Password hashes in system_user.password_hash are visible only to ADMIN.
-- Replace every CHANGE_ME_* password before using this on a real deployment.
-- ---------------------------------------------------------------------------

CREATE USER IF NOT EXISTS 'safi_admin'@'localhost' IDENTIFIED BY 'adminpass';
CREATE USER IF NOT EXISTS 'safi_manager'@'localhost' IDENTIFIED BY 'managerpass';
CREATE USER IF NOT EXISTS 'safi_hr'@'localhost' IDENTIFIED BY 'hrpass';
CREATE USER IF NOT EXISTS 'safi_fleet_officer'@'localhost' IDENTIFIED BY 'fleetpass';
CREATE USER IF NOT EXISTS 'safi_cashier'@'localhost' IDENTIFIED BY 'cashierpass';
CREATE USER IF NOT EXISTS 'safi_driver'@'localhost' IDENTIFIED BY 'driverpass';
CREATE USER IF NOT EXISTS 'safi_conductor'@'localhost' IDENTIFIED BY 'conductorpass';
CREATE USER IF NOT EXISTS 'safi_read_only'@'localhost' IDENTIFIED BY 'readonlypass';

-- Legacy spelling kept commented for databases created from the earlier file.
-- CREATE USER IF NOT EXISTS 'safi_readonly'@'localhost' IDENTIFIED BY 'CHANGE_ME_READONLY_PASSWORD';

-- ---------------------------------------------------------------------------
-- ADMIN: full control, including system_user.password_hash
-- ---------------------------------------------------------------------------
GRANT ALL PRIVILEGES ON safi_transport_db.* TO 'safi_admin'@'localhost' WITH GRANT OPTION;

-- ---------------------------------------------------------------------------
-- MANAGER: broad operational access, but no password_hash access
-- ---------------------------------------------------------------------------
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.staff TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.driver TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.conductor TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.customer TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.vehicle TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.taxi_park TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.route TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.crew_shift TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.staff_attendance TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.trip TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.passenger_trip TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.payment TO 'safi_manager'@'localhost';
GRANT SELECT ON safi_transport_db.payment_token TO 'safi_manager'@'localhost';
GRANT SELECT ON safi_transport_db.payment_acknowledgement TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.trip_confirmation TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.crew_share_rule TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.crew_entitlement TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.crew_entitlement_allocation TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.daily_wage TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.monthly_payroll TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.transport_allowance TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.rental TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.maintenance_record TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.insurance_policy TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.inspection TO 'safi_manager'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.incident TO 'safi_manager'@'localhost';
GRANT SELECT ON safi_transport_db.audit_log TO 'safi_manager'@'localhost';
GRANT EXECUTE ON safi_transport_db.* TO 'safi_manager'@'localhost';
GRANT SELECT (user_id, staff_id, username, system_role, account_status, last_login_at, created_at) ON safi_transport_db.system_user TO 'safi_manager'@'localhost';
GRANT UPDATE (account_status, last_login_at) ON safi_transport_db.system_user TO 'safi_manager'@'localhost';

-- ---------------------------------------------------------------------------
-- HR: staff, attendance, wages, payroll, allowances and account directory
-- ---------------------------------------------------------------------------
GRANT SELECT ON safi_transport_db.staff TO 'safi_hr'@'localhost';
GRANT SELECT, UPDATE ON safi_transport_db.staff_attendance TO 'safi_hr'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.daily_wage TO 'safi_hr'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.monthly_payroll TO 'safi_hr'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.transport_allowance TO 'safi_hr'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_close_attendance TO 'safi_hr'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_daily_wage TO 'safi_hr'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_process_monthly_payroll TO 'safi_hr'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_generate_management_transport_allowance TO 'safi_hr'@'localhost';
GRANT SELECT (user_id, staff_id, username, system_role, account_status, last_login_at, created_at) ON safi_transport_db.system_user TO 'safi_hr'@'localhost';

-- ---------------------------------------------------------------------------
-- FLEET_OFFICER: fleet, parks, routes, compliance and trip state
-- ---------------------------------------------------------------------------
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.vehicle TO 'safi_fleet_officer'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.taxi_park TO 'safi_fleet_officer'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.route TO 'safi_fleet_officer'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.maintenance_record TO 'safi_fleet_officer'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.insurance_policy TO 'safi_fleet_officer'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.inspection TO 'safi_fleet_officer'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.incident TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.crew_shift TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.trip TO 'safi_fleet_officer'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_departure TO 'safi_fleet_officer'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_arrival TO 'safi_fleet_officer'@'localhost';
GRANT SELECT (user_id, staff_id, username, system_role, account_status, last_login_at, created_at) ON safi_transport_db.system_user TO 'safi_fleet_officer'@'localhost';

-- ---------------------------------------------------------------------------
-- CASHIER: passenger fares and payments; token creation stays in procedures
-- ---------------------------------------------------------------------------
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.passenger_trip TO 'safi_cashier'@'localhost';
GRANT SELECT, INSERT ON safi_transport_db.payment TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.payment_token TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.payment_acknowledgement TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.customer TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.trip TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.route TO 'safi_cashier'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_passenger_payment TO 'safi_cashier'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_verify_digital_payment TO 'safi_cashier'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_reconcile_cash_payment TO 'safi_cashier'@'localhost';
GRANT SELECT (user_id, staff_id, username, system_role, account_status, last_login_at, created_at) ON safi_transport_db.system_user TO 'safi_cashier'@'localhost';

-- ---------------------------------------------------------------------------
-- DRIVER and CONDUCTOR: trip view, crew acknowledgements via procedures only
-- ---------------------------------------------------------------------------
GRANT SELECT ON safi_transport_db.crew_shift TO 'safi_driver'@'localhost';
GRANT SELECT ON safi_transport_db.trip TO 'safi_driver'@'localhost';
GRANT SELECT ON safi_transport_db.route TO 'safi_driver'@'localhost';
GRANT SELECT ON safi_transport_db.staff_attendance TO 'safi_driver'@'localhost';
GRANT SELECT ON safi_transport_db.payment_token TO 'safi_driver'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_acknowledge_cash_payment TO 'safi_driver'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_departure TO 'safi_driver'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_arrival TO 'safi_driver'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_close_attendance TO 'safi_driver'@'localhost';
GRANT SELECT (user_id, staff_id, username, system_role, account_status, last_login_at, created_at) ON safi_transport_db.system_user TO 'safi_driver'@'localhost';

GRANT SELECT ON safi_transport_db.crew_shift TO 'safi_conductor'@'localhost';
GRANT SELECT ON safi_transport_db.trip TO 'safi_conductor'@'localhost';
GRANT SELECT ON safi_transport_db.route TO 'safi_conductor'@'localhost';
GRANT SELECT ON safi_transport_db.staff_attendance TO 'safi_conductor'@'localhost';
GRANT SELECT ON safi_transport_db.payment_token TO 'safi_conductor'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_acknowledge_cash_payment TO 'safi_conductor'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_departure TO 'safi_conductor'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_arrival TO 'safi_conductor'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_close_attendance TO 'safi_conductor'@'localhost';
GRANT SELECT (user_id, staff_id, username, system_role, account_status, last_login_at, created_at) ON safi_transport_db.system_user TO 'safi_conductor'@'localhost';

-- ---------------------------------------------------------------------------
-- READ_ONLY: explicit table list so password_hash is never exposed
-- ---------------------------------------------------------------------------
GRANT SELECT ON safi_transport_db.staff TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.driver TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.conductor TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.customer TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vehicle TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.taxi_park TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.route TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.crew_shift TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.staff_attendance TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.trip TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.passenger_trip TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.payment TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.payment_token TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.payment_acknowledgement TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.trip_confirmation TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.crew_share_rule TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.crew_entitlement TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.crew_entitlement_allocation TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.daily_wage TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.monthly_payroll TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.transport_allowance TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.rental TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.maintenance_record TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.insurance_policy TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.inspection TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.incident TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.audit_log TO 'safi_read_only'@'localhost';
GRANT SELECT (user_id, staff_id, username, system_role, account_status, last_login_at, created_at) ON safi_transport_db.system_user TO 'safi_read_only'@'localhost';

-- ---------------------------------------------------------------------------
-- REPORTING VIEW ACCESS
-- Views are created with SQL SECURITY DEFINER, so users need SELECT on the
-- view only. Password hashes are not present in any view.
-- ---------------------------------------------------------------------------
GRANT SELECT ON safi_transport_db.vw_table_row_counts TO 'safi_manager'@'localhost';
GRANT SELECT ON safi_transport_db.vw_stored_procedure_catalog TO 'safi_manager'@'localhost';
GRANT SELECT ON safi_transport_db.vw_trip_revenue TO 'safi_manager'@'localhost';
GRANT SELECT ON safi_transport_db.vw_crew_entitlement_eligibility TO 'safi_manager'@'localhost';
GRANT SELECT ON safi_transport_db.vw_management_payroll TO 'safi_manager'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_compliance TO 'safi_manager'@'localhost';
GRANT SELECT ON safi_transport_db.vw_system_user_directory TO 'safi_manager'@'localhost';
GRANT SELECT ON safi_transport_db.vw_operational_dashboard TO 'safi_manager'@'localhost';
GRANT SELECT ON safi_transport_db.vw_compliance_dashboard TO 'safi_manager'@'localhost';
GRANT SELECT ON safi_transport_db.vw_data_quality_issues TO 'safi_manager'@'localhost';

GRANT SELECT ON safi_transport_db.vw_staff_directory TO 'safi_hr'@'localhost';
GRANT SELECT ON safi_transport_db.vw_staff_attendance_detail TO 'safi_hr'@'localhost';
GRANT SELECT ON safi_transport_db.vw_attendance_summary TO 'safi_hr'@'localhost';
GRANT SELECT ON safi_transport_db.vw_daily_wage_register TO 'safi_hr'@'localhost';
GRANT SELECT ON safi_transport_db.vw_daily_wage_summary TO 'safi_hr'@'localhost';
GRANT SELECT ON safi_transport_db.vw_monthly_payroll_register TO 'safi_hr'@'localhost';
GRANT SELECT ON safi_transport_db.vw_management_payroll TO 'safi_hr'@'localhost';
GRANT SELECT ON safi_transport_db.vw_transport_allowance_register TO 'safi_hr'@'localhost';
GRANT SELECT ON safi_transport_db.vw_staff_compensation_summary TO 'safi_hr'@'localhost';
GRANT SELECT ON safi_transport_db.vw_system_user_directory TO 'safi_hr'@'localhost';

GRANT SELECT ON safi_transport_db.vw_vehicle_inventory TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_compliance_flags TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_insurance_register TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_inspection_register TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_maintenance_register TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_service_due TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_trip_usage TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_rental_usage TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_utilization TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_taxi_park_directory TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_route_directory TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_crew_shift_roster TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_crew_shift_capacity_check TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_trip_schedule TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_trip_timeline TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_incident_register TO 'safi_fleet_officer'@'localhost';
GRANT SELECT ON safi_transport_db.vw_incident_summary_by_vehicle TO 'safi_fleet_officer'@'localhost';

GRANT SELECT ON safi_transport_db.vw_passenger_manifest TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.vw_payment_register TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.vw_payment_status_summary TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.vw_payment_verification_trail TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.vw_payment_token_register TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.vw_cash_acknowledgement_register TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.vw_trip_revenue TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.vw_route_revenue TO 'safi_cashier'@'localhost';

GRANT SELECT ON safi_transport_db.vw_trip_schedule TO 'safi_driver'@'localhost';
GRANT SELECT ON safi_transport_db.vw_crew_shift_roster TO 'safi_driver'@'localhost';
GRANT SELECT ON safi_transport_db.vw_payment_token_register TO 'safi_driver'@'localhost';
GRANT SELECT ON safi_transport_db.vw_cash_acknowledgement_register TO 'safi_driver'@'localhost';

GRANT SELECT ON safi_transport_db.vw_trip_schedule TO 'safi_conductor'@'localhost';
GRANT SELECT ON safi_transport_db.vw_crew_shift_roster TO 'safi_conductor'@'localhost';
GRANT SELECT ON safi_transport_db.vw_payment_token_register TO 'safi_conductor'@'localhost';
GRANT SELECT ON safi_transport_db.vw_cash_acknowledgement_register TO 'safi_conductor'@'localhost';

GRANT SELECT ON safi_transport_db.vw_table_row_counts TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_stored_procedure_catalog TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_inventory TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_compliance TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_compliance_flags TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_insurance_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_inspection_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_maintenance_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_service_due TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_trip_usage TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_rental_usage TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_vehicle_utilization TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_taxi_park_directory TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_route_directory TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_route_revenue TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_staff_directory TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_operational_staff TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_management_staff TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_driver_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_conductor_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_system_user_directory TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_staff_attendance_detail TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_attendance_summary TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_crew_shift_roster TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_crew_shift_capacity_check TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_trip_schedule TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_trip_timeline TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_trip_passenger_summary TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_passenger_manifest TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_trip_revenue TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_customer_directory TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_customer_trip_history TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_payment_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_payment_status_summary TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_payment_verification_trail TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_payment_token_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_cash_acknowledgement_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_trip_confirmation_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_crew_share_rule_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_crew_entitlement_eligibility TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_crew_entitlement_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_crew_entitlement_settlement TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_crew_allocation_detail TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_daily_wage_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_daily_wage_summary TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_monthly_payroll_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_management_payroll TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_transport_allowance_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_staff_compensation_summary TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_rental_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_rental_summary_by_vehicle TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_rental_status_summary TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_incident_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_incident_summary_by_vehicle TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_audit_log_register TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_financial_summary_by_payment_method TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_financial_summary_by_vehicle_type TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_operational_dashboard TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_compliance_dashboard TO 'safi_read_only'@'localhost';
GRANT SELECT ON safi_transport_db.vw_data_quality_issues TO 'safi_read_only'@'localhost';

-- =====================================================================
-- PART 6. ROLE-BASED ACCESS (mirrors system_user.system_role)
-- =====================================================================
-- Roles are the canonical grouping; direct grants above are retained for
-- compatibility with the earlier version of this file.
CREATE ROLE IF NOT EXISTS 'r_safi_admin', 'r_safi_manager', 'r_safi_hr',
                          'r_safi_fleet_officer', 'r_safi_cashier',
                          'r_safi_driver', 'r_safi_conductor', 'r_safi_read_only';

GRANT ALL PRIVILEGES ON safi_transport_db.* TO 'r_safi_admin' WITH GRANT OPTION;

GRANT SELECT, INSERT, UPDATE ON safi_transport_db.staff TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.driver TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.conductor TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.customer TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.vehicle TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.taxi_park TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.route TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.crew_shift TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.staff_attendance TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.trip TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.passenger_trip TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.payment TO 'r_safi_manager';
GRANT SELECT ON safi_transport_db.payment_token TO 'r_safi_manager';
GRANT SELECT ON safi_transport_db.payment_acknowledgement TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.trip_confirmation TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.crew_share_rule TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.crew_entitlement TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.crew_entitlement_allocation TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.daily_wage TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.monthly_payroll TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.transport_allowance TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.rental TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.maintenance_record TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.insurance_policy TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.inspection TO 'r_safi_manager';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.incident TO 'r_safi_manager';
GRANT SELECT ON safi_transport_db.audit_log TO 'r_safi_manager';
GRANT EXECUTE ON safi_transport_db.* TO 'r_safi_manager';
GRANT SELECT (user_id, staff_id, username, system_role, account_status, last_login_at, created_at) ON safi_transport_db.system_user TO 'r_safi_manager';
GRANT UPDATE (account_status, last_login_at) ON safi_transport_db.system_user TO 'r_safi_manager';

GRANT SELECT ON safi_transport_db.staff TO 'r_safi_hr';
GRANT SELECT, UPDATE ON safi_transport_db.staff_attendance TO 'r_safi_hr';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.daily_wage TO 'r_safi_hr';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.monthly_payroll TO 'r_safi_hr';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.transport_allowance TO 'r_safi_hr';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_close_attendance TO 'r_safi_hr';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_daily_wage TO 'r_safi_hr';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_process_monthly_payroll TO 'r_safi_hr';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_generate_management_transport_allowance TO 'r_safi_hr';
GRANT SELECT (user_id, staff_id, username, system_role, account_status, last_login_at, created_at) ON safi_transport_db.system_user TO 'r_safi_hr';

GRANT SELECT, INSERT, UPDATE ON safi_transport_db.vehicle TO 'r_safi_fleet_officer';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.taxi_park TO 'r_safi_fleet_officer';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.route TO 'r_safi_fleet_officer';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.maintenance_record TO 'r_safi_fleet_officer';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.insurance_policy TO 'r_safi_fleet_officer';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.inspection TO 'r_safi_fleet_officer';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.incident TO 'r_safi_fleet_officer';
GRANT SELECT ON safi_transport_db.crew_shift TO 'r_safi_fleet_officer';
GRANT SELECT ON safi_transport_db.trip TO 'r_safi_fleet_officer';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_departure TO 'r_safi_fleet_officer';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_arrival TO 'r_safi_fleet_officer';
GRANT SELECT (user_id, staff_id, username, system_role, account_status, last_login_at, created_at) ON safi_transport_db.system_user TO 'r_safi_fleet_officer';

GRANT SELECT, INSERT, UPDATE ON safi_transport_db.passenger_trip TO 'r_safi_cashier';
GRANT SELECT ON safi_transport_db.payment TO 'r_safi_cashier';
GRANT SELECT ON safi_transport_db.payment_token TO 'r_safi_cashier';
GRANT SELECT ON safi_transport_db.payment_acknowledgement TO 'r_safi_cashier';
GRANT SELECT ON safi_transport_db.customer TO 'r_safi_cashier';
GRANT SELECT ON safi_transport_db.trip TO 'r_safi_cashier';
GRANT SELECT ON safi_transport_db.route TO 'r_safi_cashier';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_passenger_payment TO 'r_safi_cashier';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_verify_digital_payment TO 'r_safi_cashier';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_reconcile_cash_payment TO 'r_safi_cashier';
GRANT SELECT (user_id, staff_id, username, system_role, account_status, last_login_at, created_at) ON safi_transport_db.system_user TO 'r_safi_cashier';

GRANT SELECT ON safi_transport_db.crew_shift TO 'r_safi_driver';
GRANT SELECT ON safi_transport_db.trip TO 'r_safi_driver';
GRANT SELECT ON safi_transport_db.route TO 'r_safi_driver';
GRANT SELECT ON safi_transport_db.staff_attendance TO 'r_safi_driver';
GRANT SELECT ON safi_transport_db.payment_token TO 'r_safi_driver';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_acknowledge_cash_payment TO 'r_safi_driver';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_departure TO 'r_safi_driver';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_arrival TO 'r_safi_driver';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_close_attendance TO 'r_safi_driver';
GRANT SELECT (user_id, staff_id, username, system_role, account_status, last_login_at, created_at) ON safi_transport_db.system_user TO 'r_safi_driver';

GRANT SELECT ON safi_transport_db.crew_shift TO 'r_safi_conductor';
GRANT SELECT ON safi_transport_db.trip TO 'r_safi_conductor';
GRANT SELECT ON safi_transport_db.route TO 'r_safi_conductor';
GRANT SELECT ON safi_transport_db.staff_attendance TO 'r_safi_conductor';
GRANT SELECT ON safi_transport_db.payment_token TO 'r_safi_conductor';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_acknowledge_cash_payment TO 'r_safi_conductor';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_departure TO 'r_safi_conductor';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_arrival TO 'r_safi_conductor';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_close_attendance TO 'r_safi_conductor';
GRANT SELECT (user_id, staff_id, username, system_role, account_status, last_login_at, created_at) ON safi_transport_db.system_user TO 'r_safi_conductor';

GRANT SELECT ON safi_transport_db.staff TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.driver TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.conductor TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.customer TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.vehicle TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.taxi_park TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.route TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.crew_shift TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.staff_attendance TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.trip TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.passenger_trip TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.payment TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.payment_token TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.payment_acknowledgement TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.trip_confirmation TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.crew_share_rule TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.crew_entitlement TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.crew_entitlement_allocation TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.daily_wage TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.monthly_payroll TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.transport_allowance TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.rental TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.maintenance_record TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.insurance_policy TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.inspection TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.incident TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.audit_log TO 'r_safi_read_only';
GRANT SELECT (user_id, staff_id, username, system_role, account_status, last_login_at, created_at) ON safi_transport_db.system_user TO 'r_safi_read_only';

GRANT 'r_safi_admin' TO 'safi_admin'@'localhost';
GRANT 'r_safi_manager' TO 'safi_manager'@'localhost';
GRANT 'r_safi_hr' TO 'safi_hr'@'localhost';
GRANT 'r_safi_fleet_officer' TO 'safi_fleet_officer'@'localhost';
GRANT 'r_safi_cashier' TO 'safi_cashier'@'localhost';
GRANT 'r_safi_driver' TO 'safi_driver'@'localhost';
GRANT 'r_safi_conductor' TO 'safi_conductor'@'localhost';
GRANT 'r_safi_read_only' TO 'safi_read_only'@'localhost';
SET DEFAULT ROLE ALL TO 'safi_admin'@'localhost', 'safi_manager'@'localhost',
    'safi_hr'@'localhost', 'safi_fleet_officer'@'localhost',
    'safi_cashier'@'localhost', 'safi_driver'@'localhost',
    'safi_conductor'@'localhost', 'safi_read_only'@'localhost';

-- =====================================================================
-- PART 7. VIEWS: SHOW ONLY WHAT A USER NEEDS
-- =====================================================================
-- Users receive SELECT on the view, never on sensitive base columns.

CREATE OR REPLACE SQL SECURITY DEFINER VIEW v_sec_staff_public_directory AS
SELECT staff_id, full_name, role, employee_category, status
FROM staff;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW v_sec_active_driver_register AS
SELECT s.staff_id, s.full_name, d.permit_no, d.licence_class, d.permit_expiry
FROM staff s JOIN driver d ON d.staff_id = s.staff_id
WHERE s.status = 'ACTIVE';

CREATE OR REPLACE SQL SECURITY DEFINER VIEW v_sec_payment_totals_by_trip AS
SELECT pt.trip_id,
       COUNT(DISTINCT pt.passenger_trip_id) AS passenger_count,
       COALESCE(SUM(CASE WHEN p.payment_status = 'VERIFIED' THEN p.amount_paid ELSE 0 END),0) AS verified_revenue,
       COALESCE(SUM(CASE WHEN p.payment_status <> 'VERIFIED' THEN p.amount_paid ELSE 0 END),0) AS pending_amount
FROM passenger_trip pt
LEFT JOIN payment p ON p.passenger_trip_id = pt.passenger_trip_id
GROUP BY pt.trip_id;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW v_sec_system_user_directory AS
SELECT user_id, staff_id, username, system_role, account_status, last_login_at, created_at
FROM system_user;

GRANT SELECT ON safi_transport_db.v_sec_staff_public_directory TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.v_sec_active_driver_register TO 'r_safi_read_only';
GRANT SELECT ON safi_transport_db.v_sec_payment_totals_by_trip TO 'r_safi_cashier';
GRANT SELECT ON safi_transport_db.v_sec_system_user_directory TO 'r_safi_manager';
GRANT SELECT ON safi_transport_db.v_sec_system_user_directory TO 'r_safi_hr';
GRANT SELECT ON safi_transport_db.v_sec_system_user_directory TO 'r_safi_read_only';

-- [TERMINAL 2 as safi_read_only]
--    mysql> SELECT * FROM safi_transport_db.v_sec_staff_public_directory;  -- works
--    mysql> SELECT phone, email FROM safi_transport_db.staff;              -- denied
-- A view runs with its DEFINER's privileges (default SQL SECURITY DEFINER).
-- SHOW CREATE VIEW v_sec_staff_public_directory\G

-- =====================================================================
-- PART 8. STORED PROCEDURES: DEFINER vs INVOKER
-- =====================================================================
-- The cashier has no direct INSERT on payment; the trusted DEFINER
-- procedure validates the amount and records the real DB user.

REVOKE INSERT ON safi_transport_db.payment FROM 'safi_cashier'@'localhost';

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_secure_record_payment$$
CREATE PROCEDURE sp_secure_record_payment(
    IN p_passenger_trip_id BIGINT,
    IN p_amount DECIMAL(12,2),
    IN p_recorded_by_staff_id VARCHAR(30)
)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_fare DECIMAL(12,2);
    IF p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Amount must be greater than zero';
    END IF;
    SELECT fare_amount INTO v_fare FROM passenger_trip
      WHERE passenger_trip_id = p_passenger_trip_id;
    IF v_fare IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No passenger trip with that ID';
    END IF;
    IF p_amount <> v_fare THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Amount must equal the recorded fare';
    END IF;
    INSERT INTO payment(passenger_trip_id, recorded_by, amount_paid,
                        payment_method, payment_status, notes)
    VALUES(p_passenger_trip_id, p_recorded_by_staff_id, p_amount,
           'CASH', 'RECORDED', CONCAT('Recorded via secure procedure by ', USER()));
END$$

DROP PROCEDURE IF EXISTS sp_secure_record_payment_invoker$$
CREATE PROCEDURE sp_secure_record_payment_invoker(
    IN p_passenger_trip_id BIGINT,
    IN p_amount DECIMAL(12,2),
    IN p_recorded_by_staff_id VARCHAR(30)
)
SQL SECURITY INVOKER
BEGIN
    INSERT INTO payment(passenger_trip_id, recorded_by, amount_paid,
                        payment_method, payment_status, notes)
    VALUES(p_passenger_trip_id, p_recorded_by_staff_id, p_amount,
           'CASH', 'RECORDED', CONCAT('Invoker demo by ', USER()));
END$$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_secure_record_payment TO 'safi_cashier'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_secure_record_payment_invoker TO 'safi_cashier'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_secure_record_payment TO 'r_safi_cashier';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_secure_record_payment_invoker TO 'r_safi_cashier';

-- [TERMINAL 2 as safi_cashier]
--    CALL sp_secure_record_payment(4, -5000, 'STF-CASH-001');  -- rejected
--    CALL sp_secure_record_payment(4, 55000, 'STF-CASH-001');  -- works
--    CALL sp_secure_record_payment_invoker(4, 55000, 'STF-CASH-001');
--    ERROR 1142: INSERT command denied ... (cashier has no direct INSERT)

SELECT user AS grantee, host, routine_name, proc_priv
FROM mysql.procs_priv WHERE db = 'safi_transport_db' ORDER BY routine_name;

-- =====================================================================
-- PART 9. TRIGGERS: VALIDATION, AUDIT AND PROTECTION
-- =====================================================================
DELIMITER $$

DROP TRIGGER IF EXISTS trg_sec_payment_amount_validate$$
CREATE TRIGGER trg_sec_payment_amount_validate
BEFORE INSERT ON payment
FOR EACH ROW
BEGIN
    IF NEW.amount_paid <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment amount must be positive';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_sec_payment_amount_validate_update$$
CREATE TRIGGER trg_sec_payment_amount_validate_update
BEFORE UPDATE ON payment
FOR EACH ROW
BEGIN
    IF NEW.amount_paid <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment amount must be positive';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_sec_system_user_audit$$
CREATE TRIGGER trg_sec_system_user_audit
AFTER UPDATE ON system_user
FOR EACH ROW
BEGIN
    INSERT INTO audit_log(table_name, record_id, action, old_value, new_value, changed_by)
    VALUES('system_user', CAST(OLD.user_id AS CHAR), 'UPDATE',
      JSON_OBJECT('username', OLD.username, 'system_role', OLD.system_role,
                  'account_status', OLD.account_status, 'db_user', USER()),
      JSON_OBJECT('username', NEW.username, 'system_role', NEW.system_role,
                  'account_status', NEW.account_status, 'db_user', USER()),
      NEW.staff_id);
END$$

DROP TRIGGER IF EXISTS trg_sec_payment_no_delete$$
CREATE TRIGGER trg_sec_payment_no_delete
BEFORE DELETE ON payment
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Payments cannot be deleted. Record a correction instead.';
END$$

DROP TRIGGER IF EXISTS trg_sec_audit_no_delete$$
CREATE TRIGGER trg_sec_audit_no_delete
BEFORE DELETE ON audit_log
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Audit records cannot be deleted.';
END$$

DELIMITER ;

-- Use USER() in audit triggers, not CURRENT_USER(): inside a DEFINER
-- trigger CURRENT_USER() is the definer, USER() is the real caller.

-- [TERMINAL 1 as root]
--    UPDATE system_user SET account_status='LOCKED' WHERE user_id=5;
--    SELECT * FROM audit_log WHERE table_name='system_user' ORDER BY log_id DESC LIMIT 5;
--    DELETE FROM payment WHERE payment_id='PAY-DIG-001';  -- rejected by trigger

SHOW TRIGGERS FROM safi_transport_db;

-- =====================================================================
-- PART 10. AUDITING: MONITORING ACCESS AND CHANGES
-- =====================================================================
SHOW PROCESSLIST;

SELECT user, host, current_connections, total_connections
FROM performance_schema.accounts
WHERE user IS NOT NULL
ORDER BY total_connections DESC;

SELECT table_name, record_id, action, changed_by, changed_at
FROM safi_transport_db.audit_log
ORDER BY changed_at DESC
LIMIT 20;

-- Failed logins are logged only at verbosity 3. Enable deliberately:
-- SET GLOBAL log_error_verbosity = 3;
-- SELECT logged, data FROM performance_schema.error_log
-- WHERE data LIKE 'Access denied%' ORDER BY logged DESC LIMIT 10;

-- General query log: short tests only, it grows very fast.
-- SET GLOBAL log_output = 'TABLE';
-- SET GLOBAL general_log = 'ON';
-- SELECT event_time, user_host, LEFT(argument,80) AS statement
-- FROM mysql.general_log WHERE user_host LIKE 'safi_cashier%'
-- ORDER BY event_time DESC LIMIT 20;
-- SET GLOBAL general_log = 'OFF';
-- TRUNCATE TABLE mysql.general_log;

-- =====================================================================
-- PART 11. ACCESS REVIEWS (run monthly)
-- =====================================================================
SELECT user, host, account_locked, password_expired, password_last_changed,
       DATEDIFF(NOW(), password_last_changed) AS days_since_pw_change
FROM mysql.user
WHERE user NOT LIKE 'mysql.%'
  AND NOT (account_locked = 'Y' AND authentication_string = '')
ORDER BY user;

SELECT user, host FROM mysql.user
WHERE authentication_string = '' AND account_locked = 'N';

SELECT to_user AS user_name, from_user AS role_name
FROM mysql.role_edges ORDER BY user_name, role_name;

SELECT grantee, COUNT(*) AS global_privileges
FROM information_schema.user_privileges
WHERE privilege_type <> 'USAGE'
  AND grantee NOT LIKE '''root''%'
  AND grantee NOT LIKE '''mysql.%'
GROUP BY grantee;

SELECT user, host FROM mysql.user
WHERE host = '%'
  AND NOT (account_locked = 'Y' AND authentication_string = '');

SELECT u.user, u.host
FROM mysql.user u
LEFT JOIN performance_schema.accounts a ON a.user = u.user AND a.host = u.host
WHERE a.user IS NULL
  AND u.user NOT LIKE 'mysql.%'
  AND NOT (u.account_locked = 'Y' AND u.authentication_string = '');

SELECT system_role, account_status, COUNT(*) AS account_count
FROM safi_transport_db.v_sec_system_user_directory
GROUP BY system_role, account_status ORDER BY system_role, account_status;

-- =====================================================================
-- PART 12. REMOVING ACCESS WHEN RESPONSIBILITIES CHANGE
-- =====================================================================
-- Job change: driver moves to conductor duties.
-- REVOKE 'r_safi_driver' FROM 'safi_driver'@'localhost';
-- GRANT  'r_safi_conductor' TO 'safi_driver'@'localhost';
-- SET DEFAULT ROLE ALL TO 'safi_driver'@'localhost';

-- Someone leaves: LOCK first to preserve audit history, DROP later.
-- ALTER USER 'safi_read_only'@'localhost' ACCOUNT LOCK;
-- DROP USER 'safi_read_only'@'localhost';

-- Re-run Part 11 queries after any change.

show GRANTS FOR 'safi_admin'@'localhost';
show GRANTS FOR 'safi_manager'@'localhost';
show GRANTS FOR 'safi_hr'@'localhost';
show GRANTS FOR 'safi_fleet_officer'@'localhost';
show GRANTS FOR 'safi_cashier'@'localhost';
show GRANTS FOR 'safi_driver'@'localhost';
show GRANTS FOR 'safi_conductor'@'localhost';
show GRANTS FOR 'safi_read_only'@'localhost'; 

show GRANTS;
