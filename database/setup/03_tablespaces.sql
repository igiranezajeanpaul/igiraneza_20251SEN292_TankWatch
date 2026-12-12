-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

SHOW CON_NAME

SHOW PARAMETER db_create_file_dest

CREATE TABLESPACE tankwatch_data
  DATAFILE SIZE 100M
  AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

CREATE TABLESPACE tankwatch_idx
  DATAFILE SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

CREATE TEMPORARY TABLESPACE tankwatch_temp
  TEMPFILE SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

ALTER USER igiraneza_admin
  DEFAULT TABLESPACE tankwatch_data
  TEMPORARY TABLESPACE tankwatch_temp
  QUOTA UNLIMITED ON tankwatch_data
  QUOTA UNLIMITED ON tankwatch_idx;

COLUMN username FORMAT A20
COLUMN default_tablespace FORMAT A20
COLUMN temporary_tablespace FORMAT A20
SELECT username, default_tablespace, temporary_tablespace
FROM   dba_users
WHERE  username = 'IGIRANEZA_ADMIN';

COLUMN tablespace_name FORMAT A20
SELECT tablespace_name,
       CASE max_bytes WHEN -1 THEN 'UNLIMITED' ELSE TO_CHAR(max_bytes) END AS quota
FROM   dba_ts_quotas
WHERE  username = 'IGIRANEZA_ADMIN'
ORDER  BY tablespace_name;
