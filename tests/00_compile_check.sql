-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Proves that every Phase V object compiled: all must be VALID and USER_ERRORS must be empty.

SET LINESIZE 200
SET PAGESIZE 50
COLUMN object_name FORMAT A28
COLUMN object_type FORMAT A14

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

SELECT object_name, object_type, status, TO_CHAR(last_ddl_time, 'DD-MON-YYYY HH24:MI') AS compiled_at
FROM   user_objects
WHERE  object_type IN ('PACKAGE', 'PACKAGE BODY', 'PROCEDURE', 'FUNCTION')
ORDER  BY object_type, object_name;

SELECT name, type, line, position, text
FROM   user_errors
ORDER  BY name, type, sequence;
