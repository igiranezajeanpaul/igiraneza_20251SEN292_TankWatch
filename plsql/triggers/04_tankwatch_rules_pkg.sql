-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- The rule checker the triggers call. It writes every attempt to dml_audit_log and
-- stops the change with a clear message when the day is closed to employees.

CREATE OR REPLACE PACKAGE tankwatch_rules AS

  c_err_rule_denied   CONSTANT PLS_INTEGER := -20020;
  c_err_log_locked    CONSTANT PLS_INTEGER := -20021;
  c_allowed           CONSTANT dml_audit_log.result%TYPE := 'ALLOWED';
  c_denied            CONSTANT dml_audit_log.result%TYPE := 'DENIED';

  e_rule_denied EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_rule_denied, -20020);

  -- Logs the attempt and returns its audit_id. Raises -20020 if the change is not allowed.
  FUNCTION check_dml (
    p_table_name IN dml_audit_log.table_name%TYPE,
    p_operation  IN dml_audit_log.operation%TYPE
  ) RETURN dml_audit_log.audit_id%TYPE;

  -- Fills in how many rows an allowed statement changed. Used by the compound trigger.
  PROCEDURE set_rows (
    p_audit_id IN dml_audit_log.audit_id%TYPE,
    p_rows     IN dml_audit_log.rows_affected%TYPE
  );

  -- Test clock, for the admin only. NULL puts the rule back on the real date.
  PROCEDURE set_test_date (p_date IN DATE);

END tankwatch_rules;
/

SHOW ERRORS PACKAGE tankwatch_rules

CREATE OR REPLACE PACKAGE BODY tankwatch_rules AS

  -- Autonomous, so the log row is committed even when the change itself is rolled back.
  FUNCTION log_attempt (
    p_table_name IN dml_audit_log.table_name%TYPE,
    p_operation  IN dml_audit_log.operation%TYPE,
    p_result     IN dml_audit_log.result%TYPE,
    p_reason     IN dml_audit_log.reason%TYPE,
    p_rule_date  IN dml_audit_log.rule_date%TYPE
  ) RETURN dml_audit_log.audit_id%TYPE
  IS
    PRAGMA AUTONOMOUS_TRANSACTION;
    l_audit_id dml_audit_log.audit_id%TYPE;
  BEGIN
    INSERT INTO dml_audit_log (db_user, os_user, client_host, rule_date, table_name, operation, result, reason)
    VALUES (SYS_CONTEXT('USERENV', 'SESSION_USER'),
            SYS_CONTEXT('USERENV', 'OS_USER'),
            SYS_CONTEXT('USERENV', 'HOST'),
            p_rule_date, p_table_name, p_operation, p_result, p_reason)
    RETURNING audit_id INTO l_audit_id;
    COMMIT;
    RETURN l_audit_id;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END log_attempt;

  -- The owner of the schema runs loads and maintenance. Everyone else is an employee.
  FUNCTION is_owner RETURN BOOLEAN
  IS
  BEGIN
    RETURN SYS_CONTEXT('USERENV', 'SESSION_USER') = SYS_CONTEXT('USERENV', 'CURRENT_USER');
  END is_owner;

  FUNCTION check_dml (
    p_table_name IN dml_audit_log.table_name%TYPE,
    p_operation  IN dml_audit_log.operation%TYPE
  ) RETURN dml_audit_log.audit_id%TYPE
  IS
    l_rule_date DATE := fn_rule_date;
    l_reason    VARCHAR2(100);
    l_audit_id  dml_audit_log.audit_id%TYPE;
  BEGIN
    IF is_owner THEN
      RETURN log_attempt(p_table_name, p_operation, c_allowed,
                         'Schema owner: the rule applies to employee accounts', l_rule_date);
    END IF;

    l_reason := fn_restricted_day(l_rule_date);

    IF l_reason IS NULL THEN
      RETURN log_attempt(p_table_name, p_operation, c_allowed,
                         'Weekend day that is not a public holiday', l_rule_date);
    END IF;

    l_audit_id := log_attempt(p_table_name, p_operation, c_denied, 'Closed day: ' || l_reason, l_rule_date);

    RAISE_APPLICATION_ERROR(c_err_rule_denied,
      'Not allowed: ' || p_operation || ' on ' || p_table_name || ' is blocked on '
      || TO_CHAR(l_rule_date, 'fmDay DD Month YYYY', 'NLS_DATE_LANGUAGE=ENGLISH')
      || ' (' || l_reason || '). Employees can change data on Saturdays and Sundays'
      || ' that are not public holidays. This attempt was recorded as audit '
      || l_audit_id || '.');
  END check_dml;

  PROCEDURE set_rows (
    p_audit_id IN dml_audit_log.audit_id%TYPE,
    p_rows     IN dml_audit_log.rows_affected%TYPE
  )
  IS
    PRAGMA AUTONOMOUS_TRANSACTION;
  BEGIN
    UPDATE dml_audit_log
    SET    rows_affected = p_rows
    WHERE  audit_id = p_audit_id
    AND    rows_affected IS NULL;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END set_rows;

  PROCEDURE set_test_date (p_date IN DATE)
  IS
    PRAGMA AUTONOMOUS_TRANSACTION;
  BEGIN
    UPDATE rule_test_clock
    SET    test_date = TRUNC(p_date)
    WHERE  clock_id = 1;
    COMMIT;
  END set_test_date;

END tankwatch_rules;
/

SHOW ERRORS PACKAGE BODY tankwatch_rules
