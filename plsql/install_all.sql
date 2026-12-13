-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Creates every Phase V object in the order it must be compiled.
-- The package spec comes first because the functions and procedures use its constants.
-- The package body comes last because it calls fn_missing_litres.

SET ECHO ON

@@packages/01_tankwatch_pkg_spec.sql
@@functions/02_fn_missing_litres.sql
@@functions/03_fn_validate_refuel.sql
@@functions/04_fn_get_trip_id.sql
@@functions/05_fn_vehicle_loss_l.sql
@@procedures/06_pr_register_trip.sql
@@procedures/07_pr_record_tank_reading.sql
@@procedures/08_pr_record_refuel.sql
@@packages/09_tankwatch_pkg_body.sql
