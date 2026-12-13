# Phase V test results

All tests ran on 13 December 2026 as `igiraneza_admin` in `mon_20251sen292_igiraneza_t_db`, in SQL Developer with F5 (run as script). Every test block prints the PDB name first, then one line per case: ID, case, expected, actual and PASS or FAIL. The full output of each run is in [`results/`](results/), copied straight from the Script Output pane, and the screenshots are in [`../screenshots/`](../screenshots/) under `p5_`.

| Script | Cases | Passed | Failed |
|---|---|---|---|
| `00_compile_check.sql` | 9 objects | 9 VALID | 0 errors in `user_errors` |
| `01_test_functions.sql` | 17 | 17 | 0 |
| `02_test_procedures.sql` | 20 | 20 | 0 |
| `03_test_package.sql` | 24 | 24 | 0 |
| `04_test_transactions.sql` | 3 | 3 | 0 |
| **Total** | **64** | **64** | **0** |

Each case is one of three kinds. A normal case uses ordinary data. An edge case sits right on a limit, such as a drop of exactly 3.00 L, a full 50 L tank or an empty one. An invalid case feeds in something wrong on purpose and expects the friendly error, not a raw Oracle error.

## How expected and actual are recorded

The expected value is written into the test before it runs. The test then calls the subprogram, reads what came back (a return value, an OUT parameter, a row count or the error code from SQLCODE) and prints both side by side. PASS is decided in the code with a plain comparison, so I never mark a result by hand. For error cases the message is printed under the line, so you can see the wording a user would get.

## 00: compile check

`user_objects` lists all nine objects as VALID: four functions, three procedures, the package spec and the package body. `user_errors` returns no rows.

## 01: functions

| ID | Case | Expected | Actual | Result |
|---|---|---|---|---|
| F01 | fn_missing_litres normal: 20.00 down to 9.65 | 10.35 | 10.35 | PASS |
| F02 | fn_missing_litres edge: level did not change | 0 | 0 | PASS |
| F03 | fn_missing_litres edge: level went up (refuel) | -5 | -5 | PASS |
| F04 | fn_missing_litres invalid: a level is missing | ORA-20002 | ORA-20002 | PASS |
| F05 | fn_validate_refuel normal: 10 to 40, claim 30 | OK | OK | PASS |
| F06 | fn_validate_refuel edge: filled to exactly 50 L | OK | OK | PASS |
| F07 | fn_validate_refuel edge: 50.01 L, just over the tank | REJECTED | REJECTED | PASS |
| F08 | fn_validate_refuel invalid: level went down | REJECTED | REJECTED | PASS |
| F09 | fn_validate_refuel invalid: claimed 0 litres | REJECTED | REJECTED | PASS |
| F10 | fn_validate_refuel invalid: trip does not exist | REJECTED | REJECTED | PASS |
| F11 | fn_get_trip_id normal: vehicle 132, trip 1702 | 57 | 57 | PASS |
| F12 | fn_get_trip_id invalid: unknown trip number | ORA-20001 | ORA-20001 | PASS |
| F13 | fn_get_trip_id invalid: no vehicle given | ORA-20001 | ORA-20001 | PASS |
| F14 | fn_vehicle_loss_l normal: vehicle 132 | 10.35 | 10.35 | PASS |
| F15 | fn_vehicle_loss_l edge: vehicle 8 has no alerts | 0 | 0 | PASS |
| F16 | fn_vehicle_loss_l invalid: vehicle does not exist | ORA-20008 | ORA-20008 | PASS |
| F17 | fn_vehicle_loss_l called from SQL: vehicles with loss | 14 | 14 | PASS |

F17 calls the function inside a SELECT over all vehicles. It counts 14 vehicles with a confirmed loss, the same 14 the Phase IV rule found.

## 02: standalone procedures

These tests use vehicle 8, which has no tank data of its own, and two made-up trip numbers (99001 and 99002). The script ends with a ROLLBACK and then counts the test trips left behind: 0.

| ID | Case | Expected | Actual | Result |
|---|---|---|---|---|
| P01 | pr_register_trip normal: vehicle 8, trip 99001 | saved | saved | PASS |
| P02 | pr_register_trip edge: first allowed day 01-NOV-2017 | saved | saved | PASS |
| P03 | pr_register_trip invalid: trip already exists | ORA-20007 | ORA-20007 | PASS |
| P04 | pr_register_trip invalid: vehicle does not exist | ORA-20008 | ORA-20008 | PASS |
| P05 | pr_register_trip invalid: day before the data starts | ORA-20010 | ORA-20010 | PASS |
| P06 | pr_register_trip invalid: trip number 0 | ORA-20010 | ORA-20010 | PASS |
| P07 | pr_record_tank_reading normal: PARKED 30.5 L | saved | saved | PASS |
| P08 | pr_record_tank_reading edge: full tank, 50 L | saved | saved | PASS |
| P09 | pr_record_tank_reading edge: empty tank, 0 L | saved | saved | PASS |
| P10 | pr_record_tank_reading edge: point typed as ' parked ' | PARKED | PARKED | PASS |
| P11 | pr_record_tank_reading invalid: point HALFWAY | ORA-20002 | ORA-20002 | PASS |
| P12 | pr_record_tank_reading invalid: 50.01 L, over the tank | ORA-20002 | ORA-20002 | PASS |
| P13 | pr_record_tank_reading invalid: level below zero | ORA-20002 | ORA-20002 | PASS |
| P14 | pr_record_tank_reading invalid: PARKED saved twice | ORA-20007 | ORA-20007 | PASS |
| P15 | pr_record_tank_reading invalid: trip does not exist | ORA-20001 | ORA-20001 | PASS |
| P16 | pr_record_refuel normal: 10 to 45 L, claim 35 | 35 | 35 | PASS |
| P17 | pr_record_refuel IN OUT: no claim, gain filled in | 37.5 | 37.5 | PASS |
| P18 | pr_record_refuel invalid: level went down | ORA-20003 | ORA-20003 | PASS |
| P19 | pr_record_refuel invalid: 60 L into a 50 L tank | ORA-20003 | ORA-20003 | PASS |
| P20 | pr_record_refuel invalid: second refuel on one trip | ORA-20007 | ORA-20007 | PASS |

P17 checks the IN OUT parameter: the claim goes in empty and comes back as 37.5, the gain the gauge measured.

## 03: package

Part 1 builds a chain of seven test trips for vehicle 8 (tank 50 L, limit 3 L) and runs `scan_trip` on each one. Part 2 deletes the Phase IV fuel-drop alerts inside the test and lets `scan_all_trips` find them again. Part 3 closes alerts with `resolve_alert`. Each part ends with a ROLLBACK, so the real data is not touched.

| ID | Case | Expected | Actual | Result |
|---|---|---|---|---|
| K01 | scan_trip edge: first trip, nothing to compare with | none / 0 | none / 0 | PASS |
| K02 | scan_trip normal: 28 L at end, 20 L next morning | CONFIRMED 8 | CONFIRMED 8 | PASS |
| K03 | scan_trip normal: parked on a slope, back after moving | CLEARED 5 | CLEARED 5 | PASS |
| K04 | scan_trip edge: drop of exactly 3.00 L (the limit) | none | none | PASS |
| K05 | scan_trip edge: drop of 3.01 L, just over the limit | CONFIRMED 3.01 | CONFIRMED 3.01 | PASS |
| K06 | scan_trip normal: 42 L pumped, 50 L claimed | CONFIRMED 8 | CONFIRMED 8 | PASS |
| K07 | scan_trip IN OUT: alerts counted across calls | 4 | 4 | PASS |
| K08 | scan_trip edge: trip checked twice, no duplicate alert | 1 / 4 | 1 / 4 | PASS |
| K09 | scan_trip history: two audit rows for the new alert | ->SUSPECTED, SUSPECTED>CONFIRMED | same | PASS |
| K10 | scan_trip invalid: trip does not exist | ORA-20001 | ORA-20001 | PASS |
| K11 | scan_trip invalid: trip has no tank readings yet | ORA-20002 | ORA-20002 | PASS |
| K12 | scan_all_trips normal: trips checked / alerts raised | 124 / 26 | 124 / 26 | PASS |
| K13 | scan_all_trips: confirmed / cleared, same as Phase IV | 14 / 12 | 14 / 12 | PASS |
| K14 | scan_all_trips: alerts on the same 26 trips as before | 26 | 26 | PASS |
| K15 | scan_all_trips: history rows written with FORALL | 52 | 52 | PASS |
| K16 | scan_all_trips edge: run again straight away | 98 / 0 | 98 / 0 | PASS |
| R01 | resolve_alert normal: keep CONFIRMED and close | Alert 1 closed as CONFIRMED. | same | PASS |
| R02 | resolve_alert edge: status unchanged, no history row | closed / 0 | closed / 0 | PASS |
| R03 | resolve_alert normal: CONFIRMED changed to CLEARED | CLEARED / 1 | CLEARED / 1 | PASS |
| R04 | resolve_alert edge: status typed as ' cleared ' | Alert 3 closed as CLEARED. | same | PASS |
| R05 | resolve_alert invalid: status CLOSED | ORA-20006 | ORA-20006 | PASS |
| R06 | resolve_alert invalid: alert does not exist | ORA-20004 | ORA-20004 | PASS |
| R07 | resolve_alert invalid: alert already closed | ORA-20005 | ORA-20005 | PASS |
| R08 | resolve_alert invalid: note of 401 characters | ORA-20009 | ORA-20009 | PASS |

K12 to K14 matter most. The package, using a cursor with BULK COLLECT and FORALL, gets exactly the result the Phase IV SQL got: 124 trips checked, 14 drops confirmed, 12 cleared, on the same 26 trips. K16 shows that a second run straight after raises nothing new, so the scan can be scheduled without making duplicates.

In the screenshot of this run, the long lines for K09, R01 and R04 run past the edge of the picture. Their full text is in [`results/03_test_package.txt`](results/03_test_package.txt).

## 04: transactions

| ID | Case | Expected | Actual | Result |
|---|---|---|---|---|
| T01 | failed resolve_alert leaves the alert as it was | CONFIRMED / open / 2 history rows | CONFIRMED / open / 2 history rows | PASS |
| T02 | unit of three steps fails on step 3, all undone | 0 trips / 0 readings | 0 trips / 0 readings | PASS |
| T03 | committed resolve_alert survives a ROLLBACK | CONFIRMED / closed | CONFIRMED / closed | PASS |

**How T01 proves a failed transaction leaves the data unchanged.** Before the call, the test reads the alert's status, whether it is closed and how many history rows it has. Then it calls `resolve_alert` with status CLEARED and a 401-character note. The status update succeeds first, then the note update fails with ORA-12899. The procedure rolls back to its own savepoint and raises ORA-20009. The test reads the same three values again and they match: still CONFIRMED, still open, still 2 history rows. The half-done status change is gone.

T02 does the same from the caller's side. It sets a savepoint, registers a trip, saves a reading, then tries a refuel that lowers the tank. When the refuel fails, the caller rolls back to its savepoint and finds 0 trips and 0 readings left.

T03 is the only test that keeps its change. It closes alert 26 (vehicle 607, trip 419) as CONFIRMED with the note "Reviewed by the fleet manager and confirmed.", commits, then runs a ROLLBACK and checks the alert again. It is still CONFIRMED and closed, because the ROLLBACK only undoes work that was not committed. If the script runs a second time, T03 sees the alert is already closed and says so instead of failing.

## Analytics

`plsql/analytics/run_analytics.sql` runs the four window-function queries in one go. Their output is in [`results/05_analytics.txt`](results/05_analytics.txt), and what each one tells a fleet manager is explained in [`plsql/README.md`](../plsql/README.md#6-what-each-window-function-result-tells-and-the-decision-it-supports).
