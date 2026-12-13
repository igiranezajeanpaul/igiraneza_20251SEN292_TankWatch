-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Phase VI install, run as igiraneza_admin after Phase V. The order matters:
-- tables, then the two functions, then the package, then the triggers that call it, then security.

SET ECHO ON
SET SERVEROUTPUT ON

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name, USER AS run_by FROM dual;

@@triggers/01_holidays_and_audit_tables.sql
@@triggers/02_fn_rule_date.sql
@@triggers/03_fn_restricted_day.sql
@@triggers/04_tankwatch_rules_pkg.sql
@@triggers/05_simple_triggers.sql
@@triggers/06_compound_trigger.sql
@@security/01_access_control.sql
@@security/02_safe_dynamic_sql.sql

SELECT object_name, object_type, status
FROM   user_objects
WHERE  object_name IN ('FN_RULE_DATE', 'FN_RESTRICTED_DAY', 'TANKWATCH_RULES', 'FN_TABLE_ROWS', 'PR_AUDIT_SEARCH')
OR     object_type = 'TRIGGER'
ORDER  BY object_type, object_name;
