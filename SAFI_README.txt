SAFI MYSQL 8 IMPLEMENTATION PACKAGE
===================================

MAIN FILE
---------
SAFI_Smart_Automated_Fleet_and_Mobility_Management_System.sql

TARGET
------
MySQL 8.0.16 or later. The script uses InnoDB, enforced CHECK constraints,
JSON columns, generated columns, stored procedures, triggers and views.

HOW TO INSTALL
--------------
1. Start your MySQL Server.
2. Open MySQL Workbench or your VS Code MySQL client.
3. Open SAFI_Smart_Automated_Fleet_and_Mobility_Management_System.sql.
4. Connect to the intended MySQL server.
5. Execute the entire script once, from the first line to the last line.
6. Confirm that the safi_transport_db schema and its tables were created.

Command-line alternative:
  mysql -u YOUR_MYSQL_USER -p < SAFI_Smart_Automated_Fleet_and_Mobility_Management_System.sql

The script creates the database safi_transport_db. It does not create a MySQL
server login account or assign server privileges. Configure those securely
for your local development environment.

IMPORTANT
---------
- Run on a new development schema or take a backup first.
- This is an initial installation script, not a migration script. It is not
  designed to be run repeatedly over an existing populated schema.
- The sample names, contacts, vehicle plates, salary and payment values are
  fictional test data. They are not real SAFI records or approved wage rates.
- The example crew revenue split (60% driver / 40% conductor) is illustrative.
  Replace it with the actual percentage approved by SAFI management.
- Digital payment verification must be connected to a real payment provider
  before production. Do not mark a digital payment VERIFIED merely because a
  user supplied a reference string.
- A cash token records the crew's declared receipt. Management cash
  reconciliation is still required before the payment becomes VERIFIED.
- Protect password hashes, payment records and customer personal information.
- vehicle_type includes PSV, BUS and SALOON alongside MINIBUS_TAXI, HIRE and
  DUAL_PURPOSE. The seed data includes Toyota Hiace PSVs, Isuzu PSV buses and
  saloon cars for hire.

DEMO LOGINS
-----------
The install script creates 30 system_user accounts. For local testing only,
each password_hash is SHA2(CONCAT('SAFI-Demo-2026!', username), 256), so the
demo password for every username is SAFI-Demo-2026!. Replace these hashes with
bcrypt or Argon2 hashes and unique passwords before any real use.

USEFUL CHECKS AFTER INSTALLATION
--------------------------------
USE safi_transport_db;
SHOW TABLES;
SELECT * FROM vw_trip_revenue;
SELECT * FROM vw_crew_entitlement_eligibility;
SELECT * FROM vw_management_payroll;
SELECT * FROM vw_vehicle_compliance;

CORE BUSINESS LOGIC
-------------------
1. Both driver and conductor must each have at least 840 qualifying minutes
   in the same crew shift.
2. One crew shift can have at most one crew entitlement.
3. The entitlement trip is a separate trip marked CREW_ENTITLEMENT.
4. Entitlement revenue is the sum of VERIFIED passenger payments for that
   entitlement trip, allocated according to its approved share rule.
5. Cash payments are RECORDED first. Both assigned crew members acknowledge
   the cash record. Management then reconciles the cash to make it VERIFIED.
6. Digital payments remain PENDING until provider verification.
7. HR/management transport allowance is UGX 10,000 for each eligible
   attendance record, separate from monthly salary.

SUGGESTED TEAM VALIDATION BEFORE PROJECT DEMONSTRATION
------------------------------------------------------
- Verify the real SAFI employee categories and job roles.
- Confirm approved daily wage rates and monthly salary data.
- Confirm the actual driver/conductor revenue-sharing percentages.
- Confirm whether breaks are excluded from the 14-hour qualifying period.
- Confirm how management approves cash reconciliation.
- Confirm passenger fare rules and whether partial fares or refunds are allowed.
- Review whether all rental vehicles must be minibuses or may have other
  passenger capacities. The current design applies the >16 capacity rule to
  taxi crew shifts, not to every rental vehicle.
- Test each stored procedure with both valid and invalid inputs.
