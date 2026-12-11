# Dataset card: TankWatch raw data

## Source

| Item | Details |
|---|---|
| Name | Vehicle Energy Dataset (VED) |
| Link | https://github.com/gsoh/VED |
| Paper | Oh, LeBlanc and Peng (2019), https://arxiv.org/abs/1905.02081 |
| Licence | Apache License 2.0 (copy in [`VED_LICENSE.txt`](VED_LICENSE.txt)) |
| Date collected | 29 November 2026 (downloaded from the GitHub repository) |
| Data period | VED covers November 2017 to November 2018. The weekly file stored here covers 21 to 28 February 2018. |

## Files in `data/raw/`

These files are exactly as downloaded. I have not opened them in a program that saves changes. The SHA-256 checksums let anyone check that.

| File | Format | Size | Records | What one record is |
|---|---|---|---|---|
| `VED_180221_week.csv` | CSV, 22 columns | 40.8 MB | 285,924 | One sensor reading from one car during one trip, taken about every 0.7 seconds |
| `VED_Static_Data_ICE&HEV.xlsx` | Excel, 7 columns | 21 KB | 357 | One petrol (ICE) or hybrid (HEV) car |
| `VED_Static_Data_PHEV&EV.xlsx` | Excel, 7 columns | 10 KB | 27 | One plug-in hybrid (PHEV) or electric (EV) car |

Checksums (SHA-256):

```
e4cfb530c8ee3cc19e6b4d5f6db7af9eeb8e3c5683dd13469fcc16922375c5b8  VED_180221_week.csv
addb23d937ef7d943620755f478cc5a24316a7d61dee232ffbfd9b6e50986dae  VED_Static_Data_ICE&HEV.xlsx
e0f2b4d7a360074c17fd00068d8d8bf898f0e650f0cdda43c7e10883f6bf9340  VED_Static_Data_PHEV&EV.xlsx
```

VED publishes its readings as 22 weekly CSV files inside `VED_DynamicData_Part1.7z` (Part 2 holds the rest of the year). I keep one week in the repository because the full set is about 1.4 GB. I chose the week of 21 February 2018 because it is the smallest file, and all 5 TankWatch cars drive in it: 17,154 readings and 28 trips between them. The two static files are small, so both are here, which means every car in the weekly file can be matched to its details.

In Phase 0 I used all 22 weeks of Part 1 (533,433 readings for the 5 cars). The other 21 weeks have the same columns and the same problems as this one.

## What the columns are

Weekly file: `DayNum`, `VehId`, `Trip`, `Timestamp(ms)`, `Latitude[deg]`, `Longitude[deg]`, `Vehicle Speed[km/h]`, `MAF[g/sec]`, `Engine RPM[RPM]`, `Absolute Load[%]`, `OAT[DegC]`, `Fuel Rate[L/hr]`, `Air Conditioning Power[kW]`, `Air Conditioning Power[Watts]`, `Heater Power[Watts]`, `HV Battery Current[A]`, `HV Battery SOC[%]`, `HV Battery Voltage[V]`, and short-term and long-term fuel trims for engine banks 1 and 2.

- `DayNum` is the trip's start time counted in days, where day 1 is 1 November 2017 at 00:00. So 117.4627 is 25 February 2018 at 11:06.
- `Timestamp(ms)` starts at 0 for every trip and counts milliseconds from the start of that trip.
- `MAF` is the mass of air going into the engine. With the fuel trims, it is how I estimate fuel used, because `Fuel Rate` is almost always empty.

Static files: `VehId`, vehicle type, vehicle class, engine configuration and displacement, transmission, drive wheels and a generalized weight in pounds.

## Personal data

There are no names, phone numbers, ID numbers or number plates. Cars are identified only by a number (`VehId`) given by the VED team, and the paper explains that the authors protected the participants' privacy before publishing. The GPS columns still show where a car drove, so TankWatch does not use them: they are dropped in the design (see `docs/design/normalization.md`), and no file I produce contains them.

## Real and simulated data

VED has no fuel tank levels, refuels or theft. TankWatch needs those, so I simulate them with `data/scripts/simulate_fuel_events.py` and label every file and row `SIMULATED`. They are in `data/processed/`, not in `data/raw/`, because they were not downloaded from anywhere. The 50-litre tank size is also my assumption, not a VED value.

## Quality check

I have only counted the problems. Nothing is fixed yet; cleaning happens in Phase IV.

### Weekly readings file (285,924 rows)

| Check | Count |
|---|---|
| Rows | 285,924 |
| Cars | 175 |
| Trips (car and trip number together) | 443 |
| Trip numbers used by more than one car | 41 (so `Trip` alone does not identify a trip) |
| Fully duplicated rows | 0 |
| Rows repeating the same car, trip and timestamp | 0 |
| Timestamps going backwards inside a trip | 0 |
| Gaps of 10 seconds or more between readings in a trip | 440 |
| Negative speeds, or speeds over 200 km/h | 0 (highest is 127.3 km/h) |
| Rows with speed 0 | 33,154 |
| Cars in this file missing from the ICE&HEV static file | 16 (they are in the PHEV&EV file) |
| Missing values written as the text `NaN` | 2,559,082 cells |
| Readings per trip | 105 to 3,460 (median 533) |

Missing values per column:

| Column | Missing | % |
|---|---|---|
| DayNum, VehId, Trip, Timestamp(ms), Latitude, Longitude, Vehicle Speed | 0 | 0.0 |
| Engine RPM | 8,080 | 2.8 |
| MAF | 55,883 | 19.5 |
| Short Term Fuel Trim Bank 1 | 56,239 | 19.7 |
| Long Term Fuel Trim Bank 1 | 56,239 | 19.7 |
| OAT (outside temperature) | 78,149 | 27.3 |
| Absolute Load | 96,270 | 33.7 |
| HV Battery Current, SOC, Voltage | 229,912 each | 80.4 |
| Long Term Fuel Trim Bank 2 | 226,580 | 79.2 |
| Short Term Fuel Trim Bank 2 | 226,707 | 79.3 |
| Air Conditioning Power [Watts] | 244,090 | 85.4 |
| Fuel Rate | 271,519 | 95.0 |
| Air Conditioning Power [kW] | 271,746 | 95.0 |
| Heater Power | 277,844 | 97.2 |

For the 5 TankWatch cars (17,154 rows), speed, MAF and bank 1 fuel trims have no gaps. Fuel Rate is empty in all 17,154 rows, and bank 2 trims are empty in 12,601 (they only exist on the two 6-cylinder cars).

Other problems:

- Air conditioning power is stored in two columns with different units. No row has both: 14,178 rows use kilowatts and 41,834 use watts.
- Column names contain units, brackets, spaces and `%`, which are not valid Oracle column names.
- Decimal values carry storage noise, for example a MAF of `15.6899995804` instead of 15.69.

### Static files (357 + 27 = 384 cars)

| Check | Count |
|---|---|
| Cars across both files | 384, with no car in both files. The VED paper reports 383 cars (92 hybrids), but the ICE&HEV file lists 93 hybrids. |
| Duplicate rows or duplicate VehId | 0 |
| Vehicle class `NO DATA` (ICE&HEV file) | 352 of 357 |
| Drive wheels `NO DATA` (ICE&HEV file) | 357 of 357 |
| Transmission `NO DATA` | 271 in ICE&HEV, 15 in PHEV&EV |
| Transmission left blank | 3 |
| Transmission written in mixed case | 10 (for example `4-SP Automatic` next to `4-SP AUTOMATIC`) |
| Weight stored as the text `NO DATA` | 16, so the column mixes numbers and text |
| Engine description not in the usual `cylinders-system litresL` form (ICE&HEV file) | 32 cars, 27 different spellings (for example `V6 3.5L` and `I-4 1.8L` next to `6-FI 3.5L`) |
| Engine description with extra spaces at the end (ICE&HEV file) | 2 |
| Engine description holding several facts in one cell | 381 (cylinders, fuel system and displacement, as in `4-FI 1.5L`; only the 3 electric cars have a single word) |
| Electric cars with no displacement | 3 (`ELECTRIC`) |
| Same column named differently in the two files | 1 (`Vehicle Type` and `EngineType`) |
