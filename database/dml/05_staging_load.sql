-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET ECHO ON

CREATE TABLE stg_readings (
  day_num          VARCHAR2(40),
  veh_id           VARCHAR2(40),
  trip             VARCHAR2(40),
  timestamp_ms     VARCHAR2(40),
  latitude         VARCHAR2(40),
  longitude        VARCHAR2(40),
  vehicle_speed    VARCHAR2(40),
  maf              VARCHAR2(40),
  engine_rpm       VARCHAR2(40),
  absolute_load    VARCHAR2(40),
  oat              VARCHAR2(40),
  fuel_rate        VARCHAR2(40),
  ac_power_kw      VARCHAR2(40),
  ac_power_w       VARCHAR2(40),
  heater_power_w   VARCHAR2(40),
  hv_batt_current  VARCHAR2(40),
  hv_batt_soc      VARCHAR2(40),
  hv_batt_voltage  VARCHAR2(40),
  stft_b1          VARCHAR2(40),
  stft_b2          VARCHAR2(40),
  ltft_b1          VARCHAR2(40),
  ltft_b2          VARCHAR2(40)
) TABLESPACE tankwatch_data;

CREATE TABLE stg_vehicles (
  veh_id              VARCHAR2(60),
  vehicle_type        VARCHAR2(60),
  vehicle_class       VARCHAR2(60),
  engine_spec         VARCHAR2(60),
  transmission        VARCHAR2(60),
  drive_wheels        VARCHAR2(60),
  generalized_weight  VARCHAR2(60),
  source_file         VARCHAR2(60)
) TABLESPACE tankwatch_data;

CREATE TABLE stg_tank_readings (
  vehicle_id     VARCHAR2(20),
  ved_trip_no    VARCHAR2(20),
  reading_point  VARCHAR2(20),
  level_l        VARCHAR2(20)
) TABLESPACE tankwatch_data;

CREATE TABLE stg_refuels (
  vehicle_id      VARCHAR2(20),
  ved_trip_no     VARCHAR2(20),
  level_before_l  VARCHAR2(20),
  level_after_l   VARCHAR2(20),
  claimed_litres  VARCHAR2(20)
) TABLESPACE tankwatch_data;

CREATE TABLE stg_simulated_events (
  vehicle_id   VARCHAR2(20),
  ved_trip_no  VARCHAR2(20),
  event_type   VARCHAR2(30),
  litres       VARCHAR2(20)
) TABLESPACE tankwatch_data;
