-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- The account Power BI signs in with. It can read the four dashboard views and nothing else.
-- Run as igiraneza_admin after 01_reporting_views.sql. The password is asked for, never stored.

SET VERIFY OFF
ACCEPT bi_password CHAR PROMPT 'Password for tankwatch_bi: ' HIDE

SET ECHO ON

-- Power BI opens several connections while it loads and refreshes, so this account
-- gets its own profile with more sessions than the staff profile allows.
CREATE PROFILE tankwatch_bi_profile LIMIT
  FAILED_LOGIN_ATTEMPTS 5
  PASSWORD_LOCK_TIME    1/24
  PASSWORD_LIFE_TIME    180
  PASSWORD_REUSE_TIME   365
  PASSWORD_REUSE_MAX    5
  SESSIONS_PER_USER     10
  IDLE_TIME             30;

CREATE ROLE tankwatch_bi_role;
GRANT CREATE SESSION TO tankwatch_bi_role;
GRANT SELECT ON vw_bi_alerts          TO tankwatch_bi_role;
GRANT SELECT ON vw_bi_vehicle_loss    TO tankwatch_bi_role;
GRANT SELECT ON vw_bi_daily_loss      TO tankwatch_bi_role;
GRANT SELECT ON vw_bi_change_attempts TO tankwatch_bi_role;

CREATE USER tankwatch_bi IDENTIFIED BY "&&bi_password"
  DEFAULT TABLESPACE tankwatch_data
  TEMPORARY TABLESPACE tankwatch_temp
  PROFILE tankwatch_bi_profile;

GRANT tankwatch_bi_role TO tankwatch_bi;

SELECT grantee, table_name, privilege
FROM   user_tab_privs_made
WHERE  grantee = 'TANKWATCH_BI_ROLE'
ORDER  BY table_name;
