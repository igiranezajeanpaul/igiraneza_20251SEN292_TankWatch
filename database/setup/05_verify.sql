-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET TRIMSPOOL ON

SPOOL 05_verify_output.txt

COLUMN connected_user FORMAT A20
COLUMN pdb_name FORMAT A32
SELECT USER                              AS connected_user,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name,
       TO_CHAR(SYSDATE, 'DD-MON-YYYY HH24:MI:SS') AS checked_at
FROM   dual;

COLUMN name FORMAT A32
SELECT con_id, name, open_mode, restricted
FROM   v$pdbs;

COLUMN username FORMAT A20
COLUMN default_tablespace FORMAT A20
COLUMN temporary_tablespace FORMAT A20
SELECT username, default_tablespace, temporary_tablespace, account_status
FROM   dba_users
WHERE  username = 'IGIRANEZA_ADMIN';

COLUMN tablespace_name FORMAT A20
SELECT tablespace_name,
       CASE max_bytes WHEN -1 THEN 'UNLIMITED' ELSE TO_CHAR(max_bytes) END AS quota
FROM   dba_ts_quotas
WHERE  username = 'IGIRANEZA_ADMIN'
ORDER  BY tablespace_name;

COLUMN autoextensible FORMAT A14
SELECT f.tablespace_name,
       ROUND(f.bytes / 1048576)                       AS size_mb,
       f.autoextensible,
       ROUND(f.increment_by * t.block_size / 1048576) AS next_mb,
       ROUND(f.maxbytes / 1048576)                    AS max_mb
FROM   dba_data_files f
JOIN   dba_tablespaces t ON t.tablespace_name = f.tablespace_name
WHERE  f.tablespace_name LIKE 'TANKWATCH%'
UNION ALL
SELECT f.tablespace_name,
       ROUND(f.bytes / 1048576),
       f.autoextensible,
       ROUND(f.increment_by * t.block_size / 1048576),
       ROUND(f.maxbytes / 1048576)
FROM   dba_temp_files f
JOIN   dba_tablespaces t ON t.tablespace_name = f.tablespace_name
WHERE  f.tablespace_name LIKE 'TANKWATCH%'
ORDER  BY 1;

COLUMN db_name FORMAT A10
SELECT name AS db_name, log_mode
FROM   v$database;

SPOOL OFF
