# TankWatch: Vehicle Fuel Theft Detection System

**Student:** Igiraneza Jean Paul · **ID:** 20251SEN292 · **Group:** I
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
| **Clear** | Otherwise — the drop was slope or noise |
| **Refuel during the stop** | Compare against the level just before refuelling |
| **Overstated refuel** | Claimed litres exceed the measured increase by more than 3 L |

The key idea is that nothing is confirmed while the vehicle is still parked.

## Data source

**Vehicle Energy Dataset (VED)**, Apache License 2.0 — 5 petrol cars, 533,433 raw records, 769 trips.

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

## Repository

```
├── data/
│   ├── raw/              Original VED files, exactly as downloaded
│   ├── processed/        Prepared trip data and simulated tank, refuel and theft records
│   ├── scripts/          Python scripts to prepare the data and test the rule
│   ├── dataset_card.md   Source, licence, size and quality counts of the raw data
│   ├── README.md         What the data is, and how to reproduce it
│   └── VED_LICENSE.txt   Apache 2.0 licence of the source dataset
├── database/
│   └── setup/            Phase III SQL scripts, 01 to 05
├── docs/
│   ├── business_process/ Phase I business process diagram and explanation (PDF)
│   ├── design/           Phase II normalization, ERD and data dictionary
│   ├── proposal/         Project proposal (PDF)
│   ├── presentation/     Phase 0 presentation (PDF)
│   └── research/         Research log
└── screenshots/          Phase III evidence: EM Express and query output
```

## References

Biernacki, P., & Libal, U. (2025). Fuel level estimation in tank of truck in motion. *International Journal of Electronics and Telecommunications, 71*(2), 413–418. https://doi.org/10.24425/ijet.2025.153587

Oh, G. S. (n.d.). *VED (Vehicle Energy Dataset)* [Data set]. GitHub. https://github.com/gsoh/VED

Oh, G. S., LeBlanc, D. J., & Peng, H. (2019). *Vehicle Energy Dataset (VED), a large-scale dataset for vehicle energy consumption research.* arXiv. https://arxiv.org/abs/1905.02081

Oracle. (n.d.). DML triggers. In *Database PL/SQL language reference* (Release 19). https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/dml-triggers.html

TAPA EMEA. (2022). *18 months of cargo crime: Europe, Middle East & Africa region.* https://tapaemea.org/wp-content/uploads/2022/10/TAPA-EMEA-18-month-Cargo-Theft-Report-to-30-June-2022.pdf

Wialon. (n.d.). *How to get rid of false fuel drains.* https://help.wialon.com/en/wialon-hosting/expert-articles/fuel/how-to-get-rid-of-false-fuel-drains

Yamini Devi, J., Murki, K., Hanmanthu, B., Ram, A., & Kamran, M. (2023). An efficient novel approach for detection of fuel monitoring system through IoT sensors for a sustainable environment. *E3S Web of Conferences, 430*, 01095. https://doi.org/10.1051/e3sconf/202343001095
