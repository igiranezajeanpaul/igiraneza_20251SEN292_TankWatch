-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Prints the folder where Oracle writes trace files. Used by run_tkprof.bat.
SET HEADING OFF
SET FEEDBACK OFF
SET PAGESIZE 0
SELECT value FROM v$diag_info WHERE name = 'Diag Trace';
EXIT
