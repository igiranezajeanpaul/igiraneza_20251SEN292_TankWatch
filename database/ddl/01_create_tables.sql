-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET ECHO ON

CREATE SEQUENCE engines_seq START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE trips_seq START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE tank_readings_seq START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE refuels_seq START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE alerts_seq START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE audit_log_seq START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE simulated_events_seq START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE TABLE engines (
  engine_id       NUMBER(10) DEFAULT engines_seq.NEXTVAL CONSTRAINT nn_engines_engine_id NOT NULL,
  engine_spec     VARCHAR2(40) CONSTRAINT nn_engines_engine_spec NOT NULL,
  cylinders       NUMBER(2),
  fuel_system     VARCHAR2(20),
  displacement_l  NUMBER(3,1)
) TABLESPACE tankwatch_data;

CREATE TABLE vehicles (
  vehicle_id             NUMBER(6) CONSTRAINT nn_vehicles_vehicle_id NOT NULL,
  engine_id              NUMBER(10) CONSTRAINT nn_vehicles_engine_id NOT NULL,
  vehicle_type           VARCHAR2(4) CONSTRAINT nn_vehicles_vehicle_type NOT NULL,
  transmission           VARCHAR2(40),
  generalized_weight_lb  NUMBER(5),
  tank_capacity_l        NUMBER(5,1) DEFAULT 50 CONSTRAINT nn_vehicles_tank_capacity_l NOT NULL
) TABLESPACE tankwatch_data;

CREATE TABLE trips (
  trip_id      NUMBER(10) DEFAULT trips_seq.NEXTVAL CONSTRAINT nn_trips_trip_id NOT NULL,
  vehicle_id   NUMBER(6) CONSTRAINT nn_trips_vehicle_id NOT NULL,
  ved_trip_no  NUMBER(6) CONSTRAINT nn_trips_ved_trip_no NOT NULL,
  start_time   DATE CONSTRAINT nn_trips_start_time NOT NULL
) TABLESPACE tankwatch_data;

CREATE TABLE drive_readings (
  trip_id         NUMBER(10) CONSTRAINT nn_drive_readings_trip_id NOT NULL,
  offset_ms       NUMBER(9) CONSTRAINT nn_drive_readings_offset_ms NOT NULL,
  speed_kmh       NUMBER(5,1) CONSTRAINT nn_drive_readings_speed_kmh NOT NULL,
  maf_gps         NUMBER(7,2),
  stft_bank1_pct  NUMBER(6,2),
  ltft_bank1_pct  NUMBER(6,2)
) TABLESPACE tankwatch_data;

CREATE TABLE tank_readings (
  tank_reading_id  NUMBER(10) DEFAULT tank_readings_seq.NEXTVAL CONSTRAINT nn_tank_readings_tank_reading_id NOT NULL,
  trip_id          NUMBER(10) CONSTRAINT nn_tank_readings_trip_id NOT NULL,
  reading_point    VARCHAR2(10) CONSTRAINT nn_tank_readings_reading_point NOT NULL,
  level_l          NUMBER(5,2) CONSTRAINT nn_tank_readings_level_l NOT NULL,
  data_source      VARCHAR2(10) DEFAULT 'SIMULATED' CONSTRAINT nn_tank_readings_data_source NOT NULL
) TABLESPACE tankwatch_data;

CREATE TABLE refuels (
  refuel_id       NUMBER(10) DEFAULT refuels_seq.NEXTVAL CONSTRAINT nn_refuels_refuel_id NOT NULL,
  trip_id         NUMBER(10) CONSTRAINT nn_refuels_trip_id NOT NULL,
  level_before_l  NUMBER(5,2) CONSTRAINT nn_refuels_level_before_l NOT NULL,
  level_after_l   NUMBER(5,2) CONSTRAINT nn_refuels_level_after_l NOT NULL,
  claimed_litres  NUMBER(5,2) CONSTRAINT nn_refuels_claimed_litres NOT NULL,
  data_source     VARCHAR2(10) DEFAULT 'SIMULATED' CONSTRAINT nn_refuels_data_source NOT NULL
) TABLESPACE tankwatch_data;

CREATE TABLE alerts (
  alert_id         NUMBER(10) DEFAULT alerts_seq.NEXTVAL CONSTRAINT nn_alerts_alert_id NOT NULL,
  trip_id          NUMBER(10) CONSTRAINT nn_alerts_trip_id NOT NULL,
  refuel_id        NUMBER(10),
  alert_type       VARCHAR2(20) CONSTRAINT nn_alerts_alert_type NOT NULL,
  status           VARCHAR2(10) DEFAULT 'SUSPECTED' CONSTRAINT nn_alerts_status NOT NULL,
  missing_litres   NUMBER(6,2) CONSTRAINT nn_alerts_missing_litres NOT NULL,
  raised_at        DATE DEFAULT SYSDATE CONSTRAINT nn_alerts_raised_at NOT NULL,
  closed_at        DATE,
  resolution_note  VARCHAR2(400)
) TABLESPACE tankwatch_data;

CREATE TABLE audit_log (
  audit_id    NUMBER(10) DEFAULT audit_log_seq.NEXTVAL CONSTRAINT nn_audit_log_audit_id NOT NULL,
  alert_id    NUMBER(10) CONSTRAINT nn_audit_log_alert_id NOT NULL,
  old_status  VARCHAR2(10),
  new_status  VARCHAR2(10) CONSTRAINT nn_audit_log_new_status NOT NULL,
  changed_by  VARCHAR2(128) DEFAULT USER CONSTRAINT nn_audit_log_changed_by NOT NULL,
  changed_at  DATE DEFAULT SYSDATE CONSTRAINT nn_audit_log_changed_at NOT NULL
) TABLESPACE tankwatch_data;

CREATE TABLE simulated_events (
  event_id    NUMBER(10) DEFAULT simulated_events_seq.NEXTVAL CONSTRAINT nn_simulated_events_event_id NOT NULL,
  trip_id     NUMBER(10) CONSTRAINT nn_simulated_events_trip_id NOT NULL,
  event_type  VARCHAR2(20) CONSTRAINT nn_simulated_events_event_type NOT NULL,
  litres      NUMBER(6,2) CONSTRAINT nn_simulated_events_litres NOT NULL
) TABLESPACE tankwatch_data;

SELECT table_name, tablespace_name FROM user_tables ORDER BY table_name;
