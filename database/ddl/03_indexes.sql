-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CREATE INDEX idx_vehicles_engine_id ON vehicles (engine_id) TABLESPACE tankwatch_idx;
CREATE INDEX idx_alerts_trip_id ON alerts (trip_id) TABLESPACE tankwatch_idx;
CREATE INDEX idx_audit_log_alert_id ON audit_log (alert_id) TABLESPACE tankwatch_idx;
CREATE INDEX idx_simulated_events_trip_id ON simulated_events (trip_id) TABLESPACE tankwatch_idx;

CREATE INDEX idx_trips_start_time ON trips (start_time) TABLESPACE tankwatch_idx;
CREATE INDEX idx_alerts_status_raised_at ON alerts (status, raised_at) TABLESPACE tankwatch_idx;
CREATE INDEX idx_trips_start_day ON trips (TRUNC(start_time)) TABLESPACE tankwatch_idx;

EXEC DBMS_STATS.GATHER_SCHEMA_STATS(USER);

EXPLAIN PLAN FOR
SELECT trip_id, offset_ms, speed_kmh FROM drive_readings WHERE speed_kmh > 115;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, NULL, 'BASIC +ROWS +COST'));

CREATE INDEX idx_drive_readings_speed_kmh ON drive_readings (speed_kmh, trip_id, offset_ms) TABLESPACE tankwatch_idx;
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'DRIVE_READINGS', cascade => TRUE);

EXPLAIN PLAN FOR
SELECT trip_id, offset_ms, speed_kmh FROM drive_readings WHERE speed_kmh > 115;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, NULL, 'BASIC +ROWS +COST'));

COLUMN index_name FORMAT A32
COLUMN table_name FORMAT A18
COLUMN tablespace_name FORMAT A16
SELECT i.table_name, i.index_name, i.index_type, i.uniqueness, i.tablespace_name,
       LISTAGG(c.column_name, ', ') WITHIN GROUP (ORDER BY c.column_position) AS columns
FROM   user_indexes i
JOIN   user_ind_columns c ON c.index_name = i.index_name
WHERE  i.table_name NOT LIKE 'STG%'
GROUP  BY i.table_name, i.index_name, i.index_type, i.uniqueness, i.tablespace_name
ORDER  BY i.table_name, i.index_name;
