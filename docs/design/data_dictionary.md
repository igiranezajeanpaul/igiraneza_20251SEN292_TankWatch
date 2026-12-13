# Data dictionary

TankWatch has 9 tables in the PDB `mon_20251sen292_igiraneza_t_db`, all in the `tankwatch_data` tablespace, with their indexes in `tankwatch_idx`. The scripts that build them are in `database/ddl/`.

Data sources: **VED** is the real Vehicle Energy Dataset, **SIMULATED** comes from `data/scripts/simulate_week.py`, and **SYSTEM** means TankWatch writes it.

Every constraint has a name. NOT NULL constraints use the prefix `nn_<table>_<column>`, which the course naming table doesn't list, so that no constraint ends up with a `SYS_C` name.

## Key choices across all tables

- **Surrogate keys** (a number from a sequence) for engines, trips, tank readings, refuels, alerts, the audit log and simulated events. None of these has a short, stable natural key, and other tables point at them, so a single number is the simplest thing to reference.
- **Natural key** for vehicles: `vehicle_id` is the VED vehicle number. It is already unique, short and never changes, so adding a second key would only duplicate it.
- **Composite natural key** for drive readings: `(trip_id, offset_ms)`. A reading is defined by its trip and its time within the trip, and the table holds 285,924 rows, so I didn't add another column just to number them.
- Sequences feed the surrogate keys through `DEFAULT <table>_seq.NEXTVAL`. I used this instead of identity columns because an identity column adds a NOT NULL constraint with a system name.

## engines

**Purpose:** one engine type, such as `4-FI 1.5L`. 73 types are shared by 384 cars.
**Normalization:** this table came out of the third normal form step in Phase II. Cylinders, fuel system and displacement depend on the engine type, not on the car, so keeping them in `vehicles` was a transitive dependency.
**Key:** surrogate `engine_id`. The description itself is unique.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| engine_id | NUMBER(10) | No | PK `pk_engines`, default `engines_seq.NEXTVAL` | Short number that vehicles point to |
| engine_spec | VARCHAR2(40) | No | UQ `uq_engines_engine_spec` | The engine description as VED writes it. Unique, because each type is stored once. Longest value is 28 characters |
| cylinders | NUMBER(2) | Yes | CK `ck_engines_cylinders` 1 to 16 | Read from the description. Empty for electric motors and for one description that doesn't give it (`2.4L`). The check stops impossible values |
| fuel_system | VARCHAR2(20) | Yes | None | FI, EFI, GAS/ELECTRIC and so on. Empty where VED wrote the description in a different style (`V6 3.5L`) |
| displacement_l | NUMBER(3,1) | Yes | CK `ck_engines_displacement_l` above 0, up to 10 | Engine size in litres. Empty for electric motors. 10 litres is above any car in the data |

## vehicles

**Purpose:** one car in the study, from the two VED static files.
**Normalization:** every column depends only on the car. The engine details were moved out to `engines`.
**Key:** natural `vehicle_id`.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| vehicle_id | NUMBER(6) | No | PK `pk_vehicles` | The VED vehicle number (VehId). Highest is 630 |
| engine_id | NUMBER(10) | No | FK `fk_vehicles_engines` → engines, NO ACTION | Every car has exactly one engine type |
| vehicle_type | VARCHAR2(4) | No | CK `ck_vehicles_vehicle_type` in ICE, HEV, PHEV, EV | The only four types VED uses. TankWatch's fuel checks apply to ICE |
| transmission | VARCHAR2(40) | Yes | None | Gearbox as VED gives it, in upper case after cleaning. Unknown for 289 cars |
| generalized_weight_lb | NUMBER(5) | Yes | CK `ck_vehicles_weight` above 0 | Approximate weight in pounds. Unknown for 16 cars |
| tank_capacity_l | NUMBER(5,1) | No | DEFAULT 50, CK `ck_vehicles_tank_capacity_l` 20 to 200 | VED has no tank size, so 50 litres is my assumption and the default. The check keeps it within real car and truck tanks |

## trips

**Purpose:** one journey of one car, from engine start to engine stop.
**Normalization:** the start time depends on the car and its trip number together, not on single readings. That was the partial dependency removed in Phase II.
**Key:** surrogate `trip_id`, because six other tables point at a trip, and one column is easier to reference than two. The VED pair stays unique.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| trip_id | NUMBER(10) | No | PK `pk_trips`, default `trips_seq.NEXTVAL` | The trip's number in TankWatch |
| vehicle_id | NUMBER(6) | No | FK `fk_trips_vehicles` → vehicles, NO ACTION | The car that made the trip |
| ved_trip_no | NUMBER(6) | No | CK `ck_trips_ved_trip_no` above 0, UQ `uq_trips_vehicle_trip` with vehicle_id | VED's trip number. VED reuses trip numbers across cars (41 times in this week), so it is unique only together with the car |
| start_time | DATE | No | CK `ck_trips_start_time` on or after 1 Nov 2017 | Converted from VED's DayNum. VED starts on 1 November 2017, so an earlier date means a conversion mistake |

## drive_readings

**Purpose:** one sensor reading during a trip, about every 0.7 seconds.
**Normalization:** speed, air flow and fuel trims depend on the whole key (the trip and the moment), and nothing else is stored here.
**Key:** composite natural key `(trip_id, offset_ms)`.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| trip_id | NUMBER(10) | No | PK part, FK `fk_drive_readings_trips` → trips, ON DELETE CASCADE | The trip the reading belongs to |
| offset_ms | NUMBER(9) | No | PK part, CK `ck_drive_readings_offset_ms` at least 0 | Milliseconds since the trip started. Longest trip is about 4.3 million ms. The reading time is `start_time + offset`, so it isn't stored twice |
| speed_kmh | NUMBER(5,1) | No | CK `ck_drive_readings_speed_kmh` 0 to 250 | Shows whether the car is moving. Highest real value is 127.3 |
| maf_gps | NUMBER(7,2) | Yes | CK `ck_drive_readings_maf_gps` at least 0 | Air flow into the engine, used to estimate fuel burned. Missing in 55,883 readings |
| stft_bank1_pct | NUMBER(6,2) | Yes | CK `ck_drive_readings_stft` −100 to 100 | Short-term fuel trim, a percentage correction to the fuel estimate |
| ltft_bank1_pct | NUMBER(6,2) | Yes | CK `ck_drive_readings_ltft` −100 to 100 | Long-term fuel trim |

## tank_readings

**Purpose:** a fuel level measured around a trip: PARKED (before the trip), SETTLED (after the car has moved) and END.
**Normalization:** the Phase 0 file had three level columns per trip, a repeating group. Here each level is its own row.
**Key:** surrogate `tank_reading_id`. A trip has at most one reading of each kind.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| tank_reading_id | NUMBER(10) | No | PK `pk_tank_readings`, default `tank_readings_seq.NEXTVAL` | The reading's number |
| trip_id | NUMBER(10) | No | FK `fk_tank_readings_trips` → trips, ON DELETE CASCADE; UQ `uq_tank_readings_trip_point` with reading_point | The trip the level belongs to |
| reading_point | VARCHAR2(10) | No | CK `ck_tank_readings_reading_point` in PARKED, SETTLED, END | The three moments the detection rule compares |
| level_l | NUMBER(5,2) | No | CK `ck_tank_readings_level_l` at least 0 | Litres in the tank |
| data_source | VARCHAR2(10) | No | DEFAULT 'SIMULATED', CK `ck_tank_readings_data_source` in SIMULATED, SENSOR | Keeps simulated levels apart from real sensor data if a real sensor is added later |

## refuels

**Purpose:** fuel added during the stop before a trip, with the litres the driver claimed.
**Normalization:** the levels and the claim depend only on the refuel. The car is found through the trip, so `vehicle_id` was removed (a transitive dependency).
**Key:** surrogate `refuel_id`. A stop has at most one refuel, so `trip_id` is unique.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| refuel_id | NUMBER(10) | No | PK `pk_refuels`, default `refuels_seq.NEXTVAL` | The refuel's number |
| trip_id | NUMBER(10) | No | FK `fk_refuels_trips` → trips, NO ACTION; UQ `uq_refuels_trip_id` | The trip that started after the refuel |
| level_before_l | NUMBER(5,2) | No | CK `ck_refuels_level_before_l` at least 0 | Level just before refuelling. The theft check uses it as the baseline |
| level_after_l | NUMBER(5,2) | No | CK `ck_refuels_level_after_l` greater than level_before_l | A refuel must raise the level |
| claimed_litres | NUMBER(5,2) | No | CK `ck_refuels_claimed_litres` above 0 | What the driver says was added. Compared with the measured gain |
| data_source | VARCHAR2(10) | No | DEFAULT 'SIMULATED', CK `ck_refuels_data_source` | Same reason as in tank_readings |

## alerts

**Purpose:** a possible fuel loss or an overstated refuel found by the detection rule.
**Normalization:** the car comes through the trip, so it isn't stored here.
**Key:** surrogate `alert_id`. One refuel claim gives at most one alert.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| alert_id | NUMBER(10) | No | PK `pk_alerts`, default `alerts_seq.NEXTVAL` | The alert's number |
| trip_id | NUMBER(10) | No | FK `fk_alerts_trips` → trips, NO ACTION | The trip after the stop where the problem was found |
| refuel_id | NUMBER(10) | Yes | FK `fk_alerts_refuels` → refuels, ON DELETE SET NULL; UQ `uq_alerts_refuel_id` | The claim an OVERSTATED_REFUEL alert is about. Empty for fuel drops |
| alert_type | VARCHAR2(20) | No | CK `ck_alerts_alert_type` in FUEL_DROP, OVERSTATED_REFUEL | The two problems TankWatch looks for |
| status | VARCHAR2(10) | No | DEFAULT 'SUSPECTED', CK `ck_alerts_status` in SUSPECTED, CONFIRMED, CLEARED | Every alert starts as suspected |
| missing_litres | NUMBER(6,2) | No | CK `ck_alerts_missing_litres` above 0 | Litres missing, or litres claimed above the measured gain |
| raised_at | DATE | No | DEFAULT SYSDATE | When the alert was raised. Loaded alerts use the trip's start time |
| closed_at | DATE | Yes | CK `ck_alerts_closed_at` not before raised_at | When the fleet manager closed it |
| resolution_note | VARCHAR2(400) | Yes | None | The manager's note on what happened |

## audit_log

**Purpose:** one change of an alert's status.
**Normalization:** each row records a single change and depends only on its own key.
**Key:** surrogate `audit_id`.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| audit_id | NUMBER(10) | No | PK `pk_audit_log`, default `audit_log_seq.NEXTVAL` | The entry's number |
| alert_id | NUMBER(10) | No | FK `fk_audit_log_alerts` → alerts, NO ACTION | The alert that changed |
| old_status | VARCHAR2(10) | Yes | CK `ck_audit_log_old_status` | Status before the change. Empty for the row made when the alert is raised |
| new_status | VARCHAR2(10) | No | CK `ck_audit_log_new_status` | Status after the change |
| changed_by | VARCHAR2(128) | No | DEFAULT USER | Database user who made the change. 128 is Oracle's longest user name |
| changed_at | DATE | No | DEFAULT SYSDATE | When the change happened |

Table-level check `ck_audit_log_status_change`: the old and new status can't be the same, because a row that changes nothing is not a change.

## simulated_events

**Purpose:** what really happened during a stop in the simulation: a theft, a slope drop or an overstated claim. Used only to test whether the alerts are right.
**Normalization:** each column depends only on the event.
**Key:** surrogate `event_id`.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| event_id | NUMBER(10) | No | PK `pk_simulated_events`, default `simulated_events_seq.NEXTVAL` | The event's number |
| trip_id | NUMBER(10) | No | FK `fk_simulated_events_trips` → trips, ON DELETE CASCADE | The trip that started after the event |
| event_type | VARCHAR2(20) | No | CK `ck_simulated_events_event_type` | THEFT_WHILE_PARKED, SLOPE_FALSE_DROP or OVERSTATED_REFUEL |
| litres | NUMBER(6,2) | No | CK `ck_simulated_events_litres` above 0 | Litres stolen, falsely missing or over-claimed |

## Referential actions

| Rule | Oracle support | What happens when the parent changes | When and why to apply it |
|---|---|---|---|
| ON DELETE CASCADE | Supported | Deleting the parent deletes its child rows too | When a child row means nothing without its parent, such as the readings of a trip |
| ON DELETE SET NULL | Supported (FK column must be nullable) | Deleting the parent keeps the child rows but empties their foreign key | When the child must stay on record even after the parent goes, such as an alert that outlives a deleted refuel record |
| NO ACTION / RESTRICT | NO ACTION is Oracle's default (no clause written). RESTRICT is not an Oracle keyword | Deleting a parent that still has children fails with ORA-02292, and nothing is deleted | When the history must never disappear by accident, such as a car's trips or an alert's audit trail |
| ON UPDATE CASCADE | Not supported in Oracle | Oracle has no automatic way to pass a changed key to child rows | Avoided by design: keys never change (see below) |

### Foreign-key decision table

| Foreign key name | Child table | Parent table | Rule chosen | Why this rule |
|---|---|---|---|---|
| fk_vehicles_engines | VEHICLES | ENGINES | NO ACTION | An engine type can't be deleted while cars still use it |
| fk_trips_vehicles | TRIPS | VEHICLES | NO ACTION | A car's trip history must never be lost by deleting the car |
| fk_drive_readings_trips | DRIVE_READINGS | TRIPS | ON DELETE CASCADE | A reading means nothing without its trip |
| fk_tank_readings_trips | TANK_READINGS | TRIPS | ON DELETE CASCADE | A tank level belongs to one trip and has no use alone |
| fk_refuels_trips | REFUELS | TRIPS | NO ACTION | A refuel claim is evidence about money, so its trip can't be deleted while it exists |
| fk_alerts_trips | ALERTS | TRIPS | NO ACTION | Alerts are never lost, so a trip with an alert can't be deleted |
| fk_alerts_refuels | ALERTS | REFUELS | ON DELETE SET NULL | If a refuel record is removed, the alert stays as a record of what was found |
| fk_audit_log_alerts | AUDIT_LOG | ALERTS | NO ACTION | The audit trail must never disappear |
| fk_simulated_events_trips | SIMULATED_EVENTS | TRIPS | ON DELETE CASCADE | Test data only; it goes with its trip |

### How I handle key updates

Oracle has no ON UPDATE CASCADE, so TankWatch never changes a primary key. The surrogate keys come from sequences and mean nothing outside the database, so there's never a business reason to change them. The one natural key, `vehicle_id`, is VED's own number and is fixed. If a key ever had to change, I would insert a new parent row, move the child rows to it with an UPDATE, and then delete the old parent, all in one transaction.

## Indexes

Oracle doesn't index foreign keys by itself. Some of mine are already covered by a primary key or unique index that starts with the same column, so they don't need a second index.

| Index | Table (columns) | Why |
|---|---|---|
| idx_vehicles_engine_id | vehicles (engine_id) | Foreign key to engines |
| idx_alerts_trip_id | alerts (trip_id) | Foreign key to trips; also used to find a trip's alerts |
| idx_audit_log_alert_id | audit_log (alert_id) | Foreign key to alerts; shows an alert's history |
| idx_simulated_events_trip_id | simulated_events (trip_id) | Foreign key to trips; also used in the cascade delete |
| uq_trips_vehicle_trip | trips (vehicle_id, ved_trip_no) | Composite unique index. Also covers the foreign key to vehicles |
| pk_drive_readings | drive_readings (trip_id, offset_ms) | Primary key. Also covers the foreign key to trips |
| uq_tank_readings_trip_point | tank_readings (trip_id, reading_point) | Unique index. Also covers the foreign key to trips |
| uq_refuels_trip_id | refuels (trip_id) | Unique index. Also covers the foreign key to trips |
| uq_alerts_refuel_id | alerts (refuel_id) | Unique index. Also covers the foreign key to refuels |
| idx_trips_start_time | trips (start_time) | Trips are often sorted and filtered by time |
| idx_alerts_status_raised_at | alerts (status, raised_at) | Composite. Open alerts are listed by status, newest first |
| idx_trips_start_day | trips (TRUNC(start_time)) | Function-based. The daily summary view groups by day |
| idx_drive_readings_speed_kmh | drive_readings (speed_kmh, trip_id, offset_ms) | Finding high-speed readings. It holds every column the speeding query reads, so Oracle answers from the index without visiting the table. A plain index on speed_kmh alone was tried first and Oracle still chose a full scan, because the ~1,700 matches are spread across the whole table. Used for the before/after execution plan |

## Views

| View | Kind | What it is for |
|---|---|---|
| vw_trip_report | Reporting | Joins trips, vehicles, engines and tank readings into one row per trip, with reading count and top speed |
| vw_daily_trip_summary | Summary (GROUP BY) | Trips, vehicles and alerts per day |
| vw_open_alerts | Protected, WITH READ ONLY | The alerts a fleet manager needs to look at. Read-only, because alerts must only change through TankWatch's own logic, never by editing a report |
| vw_fuel_drop_alerts | Protected, WITH CHECK OPTION | Fuel-drop alerts only. Rows can be changed through it, but the check option rejects any row that wouldn't be a fuel drop |
