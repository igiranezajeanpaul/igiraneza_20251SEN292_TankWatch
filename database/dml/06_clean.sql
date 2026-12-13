-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET ECHO ON
SET SERVEROUTPUT ON
SET LINESIZE 200

ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

SELECT 'stg_readings' AS staging_table, COUNT(*) AS rows_loaded FROM stg_readings
UNION ALL SELECT 'stg_vehicles', COUNT(*) FROM stg_vehicles
UNION ALL SELECT 'stg_tank_readings', COUNT(*) FROM stg_tank_readings
UNION ALL SELECT 'stg_refuels', COUNT(*) FROM stg_refuels
UNION ALL SELECT 'stg_simulated_events', COUNT(*) FROM stg_simulated_events;


CREATE TABLE stg_clean_log (
  step_no       NUMBER(3),
  table_name    VARCHAR2(30),
  step          VARCHAR2(120),
  rows_changed  NUMBER(10),
  done_at       DATE DEFAULT SYSDATE
) TABLESPACE tankwatch_data;

DECLARE
  n NUMBER;
  PROCEDURE log_step (p_no NUMBER, p_table VARCHAR2, p_step VARCHAR2, p_rows NUMBER) IS
  BEGIN
    INSERT INTO stg_clean_log (step_no, table_name, step, rows_changed) VALUES (p_no, p_table, p_step, p_rows);
  END;
BEGIN
  UPDATE stg_readings SET ltft_b2 = RTRIM(ltft_b2, CHR(13)) WHERE ltft_b2 LIKE '%' || CHR(13);
  n := SQL%ROWCOUNT; log_step(1, 'STG_READINGS', 'Remove Windows line-end characters from the last column', n);

  UPDATE stg_vehicles SET source_file = RTRIM(source_file, CHR(13)) WHERE source_file LIKE '%' || CHR(13);
  n := SQL%ROWCOUNT; log_step(2, 'STG_VEHICLES', 'Remove Windows line-end characters from the last column', n);

  UPDATE stg_tank_readings SET level_l = RTRIM(level_l, CHR(13)) WHERE level_l LIKE '%' || CHR(13);
  n := SQL%ROWCOUNT; log_step(3, 'STG_TANK_READINGS', 'Remove Windows line-end characters from the last column', n);

  UPDATE stg_refuels SET claimed_litres = RTRIM(claimed_litres, CHR(13)) WHERE claimed_litres LIKE '%' || CHR(13);
  n := SQL%ROWCOUNT; log_step(4, 'STG_REFUELS', 'Remove Windows line-end characters from the last column', n);

  UPDATE stg_simulated_events SET litres = RTRIM(litres, CHR(13)) WHERE litres LIKE '%' || CHR(13);
  n := SQL%ROWCOUNT; log_step(5, 'STG_SIMULATED_EVENTS', 'Remove Windows line-end characters from the last column', n);

  UPDATE stg_vehicles
  SET    veh_id = TRIM(veh_id), vehicle_type = TRIM(vehicle_type), vehicle_class = TRIM(vehicle_class),
         engine_spec = TRIM(engine_spec), transmission = TRIM(transmission), drive_wheels = TRIM(drive_wheels),
         generalized_weight = TRIM(generalized_weight)
  WHERE  veh_id <> TRIM(veh_id) OR vehicle_type <> TRIM(vehicle_type) OR vehicle_class <> TRIM(vehicle_class)
     OR  engine_spec <> TRIM(engine_spec) OR transmission <> TRIM(transmission)
     OR  drive_wheels <> TRIM(drive_wheels) OR generalized_weight <> TRIM(generalized_weight);
  n := SQL%ROWCOUNT; log_step(6, 'STG_VEHICLES', 'Trim spaces from every text column', n);

  UPDATE stg_vehicles SET transmission = NULL WHERE transmission = 'NO DATA';
  n := SQL%ROWCOUNT; log_step(7, 'STG_VEHICLES', 'Transmission NO DATA to NULL', n);

  UPDATE stg_vehicles SET vehicle_class = NULL WHERE vehicle_class = 'NO DATA';
  n := SQL%ROWCOUNT; log_step(8, 'STG_VEHICLES', 'Vehicle class NO DATA to NULL', n);

  UPDATE stg_vehicles SET drive_wheels = NULL WHERE drive_wheels = 'NO DATA';
  n := SQL%ROWCOUNT; log_step(9, 'STG_VEHICLES', 'Drive wheels NO DATA to NULL', n);

  UPDATE stg_vehicles SET generalized_weight = NULL WHERE generalized_weight = 'NO DATA';
  n := SQL%ROWCOUNT; log_step(10, 'STG_VEHICLES', 'Weight NO DATA to NULL, so it can become a number', n);

  UPDATE stg_vehicles SET transmission = UPPER(transmission) WHERE transmission <> UPPER(transmission);
  n := SQL%ROWCOUNT; log_step(11, 'STG_VEHICLES', 'Merge transmission spelling variants (upper case)', n);

  UPDATE stg_vehicles SET engine_spec = REGEXP_REPLACE(engine_spec, ' {2,}', ' ') WHERE engine_spec LIKE '%  %';
  n := SQL%ROWCOUNT; log_step(12, 'STG_VEHICLES', 'Collapse double spaces inside engine descriptions', n);

  DELETE FROM stg_vehicles
  WHERE  ROWID IN (SELECT rid FROM (SELECT ROWID AS rid,
                                           ROW_NUMBER() OVER (PARTITION BY veh_id ORDER BY ROWID) AS rn
                                    FROM   stg_vehicles)
                   WHERE rn > 1);
  n := SQL%ROWCOUNT; log_step(13, 'STG_VEHICLES', 'Remove duplicate vehicles', n);

  UPDATE stg_readings SET maf = NULL WHERE maf = 'NaN';
  n := SQL%ROWCOUNT; log_step(14, 'STG_READINGS', 'MAF NaN to NULL', n);

  UPDATE stg_readings SET stft_b1 = NULL WHERE stft_b1 = 'NaN';
  n := SQL%ROWCOUNT; log_step(15, 'STG_READINGS', 'Short term fuel trim bank 1 NaN to NULL', n);

  UPDATE stg_readings SET ltft_b1 = NULL WHERE ltft_b1 = 'NaN';
  n := SQL%ROWCOUNT; log_step(16, 'STG_READINGS', 'Long term fuel trim bank 1 NaN to NULL', n);

  DELETE FROM stg_readings
  WHERE  ROWID IN (SELECT rid FROM (SELECT ROWID AS rid,
                                           ROW_NUMBER() OVER (PARTITION BY veh_id, trip, timestamp_ms ORDER BY ROWID) AS rn
                                    FROM   stg_readings)
                   WHERE rn > 1);
  n := SQL%ROWCOUNT; log_step(17, 'STG_READINGS', 'Remove duplicate readings (same car, trip and time)', n);

  SELECT COUNT(*) INTO n FROM stg_readings
  WHERE  TO_NUMBER(day_num DEFAULT NULL ON CONVERSION ERROR) IS NULL
     OR  TO_NUMBER(veh_id DEFAULT NULL ON CONVERSION ERROR) IS NULL
     OR  TO_NUMBER(trip DEFAULT NULL ON CONVERSION ERROR) IS NULL
     OR  TO_NUMBER(timestamp_ms DEFAULT NULL ON CONVERSION ERROR) IS NULL
     OR  TO_NUMBER(vehicle_speed DEFAULT NULL ON CONVERSION ERROR) IS NULL
     OR  (maf IS NOT NULL AND TO_NUMBER(maf DEFAULT NULL ON CONVERSION ERROR) IS NULL);
  log_step(18, 'STG_READINGS', 'Check: rows whose numbers do not convert (none changed)', n);

  SELECT COUNT(*) INTO n FROM stg_tank_readings
  WHERE  TO_NUMBER(level_l DEFAULT NULL ON CONVERSION ERROR) IS NULL;
  log_step(19, 'STG_TANK_READINGS', 'Check: levels that do not convert (none changed)', n);

  COMMIT;
END;
/

COLUMN table_name FORMAT A18
COLUMN step FORMAT A60
SELECT step_no, table_name, step, rows_changed FROM stg_clean_log ORDER BY step_no;
