-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Says whether a day is closed to employee changes.
-- Returns NULL when changes are allowed, otherwise the reason: 'a weekday' or 'public holiday: <name>'.
-- With no date given it checks today (or the test date, see fn_rule_date).

CREATE OR REPLACE FUNCTION fn_restricted_day (
  p_date IN DATE DEFAULT NULL
) RETURN VARCHAR2
IS
  l_day   DATE := TRUNC(NVL(p_date, fn_rule_date));
  l_name  holidays.holiday_name%TYPE;
BEGIN
  -- Holidays count from the first day of the current month to the last day of the upcoming month.
  -- ADD_MONTHS and LAST_DAY handle months of different lengths and December rolling into January.
  BEGIN
    SELECT holiday_name
    INTO   l_name
    FROM   holidays
    WHERE  holiday_date = l_day
    AND    holiday_date BETWEEN TRUNC(l_day, 'MM') AND LAST_DAY(ADD_MONTHS(l_day, 1));
    RETURN 'public holiday: ' || l_name;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      NULL;
  END;

  -- The day name is read in English so the check works whatever language the session uses.
  IF TO_CHAR(l_day, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') NOT IN ('SAT', 'SUN') THEN
    RETURN 'a weekday';
  END IF;

  RETURN NULL;
END fn_restricted_day;
/

SHOW ERRORS FUNCTION fn_restricted_day
