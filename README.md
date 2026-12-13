# TankWatch: Vehicle Fuel Theft Detection System

**Student:** Igiraneza Jean Paul · **ID:** 20251SEN292 · **Group:** mon
**Course:** INSY 8311, Database Development with PL/SQL · **Instructor:** Eric Maniraguha

> An Oracle PL/SQL database that flags possible fuel theft from parked vehicles,
> and clears the drops that turn out to be nothing.

---

## Problem statement

In my line of work we manage trucks, so we have to watch their fuel consumption and make sure no fuel is stolen. Fuel can be taken from a parked vehicle without anyone noticing, and without records it is hard to say when it happened or how much is gone.

But a lower tank reading does not always mean theft. Stopping on an incline can distort fuel level readings, so a vehicle on a slope may seem to lose fuel that comes back once it moves. A system that cannot tell the difference will cry wolf, and people stop trusting it.

## Objectives

**Main objective:** build an Oracle PL/SQL database that flags possible fuel theft from parked vehicles and clears drops that are only temporary.

1. Store vehicle, trip, tank and refuel data in tables in third normal form.
2. Raise, confirm or clear fuel-drop alerts, and detect overstated refuel claims.
3. Audit every change of alert status, and prevent alerts from being deleted.
4. Show alerts and fuel use on a dashboard, and test the rules against known simulated events.

## How detection works

| Step | Rule |
|---|---|
| **Suspect** | Level at previous trip end, minus parked level, is more than 3 L |
| **Confirm** | After the vehicle moves, previous end minus settled level is still more than 3 L |
| **Clear** | Otherwise, because the drop was slope or noise |
| **Refuel during the stop** | Compare against the level just before refuelling |
| **Overstated refuel** | Claimed litres exceed the measured increase by more than 3 L |

The key idea is that nothing is confirmed while the vehicle is still parked.

## Data source

**Vehicle Energy Dataset (VED)**, Apache License 2.0. The prototype used 5 petrol cars, 533,433 raw records and 769 trips.

VED has no tank, refuel or theft data, so I simulated those records and labelled them clearly. The data also comes from cars, not trucks. Details and the steps to reproduce are in [`data/README.md`](data/README.md).

My Python prototype of the rule confirmed 42 of 42 simulated thefts with no false confirmations. I wrote both the simulation and the rule, so this only shows that the logic works as intended. It is not a measure of how accurate the system would be on real vehicles.

## What is new here

- **Slope-aware two-step alerting.** A drop stays *suspected* until the vehicle moves and the fuel settles. Only then is it confirmed or cleared.
- **Analytics dashboard** (Power BI) connected to the Oracle database, while the business rules stay in PL/SQL.

## Planned database design

**Tables:** `vehicles`, `trips`, `tank_readings`, `refuels`, `alerts`, `audit_log`, and `simulated_events` for testing only.

**PL/SQL features**

| Type | Planned |
|---|---|
| Package | `tankwatch_pkg` |
| Procedures | `check_parked`, `check_settled`, `check_refuel`, `resolve_alert`, `process_vehicle` |
| Functions | `missing_litres`, `vehicle_loss_l` |
| Cursor | Over each vehicle's trips, in time order |
| Triggers | Audit alert status changes, reject invalid refuels, block deleting alerts |
| Exceptions | Unknown vehicle, missing previous trip, invalid litres, alert already closed |

## Phase I – Business Process Modeling

### Process description
I modelled the fuel-loss detection and verification process: how TankWatch checks each stop for fuel loss and handles refuel claims. Four actors take part: the driver/vehicle, the fuel sensor/telematics device, the TankWatch system and the fleet manager. A drop of more than 3 litres stays suspected until the vehicle has moved, so the process ends with no loss found, the alert cleared as slope or sensor noise, or the alert confirmed and reviewed by the fleet manager, who also reviews any overstated refuel claim.

### Tool used
draw.io (BPMN 2.0, swimlane diagram)

### Published diagram
[View the published business process diagram](https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&viewer-ui=classic&highlight=0000ff&edit=_blank&layers=1&nav=1&title=TankWatch%20business%20process%20diagram.drawio&dark=auto#Uhttps%3A%2F%2Fdrive.google.com%2Fuc%3Fid%3D1gUX1bEFaRTdg4-EhYdaaB7jsPxAZCfcX%26export%3Ddownload#%7B%22pageId%22%3A%22CBBmavdwh6vnO-u1GK77%22%7D)

### Documents
- [Business process diagram (PDF)](docs/business_process/business_process_diagram.pdf)
- [Business process explanation (PDF)](docs/business_process/business_process_explanation.pdf)

## Phase II – Data Sourcing, Normalization and Logical Design

The raw VED files are in [`data/raw/`](data/raw/), unchanged: one week of sensor readings (285,924 rows, 21–28 February 2018) and the two vehicle files. [`data/dataset_card.md`](data/dataset_card.md) describes them and counts their quality problems, which I will clean in Phase IV.

The design brings the data to Third Normal Form in 9 tables: `engines`, `vehicles`, `trips`, `drive_readings`, `tank_readings`, `refuels`, `alerts`, `audit_log` and `simulated_events`.

- [Normalization, UNF to 3NF, with field mapping](docs/design/normalization.md)
- [Logical ERD (crow's-foot)](docs/design/erd.png)
- [Data dictionary](docs/design/data_dictionary.md)

## Phase III – Database (PDB) Creation

TankWatch runs in its own pluggable database on Oracle Database 21c (container ORCL): `mon_20251sen292_igiraneza_t_db`. The project name is shortened to `t` because the full name would be over 30 characters.

- Admin user `igiraneza_admin`, with the DBA role inside the PDB
- Tablespaces `tankwatch_data`, `tankwatch_idx` and `tankwatch_temp`, with the sizes and growth limits set in the instructions
- ARCHIVELOG mode enabled on my own installation. It is a container (CDB) setting, because all PDBs share the same redo logs; the explanation is in `04_archive_log.sql`
- EM Express on port 5592

Scripts and running order: [`database/setup/`](database/setup/). Evidence: [`screenshots/`](screenshots/).

## Phase IV – Tables and Data Loading

The nine tables from the Phase II design now exist in `tankwatch_data`, and their indexes are in `tankwatch_idx`. Keys come from sequences, set as column defaults. I avoided identity columns because they add a NOT NULL constraint with a system name. All 90 constraints have names I chose, so an error message says which rule was broken (for example `CK_REFUELS_LEVEL_AFTER_L`). None is called `SYS_C…`.

### Physical ERD

![TankWatch physical ERD](docs/design/erd_physical.png)

This diagram comes from the real tables. I imported them into Oracle SQL Developer Data Modeler from the data dictionary of my PDB, so it shows what was actually built, not just the plan. The colours follow where the data comes from: green for the VED tables, sand for the simulated tank layer, rose for detection and audit. Each line has a crow's foot on the "many" side. A dashed line with a circle means the link is optional (`alerts.refuel_id`), and the double bar between `trips` and `refuels` means one refuel per trip at most. The Data Modeler design is saved as [`tankwatch_model.dmd`](docs/design/tankwatch_model.dmd), so the diagram can be opened and changed later.

### Loading and cleaning

The raw CSV files go into five staging tables through SQL*Loader (`load_staging.bat`), with every column as text. All five loads had 0 rejected rows. The cleaning runs in PL/SQL, and each step writes the number of rows it changed to `stg_clean_log`:

| Fix | Rows |
|---|---|
| Transmission "NO DATA" set to NULL | 286 |
| Vehicle class "NO DATA" set to NULL | 352 |
| Drive wheels "NO DATA" set to NULL | 357 |
| Weight "NO DATA" set to NULL | 16 |
| Transmission spellings merged to upper case | 10 |
| MAF "NaN" set to NULL | 55,883 |
| Short-term and long-term fuel trim "NaN" set to NULL | 56,239 each |
| Duplicate vehicles or readings removed | 0 |

After cleaning, `INSERT … SELECT` converts the text to numbers and dates and fills the real tables:

| Table | Rows |
|---|---|
| engines | 73 |
| vehicles | 384 |
| trips | 443 |
| drive_readings | 285,924 |
| tank_readings (simulated) | 642 |
| refuels (simulated) | 30 |
| simulated_events | 38 |
| alerts | 35 |
| audit_log | 70 |

VED has no fuel tank data, so `simulate_week.py` creates tank readings, refuels and planted events for the 214 petrol trips in this week. Those rows are marked `SIMULATED` in `data_source`. The alerts come from the detection rule written in SQL. It found 14 confirmed fuel drops, cleared 12 drops as slope or noise, and flagged 9 overstated refuel claims.

### Referential actions

| Child → parent | On delete | Why |
|---|---|---|
| drive_readings, tank_readings, simulated_events → trips | CASCADE | These rows mean nothing without their trip |
| alerts.refuel_id → refuels | SET NULL | The alert stays on record if a refuel row is removed |
| vehicles → engines, trips → vehicles, refuels → trips, alerts → trips, audit_log → alerts | NO ACTION | History must not disappear by accident |

### Testing

- **Constraints** (`08`): nine bad inserts or updates, each refused with an Oracle error that points to the broken rule. They cover a duplicate key, a missing parent, a NULL level, a duplicate engine spec, an unknown reading point, a refuel that lowers the tank, a speed of 400 km/h, an unknown alert status and a close date before the raise date. A DEFAULT test shows a new vehicle gets a 50 L tank.
- **Cascades** (`09`): deleting a trip removed its 187 readings and 3 tank readings. Deleting a refuel left its alert in place with `refuel_id` empty. Deleting a vehicle that has trips was refused with ORA-02292. Every test ends with a ROLLBACK.
- **Validation** (`10`): staging and table counts match, every orphan check returns 0, and all 90 table constraints are enabled and validated. The only NOT VALIDATED constraints are the two on views (read-only and check option), which Oracle always stores that way.
- **Index**: the query for readings over 115 km/h went from a full table scan (cost 277) to an index range scan (cost 8). A plain index on `speed_kmh` alone was not enough, because the 1,700 or so matches are spread across the whole table. The index that worked covers (speed_kmh, trip_id, offset_ms), so Oracle answers from the index alone.
- **Queries** (`queries/test_queries.sql`): joins, GROUP BY, subqueries and the four views. Updating the read-only view fails with ORA-42399, and inserting the wrong alert type through the check-option view fails with ORA-01402.

### What the tests showed about the rule

All 14 planted thefts and all 9 overstated refuels were caught, and no slope drop was confirmed on its own. Of the 15 planted slope drops, 12 were raised as suspected and then cleared once the car moved. One (vehicle 307, trip 1219) was never suspected, because the car was refuelled before it parked on the slope. The last 2 (vehicle 259, trip 1025 and vehicle 500, trip 1353) were confirmed, but a theft was also planted on each of those stops, so the confirmation is correct. The validation query counts trips rather than causes, which is why it shows 2 slope trips with a confirmed alert.

### Running order

1. `database/ddl/01_create_tables.sql`, then `02_constraints.sql`
2. `database/dml/05_staging_load.sql`, then `load_staging.bat`, then `06_clean.sql` and `07_load_tables.sql`
3. `database/ddl/03_indexes.sql` (after the load, so the plans use real statistics), then `04_views.sql`
4. `database/tests/08` to `10`, and `queries/test_queries.sql`

All scripts run as `igiraneza_admin` on `mon_20251sen292_igiraneza_t_db`. Column details are in the [data dictionary](docs/design/data_dictionary.md). The screenshots are in [`screenshots/`](screenshots/), named after the script they come from.

## Phase V – PL/SQL Development

The detection rule now lives in PL/SQL instead of one-off SQL. Everything is in [`plsql/`](plsql/), and [`plsql/README.md`](plsql/README.md) answers the eight design questions.

| Type | Objects |
|---|---|
| Package | `tankwatch_pkg`: shared constants and error codes, public `scan_trip`, `scan_all_trips` and `resolve_alert`, private `write_audit`, `prev_end_level` and `raise_alert` |
| Functions | `fn_missing_litres` (calculation), `fn_validate_refuel` (validation), `fn_get_trip_id` (lookup), `fn_vehicle_loss_l` (calculation) |
| Procedures | `pr_register_trip` (IN, OUT), `pr_record_tank_reading` (IN), `pr_record_refuel` (IN, IN OUT, OUT) |
| Cursor and bulk | `scan_all_trips` fetches with BULK COLLECT in batches of 100 and inserts alerts and history with FORALL |
| Window functions | LAG, RANK, RATIO_TO_REPORT, running SUM, and AVG and COUNT over each vehicle |

The 3-litre limit, the statuses and the error codes are constants in the package spec, so nothing is typed twice. No subprogram commits. Each one sets a savepoint and rolls back to it if a step fails, and the calling program decides when to commit.

### Results

All nine objects compiled VALID, and all 64 test cases passed: 17 for the functions, 20 for the procedures, 24 for the package and 3 for transactions. The package found the same thing as the Phase IV SQL: 124 trips checked, 14 fuel drops confirmed and 12 cleared, on the same 26 trips. Running it a second time raised no duplicates. A failed `resolve_alert` left the alert exactly as it was.

Test T03 is the only one that keeps its change: it closes the alert on vehicle 607, trip 419 as CONFIRMED and commits.

- [Test results, expected against actual](tests/test_results.md)
- Screenshots: `screenshots/p5_*.png`, each showing the PDB name

### Running order

1. `plsql/install_all.sql`
2. `tests/00_compile_check.sql`, then `01` to `04`
3. `plsql/analytics/run_analytics.sql`

## Phase VI – Advanced Programming and Auditing

Employees cannot insert, update or delete on weekdays, or on public holidays of the upcoming month. The rule covers all nine business tables. The schema owner, `igiraneza_admin`, keeps loading and maintaining data at any time; every other account counts as an employee.

| Part | Objects |
|---|---|
| Calendar and log | `holidays` (Rwanda public holidays, loaded a month ahead), `dml_audit_log` (user, OS user, host, time, date checked, table, operation, ALLOWED or DENIED, reason, rows) |
| Day check | `fn_restricted_day` says whether a day is a weekday or a holiday; `fn_rule_date` returns today, or a test date the owner has set |
| Rule checker | `tankwatch_rules`: logs every attempt in an autonomous transaction, then blocks the change with a clear message |
| Triggers | 8 simple statement-level triggers, a compound trigger on `drive_readings` that also records the row count, and a lock that makes the log append-only |
| Access control | roles `tankwatch_employee_role` and `tankwatch_viewer_role`, users `tankwatch_clerk` and `tankwatch_viewer`, profile `tankwatch_staff` |
| SQL injection | `fn_table_rows` and `pr_audit_search`: bind variables for values, fixed lists for names that cannot be bound |

### Results

All 39 checks passed: 21 for the rule and 18 for security. On a Monday the clerk's INSERT, UPDATE and DELETE were denied, and so were changes on the New Year holiday, which falls on a Saturday. Weekend inserts went through. All 10 of the clerk's attempts reached the log, including the 7 denied ones that were rolled back. The viewer and the clerk were blocked from everything outside their roles, and every injection attempt failed.

SQL Trace compared the same job done two ways: scanning trips one at a time against the Phase V bulk scan. The bulk scan made 149 recursive calls instead of 2,994 and finished in about 0.03 s instead of 0.28 s. Both raised the same 26 alerts.

- [Phase VI report with answers and screenshots](docs/phase6_report.pdf)
- TKPROF output: [`trace/tkprof_row_by_row.txt`](trace/tkprof_row_by_row.txt), [`trace/tkprof_bulk.txt`](trace/tkprof_bulk.txt)
- Audit log queries: [`queries/audit_log_queries.sql`](queries/audit_log_queries.sql)
- Screenshots: `screenshots/p6_*.png`

### Running order

1. `plsql/install_phase6.sql`, as `igiraneza_admin`
2. `tests/05_test_rule_triggers.sql`, then `tests/06_test_security.sql`
3. `trace/trace_transactions.sql`, then `trace/run_tkprof.bat`
4. `queries/audit_log_queries.sql`

## Repository

```
├── data/
│   ├── raw/              Original VED files, exactly as downloaded
│   ├── processed/        Prepared trip data and simulated tank, refuel and theft records
│   │   └── week/         Simulated tank readings, refuels and events for the loaded week
│   ├── staging/          Both VED vehicle sheets in one CSV, ready for SQL*Loader
│   ├── scripts/          Python scripts to prepare the data and test the rule
│   ├── dataset_card.md   Source, licence, size and quality counts of the raw data
│   ├── README.md         What the data is, and how to reproduce it
│   └── VED_LICENSE.txt   Apache 2.0 licence of the source dataset
├── database/
│   ├── setup/            Phase III: PDB, user, tablespaces, archive log
│   ├── ddl/              Phase IV: tables, constraints, indexes, views
│   ├── dml/              Phase IV: staging tables, SQL*Loader files, cleaning, load
│   └── tests/            Phase IV: constraint, cascade and validation tests
├── queries/              Phase IV test queries and Phase VI audit log queries
├── plsql/
│   ├── packages/         Phase V: tankwatch_pkg spec and body
│   ├── functions/        Phase V: calculation, validation and lookup functions
│   ├── procedures/       Phase V: procedures that save trips, readings and refuels
│   ├── analytics/        Phase V: window-function analyses
│   ├── triggers/         Phase VI: holidays, change log, rule functions, package and triggers
│   ├── security/         Phase VI: roles, users, profile and safe dynamic SQL
│   ├── install_all.sql   Creates every Phase V PL/SQL object in order
│   ├── install_phase6.sql  Creates every Phase VI object in order
│   └── README.md         Design answers, naming and findings
├── tests/                Phase V and VI test scripts, test_results.md and the recorded output in results/
├── trace/                Phase VI: trace script, TKPROF batch file and TKPROF output
├── docs/
│   ├── business_process/ Phase I business process diagram and explanation (PDF)
│   ├── design/           Normalization, logical and physical ERD, Data Modeler design, data dictionary
│   ├── phase6_report.pdf Phase VI report
│   ├── proposal/         Project proposal (PDF)
│   ├── presentation/     Phase 0 presentation (PDF)
│   └── research/         Research log
└── screenshots/          Evidence from Phases III to VI, plus SQL*Loader logs
```

## References

Biernacki, P., & Libal, U. (2025). Fuel level estimation in tank of truck in motion. *International Journal of Electronics and Telecommunications, 71*(2), 413–418. https://doi.org/10.24425/ijet.2025.153587

Oh, G. S. (n.d.). *VED (Vehicle Energy Dataset)* [Data set]. GitHub. https://github.com/gsoh/VED

Oh, G. S., LeBlanc, D. J., & Peng, H. (2019). *Vehicle Energy Dataset (VED), a large-scale dataset for vehicle energy consumption research.* arXiv. https://arxiv.org/abs/1905.02081

Oracle. (n.d.). DML triggers. In *Database PL/SQL language reference* (Release 19). https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/dml-triggers.html

TAPA EMEA. (2022). *18 months of cargo crime: Europe, Middle East & Africa region.* https://tapaemea.org/wp-content/uploads/2022/10/TAPA-EMEA-18-month-Cargo-Theft-Report-to-30-June-2022.pdf

Wialon. (n.d.). *How to get rid of false fuel drains.* https://help.wialon.com/en/wialon-hosting/expert-articles/fuel/how-to-get-rid-of-false-fuel-drains

Yamini Devi, J., Murki, K., Hanmanthu, B., Ram, A., & Kamran, M. (2023). An efficient novel approach for detection of fuel monitoring system through IoT sensors for a sustainable environment. *E3S Web of Conferences, 430*, 01095. https://doi.org/10.1051/e3sconf/202343001095
