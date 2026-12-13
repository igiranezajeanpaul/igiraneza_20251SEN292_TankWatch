-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Tables for the weekday and holiday rule: the holiday calendar, the log of every
-- change attempt, and a one-row test clock so weekend and holiday cases can be tested on any day.

CREATE SEQUENCE dml_audit_log_seq START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE TABLE holidays (
  holiday_date  DATE CONSTRAINT nn_holidays_holiday_date NOT NULL,
  holiday_name  VARCHAR2(60) CONSTRAINT nn_holidays_holiday_name NOT NULL,
  CONSTRAINT pk_holidays PRIMARY KEY (holiday_date) USING INDEX TABLESPACE tankwatch_idx,
  CONSTRAINT ck_holidays_holiday_date CHECK (holiday_date = TRUNC(holiday_date))
) TABLESPACE tankwatch_data;

CREATE TABLE dml_audit_log (
  audit_id       NUMBER(12) DEFAULT dml_audit_log_seq.NEXTVAL CONSTRAINT nn_dml_audit_log_audit_id NOT NULL,
  db_user        VARCHAR2(128) CONSTRAINT nn_dml_audit_log_db_user NOT NULL,
  os_user        VARCHAR2(128),
  client_host    VARCHAR2(128),
  action_time    TIMESTAMP DEFAULT SYSTIMESTAMP CONSTRAINT nn_dml_audit_log_action_time NOT NULL,
  rule_date      DATE CONSTRAINT nn_dml_audit_log_rule_date NOT NULL,
  table_name     VARCHAR2(30) CONSTRAINT nn_dml_audit_log_table_name NOT NULL,
  operation      VARCHAR2(6) CONSTRAINT nn_dml_audit_log_operation NOT NULL,
  result         VARCHAR2(7) CONSTRAINT nn_dml_audit_log_result NOT NULL,
  reason         VARCHAR2(200),
  rows_affected  NUMBER(10),
  CONSTRAINT pk_dml_audit_log PRIMARY KEY (audit_id) USING INDEX TABLESPACE tankwatch_idx,
  CONSTRAINT ck_dml_audit_log_operation CHECK (operation IN ('INSERT', 'UPDATE', 'DELETE')),
  CONSTRAINT ck_dml_audit_log_result CHECK (result IN ('ALLOWED', 'DENIED')),
  CONSTRAINT ck_dml_audit_log_rows CHECK (rows_affected >= 0)
) TABLESPACE tankwatch_data;

CREATE INDEX ix_dml_audit_log_user_time ON dml_audit_log (db_user, action_time) TABLESPACE tankwatch_idx;

-- rule_date is the date the rule was checked against. It differs from action_time only during tests.
CREATE TABLE rule_test_clock (
  clock_id   NUMBER(1) DEFAULT 1 CONSTRAINT nn_rule_test_clock_clock_id NOT NULL,
  test_date  DATE,
  CONSTRAINT pk_rule_test_clock PRIMARY KEY (clock_id) USING INDEX TABLESPACE tankwatch_idx,
  CONSTRAINT ck_rule_test_clock_one_row CHECK (clock_id = 1)
) TABLESPACE tankwatch_data;

INSERT INTO rule_test_clock (clock_id, test_date) VALUES (1, NULL);

-- Rwanda public holidays for this month and the upcoming month (source: gov.rw and officeholidays.com).
INSERT INTO holidays VALUES (DATE '2026-12-25', 'Christmas Day');
INSERT INTO holidays VALUES (DATE '2026-12-26', 'Boxing Day');
INSERT INTO holidays VALUES (DATE '2026-12-28', 'Boxing Day holiday');
INSERT INTO holidays VALUES (DATE '2027-01-01', 'New Year''s Day');
INSERT INTO holidays VALUES (DATE '2027-01-02', 'New Year holiday');
INSERT INTO holidays VALUES (DATE '2027-02-01', 'Heroes'' Day');

COMMIT;

SELECT holiday_date, TO_CHAR(holiday_date, 'Dy', 'NLS_DATE_LANGUAGE=ENGLISH') AS day_name, holiday_name
FROM   holidays
ORDER  BY holiday_date;
