# TankWatch data

## Source
Vehicle Energy Dataset (VED), https://github.com/gsoh/VED, Apache License 2.0 (copy in `VED_LICENSE.txt`).
Paper: Oh, LeBlanc and Peng, https://arxiv.org/abs/1905.02081.

The full VED covers 383 personal cars in Ann Arbor, Michigan (November 2017 to November 2018).
TankWatch uses a subset: 5 petrol cars, the 22 weekly files of Part 1 (November 2017 to early April 2018),
533,433 raw records.

## What is real and what is simulated
VED has **no tank level, refuel or theft data**, so I **simulate** them with a script and label them.

| File in `processed/` | Rows | Origin |
|---|---|---|
| `vehicles.csv` | 5 | VED static data; 50 L tank size is assumed |
| `trips.csv` | 769 | Derived from VED (distance from speed, fuel from mass air flow) |
| `tank_readings_SIMULATED.csv` | 769 | Simulated |
| `refuels_SIMULATED.csv` | 19 | Simulated |
| `ground_truth_SIMULATED.csv` | 127 | Simulated events, used only to score the detection rule |

The files in `processed/` are changed: I selected cars and columns, dropped GPS, and summarised the records into trips.
No file in `processed/` contains GPS positions, names or number plates. The unchanged originals are in `raw/` and are described in [`dataset_card.md`](dataset_card.md).

## Columns
- `vehicles`: vehicle_id, engine, generalized_weight_lb, tank_capacity_l_ASSUMED
- `trips`: vehicle_id, trip_id (VED trip number, unique per car), day_num (day 1 = 1 Nov 2017), distance_km, fuel_used_l, data_source
- `tank_readings`: vehicle_id, trip_id, parked_level_l (before moving), settled_level_l (after moving), end_level_l, data_source
- `refuels`: vehicle_id, before_trip_id, level_before_l, level_after_l, claimed_litres, data_source
- `ground_truth`: vehicle_id, before_trip_id, event_type, litres

## Assumptions
Air-fuel ratio 14.08, petrol density 750 g/L, tank 50 L, sensor noise ±0.5 L, random seed 42.

## Reproduce
Download the VED repository, extract `Data/VED_DynamicData_Part1.7z`, then:

```
pip install pandas openpyxl
python scripts/prepare_ved.py "<path>/VED_Static_Data_ICE&HEV.xlsx" processed/ved_5cars.csv <path>/VED_*_week.csv
cd processed
python ../scripts/simulate_fuel_events.py ved_5cars.csv
python ../scripts/check_rule.py .
```
The shell expands `*` on Linux, macOS and Git Bash. The 33 MB raw subset is not stored in this repository.
