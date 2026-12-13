-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Runs the four window-function analyses one after the other.

SET LINESIZE 200
SET PAGESIZE 50

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name, USER AS run_by,
       TO_CHAR(SYSDATE, 'DD-MON-YYYY HH24:MI') AS run_at
FROM   dual;

PROMPT 1. Biggest drops between trips
@@01_biggest_drops_between_trips.sql

PROMPT 2. Vehicle loss ranking
@@02_vehicle_loss_ranking.sql

PROMPT 3. Running loss by day
@@03_running_loss_by_day.sql

PROMPT 4. Unusual fuel use
@@04_unusual_fuel_use.sql
