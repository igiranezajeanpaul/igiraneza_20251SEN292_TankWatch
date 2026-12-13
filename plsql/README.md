# Phase V: PL/SQL development

This folder holds the PL/SQL that turns the TankWatch tables into a working system: four functions, three standalone procedures, one package and four window-function analyses. Every object runs as `igiraneza_admin` in `mon_20251sen292_igiraneza_t_db`. The tests are in [`../tests/`](../tests/) and the recorded results are in [`../tests/test_results.md`](../tests/test_results.md).

## What is here

| File | Object | Kind |
|---|---|---|
| `packages/01_tankwatch_pkg_spec.sql` | `tankwatch_pkg` spec | constants, error codes, named exceptions, 3 public procedures |
| `functions/02_fn_missing_litres.sql` | `fn_missing_litres` | calculation |
| `functions/03_fn_validate_refuel.sql` | `fn_validate_refuel` | validation |
| `functions/04_fn_get_trip_id.sql` | `fn_get_trip_id` | lookup |
| `functions/05_fn_vehicle_loss_l.sql` | `fn_vehicle_loss_l` | calculation |
| `procedures/06_pr_register_trip.sql` | `pr_register_trip` | IN and OUT parameters |
| `procedures/07_pr_record_tank_reading.sql` | `pr_record_tank_reading` | IN parameters |
| `procedures/08_pr_record_refuel.sql` | `pr_record_refuel` | IN, IN OUT and OUT parameters |
| `packages/09_tankwatch_pkg_body.sql` | `tankwatch_pkg` body | 3 private and 3 public subprograms, explicit cursors, BULK COLLECT, FORALL |
| `analytics/01` to `04` | 4 queries | LAG, RANK, RATIO_TO_REPORT, running SUM, AVG and COUNT over a partition |
| `analytics/run_analytics.sql` | | runs the four queries in one go |
| `install_all.sql` | | creates every object in the right order |

Inside the package, the three private subprograms are `write_audit` (adds a row to `audit_log`), `prev_end_level` (finds the tank level at the end of the vehicle's previous trip) and `raise_alert` (inserts an alert and its two history rows). They are not in the spec, so nothing outside the package can call them. The only way to create an alert is through `scan_trip` or `scan_all_trips`, which always check the rule first.

## Running order

Run `install_all.sql` with F5, or run the files one by one in number order. The order matters:

1. The package spec comes first, because every function and procedure reads its constants and error codes.
2. The four functions come next.
3. Then the three procedures. `pr_record_refuel` calls `fn_validate_refuel`.
4. The package body comes last, because `scan_trip` calls `fn_missing_litres`.

After that, run `../tests/00_compile_check.sql` to confirm all nine objects are VALID, then the tests 01 to 04, then `analytics/run_analytics.sql`.

## The eight design questions

### 1. The business problem each subprogram solves, and why it lives in the database

| Subprogram | Business problem |
|---|---|
| `fn_missing_litres` | How many litres are gone between two readings. It is the same subtraction everywhere, so it is written once. |
| `fn_validate_refuel` | Stops impossible refuels: a level that goes down, more fuel than the tank holds, a claim of zero. |
| `fn_get_trip_id` | A driver or manager knows "vehicle 132, trip 1702", not the internal key 57. This turns one into the other. |
| `fn_vehicle_loss_l` | How much fuel one vehicle has lost to confirmed theft. It can be used inside a SELECT, for example to rank vehicles. |
| `pr_register_trip` | Saves a new trip from the tracker and hands back its new trip_id, so readings can be attached to it. |
| `pr_record_tank_reading` | Saves a PARKED, SETTLED or END level, checked against that vehicle's own tank size. |
| `pr_record_refuel` | Saves a refuel. If the driver gave no claim, it stores the measured gain and hands that back. |
| `tankwatch_pkg.scan_trip` | Checks one trip against the two-step rule as soon as its readings arrive. |
| `tankwatch_pkg.scan_all_trips` | Checks every unchecked trip in batches, for a nightly run or after a bulk load. |
| `tankwatch_pkg.resolve_alert` | Lets the fleet manager close an alert as CONFIRMED or CLEARED with a note. |

The rules live in the database because every program that touches the fuel data has to obey them: the tracker feed, the dashboard, a manager's screen, a script someone writes later. If the 3-litre rule sat in one application, another application could skip it. In the database, there is only one way in. It is also faster: `scan_all_trips` checks 124 trips without sending a single reading across the network.

### 2. How the code survives a change of column type

Every parameter and variable that holds a column value is declared with `%TYPE`, for example `p_level_l IN tank_readings.level_l%TYPE`. The constants in the spec use it too (`alerts.status%TYPE`). The batch collections in `scan_all_trips` are declared as `TABLE OF cur_fuel_drops%ROWTYPE`, so they take their shape from the cursor's own query.

If `level_l` changed from NUMBER(5,2) to NUMBER(6,2) for bigger truck tanks, Oracle would mark the objects that use it as invalid and recompile them on their next call. The code would not need to change.

### 3. How hard-coded values are avoided

All the business settings are constants in the package spec: the 3-litre limit (`c_limit_l`), the batch size (`c_batch_size`), the reading points, the alert statuses and types, the data source and every error code. The code only uses the names. If the fleet decides the limit should be 4 litres, one line changes in the spec, and every subprogram that uses it picks up the new value.

The tank size is not a constant at all. `pr_record_tank_reading` and `fn_validate_refuel` read `tank_capacity_l` from the vehicle's own row, so a 50 L car and a 400 L truck each get the right limit.

### 4. How Oracle errors become friendly messages

Each expected Oracle error is caught by name and turned into a sentence with a code between -20001 and -20010:

| Oracle error | Caught as | User sees |
|---|---|---|
| ORA-01403 | NO_DATA_FOUND | ORA-20001 "Trip 999999 does not exist." or ORA-20008 for a vehicle, ORA-20004 for an alert |
| ORA-00001 | DUP_VAL_ON_INDEX | ORA-20007 "Trip 445 already has a PARKED reading." |
| ORA-02290 | named exception on a check constraint | ORA-20010 "The trip number must be above zero..." |
| ORA-01400 | named exception for a NULL in a NOT NULL column | ORA-20010 "Trip number and start time are both required." |
| ORA-12899 | named exception for a value too large | ORA-20009 "The note is too long. Please shorten it. Nothing was changed." |
| ORA-06502 | VALUE_ERROR | ORA-20002 "A tank level is not a valid number." |
| ORA-01422 | TOO_MANY_ROWS | ORA-20099 |
| anything else | OTHERS | ORA-20099 with the original message added, so nothing is hidden |

There are also user-defined errors that Oracle would never raise by itself, because the data is valid to Oracle but wrong for the business: an alert that is already closed (ORA-20005), a status that is not CONFIRMED or CLEARED (ORA-20006), a trip with no readings yet (ORA-20002). Each code has a named exception in the spec, such as `e_alert_closed`, so a calling program can write `WHEN tankwatch_pkg.e_alert_closed` instead of checking a number.

### 5. Where COMMIT happens

Nowhere inside the subprograms. The program that calls them decides when its work is finished and commits. A trip, its three readings and its refuel are one piece of work. If the refuel is rejected, the trip should not be half saved, and only the caller knows where the piece of work ends.

Inside, each procedure that writes more than one row sets a savepoint first (`sp_scan_trip`, `sp_scan_all`, `sp_resolve_alert`). If any step fails, it rolls back to that savepoint and raises the error. Its own half-done work disappears, but anything the caller did before stays, for the caller to keep or undo. Test T01 shows a failed `resolve_alert` leaving the alert exactly as it was. Test T02 shows a caller undoing three steps with its own savepoint. Test T03 shows that once the caller commits, a later ROLLBACK cannot undo it.

### 6. What each window-function result tells, and the decision it supports

The results are from the week loaded in Phase IV (21 to 28 February 2018). The tank data is simulated, so these numbers show what the queries can do rather than real theft on real vehicles.

**Biggest drops between trips** (LAG). *Which stops lost the most fuel between the end of one trip and the start of the next?* The top four (vehicle 500 trip 1353, 557/1124, 581/616 and 459/1185) lost between 10 and 16 litres, and the fuel was still missing after the car moved. Three others in the top ten (213/1477, 282/1104, 276/1364) also dropped 5 to 7 litres while parked, but the level came back once they moved. That is exactly the slope case. **Decision:** the manager reviews the first four, and the other three show why nothing is confirmed while the car is still parked.

**Vehicle loss ranking** (RANK, RATIO_TO_REPORT). *Which vehicles lost the most confirmed fuel, and what share of the total does each carry?* Fourteen vehicles had one confirmed drop each. Vehicles 557 and 500 lost 15.74 and 15.63 litres, 11.6% of the total each, and the top five carry about half of all the loss. **Decision:** check where the top vehicles park overnight and who has access to them before looking at the rest.

**Running loss by day** (running SUM). *How does the loss build up over the week?* Nothing was confirmed from Wednesday 21 to Friday 23 February. Then the total grew every day from Saturday 24 to Tuesday 27, and ended at 135.31 litres. Tuesday was the worst day: 5 drops and 43.03 litres. **Decision:** a manager would put extra checks on those days. A running total also makes a budget easy to watch: when the line climbs faster than usual, someone looks right away instead of at the end of the month.

**Unusual fuel use** (AVG and COUNT over each vehicle). *Which trips burned far more fuel than that vehicle usually does?* Vehicle 502 used 0.83 L on trip 1139 against its own average of 0.16 L, 5.2 times normal. Vehicles 185, 557 and 299 also used more than four times their average on one trip. Most of these vehicles have only three trips this week, so their average rests on very little data. **Decision:** ask the driver about the trip or check the sensor before calling it theft. The query compares each vehicle with itself, so a big truck is never flagged just for using more than a small car.

### 7. How compilation is proven

Each script ends with `SHOW ERRORS`, and `install_all.sql` printed "No errors" for every object. Then `../tests/00_compile_check.sql` lists the objects from `user_objects` with their status and checks `user_errors`. All nine show VALID and `user_errors` returns no rows. The screenshot is `screenshots/p5_00_compile_check.png`. The tests also prove it in practice, because a call to an invalid object would fail.

### 8. Naming convention

| Prefix | Meaning | Example |
|---|---|---|
| `fn_` | standalone function | `fn_missing_litres` |
| `pr_` | standalone procedure | `pr_record_refuel` |
| `tankwatch_pkg` | the package | `tankwatch_pkg.scan_trip` |
| `p_` | parameter | `p_trip_id` |
| `l_` | local variable | `l_capacity_l` |
| `c_` | constant | `c_limit_l` |
| `c_err_` | error code | `c_err_alert_closed` |
| `e_` | exception | `e_alert_closed` |
| `cur_` | cursor | `cur_fuel_drops` |
| `t_` | collection type | `t_drop_tab` |
| `sp_` | savepoint | `sp_resolve_alert` |
| `_l` at the end | a value in litres | `missing_litres`, `level_l` |

Files are numbered in the order they must run, so the folder listing is also the install order.

## Cursor and bulk processing

`scan_all_trips` opens two explicit cursors. `cur_fuel_drops` uses LAG to put each trip next to the same vehicle's previous END level, and works out the drop when parked and after moving. `cur_overstated` finds refuels where the claim beats the measured gain by more than the limit. Each cursor is fetched with `BULK COLLECT ... LIMIT c_batch_size`, so memory stays small however many trips there are. The alerts go in with one `FORALL` insert per batch, which uses `RETURNING ... BULK COLLECT` to get the new alert ids. Two more `FORALL` inserts then write the history rows. If anything fails, the handler closes any cursor that is still open, rolls back to `sp_scan_all` and raises the error.

On the loaded week it checked 124 trips and raised 26 alerts: 14 confirmed and 12 cleared, the same result the Phase IV SQL produced. A second run raised nothing new, because trips that already have an alert are skipped.
