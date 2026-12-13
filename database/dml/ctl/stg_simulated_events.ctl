-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
INFILE '..\..\..\data\processed\week\simulated_events_SIMULATED.csv' "STR '\n'"
TRUNCATE
INTO TABLE stg_simulated_events
FIELDS TERMINATED BY ','
TRAILING NULLCOLS
(vehicle_id CHAR(20), ved_trip_no CHAR(20), event_type CHAR(30), litres CHAR(20))
