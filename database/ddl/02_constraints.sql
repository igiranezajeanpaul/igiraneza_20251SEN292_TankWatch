-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET ECHO ON

ALTER TABLE engines ADD CONSTRAINT pk_engines PRIMARY KEY (engine_id) USING INDEX TABLESPACE tankwatch_idx;
ALTER TABLE engines ADD CONSTRAINT uq_engines_engine_spec UNIQUE (engine_spec) USING INDEX TABLESPACE tankwatch_idx;
ALTER TABLE engines ADD CONSTRAINT ck_engines_cylinders CHECK (cylinders BETWEEN 1 AND 16);
ALTER TABLE engines ADD CONSTRAINT ck_engines_displacement_l CHECK (displacement_l > 0 AND displacement_l <= 10);

ALTER TABLE vehicles ADD CONSTRAINT pk_vehicles PRIMARY KEY (vehicle_id) USING INDEX TABLESPACE tankwatch_idx;
ALTER TABLE vehicles ADD CONSTRAINT fk_vehicles_engines FOREIGN KEY (engine_id) REFERENCES engines (engine_id);
ALTER TABLE vehicles ADD CONSTRAINT ck_vehicles_vehicle_type CHECK (vehicle_type IN ('ICE', 'HEV', 'PHEV', 'EV'));
ALTER TABLE vehicles ADD CONSTRAINT ck_vehicles_weight CHECK (generalized_weight_lb > 0);
ALTER TABLE vehicles ADD CONSTRAINT ck_vehicles_tank_capacity_l CHECK (tank_capacity_l BETWEEN 20 AND 200);

ALTER TABLE trips ADD CONSTRAINT pk_trips PRIMARY KEY (trip_id) USING INDEX TABLESPACE tankwatch_idx;
ALTER TABLE trips ADD CONSTRAINT uq_trips_vehicle_trip UNIQUE (vehicle_id, ved_trip_no) USING INDEX TABLESPACE tankwatch_idx;
ALTER TABLE trips ADD CONSTRAINT fk_trips_vehicles FOREIGN KEY (vehicle_id) REFERENCES vehicles (vehicle_id);
ALTER TABLE trips ADD CONSTRAINT ck_trips_ved_trip_no CHECK (ved_trip_no > 0);
ALTER TABLE trips ADD CONSTRAINT ck_trips_start_time CHECK (start_time >= DATE '2017-11-01');

ALTER TABLE drive_readings ADD CONSTRAINT pk_drive_readings PRIMARY KEY (trip_id, offset_ms) USING INDEX TABLESPACE tankwatch_idx;
ALTER TABLE drive_readings ADD CONSTRAINT fk_drive_readings_trips FOREIGN KEY (trip_id) REFERENCES trips (trip_id) ON DELETE CASCADE;
ALTER TABLE drive_readings ADD CONSTRAINT ck_drive_readings_offset_ms CHECK (offset_ms >= 0);
ALTER TABLE drive_readings ADD CONSTRAINT ck_drive_readings_speed_kmh CHECK (speed_kmh BETWEEN 0 AND 250);
ALTER TABLE drive_readings ADD CONSTRAINT ck_drive_readings_maf_gps CHECK (maf_gps >= 0);
ALTER TABLE drive_readings ADD CONSTRAINT ck_drive_readings_stft CHECK (stft_bank1_pct BETWEEN -100 AND 100);
ALTER TABLE drive_readings ADD CONSTRAINT ck_drive_readings_ltft CHECK (ltft_bank1_pct BETWEEN -100 AND 100);

ALTER TABLE tank_readings ADD CONSTRAINT pk_tank_readings PRIMARY KEY (tank_reading_id) USING INDEX TABLESPACE tankwatch_idx;
ALTER TABLE tank_readings ADD CONSTRAINT uq_tank_readings_trip_point UNIQUE (trip_id, reading_point) USING INDEX TABLESPACE tankwatch_idx;
ALTER TABLE tank_readings ADD CONSTRAINT fk_tank_readings_trips FOREIGN KEY (trip_id) REFERENCES trips (trip_id) ON DELETE CASCADE;
ALTER TABLE tank_readings ADD CONSTRAINT ck_tank_readings_reading_point CHECK (reading_point IN ('PARKED', 'SETTLED', 'END'));
ALTER TABLE tank_readings ADD CONSTRAINT ck_tank_readings_level_l CHECK (level_l >= 0);
ALTER TABLE tank_readings ADD CONSTRAINT ck_tank_readings_data_source CHECK (data_source IN ('SIMULATED', 'SENSOR'));

ALTER TABLE refuels ADD CONSTRAINT pk_refuels PRIMARY KEY (refuel_id) USING INDEX TABLESPACE tankwatch_idx;
ALTER TABLE refuels ADD CONSTRAINT uq_refuels_trip_id UNIQUE (trip_id) USING INDEX TABLESPACE tankwatch_idx;
ALTER TABLE refuels ADD CONSTRAINT fk_refuels_trips FOREIGN KEY (trip_id) REFERENCES trips (trip_id);
ALTER TABLE refuels ADD CONSTRAINT ck_refuels_level_before_l CHECK (level_before_l >= 0);
ALTER TABLE refuels ADD CONSTRAINT ck_refuels_level_after_l CHECK (level_after_l > level_before_l);
ALTER TABLE refuels ADD CONSTRAINT ck_refuels_claimed_litres CHECK (claimed_litres > 0);
ALTER TABLE refuels ADD CONSTRAINT ck_refuels_data_source CHECK (data_source IN ('SIMULATED', 'SENSOR'));

ALTER TABLE alerts ADD CONSTRAINT pk_alerts PRIMARY KEY (alert_id) USING INDEX TABLESPACE tankwatch_idx;
ALTER TABLE alerts ADD CONSTRAINT uq_alerts_refuel_id UNIQUE (refuel_id) USING INDEX TABLESPACE tankwatch_idx;
ALTER TABLE alerts ADD CONSTRAINT fk_alerts_trips FOREIGN KEY (trip_id) REFERENCES trips (trip_id);
ALTER TABLE alerts ADD CONSTRAINT fk_alerts_refuels FOREIGN KEY (refuel_id) REFERENCES refuels (refuel_id) ON DELETE SET NULL;
ALTER TABLE alerts ADD CONSTRAINT ck_alerts_alert_type CHECK (alert_type IN ('FUEL_DROP', 'OVERSTATED_REFUEL'));
ALTER TABLE alerts ADD CONSTRAINT ck_alerts_status CHECK (status IN ('SUSPECTED', 'CONFIRMED', 'CLEARED'));
ALTER TABLE alerts ADD CONSTRAINT ck_alerts_missing_litres CHECK (missing_litres > 0);
ALTER TABLE alerts ADD CONSTRAINT ck_alerts_closed_at CHECK (closed_at IS NULL OR closed_at >= raised_at);

ALTER TABLE audit_log ADD CONSTRAINT pk_audit_log PRIMARY KEY (audit_id) USING INDEX TABLESPACE tankwatch_idx;
ALTER TABLE audit_log ADD CONSTRAINT fk_audit_log_alerts FOREIGN KEY (alert_id) REFERENCES alerts (alert_id);
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_new_status CHECK (new_status IN ('SUSPECTED', 'CONFIRMED', 'CLEARED'));
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_old_status CHECK (old_status IS NULL OR old_status IN ('SUSPECTED', 'CONFIRMED', 'CLEARED'));
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_status_change CHECK (old_status IS NULL OR old_status <> new_status);

ALTER TABLE simulated_events ADD CONSTRAINT pk_simulated_events PRIMARY KEY (event_id) USING INDEX TABLESPACE tankwatch_idx;
ALTER TABLE simulated_events ADD CONSTRAINT fk_simulated_events_trips FOREIGN KEY (trip_id) REFERENCES trips (trip_id) ON DELETE CASCADE;
ALTER TABLE simulated_events ADD CONSTRAINT ck_simulated_events_event_type CHECK (event_type IN ('THEFT_WHILE_PARKED', 'SLOPE_FALSE_DROP', 'OVERSTATED_REFUEL'));
ALTER TABLE simulated_events ADD CONSTRAINT ck_simulated_events_litres CHECK (litres > 0);

COLUMN constraint_name FORMAT A32
COLUMN table_name FORMAT A18
SELECT table_name, constraint_name, constraint_type, status, validated
FROM   user_constraints
WHERE  table_name NOT LIKE 'STG%' AND table_name NOT LIKE 'BIN$%'
ORDER  BY table_name, constraint_type, constraint_name;
