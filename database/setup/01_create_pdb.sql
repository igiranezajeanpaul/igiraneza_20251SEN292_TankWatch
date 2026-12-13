-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET ECHO ON
SET VERIFY OFF
ACCEPT admin_password CHAR PROMPT 'Password for igiraneza_admin: ' HIDE
SET LINESIZE 200
SET PAGESIZE 100

SHOW CON_NAME
SELECT SYSTIMESTAMP AS run_at FROM dual;

COLUMN oradata NEW_VALUE oradata
SELECT SUBSTR(name, 1, INSTR(UPPER(name), 'PDBSEED') - 2) AS oradata
FROM   v$datafile
WHERE  con_id = 2
AND    ROWNUM = 1;

CREATE PLUGGABLE DATABASE mon_20251sen292_igiraneza_t_db
  ADMIN USER igiraneza_admin IDENTIFIED BY "&&admin_password"
  ROLES = (DBA)
  CREATE_FILE_DEST = '&oradata';

ALTER PLUGGABLE DATABASE mon_20251sen292_igiraneza_t_db OPEN;
ALTER PLUGGABLE DATABASE mon_20251sen292_igiraneza_t_db SAVE STATE;

COLUMN name FORMAT A32
COLUMN con_name FORMAT A32
SELECT con_id, name, open_mode
FROM   v$pdbs
WHERE  name = UPPER('mon_20251sen292_igiraneza_t_db');

SELECT con_name, state
FROM   dba_pdb_saved_states
WHERE  con_name = UPPER('mon_20251sen292_igiraneza_t_db');
