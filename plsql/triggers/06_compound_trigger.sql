-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Compound trigger on drive_readings, the big table (285,924 rows, loaded in bulk).
-- Before the statement: check the rule and log the attempt once.
-- After each row: only count. After the statement: write the row count into the same log row.
-- The three timing points share g_audit_id and g_rows, which simple triggers cannot do safely.

CREATE OR REPLACE TRIGGER trg_drive_readings_rule
FOR INSERT OR UPDATE OR DELETE ON drive_readings
COMPOUND TRIGGER

  g_audit_id dml_audit_log.audit_id%TYPE;
  g_rows     PLS_INTEGER := 0;

  BEFORE STATEMENT IS
  BEGIN
    g_rows := 0;
    g_audit_id := tankwatch_rules.check_dml('DRIVE_READINGS',
                    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
  BEGIN
    g_rows := g_rows + 1;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
  BEGIN
    tankwatch_rules.set_rows(g_audit_id, g_rows);
  END AFTER STATEMENT;

END trg_drive_readings_rule;
/

SHOW ERRORS TRIGGER trg_drive_readings_rule
