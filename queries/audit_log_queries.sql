-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Queries over dml_audit_log, the record of every INSERT, UPDATE and DELETE attempt. Run as igiraneza_admin.

SET LINESIZE 250
SET PAGESIZE 100
COLUMN pdb_name FORMAT A32
COLUMN run_by FORMAT A18
COLUMN real_date FORMAT A22
COLUMN object_name FORMAT A26
COLUMN object_type FORMAT A13
COLUMN status FORMAT A8
COLUMN db_user FORMAT A16
COLUMN os_user FORMAT A16
COLUMN client_host FORMAT A16
COLUMN action_time FORMAT A20
COLUMN rule_date FORMAT A16
COLUMN table_name FORMAT A16
COLUMN operation FORMAT A9
COLUMN result FORMAT A7
COLUMN rows_affected FORMAT 9999 HEADING ROWS
COLUMN reason FORMAT A56
COLUMN username FORMAT A18
COLUMN account_status FORMAT A14
COLUMN profile FORMAT A16
COLUMN grantee FORMAT A24
COLUMN privileges FORMAT A30
COLUMN checked_on FORMAT A12
COLUMN upcoming_from FORMAT A13
COLUMN upcoming_to FORMAT A12
COLUMN holidays_in_upcoming_month FORMAT A60
COLUMN holiday_name FORMAT A22
COLUMN day_name FORMAT A8

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name, USER AS run_by FROM dual;

-- 1. The latest 20 attempts with every detail.
SELECT audit_id, db_user, os_user, client_host,
       TO_CHAR(action_time, 'DD-MON-YYYY HH24:MI:SS') AS action_time,
       TO_CHAR(rule_date, 'Dy DD-MON-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH') AS rule_date,
       table_name, operation, result, rows_affected, reason
FROM   dml_audit_log
ORDER  BY audit_id DESC
FETCH  FIRST 20 ROWS ONLY;

-- 2. Allowed and denied attempts per user.
SELECT db_user,
       COUNT(*) AS attempts,
       COUNT(CASE WHEN result = 'ALLOWED' THEN 1 END) AS allowed,
       COUNT(CASE WHEN result = 'DENIED' THEN 1 END) AS denied
FROM   dml_audit_log
GROUP  BY db_user
ORDER  BY denied DESC, attempts DESC;

-- 3. Denied attempts by table and operation: which changes employees keep trying on closed days.
SELECT table_name, operation, COUNT(*) AS denied
FROM   dml_audit_log
WHERE  result = 'DENIED'
GROUP  BY table_name, operation
ORDER  BY denied DESC, table_name;

-- 4. Why attempts were denied: weekday or which holiday.
SELECT reason, COUNT(*) AS denied
FROM   dml_audit_log
WHERE  result = 'DENIED'
GROUP  BY reason
ORDER  BY denied DESC;

-- 5. Allowed statements that never reported a row count: they passed the rule but then failed,
--    for example on a constraint (only drive_readings reports row counts).
SELECT audit_id, db_user, TO_CHAR(action_time, 'DD-MON-YYYY HH24:MI:SS') AS action_time, operation
FROM   dml_audit_log
WHERE  table_name = 'DRIVE_READINGS'
AND    result = 'ALLOWED'
AND    rows_affected IS NULL
ORDER  BY audit_id;

-- 6. Attempts per day, to see busy days at a glance.
SELECT TRUNC(action_time) AS day, result, COUNT(*) AS attempts
FROM   dml_audit_log
GROUP  BY TRUNC(action_time), result
ORDER  BY day, result;

-- 7. Holidays of the upcoming month, so the admin can check the calendar is loaded in time.
SELECT holiday_date, TO_CHAR(holiday_date, 'Dy', 'NLS_DATE_LANGUAGE=ENGLISH') AS day_name, holiday_name
FROM   holidays
WHERE  holiday_date BETWEEN ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1) AND LAST_DAY(ADD_MONTHS(SYSDATE, 1))
ORDER  BY holiday_date;
