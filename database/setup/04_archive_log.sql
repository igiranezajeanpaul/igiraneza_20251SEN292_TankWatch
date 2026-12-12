-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Archive logging is set for the whole CDB, not for one PDB.
-- All the PDBs in a CDB share the same redo log files.
-- ARCHIVELOG mode decides if those shared logs are copied before they are reused,
-- so it can only be switched on for the whole CDB, with SYSDBA and a restart.

SET ECHO ON
SET LINESIZE 200

SHOW CON_NAME
SELECT SYSTIMESTAMP AS run_at FROM dual;

ARCHIVE LOG LIST
SELECT name, log_mode FROM v$database;

SHUTDOWN IMMEDIATE
STARTUP MOUNT
ALTER DATABASE ARCHIVELOG;
ALTER DATABASE OPEN;

ALTER PLUGGABLE DATABASE ALL OPEN;

ARCHIVE LOG LIST
SELECT name, log_mode FROM v$database;

COLUMN name FORMAT A32
SELECT con_id, name, open_mode FROM v$pdbs;
