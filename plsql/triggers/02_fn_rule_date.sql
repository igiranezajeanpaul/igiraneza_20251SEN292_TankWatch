-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- The date the rule checks against: today, unless the admin has set a test date.
-- Employees cannot change the test clock, so they cannot use it to get around the rule.

CREATE OR REPLACE FUNCTION fn_rule_date RETURN DATE
IS
  l_test_date rule_test_clock.test_date%TYPE;
BEGIN
  SELECT test_date
  INTO   l_test_date
  FROM   rule_test_clock
  WHERE  clock_id = 1;
  RETURN NVL(l_test_date, SYSDATE);
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN SYSDATE;
END fn_rule_date;
/

SHOW ERRORS FUNCTION fn_rule_date
