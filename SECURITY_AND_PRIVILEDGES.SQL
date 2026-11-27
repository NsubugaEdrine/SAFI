USE safi_transport_db;

CREATE USER IF NOT EXISTS 'safi_admin'@'localhost' IDENTIFIED BY 'CHANGE_ME_ADMIN_PASSWORD';
CREATE USER IF NOT EXISTS 'safi_manager'@'localhost' IDENTIFIED BY 'CHANGE_ME_MANAGER_PASSWORD';
CREATE USER IF NOT EXISTS 'safi_hr'@'localhost' IDENTIFIED BY 'CHANGE_ME_HR_PASSWORD';
CREATE USER IF NOT EXISTS 'safi_fleet_officer'@'localhost' IDENTIFIED BY 'CHANGE_ME_FLEET_PASSWORD';
CREATE USER IF NOT EXISTS 'safi_cashier'@'localhost' IDENTIFIED BY 'CHANGE_ME_CASHIER_PASSWORD';
CREATE USER IF NOT EXISTS 'safi_driver'@'localhost' IDENTIFIED BY 'CHANGE_ME_DRIVER_PASSWORD';
CREATE USER IF NOT EXISTS 'safi_conductor'@'localhost' IDENTIFIED BY 'CHANGE_ME_CONDUCTOR_PASSWORD';
CREATE USER IF NOT EXISTS 'safi_readonly'@'localhost' IDENTIFIED BY 'CHANGE_ME_READONLY_PASSWORD';

GRANT ALL PRIVILEGES ON safi_transport_db.* TO 'safi_admin'@'localhost' WITH GRANT OPTION;

GRANT SELECT, INSERT, UPDATE, DELETE ON safi_transport_db.* TO 'safi_manager'@'localhost';
GRANT EXECUTE ON safi_transport_db.* TO 'safi_manager'@'localhost';

GRANT SELECT ON safi_transport_db.staff TO 'safi_hr'@'localhost';
GRANT SELECT, UPDATE ON safi_transport_db.staff_attendance TO 'safi_hr'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.daily_wage TO 'safi_hr'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.monthly_payroll TO 'safi_hr'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.transport_allowance TO 'safi_hr'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_close_attendance TO 'safi_hr'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_daily_wage TO 'safi_hr'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_process_monthly_payroll TO 'safi_hr'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_generate_management_transport_allowance TO 'safi_hr'@'localhost';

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

GRANT SELECT, INSERT, UPDATE ON safi_transport_db.passenger_trip TO 'safi_cashier'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.payment TO 'safi_cashier'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.payment_token TO 'safi_cashier'@'localhost';
GRANT SELECT, INSERT, UPDATE ON safi_transport_db.payment_acknowledgement TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.customer TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.trip TO 'safi_cashier'@'localhost';
GRANT SELECT ON safi_transport_db.route TO 'safi_cashier'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_passenger_payment TO 'safi_cashier'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_verify_digital_payment TO 'safi_cashier'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_reconcile_cash_payment TO 'safi_cashier'@'localhost';

GRANT SELECT ON safi_transport_db.crew_shift TO 'safi_driver'@'localhost';
GRANT SELECT ON safi_transport_db.trip TO 'safi_driver'@'localhost';
GRANT SELECT ON safi_transport_db.route TO 'safi_driver'@'localhost';
GRANT SELECT ON safi_transport_db.staff_attendance TO 'safi_driver'@'localhost';
GRANT SELECT ON safi_transport_db.payment_token TO 'safi_driver'@'localhost';
GRANT INSERT ON safi_transport_db.payment_acknowledgement TO 'safi_driver'@'localhost';
GRANT INSERT ON safi_transport_db.trip_confirmation TO 'safi_driver'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_acknowledge_cash_payment TO 'safi_driver'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_departure TO 'safi_driver'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_arrival TO 'safi_driver'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_close_attendance TO 'safi_driver'@'localhost';

GRANT SELECT ON safi_transport_db.crew_shift TO 'safi_conductor'@'localhost';
GRANT SELECT ON safi_transport_db.trip TO 'safi_conductor'@'localhost';
GRANT SELECT ON safi_transport_db.route TO 'safi_conductor'@'localhost';
GRANT SELECT ON safi_transport_db.staff_attendance TO 'safi_conductor'@'localhost';
GRANT SELECT ON safi_transport_db.payment_token TO 'safi_conductor'@'localhost';
GRANT INSERT ON safi_transport_db.payment_acknowledgement TO 'safi_conductor'@'localhost';
GRANT INSERT ON safi_transport_db.trip_confirmation TO 'safi_conductor'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_acknowledge_cash_payment TO 'safi_conductor'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_departure TO 'safi_conductor'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_record_trip_arrival TO 'safi_conductor'@'localhost';
GRANT EXECUTE ON PROCEDURE safi_transport_db.sp_close_attendance TO 'safi_conductor'@'localhost';

GRANT SELECT ON safi_transport_db.* TO 'safi_readonly'@'localhost';
