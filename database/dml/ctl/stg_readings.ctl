-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
INFILE '..\..\..\data\raw\VED_180221_week.csv' "STR '\n'"
TRUNCATE
INTO TABLE stg_readings
FIELDS TERMINATED BY ','
TRAILING NULLCOLS
(day_num CHAR(40), veh_id CHAR(40), trip CHAR(40), timestamp_ms CHAR(40), latitude CHAR(40),
 longitude CHAR(40), vehicle_speed CHAR(40), maf CHAR(40), engine_rpm CHAR(40), absolute_load CHAR(40),
 oat CHAR(40), fuel_rate CHAR(40), ac_power_kw CHAR(40), ac_power_w CHAR(40), heater_power_w CHAR(40),
 hv_batt_current CHAR(40), hv_batt_soc CHAR(40), hv_batt_voltage CHAR(40), stft_b1 CHAR(40),
 stft_b2 CHAR(40), ltft_b1 CHAR(40), ltft_b2 CHAR(40))
