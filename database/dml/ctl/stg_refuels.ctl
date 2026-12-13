-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
INFILE '..\..\..\data\processed\week\refuels_SIMULATED.csv' "STR '\n'"
TRUNCATE
INTO TABLE stg_refuels
FIELDS TERMINATED BY ','
TRAILING NULLCOLS
(vehicle_id CHAR(20), ved_trip_no CHAR(20), level_before_l CHAR(20), level_after_l CHAR(20), claimed_litres CHAR(20))
