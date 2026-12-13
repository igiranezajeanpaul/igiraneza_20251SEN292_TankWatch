-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Simple statement-level triggers: one check per INSERT, UPDATE or DELETE statement,
-- however many rows it touches. drive_readings has the compound trigger instead (06).

CREATE OR REPLACE TRIGGER trg_engines_rule
BEFORE INSERT OR UPDATE OR DELETE ON engines
DECLARE
  l_audit_id dml_audit_log.audit_id%TYPE;
BEGIN
  l_audit_id := tankwatch_rules.check_dml('ENGINES',
                  CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_vehicles_rule
BEFORE INSERT OR UPDATE OR DELETE ON vehicles
DECLARE
  l_audit_id dml_audit_log.audit_id%TYPE;
BEGIN
  l_audit_id := tankwatch_rules.check_dml('VEHICLES',
                  CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_trips_rule
BEFORE INSERT OR UPDATE OR DELETE ON trips
DECLARE
  l_audit_id dml_audit_log.audit_id%TYPE;
BEGIN
  l_audit_id := tankwatch_rules.check_dml('TRIPS',
                  CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_tank_readings_rule
BEFORE INSERT OR UPDATE OR DELETE ON tank_readings
DECLARE
  l_audit_id dml_audit_log.audit_id%TYPE;
BEGIN
  l_audit_id := tankwatch_rules.check_dml('TANK_READINGS',
                  CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_refuels_rule
BEFORE INSERT OR UPDATE OR DELETE ON refuels
DECLARE
  l_audit_id dml_audit_log.audit_id%TYPE;
BEGIN
  l_audit_id := tankwatch_rules.check_dml('REFUELS',
                  CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_alerts_rule
BEFORE INSERT OR UPDATE OR DELETE ON alerts
DECLARE
  l_audit_id dml_audit_log.audit_id%TYPE;
BEGIN
  l_audit_id := tankwatch_rules.check_dml('ALERTS',
                  CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_audit_log_rule
BEFORE INSERT OR UPDATE OR DELETE ON audit_log
DECLARE
  l_audit_id dml_audit_log.audit_id%TYPE;
BEGIN
  l_audit_id := tankwatch_rules.check_dml('AUDIT_LOG',
                  CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_simulated_events_rule
BEFORE INSERT OR UPDATE OR DELETE ON simulated_events
DECLARE
  l_audit_id dml_audit_log.audit_id%TYPE;
BEGIN
  l_audit_id := tankwatch_rules.check_dml('SIMULATED_EVENTS',
                  CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

-- The log is append-only: nobody, not even the owner, can delete a row or rewrite what it says.
-- Only rows_affected may be filled in once, by tankwatch_rules.set_rows.
CREATE OR REPLACE TRIGGER trg_dml_audit_log_lock
BEFORE DELETE OR UPDATE OF audit_id, db_user, os_user, client_host, action_time, rule_date,
                           table_name, operation, result, reason ON dml_audit_log
BEGIN
  RAISE_APPLICATION_ERROR(tankwatch_rules.c_err_log_locked,
    'The audit log cannot be changed or deleted. It keeps every attempt as it happened.');
END;
/

SELECT trigger_name, table_name, trigger_type, triggering_event, status
FROM   user_triggers
ORDER  BY table_name;
