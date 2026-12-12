# Normalization: from the raw VED files to Third Normal Form

All the example rows below are real rows from `data/raw/`. Most come from car 531, which made 9 trips in the week of 21 February 2018. Cars 484 and 557 appear because they have the same engine, and that matters at the third step. Rows from the simulated files are labelled as such.

To keep the tables readable I only show the columns TankWatch keeps. The other 15 raw columns are dropped, and the [field mapping](#field-mapping) at the end says why for each one.

## Entities

Reading the raw files and the Phase I process, I found these entities.

| Entity | Where it comes from |
|---|---|
| Engine | The engine description that many cars share (`4-FI 2.4L` is used by 48 cars) |
| Vehicle | One row of a static file |
| Trip | A car and a trip number in the weekly file |
| Drive reading | One row of the weekly file |
| Tank reading | Simulated fuel level, three per trip |
| Refuel | Simulated refuel during a stop, with the driver's claim |
| Alert | Raised by TankWatch (Phase I process) |
| Audit log | One row per change of an alert's status (Phase I process) |
| Simulated event | The theft, slope drop or overstated claim I planted, used only for testing |

That is 9 tables. Since Phase I I have added `engines` and `drive_readings`. The Phase 0 files summarised each trip into one row, but the assignment asks me to show where every raw value ends up, so the readings need their own table.

There is no many-to-many relationship in this data. A reading belongs to one trip, a trip to one car, and a car has one engine. If TankWatch later records which drivers use which cars, that would be many-to-many and would need a junction table, but VED has no drivers.

## UNF: the raw data as one record per trip

A trip, as a person would describe it, holds the car's details once and then a long list of readings. The weekly CSV flattens the list into rows, and the car's details sit in a separate file, but this is the shape of the data before any normalizing.

```json
{ "VehId": 531, "Vehicle Type": "ICE", "Engine Configuration & Displacement": "4-FI 1.5L",
  "Transmission": "5-SP AUTOMATIC", "Generalized_Weight": 2500,
  "Trip": 1269, "DayNum": 117.462691704,
  "readings": [
    { "Timestamp(ms)": 0,    "Vehicle Speed[km/h]": 32, "MAF[g/sec]": 15.6899995804, "STFT B1": 11.71875, "LTFT B1": 6.25 },
    { "Timestamp(ms)": 700,  "Vehicle Speed[km/h]": 36, "MAF[g/sec]": 17.6000003815, "STFT B1": 11.71875, "LTFT B1": 6.25 },
    { "Timestamp(ms)": 1700, "Vehicle Speed[km/h]": 39, "MAF[g/sec]": 17.6000003815, "STFT B1": 11.71875, "LTFT B1": 6.25 },
    "... 787 more readings"
  ] }
```

The same data as a table, one row per trip:

| VehId | Vehicle Type | Engine | Transmission | Weight | Trip | DayNum | Readings (ms / km/h / MAF / STFT / LTFT) |
|---|---|---|---|---|---|---|---|
| 531 | ICE | 4-FI 1.5L | 5-SP AUTOMATIC | 2500 | 1264 | 115.950525463 | 0 / 4 / 3.24000000954 / 3.90625 / 7.03125; … (492 readings) |
| 531 | ICE | 4-FI 1.5L | 5-SP AUTOMATIC | 2500 | 1269 | 117.462691704 | 0 / 32 / 15.6899995804 / 11.71875 / 6.25; 700 / 36 / 17.6000003815 / 11.71875 / 6.25; … (790 readings) |
| 557 | ICE | 6-FI 3.5L | NO DATA | 4500 | 1113 | 114.427083593 | 0 / 73 / 24.2999992371 / -0.78125 / 0.78125; … (574 readings) |
| 484 | ICE | 6-FI 3.5L | NO DATA | 3500 | 1222 | 113.943359806 | 0 / 65 / 4.90000009537 / -8.59375 / -4.6875; … (539 readings) |

Two things break the rules here. The readings column is a repeating group, a list of many values in one cell. The engine cell also holds three separate facts: the number of cylinders (4), the fuel system (FI, fuel injection) and the displacement (1.5 litres).

## 1NF: one value per cell

| VehId | Trip | Timestamp_ms | DayNum | Vehicle Type | Cylinders | Fuel System | Displacement_L | Transmission | Weight | Speed | MAF | STFT B1 | LTFT B1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 531 | 1269 | 0 | 117.462691704 | ICE | 4 | FI | 1.5 | 5-SP AUTOMATIC | 2500 | 32 | 15.6899995804 | 11.71875 | 6.25 |
| 531 | 1269 | 700 | 117.462691704 | ICE | 4 | FI | 1.5 | 5-SP AUTOMATIC | 2500 | 36 | 17.6000003815 | 11.71875 | 6.25 |
| 531 | 1269 | 1700 | 117.462691704 | ICE | 4 | FI | 1.5 | 5-SP AUTOMATIC | 2500 | 39 | 17.6000003815 | 11.71875 | 6.25 |
| 557 | 1113 | 0 | 114.427083593 | ICE | 6 | FI | 3.5 | NO DATA | 4500 | 73 | 24.2999992371 | -0.78125 | 0.78125 |
| 484 | 1222 | 0 | 113.943359806 | ICE | 6 | FI | 3.5 | NO DATA | 3500 | 65 | 4.90000009537 | -8.59375 | -4.6875 |

Key: (VehId, Trip, Timestamp_ms).

- I removed the **repeating group** of readings by giving each reading its own row.
- I split the engine cell into cylinders, fuel system and displacement, because one cell held three values.

Trip alone cannot be part of a smaller key. In this one week, 41 trip numbers are used by more than one car. Trip 610, for example, belongs to cars 220, 288 and 581. VehId has to stay in the key.

## 2NF: remove partial dependencies

In 1NF, many columns depend on only part of the key, so the same values repeat on every reading. Car 531's engine and weight are written 790 times for trip 1269 alone.

**VEHICLE**, key VehId

| VehId | Vehicle Type | Cylinders | Fuel System | Displacement_L | Transmission | Weight |
|---|---|---|---|---|---|---|
| 484 | ICE | 6 | FI | 3.5 | NO DATA | 3500 |
| 531 | ICE | 4 | FI | 1.5 | 5-SP AUTOMATIC | 2500 |
| 557 | ICE | 6 | FI | 3.5 | NO DATA | 4500 |

**TRIP**, key (VehId, Trip)

| VehId | Trip | DayNum |
|---|---|---|
| 531 | 1264 | 115.950525463 |
| 531 | 1269 | 117.462691704 |
| 557 | 1113 | 114.427083593 |
| 484 | 1222 | 113.943359806 |

**DRIVE_READING**, key (VehId, Trip, Timestamp_ms)

| VehId | Trip | Timestamp_ms | Speed | MAF | STFT B1 | LTFT B1 |
|---|---|---|---|---|---|---|
| 531 | 1269 | 0 | 32 | 15.6899995804 | 11.71875 | 6.25 |
| 531 | 1269 | 700 | 36 | 17.6000003815 | 11.71875 | 6.25 |
| 531 | 1269 | 1700 | 39 | 17.6000003815 | 11.71875 | 6.25 |
| 557 | 1113 | 0 | 73 | 24.2999992371 | -0.78125 | 0.78125 |

- Vehicle type, engine parts, transmission and weight depend only on VehId, which is a **partial dependency** on the key, so they move to VEHICLE.
- DayNum is the trip's start time, so it depends only on (VehId, Trip), a **partial dependency**, and moves to TRIP.
- Speed, MAF and the two fuel trims depend on the whole key, so they stay in DRIVE_READING.

## 3NF: remove transitive dependencies

Cars 484 and 557 both have a `6-FI 3.5L` engine, and in the full static file 48 cars have `4-FI 2.4L`. In VEHICLE the cylinders, fuel system and displacement depend on which engine the car has, not on the car itself: VehId → engine → cylinders, fuel system, displacement. That is a **transitive dependency**, so the engine details move to ENGINES.

**ENGINES**, key engine_id

| engine_id | engine_spec | cylinders | fuel_system | displacement_l |
|---|---|---|---|---|
| 1 | 4-FI 1.5L | 4 | FI | 1.5 |
| 2 | 6-FI 3.5L | 6 | FI | 3.5 |
| 3 | 4-FI 2.4L | 4 | FI | 2.4 |

**VEHICLES**, key vehicle_id

| vehicle_id | engine_id | vehicle_type | transmission | generalized_weight_lb | tank_capacity_l |
|---|---|---|---|---|---|
| 484 | 2 | ICE | NO DATA | 3500 | 50 |
| 531 | 1 | ICE | 5-SP AUTOMATIC | 2500 | 50 |
| 557 | 2 | ICE | NO DATA | 4500 | 50 |
| 575 | 3 | ICE | NO DATA | 4000 | 50 |

I also give trips a single-column key, `trip_id`, and keep the VED trip number as a unique column together with the car. Other tables then point to a trip with one column instead of two.

**TRIPS**, key trip_id, unique (vehicle_id, ved_trip_no)

| trip_id | vehicle_id | ved_trip_no | start_time |
|---|---|---|---|
| 101 | 531 | 1264 | 23-Feb-2018 22:48:45 |
| 102 | 531 | 1269 | 25-Feb-2018 11:06:17 |
| 103 | 557 | 1113 | 22-Feb-2018 10:15:00 |

**DRIVE_READINGS**, key (trip_id, offset_ms)

| trip_id | offset_ms | speed_kmh | maf_gps | stft_bank1_pct | ltft_bank1_pct |
|---|---|---|---|---|---|
| 102 | 0 | 32 | 15.69 | 11.71875 | 6.25 |
| 102 | 700 | 36 | 17.60 | 11.71875 | 6.25 |
| 102 | 1700 | 39 | 17.60 | 11.71875 | 6.25 |

The engine_id and trip_id values are examples. Oracle will generate the real ones when the data is loaded in Phase IV. The tank capacity of 50 litres is my assumption, because VED does not give it.

### TankWatch's own records (simulated)

The same rules apply to the simulated files from Phase 0.

`tank_readings_SIMULATED.csv` keeps three fuel levels for each trip in three columns:

| vehicle_id | trip_id | parked_level_l | settled_level_l | end_level_l |
|---|---|---|---|---|
| 531 | 1264 | 25.38 | 25.73 | 25.20 |
| 531 | 1269 | 18.57 | 24.85 | 25.01 |
| 531 | 1270 | 24.18 | 24.21 | 24.66 |

Three columns of the same kind of value are a **repeating group**, so in 1NF each level becomes its own row with a `reading_point`. After that, `vehicle_id` depends on the trip, not on the reading (trip_id → vehicle_id), which is a **transitive dependency** once trips have their own key, so it is removed.

**TANK_READINGS**, key tank_reading_id, unique (trip_id, reading_point)

| tank_reading_id | trip_id | reading_point | level_l | data_source |
|---|---|---|---|---|
| 1 | 101 | PARKED | 25.38 | SIMULATED |
| 2 | 101 | SETTLED | 25.73 | SIMULATED |
| 3 | 101 | END | 25.20 | SIMULATED |
| 4 | 102 | PARKED | 18.57 | SIMULATED |
| 5 | 102 | SETTLED | 24.85 | SIMULATED |

These rows also show the rule working. Trip 1264 ended with 25.20 litres, and before trip 1269 the parked level read 18.57, a drop of 6.63 litres, so TankWatch suspects theft. After the car moved, the level settled at 24.85, only 0.35 litres below 25.20, so the alert is cleared. The simulation file confirms this was a planted slope drop of 6.11 litres.

`refuels_SIMULATED.csv` has the same transitive dependency (vehicle_id with the trip), so refuels also point only to `trip_id`. Alerts and the audit log are not in any data file. They come from the Phase I process and are shown in the ERD and the data dictionary.

### Final 3NF tables

| Table | Primary key | Foreign keys |
|---|---|---|
| engines | engine_id | |
| vehicles | vehicle_id | engine_id → engines |
| trips | trip_id | vehicle_id → vehicles |
| drive_readings | (trip_id, offset_ms) | trip_id → trips |
| tank_readings | tank_reading_id | trip_id → trips |
| refuels | refuel_id | trip_id → trips |
| alerts | alert_id | trip_id → trips, refuel_id → refuels |
| audit_log | audit_id | alert_id → alerts |
| simulated_events | event_id | trip_id → trips |

## Field mapping

Every column in the three raw files. The conversion column is my cleaning checklist for Phase IV.

### Weekly file `VED_180221_week.csv`

| Raw field | Goes to | Conversion needed, or why it is dropped |
|---|---|---|
| DayNum | trips.start_time | Fractional days to DATE: 1 Nov 2017 00:00 + (DayNum − 1) days |
| VehId | trips.vehicle_id | Number, kept as is |
| Trip | trips.ved_trip_no | Number, kept as is |
| Timestamp(ms) | drive_readings.offset_ms | Number, kept as is. The reading time is start_time + offset, so it is not stored twice |
| Latitude[deg] | Dropped | Shows where a private car drove. TankWatch does not need location |
| Longitude[deg] | Dropped | Same reason as latitude |
| Vehicle Speed[km/h] | drive_readings.speed_kmh | Text to NUMBER |
| MAF[g/sec] | drive_readings.maf_gps | Text to NUMBER, `NaN` to NULL, round away storage noise |
| Engine RPM[RPM] | Dropped | Speed already shows whether the car is moving |
| Absolute Load[%] | Dropped | Not used by the fuel estimate or the theft rule |
| OAT[DegC] | Dropped | Outside temperature, not used by the rule |
| Fuel Rate[L/hr] | Dropped | Empty in all 17,154 rows of the 5 TankWatch cars (95% empty overall) |
| Air Conditioning Power[kW] | Dropped | Not about fuel; 95% empty |
| Air Conditioning Power[Watts] | Dropped | Not about fuel; 85% empty |
| Heater Power[Watts] | Dropped | Not about fuel; 97% empty |
| HV Battery Current[A] | Dropped | Hybrid and electric battery data; TankWatch cars are petrol |
| HV Battery SOC[%] | Dropped | Same reason |
| HV Battery Voltage[V] | Dropped | Same reason |
| Short Term Fuel Trim Bank 1[%] | drive_readings.stft_bank1_pct | Text to NUMBER, `NaN` to NULL |
| Short Term Fuel Trim Bank 2[%] | Dropped | Only on V-engines; the Phase 0 fuel estimate uses bank 1 |
| Long Term Fuel Trim Bank 1[%] | drive_readings.ltft_bank1_pct | Text to NUMBER, `NaN` to NULL |
| Long Term Fuel Trim Bank 2[%] | Dropped | Same reason as short term bank 2 |

### Static files `VED_Static_Data_ICE&HEV.xlsx` and `VED_Static_Data_PHEV&EV.xlsx`

| Raw field | Goes to | Conversion needed, or why it is dropped |
|---|---|---|
| VehId | vehicles.vehicle_id | Number, kept as is |
| Vehicle Type / EngineType | vehicles.vehicle_type | Same column with two names; merge into one |
| Vehicle Class | Dropped | `NO DATA` for 352 of the 357 petrol and hybrid cars |
| Engine Configuration & Displacement | engines.engine_spec, engines.cylinders, engines.fuel_system, engines.displacement_l | Trim spaces; split into three values; 27 irregular spellings (`V6 3.5L`, `I-4 1.8L`) need their own rules; displacement text to NUMBER |
| Transmission | vehicles.transmission | `NO DATA` and blank to NULL; make the case consistent |
| Drive Wheels | Dropped | `NO DATA` for every petrol and hybrid car |
| Generalized_Weight | vehicles.generalized_weight_lb | `NO DATA` to NULL, then text to NUMBER |
| (not in VED) | vehicles.tank_capacity_l | My assumption: 50 litres |

## Tracing one record

This is the record I will open in class: line 196,438 of `VED_180221_week.csv`, the first reading of car 531's trip 1269.

```
117.462691704,531,1269,0,42.26008,-83.7086119444,32,15.6899995804,1624,14.509803772,NaN,NaN,NaN,NaN,NaN,NaN,NaN,NaN,11.71875,NaN,6.25,NaN
```

| Value | Raw field | Where it ends up |
|---|---|---|
| 117.462691704 | DayNum | trips.start_time = 25 Feb 2018 11:06:17 (trip 102) |
| 531 | VehId | trips.vehicle_id, which points to vehicles.vehicle_id 531 |
| 1269 | Trip | trips.ved_trip_no |
| 0 | Timestamp(ms) | drive_readings.offset_ms |
| 42.26008, -83.7086119444 | Latitude, Longitude | Dropped (location) |
| 32 | Vehicle Speed | drive_readings.speed_kmh |
| 15.6899995804 | MAF | drive_readings.maf_gps = 15.69 |
| 1624 | Engine RPM | Dropped |
| 14.509803772 | Absolute Load | Dropped |
| NaN (×8) | OAT, Fuel Rate, both AC columns, Heater, three HV Battery columns | Dropped |
| 11.71875 | STFT Bank 1 | drive_readings.stft_bank1_pct |
| NaN | STFT Bank 2 | Dropped |
| 6.25 | LTFT Bank 1 | drive_readings.ltft_bank1_pct |
| NaN | LTFT Bank 2 | Dropped |

Car 531's static row then fills `vehicles` (ICE, 5-SP AUTOMATIC, 2,500 lb) and `engines` (`4-FI 1.5L`: 4 cylinders, FI, 1.5 litres).
