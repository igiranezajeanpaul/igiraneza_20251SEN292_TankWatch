-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Shared settings, error codes and the alert workflow.
-- The spec is created first because every function and procedure reads its constants.

CREATE OR REPLACE PACKAGE tankwatch_pkg AS

  -- Business settings. Change them here, not inside the code that uses them.
  c_limit_l          CONSTANT NUMBER := 3;
  c_batch_size       CONSTANT PLS_INTEGER := 100;
  c_valid            CONSTANT VARCHAR2(2) := 'OK';

  c_point_parked     CONSTANT tank_readings.reading_point%TYPE := 'PARKED';
  c_point_settled    CONSTANT tank_readings.reading_point%TYPE := 'SETTLED';
  c_point_end        CONSTANT tank_readings.reading_point%TYPE := 'END';
  c_source_sensor    CONSTANT tank_readings.data_source%TYPE := 'SENSOR';

  c_status_suspected CONSTANT alerts.status%TYPE := 'SUSPECTED';
  c_status_confirmed CONSTANT alerts.status%TYPE := 'CONFIRMED';
  c_status_cleared   CONSTANT alerts.status%TYPE := 'CLEARED';
  c_type_fuel_drop   CONSTANT alerts.alert_type%TYPE := 'FUEL_DROP';
  c_type_overstated  CONSTANT alerts.alert_type%TYPE := 'OVERSTATED_REFUEL';

  -- Error codes the application can show to a user.
  c_err_trip_not_found    CONSTANT PLS_INTEGER := -20001;
  c_err_invalid_reading   CONSTANT PLS_INTEGER := -20002;
  c_err_invalid_refuel    CONSTANT PLS_INTEGER := -20003;
  c_err_alert_not_found   CONSTANT PLS_INTEGER := -20004;
  c_err_alert_closed      CONSTANT PLS_INTEGER := -20005;
  c_err_invalid_status    CONSTANT PLS_INTEGER := -20006;
  c_err_already_recorded  CONSTANT PLS_INTEGER := -20007;
  c_err_vehicle_not_found CONSTANT PLS_INTEGER := -20008;
  c_err_note_too_long     CONSTANT PLS_INTEGER := -20009;
  c_err_invalid_trip      CONSTANT PLS_INTEGER := -20010;
  c_err_unexpected        CONSTANT PLS_INTEGER := -20099;

  -- Named exceptions, so callers can catch an error by name instead of by number.
  e_trip_not_found    EXCEPTION;
  e_invalid_reading   EXCEPTION;
  e_invalid_refuel    EXCEPTION;
  e_alert_not_found   EXCEPTION;
  e_alert_closed      EXCEPTION;
  e_invalid_status    EXCEPTION;
  e_already_recorded  EXCEPTION;
  e_vehicle_not_found EXCEPTION;
  e_note_too_long     EXCEPTION;
  e_invalid_trip      EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_trip_not_found, -20001);
  PRAGMA EXCEPTION_INIT(e_invalid_reading, -20002);
  PRAGMA EXCEPTION_INIT(e_invalid_refuel, -20003);
  PRAGMA EXCEPTION_INIT(e_alert_not_found, -20004);
  PRAGMA EXCEPTION_INIT(e_alert_closed, -20005);
  PRAGMA EXCEPTION_INIT(e_invalid_status, -20006);
  PRAGMA EXCEPTION_INIT(e_already_recorded, -20007);
  PRAGMA EXCEPTION_INIT(e_vehicle_not_found, -20008);
  PRAGMA EXCEPTION_INIT(e_note_too_long, -20009);
  PRAGMA EXCEPTION_INIT(e_invalid_trip, -20010);

  -- Checks one trip for a fuel drop and an overstated refuel. p_alerts_raised is increased by the number of new alerts.
  PROCEDURE scan_trip (
    p_trip_id       IN     trips.trip_id%TYPE,
    p_alerts_raised IN OUT PLS_INTEGER
  );

  -- Checks every trip that has not been checked yet, in batches.
  PROCEDURE scan_all_trips (
    p_trips_checked OUT PLS_INTEGER,
    p_alerts_raised OUT PLS_INTEGER
  );

  -- A manager closes an alert as CONFIRMED or CLEARED and leaves a note.
  PROCEDURE resolve_alert (
    p_alert_id   IN  alerts.alert_id%TYPE,
    p_new_status IN  alerts.status%TYPE,
    p_note       IN  alerts.resolution_note%TYPE,
    p_message    OUT VARCHAR2
  );

END tankwatch_pkg;
/

SHOW ERRORS PACKAGE tankwatch_pkg
