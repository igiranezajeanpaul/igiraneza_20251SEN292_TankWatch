-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET VERIFY OFF
ACCEPT clerk_password CHAR PROMPT 'Password for tankwatch_clerk: ' HIDE
ACCEPT viewer_password CHAR PROMPT 'Password for tankwatch_viewer: ' HIDE

-- Who can do what. Privileges go to roles, and users get roles, so access is changed in one place.
--   igiraneza_admin   owner: builds, loads and maintains the schema
--   tankwatch_clerk   employee: reads and changes fleet data, inside the weekday and holiday rule
--   tankwatch_viewer  read only: for reporting
-- The two passwords are asked for when the script runs, so none is stored here.

CREATE PROFILE tankwatch_staff LIMIT
  FAILED_LOGIN_ATTEMPTS 5
  PASSWORD_LOCK_TIME    1/24
  PASSWORD_LIFE_TIME    180
  PASSWORD_REUSE_TIME   365
  PASSWORD_REUSE_MAX    5
  SESSIONS_PER_USER     3
  IDLE_TIME             30;

CREATE ROLE tankwatch_employee_role;
CREATE ROLE tankwatch_viewer_role;

GRANT CREATE SESSION TO tankwatch_employee_role;
GRANT CREATE SESSION TO tankwatch_viewer_role;

-- Employees change fleet data. They can read the alert history and the holiday list but not change them.
GRANT SELECT, INSERT, UPDATE, DELETE ON engines          TO tankwatch_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON vehicles         TO tankwatch_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON trips            TO tankwatch_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON drive_readings   TO tankwatch_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON tank_readings    TO tankwatch_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON refuels          TO tankwatch_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON simulated_events TO tankwatch_employee_role;
GRANT SELECT, INSERT, UPDATE         ON alerts           TO tankwatch_employee_role;
GRANT SELECT                         ON audit_log        TO tankwatch_employee_role;
GRANT SELECT                         ON holidays         TO tankwatch_employee_role;

GRANT SELECT ON engines_seq          TO tankwatch_employee_role;
GRANT SELECT ON trips_seq            TO tankwatch_employee_role;
GRANT SELECT ON tank_readings_seq    TO tankwatch_employee_role;
GRANT SELECT ON refuels_seq          TO tankwatch_employee_role;
GRANT SELECT ON alerts_seq           TO tankwatch_employee_role;
GRANT SELECT ON simulated_events_seq TO tankwatch_employee_role;

GRANT EXECUTE ON pr_register_trip       TO tankwatch_employee_role;
GRANT EXECUTE ON pr_record_tank_reading TO tankwatch_employee_role;
GRANT EXECUTE ON pr_record_refuel       TO tankwatch_employee_role;
GRANT EXECUTE ON fn_get_trip_id         TO tankwatch_employee_role;

-- Viewers only read.
GRANT SELECT ON engines          TO tankwatch_viewer_role;
GRANT SELECT ON vehicles         TO tankwatch_viewer_role;
GRANT SELECT ON trips            TO tankwatch_viewer_role;
GRANT SELECT ON drive_readings   TO tankwatch_viewer_role;
GRANT SELECT ON tank_readings    TO tankwatch_viewer_role;
GRANT SELECT ON refuels          TO tankwatch_viewer_role;
GRANT SELECT ON alerts           TO tankwatch_viewer_role;
GRANT SELECT ON audit_log        TO tankwatch_viewer_role;
GRANT SELECT ON simulated_events TO tankwatch_viewer_role;

-- Nobody but the owner gets dml_audit_log, rule_test_clock or tankwatch_rules.

CREATE USER tankwatch_clerk IDENTIFIED BY "&&clerk_password"
  DEFAULT TABLESPACE tankwatch_data
  TEMPORARY TABLESPACE tankwatch_temp
  PROFILE tankwatch_staff;

CREATE USER tankwatch_viewer IDENTIFIED BY "&&viewer_password"
  DEFAULT TABLESPACE tankwatch_data
  TEMPORARY TABLESPACE tankwatch_temp
  PROFILE tankwatch_staff;

GRANT tankwatch_employee_role TO tankwatch_clerk;
GRANT tankwatch_viewer_role   TO tankwatch_viewer;

SELECT grantee, granted_role FROM dba_role_privs WHERE grantee IN ('TANKWATCH_CLERK', 'TANKWATCH_VIEWER');

SELECT username, account_status, profile, default_tablespace
FROM   dba_users
WHERE  username IN ('IGIRANEZA_ADMIN', 'TANKWATCH_CLERK', 'TANKWATCH_VIEWER')
ORDER  BY username;
