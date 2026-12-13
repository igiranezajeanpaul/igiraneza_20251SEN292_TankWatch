-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
INFILE '..\..\..\data\staging\ved_static_vehicles.csv' "STR '\n'"
TRUNCATE
PRESERVE BLANKS
INTO TABLE stg_vehicles
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(veh_id CHAR(60), vehicle_type CHAR(60), vehicle_class CHAR(60), engine_spec CHAR(60),
 transmission CHAR(60), drive_wheels CHAR(60), generalized_weight CHAR(60), source_file CHAR(60))
