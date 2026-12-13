-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET ECHO ON
SET LINESIZE 200

SELECT USER AS connected_user, SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name,
       TO_CHAR(SYSDATE, 'DD-MON-YYYY HH24:MI:SS') AS tested_at FROM dual;

INSERT INTO vehicles (vehicle_id, engine_id, vehicle_type) VALUES (2, 1, 'ICE');

INSERT INTO trips (vehicle_id, ved_trip_no, start_time) VALUES (999999, 1, DATE '2018-02-21');

INSERT INTO tank_readings (trip_id, reading_point, level_l) VALUES (1, 'PARKED', NULL);

INSERT INTO engines (engine_spec) VALUES ('4-FI 2.0L');

INSERT INTO tank_readings (trip_id, reading_point, level_l) VALUES (1, 'HALFWAY', 20);

INSERT INTO refuels (trip_id, level_before_l, level_after_l, claimed_litres)
SELECT MIN(trip_id), 40, 30, 10 FROM trips WHERE trip_id NOT IN (SELECT trip_id FROM refuels);

INSERT INTO drive_readings (trip_id, offset_ms, speed_kmh) VALUES (1, 999999, 400);

UPDATE alerts SET status = 'CLOSED' WHERE ROWNUM = 1;

UPDATE alerts SET closed_at = raised_at - 1 WHERE ROWNUM = 1;

INSERT INTO vehicles (vehicle_id, engine_id, vehicle_type) VALUES (900001, 1, 'ICE');
SELECT vehicle_id, tank_capacity_l FROM vehicles WHERE vehicle_id = 900001;
ROLLBACK;

COLUMN constraint_name FORMAT A32
COLUMN table_name FORMAT A18
COLUMN delete_rule FORMAT A11
SELECT table_name, constraint_name,
       DECODE(constraint_type, 'P', 'PRIMARY KEY', 'R', 'FOREIGN KEY', 'U', 'UNIQUE',
              'C', CASE WHEN search_condition_vc LIKE '%IS NOT NULL' THEN 'NOT NULL' ELSE 'CHECK' END,
              constraint_type) AS type,
       status, validated, delete_rule
FROM   user_constraints
WHERE  table_name NOT LIKE 'STG%' AND table_name NOT LIKE 'BIN$%' AND constraint_type IN ('P', 'R', 'U', 'C')
ORDER  BY table_name, type, constraint_name;

SELECT status, validated, COUNT(*) AS constraints
FROM   user_constraints
WHERE  table_name NOT LIKE 'STG%' AND table_name NOT LIKE 'BIN$%' AND constraint_type IN ('P', 'R', 'U', 'C')
GROUP  BY status, validated;

SELECT COUNT(*) AS system_named_constraints
FROM   user_constraints
WHERE  constraint_name LIKE 'SYS%' AND table_name NOT LIKE 'STG%';
