# TankWatch: Vehicle Fuel Theft Detection System

| | |
|---|---|
| **Student** | Igiraneza Jean Paul |
| **Student ID** | 20251SEN292 |
| **Group** | mon |
| **Course** | INSY 8311, Database Development with PL/SQL |
| **Instructor** | Eric Maniraguha |
| **PDB** | `mon_20251sen292_igiraneza_t_db` on Oracle Database 21c (container ORCL) |

> An Oracle PL/SQL database that flags possible fuel theft from parked vehicles,
> and clears the drops that turn out to be nothing.

## Contents

1. [Problem and objectives](#problem-and-objectives)
2. [Data source](#data-source)
3. [Business process](#business-process)
4. [Database design](#database-design)
5. [How to run](#how-to-run)
6. [PL/SQL, triggers and security](#plsql-triggers-and-security)
7. [Test results](#test-results)
8. [Innovation: Power BI dashboard](#innovation-power-bi-dashboard)
9. [Data pipeline, challenges and future work](#data-pipeline-challenges-and-future-work)
10. [Repository structure](#repository-structure)
11. [References](#references)

---

## Problem and objectives

### Problem statement

In my line of work we manage trucks, so we have to watch their fuel consumption and make sure no fuel is stolen. Fuel can be taken from a parked vehicle without anyone noticing, and without records it is hard to say when it happened or how much is gone.

But a lower tank reading does not always mean theft. Stopping on an incline can distort fuel level readings, so a vehicle on a slope may seem to lose fuel that comes back once it moves. A system that cannot tell the difference will cry wolf, and people stop trusting it.

### Main objective

Build an Oracle PL/SQL database that flags possible fuel theft from parked vehicles and clears drops that are only temporary.

### Specific objectives

1. Store vehicle, trip, tank and refuel data in tables in third normal form.
2. Raise, confirm or clear fuel-drop alerts, and detect overstated refuel claims.
3. Audit every change, and stop employees from changing data on weekdays and public holidays.
4. Show alerts, fuel loss and denied changes on a live dashboard, and test the rules against known simulated events.

### How detection works

| Step | Rule |
|---|---|
| **Suspect** | Level at the end of the previous trip, minus the parked level, is more than 3 L |
| **Confirm** | After the vehicle moves, previous end minus settled level is still more than 3 L |
| **Clear** | Otherwise, because the drop was slope or sensor noise |
| **Refuel during the stop** | Compare against the level just before refuelling |
| **Overstated refuel** | Claimed litres exceed the measured increase by more than 3 L |

Nothing is confirmed while the vehicle is still parked. That one idea is what stops a car on a slope from being reported as theft.

## Data source

| Item | Details |
|---|---|
| Dataset | Vehicle Energy Dataset (VED): https://github.com/gsoh/VED |
| Licence | Apache License 2.0 ([`data/VED_LICENSE.txt`](data/VED_LICENSE.txt)) |
| Kept in the repository | One week, 21 to 28 February 2018: `VED_180221_week.csv` (40.8 MB, 285,924 readings) and the two vehicle files (384 vehicles) |
| Full dataset | About 1.4 GB, November 2017 to November 2018 |
| Details and quality counts | [`data/dataset_card.md`](data/dataset_card.md) |

The raw files in [`data/raw/`](data/raw/) are unchanged, and their SHA-256 checksums are in the dataset card. VED has no tank, refuel or theft data, so I simulated those rows with `data/scripts/simulate_week.py` and marked them `SIMULATED`. The data also comes from cars, not trucks. How to reproduce everything is in [`data/README.md`](data/README.md).

## Business process

I modelled the fuel-loss detection and verification process in **draw.io (BPMN 2.0, swimlanes)**. Four actors take part: the driver and vehicle, the fuel sensor, the TankWatch system and the fleet manager. A drop of more than 3 litres stays suspected until the vehicle has moved. The process then ends with no loss found, with the alert cleared as slope or sensor noise, or with the alert confirmed and reviewed by the fleet manager, who also reviews any overstated refuel claim.

- [Published diagram](https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&viewer-ui=classic&highlight=0000ff&edit=_blank&layers=1&nav=1&title=TankWatch%20business%20process%20diagram.drawio&dark=auto#Uhttps%3A%2F%2Fdrive.google.com%2Fuc%3Fid%3D1gUX1bEFaRTdg4-EhYdaaB7jsPxAZCfcX%26export%3Ddownload#%7B%22pageId%22%3A%22CBBmavdwh6vnO-u1GK77%22%7D)
- [Diagram (PDF)](docs/business_process/business_process_diagram.pdf) and [explanation (PDF)](docs/business_process/business_process_explanation.pdf)

## Database design

The design brings the data to third normal form in 9 tables: `engines`, `vehicles`, `trips`, `drive_readings`, `tank_readings`, `refuels`, `alerts`, `audit_log` and `simulated_events`.

- [Normalization, UNF to 3NF, with field mapping](docs/design/normalization.md)
- [Logical ERD](docs/design/erd.png)
- [Data dictionary](docs/design/data_dictionary.md)

![TankWatch physical ERD](docs/design/erd_physical.png)

This ERD comes from the real tables. I imported them into Oracle SQL Developer Data Modeler from my PDB, so it shows what was built, not just the plan. Green tables hold VED data, sand tables hold the simulated tank layer, and rose tables hold detection and audit. The design file is [`docs/design/tankwatch_model.dmd`](docs/design/tankwatch_model.dmd).

**Database (Phase III).** TankWatch has its own pluggable database, `mon_20251sen292_igiraneza_t_db`. The project name is shortened to `t` because the full name would be over 30 characters. The admin user `igiraneza_admin` has the DBA role inside the PDB. Data lives in `tankwatch_data`, indexes in `tankwatch_idx`, and sorts in `tankwatch_temp`. ARCHIVELOG mode is on, and EM Express runs on port 5592.

**Tables and loading (Phase IV).** Keys come from sequences set as column defaults, and all 90 constraints have names I chose, so an error says which rule was broken. SQL*Loader puts the raw CSV files into five text staging tables, with 0 rows rejected. PL/SQL then cleans them and logs every fix in `stg_clean_log`: 55,883 "NaN" MAF values and 56,239 "NaN" fuel trims set to NULL, "NO DATA" text set to NULL, and transmission spellings merged. `INSERT ... SELECT` converts the text and fills the tables:

| Table | Rows | | Table | Rows |
|---|---|---|---|---|
| engines | 73 | | tank_readings (simulated) | 642 |
| vehicles | 384 | | refuels (simulated) | 30 |
| trips | 443 | | simulated_events | 38 |
| drive_readings | 285,924 | | alerts / audit_log | 35 / 70 |

## How to run

Every script starts with the same header (name, student ID, group, project). No password is stored anywhere: the scripts ask for passwords when they run (`ACCEPT ... HIDE` in SQL, `set /p` in the batch files), and the commands below use `<your_password>`. Run the scripts in this order.

**1. Create the PDB (Phase III)**, from `database/setup/`, in SQL*Plus:

| Script | Connect as |
|---|---|
| `01_create_pdb.sql`, `02_create_user.sql` | `sqlplus sys@//localhost:1521/ORCL as sysdba` |
| `03_tablespaces.sql` | `sqlplus igiraneza_admin/<your_password>@//localhost:1521/mon_20251sen292_igiraneza_t_db` |
| `04_archive_log.sql` | `sqlplus / as sysdba` (restarts the CDB, own laptop only) |
| `05_verify.sql` | as `igiraneza_admin` |

**2. Tables and data (Phase IV)**, as `igiraneza_admin`:
1. `database/ddl/01_create_tables.sql`, then `02_constraints.sql`
2. `database/dml/05_staging_load.sql`, then `load_staging.bat`, then `06_clean.sql` and `07_load_tables.sql`
3. `database/ddl/03_indexes.sql`, then `04_views.sql`
4. `database/tests/08` to `10`, and `queries/test_queries.sql`

**3. PL/SQL (Phase V)**:
1. `plsql/install_all.sql`
2. `tests/00_compile_check.sql`, then `tests/01` to `04`
3. `plsql/analytics/run_analytics.sql`

**4. Triggers, auditing and security (Phase VI)**:
1. `plsql/install_phase6.sql`, which asks for the clerk and viewer passwords
2. `tests/05_test_rule_triggers.sql`, then `tests/06_test_security.sql`
3. `trace/trace_transactions.sql`, then `trace/run_tkprof.bat`
4. `queries/audit_log_queries.sql`

**5. Innovation (Phase VII)**:
1. `innovation/sql/01_reporting_views.sql`, then `02_bi_account.sql` and `03_test_bi_account.sql`
2. Open `innovation/TankWatch_dashboard.pbix` in Power BI Desktop and sign in as `tankwatch_bi`. The steps are in [`innovation/README.md`](innovation/README.md).

## PL/SQL, triggers and security

| Part | What it does |
|---|---|
| **Package** `tankwatch_pkg` | `scan_trip` checks one trip, `scan_all_trips` checks every unchecked trip with an explicit cursor, BULK COLLECT and FORALL, and `resolve_alert` lets the manager close an alert. Constants, error codes and named exceptions live in the spec. |
| **Functions** | `fn_missing_litres` (calculation), `fn_validate_refuel` (validation), `fn_get_trip_id` (lookup), `fn_vehicle_loss_l` (calculation, usable inside SELECT) |
| **Procedures** | `pr_register_trip` (IN, OUT), `pr_record_tank_reading` (IN), `pr_record_refuel` (IN, IN OUT, OUT). None of them commits, so the caller decides; each sets a savepoint and rolls back to it on failure. |
| **Analytics** | Four window-function queries: LAG, RANK, RATIO_TO_REPORT, running SUM, and AVG over each vehicle |
| **Rule** | `fn_restricted_day` and the `holidays` table: employees cannot insert, update or delete on weekdays or on public holidays |
| **Triggers** | 8 simple statement-level triggers and 1 compound trigger (on `drive_readings`) enforce the rule on all 9 tables. A ninth simple trigger makes the change log append-only. |
| **Audit log** | `tankwatch_rules` writes every attempt to `dml_audit_log` in an autonomous transaction: user, OS user, host, time, date checked, table, operation, ALLOWED or DENIED, reason and row count. A denied attempt stays in the log after its change is rolled back. |
| **Access control** | Roles `tankwatch_employee_role`, `tankwatch_viewer_role` and `tankwatch_bi_role`, with password profile `tankwatch_staff` (`tankwatch_bi_profile` for the dashboard account, which needs more sessions). Users only get roles. |
| **SQL injection** | Static SQL everywhere. In the two places that build SQL as text, values are bind variables and names are checked against fixed lists (`DBMS_ASSERT`). |

More detail: [`plsql/README.md`](plsql/README.md) (design answers) and [`docs/phase6_report.pdf`](docs/phase6_report.pdf) (Phase VI report).

## Test results

| Phase | Tests | Result | Evidence |
|---|---|---|---|
| IV | 9 constraint tests, cascades, validation, index plans | All as expected | `screenshots/08_*`, `09_*`, `10_*` |
| V | 64 cases: functions, procedures, package, transactions | 64 passed | [`tests/test_results.md`](tests/test_results.md), `screenshots/p5_*` |
| VI | 21 rule checks and 18 security checks | 39 passed | [`tests/results/`](tests/results/), `screenshots/p6_*` |
| VII | Power BI account cannot read tables, change data or call procedures | 6 passed | [`tests/results/07_test_bi_account.txt`](tests/results/07_test_bi_account.txt), `innovation/screenshots/` |

The detection rule caught all 14 planted thefts and all 9 overstated refuels, and it never confirmed a slope drop on its own. It cleared 12 drops as slope or noise. On a weekday, the clerk's INSERT, UPDATE and DELETE are denied with a clear message, and each attempt is still in the log.

## Innovation: Power BI dashboard

TankWatch has a **Power BI** dashboard connected to the PDB (Power BI Desktop 2.160, Import mode, Refresh pulls new rows). This is the option I named in Phase 0. The dashboard only reads data. It signs in as `tankwatch_bi`, which can read four read-only views and nothing else, so the business rules stay in PL/SQL: Power BI cannot insert, update or call a procedure, and the triggers would still deny any change on a weekday even if it could.

![TankWatch fuel loss board](innovation/screenshots/04_dashboard_page.png)

One page: five KPI cards (135.31 litres lost, 14 confirmed thefts, 9 overstated refuels, 22 alerts awaiting review, 14 denied change attempts), litres lost per vehicle, litres lost per day with a running total, the alert list, and change attempts per account.

What it shows, how to connect it, and more screenshots: [`innovation/README.md`](innovation/README.md).

## Data pipeline, challenges and future work

![TankWatch data pipeline](docs/pipeline/data_pipeline.png)

The diagram follows the data through eight stages: the raw VED files, the quality check and 3NF design, the PDB, cleaning and loading, the PL/SQL logic, the rules and audit log, the Power BI connection, and what the fleet manager finally sees. The editable source is [`docs/pipeline/data_pipeline.drawio`](docs/pipeline/data_pipeline.drawio).

### Challenges and how I solved them

- **No fuel tank data.** VED records speed, engine and position, but not tank levels. I simulated tank readings, refuels, thefts and slope drops for the 214 petrol trips, labelled every simulated row, and kept a list of what I planted so the rule could be tested against known answers.
- **Messy raw values.** The CSV holds text such as "NO DATA" and "NaN" in number columns. I loaded everything as text into staging tables first, cleaned it in PL/SQL, and counted every fix, so nothing was changed silently.
- **Oracle limits.** The full PDB name was over 30 characters, so I shortened the project part to `t`. Identity columns add system-named constraints, so I used sequences as defaults instead.
- **An index that did not help.** An index on `speed_kmh` alone still gave a full table scan. A covering index on (speed_kmh, trip_id, offset_ms) brought the cost from 277 to 8.
- **A wrong claim in my own README.** In Phase V I rechecked the Phase IV results and found I had reported two slope drops as false confirmations. A theft had also been planted on those two stops, so the confirmations were right. I corrected the text.
- **Testing a date rule on any day.** The weekday rule depends on today's date. I added a test clock that only the owner can move, so weekend and holiday cases can be tested on a normal weekday.
- **Tool surprises.** CONNECT in SQL Developer resets SERVEROUTPUT, and TKPROF drops statements when two traced transactions share one session. I found both from wrong output, fixed the scripts and ran them again.
- **Power BI and the session limit.** The first load failed with ORA-02391: Power BI opens several connections at once and the staff profile allows three. I gave the dashboard account its own profile with ten sessions and kept the password rules the same.
- **Passwords in scripts.** My early scripts had the lab passwords typed in. For Phase VII I replaced every one with a prompt or a `<your_password>` placeholder.

### Future work

- **Real sensors.** Replace the simulated tank layer with readings from real truck fuel sensors, and tune the 3-litre limit for big tanks. This would turn the test results into real accuracy figures.
- **Scheduled scans.** Run `scan_all_trips` every night with DBMS_SCHEDULER and email the fleet manager a short list of new confirmed drops, so nobody has to remember to check.
- **Known parking spots.** Use GPS position to recognise places where a vehicle usually parks on a slope, so fewer drops need a second reading before they are cleared.
- **Better auditing.** Use Oracle unified auditing to also record attempts refused by privileges, which never reach a trigger, and keep the owner's maintenance in a separate log.
- **Holiday calendar.** Load next month's public holidays automatically instead of by hand.
- **Shared dashboard.** Publish the Power BI report through a data gateway, so the manager sees it on the web without opening Power BI Desktop.

## Repository structure

```
igiraneza_20251SEN292_TankWatch/
├── README.md
├── data/
│   ├── raw/              Original VED files, exactly as downloaded
│   ├── processed/        Prepared trips and simulated tank, refuel and theft records
│   ├── staging/          Both VED vehicle sheets in one CSV, ready for SQL*Loader
│   ├── scripts/          Python scripts to prepare the data and test the rule
│   ├── dataset_card.md   Source, licence, size and quality counts
│   └── README.md         How to reproduce the data
├── docs/
│   ├── research/         research_log.md
│   ├── proposal/         Phase 0 proposal (PDF)
│   ├── business_process/ Phase I diagram and explanation (PDF)
│   ├── design/           normalization.md, erd.png, erd_physical.png, data_dictionary.md, Data Modeler design
│   ├── pipeline/         data_pipeline.png and its draw.io source
│   ├── presentation/     Phase 0 presentation and the final presentation (.pptx)
│   └── phase6_report.pdf
├── database/
│   ├── setup/            01_create_pdb.sql to 05_verify.sql
│   ├── ddl/              Tables, constraints, indexes, views
│   ├── dml/              Staging, SQL*Loader files, cleaning, load
│   └── tests/            Constraint, cascade and validation tests
├── plsql/                procedures/, functions/, packages/, analytics/, triggers/, security/, install scripts, README.md
├── queries/              Test queries and audit log queries
├── tests/                Test scripts, test_results.md and recorded output in results/
├── trace/                Trace script, TKPROF batch file and TKPROF output
├── innovation/           README.md, SQL for the dashboard, the Power BI file, screenshots/
└── screenshots/          Evidence from every phase, each showing the PDB name
```

## References

Biernacki, P., & Libal, U. (2025). Fuel level estimation in tank of truck in motion. *International Journal of Electronics and Telecommunications, 71*(2), 413–418. https://doi.org/10.24425/ijet.2025.153587

Microsoft. (n.d.). *Oracle database connector*. Microsoft Learn. https://learn.microsoft.com/power-query/connectors/oracle-database

Oh, G. S. (n.d.). *VED (Vehicle Energy Dataset)* [Data set]. GitHub. https://github.com/gsoh/VED

Oh, G. S., LeBlanc, D. J., & Peng, H. (2019). *Vehicle Energy Dataset (VED), a large-scale dataset for vehicle energy consumption research.* arXiv. https://arxiv.org/abs/1905.02081

Oracle. (n.d.). DML triggers. In *Database PL/SQL language reference* (Release 19). https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/dml-triggers.html

Republic of Rwanda. (n.d.). *Public holidays*. https://www.gov.rw/holidays

TAPA EMEA. (2022). *18 months of cargo crime: Europe, Middle East & Africa region.* https://tapaemea.org/wp-content/uploads/2022/10/TAPA-EMEA-18-month-Cargo-Theft-Report-to-30-June-2022.pdf

Wialon. (n.d.). *How to get rid of false fuel drains.* https://help.wialon.com/en/wialon-hosting/expert-articles/fuel/how-to-get-rid-of-false-fuel-drains

Yamini Devi, J., Murki, K., Hanmanthu, B., Ram, A., & Kamran, M. (2023). An efficient novel approach for detection of fuel monitoring system through IoT sensors for a sustainable environment. *E3S Web of Conferences, 430*, 01095. https://doi.org/10.1051/e3sconf/202343001095
