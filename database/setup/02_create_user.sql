-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET VERIFY OFF
ACCEPT admin_password CHAR PROMPT 'Password for igiraneza_admin: ' HIDE

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

ALTER SESSION SET CONTAINER = mon_20251sen292_igiraneza_t_db;
SHOW CON_NAME

ALTER USER igiraneza_admin IDENTIFIED BY "&&admin_password" ACCOUNT UNLOCK;
GRANT DBA TO igiraneza_admin;
GRANT CREATE SESSION TO igiraneza_admin;

EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5592);
SELECT DBMS_XDB_CONFIG.GETHTTPSPORT AS em_https_port FROM dual;

CONNECT igiraneza_admin/&&admin_password@//localhost:1521/mon_20251sen292_igiraneza_t_db

SHOW USER
SHOW CON_NAME
COLUMN connected_user FORMAT A20
COLUMN pdb_name FORMAT A32
SELECT USER                              AS connected_user,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name,
       TO_CHAR(SYSDATE, 'DD-MON-YYYY HH24:MI:SS') AS connected_at
FROM   dual;

SELECT granted_role
FROM   user_role_privs
WHERE  granted_role = 'DBA';
