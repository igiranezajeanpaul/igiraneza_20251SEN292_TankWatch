-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Detection rule, batch scan and alert workflow.
-- Created last because it calls fn_missing_litres.

CREATE OR REPLACE PACKAGE BODY tankwatch_pkg AS

  e_value_too_large EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_value_too_large, -12899);

  -- Private: one audit row per status change. Only this package may write the history.
  PROCEDURE write_audit (
    p_alert_id   IN audit_log.alert_id%TYPE,
    p_old_status IN audit_log.old_status%TYPE,
    p_new_status IN audit_log.new_status%TYPE
  ) IS
  BEGIN
    INSERT INTO audit_log (alert_id, old_status, new_status)
    VALUES (p_alert_id, p_old_status, p_new_status);
  EXCEPTION
    WHEN OTHERS THEN
      RAISE_APPLICATION_ERROR(c_err_unexpected,
        'The history row for alert ' || p_alert_id || ' could not be written: ' || SQLERRM);
  END write_audit;

  -- Private: END level of the same vehicle's previous trip. NULL when there is no earlier trip.
  FUNCTION prev_end_level (
    p_trip_id IN trips.trip_id%TYPE
  ) RETURN tank_readings.level_l%TYPE IS
    l_level_l tank_readings.level_l%TYPE;
  BEGIN
    SELECT r.level_l
    INTO   l_level_l
    FROM   trips cur
    JOIN   trips prv ON prv.vehicle_id = cur.vehicle_id
    JOIN   tank_readings r ON r.trip_id = prv.trip_id AND r.reading_point = c_point_end
    WHERE  cur.trip_id = p_trip_id
    AND   (prv.start_time < cur.start_time
           OR (prv.start_time = cur.start_time AND prv.ved_trip_no < cur.ved_trip_no))
    ORDER  BY prv.start_time DESC, prv.ved_trip_no DESC
    FETCH  FIRST 1 ROW ONLY;
    RETURN l_level_l;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RETURN NULL;
  END prev_end_level;

  -- Private: saves an alert the rule has already decided on, with its two history rows.
  PROCEDURE raise_alert (
    p_trip_id       IN     alerts.trip_id%TYPE,
    p_refuel_id     IN     alerts.refuel_id%TYPE,
    p_alert_type    IN     alerts.alert_type%TYPE,
    p_status        IN     alerts.status%TYPE,
    p_missing_l     IN     alerts.missing_litres%TYPE,
    p_alerts_raised IN OUT PLS_INTEGER
  ) IS
    l_alert_id alerts.alert_id%TYPE;
  BEGIN
    INSERT INTO alerts (trip_id, refuel_id, alert_type, status, missing_litres)
    VALUES (p_trip_id, p_refuel_id, p_alert_type, p_status, p_missing_l)
    RETURNING alert_id INTO l_alert_id;

    write_audit(l_alert_id, NULL, c_status_suspected);
    IF p_status <> c_status_suspected THEN
      write_audit(l_alert_id, c_status_suspected, p_status);
    END IF;

    p_alerts_raised := p_alerts_raised + 1;
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = c_err_unexpected THEN
        RAISE;
      END IF;
      RAISE_APPLICATION_ERROR(c_err_unexpected,
        'The alert for trip ' || p_trip_id || ' could not be saved: ' || SQLERRM);
  END raise_alert;

  -- Applies the rule to one trip. Nothing is confirmed until the SETTLED reading shows the loss is real.
  PROCEDURE scan_trip (
    p_trip_id       IN     trips.trip_id%TYPE,
    p_alerts_raised IN OUT PLS_INTEGER
  ) IS
    l_trip_id      trips.trip_id%TYPE;
    l_parked_l     tank_readings.level_l%TYPE;
    l_settled_l    tank_readings.level_l%TYPE;
    l_prev_end_l   tank_readings.level_l%TYPE;
    l_refuel       refuels%ROWTYPE;
    l_drop_parked  NUMBER;
    l_drop_settled NUMBER;
    l_excess_l     NUMBER;
    l_found        PLS_INTEGER;
  BEGIN
    SAVEPOINT sp_scan_trip;
    p_alerts_raised := NVL(p_alerts_raised, 0);

    SELECT trip_id INTO l_trip_id FROM trips WHERE trip_id = p_trip_id;

    SELECT MAX(CASE WHEN reading_point = c_point_parked THEN level_l END),
           MAX(CASE WHEN reading_point = c_point_settled THEN level_l END)
    INTO   l_parked_l, l_settled_l
    FROM   tank_readings
    WHERE  trip_id = l_trip_id;

    IF l_parked_l IS NULL OR l_settled_l IS NULL THEN
      RAISE_APPLICATION_ERROR(c_err_invalid_reading,
        'Trip ' || l_trip_id || ' needs a ' || c_point_parked || ' and a ' || c_point_settled
        || ' reading before it can be checked.');
    END IF;

    BEGIN
      SELECT * INTO l_refuel FROM refuels WHERE trip_id = l_trip_id;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        NULL;
    END;

    l_prev_end_l := prev_end_level(l_trip_id);

    SELECT COUNT(*) INTO l_found
    FROM   alerts
    WHERE  trip_id = l_trip_id AND alert_type = c_type_fuel_drop;

    IF l_prev_end_l IS NOT NULL AND l_found = 0 THEN
      l_drop_parked  := fn_missing_litres(l_prev_end_l, l_parked_l);
      l_drop_settled := fn_missing_litres(l_prev_end_l, NVL(l_refuel.level_before_l, l_settled_l));

      IF l_drop_parked > c_limit_l OR l_drop_settled > c_limit_l THEN
        raise_alert(l_trip_id, NULL, c_type_fuel_drop,
                    CASE WHEN l_drop_settled > c_limit_l THEN c_status_confirmed ELSE c_status_cleared END,
                    GREATEST(l_drop_parked, l_drop_settled), p_alerts_raised);
      END IF;
    END IF;

    IF l_refuel.refuel_id IS NOT NULL THEN
      SELECT COUNT(*) INTO l_found FROM alerts WHERE refuel_id = l_refuel.refuel_id;
      l_excess_l := l_refuel.claimed_litres - (l_refuel.level_after_l - l_refuel.level_before_l);

      IF l_found = 0 AND l_excess_l > c_limit_l THEN
        raise_alert(l_trip_id, l_refuel.refuel_id, c_type_overstated, c_status_confirmed,
                    l_excess_l, p_alerts_raised);
      END IF;
    END IF;

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      ROLLBACK TO sp_scan_trip;
      RAISE_APPLICATION_ERROR(c_err_trip_not_found,
        'Trip ' || NVL(TO_CHAR(p_trip_id), '(none)') || ' does not exist.');
    WHEN e_invalid_reading THEN
      ROLLBACK TO sp_scan_trip;
      RAISE;
    WHEN OTHERS THEN
      ROLLBACK TO sp_scan_trip;
      RAISE_APPLICATION_ERROR(c_err_unexpected,
        'Trip ' || p_trip_id || ' could not be checked: ' || SQLERRM);
  END scan_trip;

  -- Same rule for every unchecked trip at once: fetch in batches, insert alerts and history with FORALL.
  PROCEDURE scan_all_trips (
    p_trips_checked OUT PLS_INTEGER,
    p_alerts_raised OUT PLS_INTEGER
  ) IS
    CURSOR cur_fuel_drops IS
      WITH levels AS (
        SELECT t.trip_id, t.vehicle_id, t.start_time, t.ved_trip_no,
               MAX(CASE WHEN r.reading_point = c_point_parked THEN r.level_l END) AS parked_l,
               MAX(CASE WHEN r.reading_point = c_point_settled THEN r.level_l END) AS settled_l,
               MAX(CASE WHEN r.reading_point = c_point_end THEN r.level_l END) AS end_l
        FROM   trips t
        JOIN   tank_readings r ON r.trip_id = t.trip_id
        GROUP  BY t.trip_id, t.vehicle_id, t.start_time, t.ved_trip_no
      ), ordered AS (
        SELECT l.*,
               LAG(l.end_l IGNORE NULLS) OVER (PARTITION BY l.vehicle_id
                                               ORDER BY l.start_time, l.ved_trip_no) AS prev_end_l
        FROM   levels l
      )
      SELECT o.trip_id,
             o.prev_end_l - o.parked_l AS drop_parked_l,
             o.prev_end_l - NVL(f.level_before_l, o.settled_l) AS drop_settled_l
      FROM   ordered o
      LEFT   JOIN refuels f ON f.trip_id = o.trip_id
      WHERE  o.prev_end_l IS NOT NULL
      AND    o.parked_l IS NOT NULL
      AND    o.settled_l IS NOT NULL
      AND    NOT EXISTS (SELECT 1 FROM alerts a
                         WHERE a.trip_id = o.trip_id AND a.alert_type = c_type_fuel_drop)
      ORDER  BY o.trip_id;

    CURSOR cur_overstated IS
      SELECT f.refuel_id, f.trip_id,
             f.claimed_litres - (f.level_after_l - f.level_before_l) AS excess_l
      FROM   refuels f
      WHERE  f.claimed_litres - (f.level_after_l - f.level_before_l) > c_limit_l
      AND    NOT EXISTS (SELECT 1 FROM alerts a WHERE a.refuel_id = f.refuel_id)
      ORDER  BY f.refuel_id;

    TYPE t_drop_tab   IS TABLE OF cur_fuel_drops%ROWTYPE;
    TYPE t_over_tab   IS TABLE OF cur_overstated%ROWTYPE;
    TYPE t_trip_tab   IS TABLE OF alerts.trip_id%TYPE INDEX BY PLS_INTEGER;
    TYPE t_refuel_tab IS TABLE OF alerts.refuel_id%TYPE INDEX BY PLS_INTEGER;
    TYPE t_status_tab IS TABLE OF alerts.status%TYPE INDEX BY PLS_INTEGER;
    TYPE t_litres_tab IS TABLE OF alerts.missing_litres%TYPE INDEX BY PLS_INTEGER;
    TYPE t_id_tab     IS TABLE OF alerts.alert_id%TYPE INDEX BY PLS_INTEGER;

    l_drops     t_drop_tab;
    l_overs     t_over_tab;
    l_trip_ids  t_trip_tab;
    l_refuels   t_refuel_tab;
    l_statuses  t_status_tab;
    l_litres    t_litres_tab;
    l_alert_ids t_id_tab;
    l_count     PLS_INTEGER;
  BEGIN
    SAVEPOINT sp_scan_all;
    p_trips_checked := 0;
    p_alerts_raised := 0;

    OPEN cur_fuel_drops;
    LOOP
      FETCH cur_fuel_drops BULK COLLECT INTO l_drops LIMIT c_batch_size;
      EXIT WHEN l_drops.COUNT = 0;
      p_trips_checked := p_trips_checked + l_drops.COUNT;

      l_trip_ids.DELETE;
      l_statuses.DELETE;
      l_litres.DELETE;
      l_count := 0;

      FOR i IN 1 .. l_drops.COUNT LOOP
        IF l_drops(i).drop_parked_l > c_limit_l OR l_drops(i).drop_settled_l > c_limit_l THEN
          l_count := l_count + 1;
          l_trip_ids(l_count) := l_drops(i).trip_id;
          l_statuses(l_count) := CASE WHEN l_drops(i).drop_settled_l > c_limit_l
                                      THEN c_status_confirmed ELSE c_status_cleared END;
          l_litres(l_count)   := GREATEST(l_drops(i).drop_parked_l, l_drops(i).drop_settled_l);
        END IF;
      END LOOP;

      IF l_count > 0 THEN
        FORALL i IN 1 .. l_count
          INSERT INTO alerts (trip_id, alert_type, status, missing_litres)
          VALUES (l_trip_ids(i), c_type_fuel_drop, l_statuses(i), l_litres(i))
          RETURNING alert_id BULK COLLECT INTO l_alert_ids;

        FORALL i IN 1 .. l_count
          INSERT INTO audit_log (alert_id, old_status, new_status)
          VALUES (l_alert_ids(i), NULL, c_status_suspected);

        FORALL i IN 1 .. l_count
          INSERT INTO audit_log (alert_id, old_status, new_status)
          VALUES (l_alert_ids(i), c_status_suspected, l_statuses(i));

        p_alerts_raised := p_alerts_raised + l_count;
      END IF;
    END LOOP;
    CLOSE cur_fuel_drops;

    OPEN cur_overstated;
    LOOP
      FETCH cur_overstated BULK COLLECT INTO l_overs LIMIT c_batch_size;
      EXIT WHEN l_overs.COUNT = 0;

      l_trip_ids.DELETE;
      l_refuels.DELETE;
      l_litres.DELETE;
      FOR i IN 1 .. l_overs.COUNT LOOP
        l_trip_ids(i) := l_overs(i).trip_id;
        l_refuels(i)  := l_overs(i).refuel_id;
        l_litres(i)   := l_overs(i).excess_l;
      END LOOP;

      FORALL i IN 1 .. l_overs.COUNT
        INSERT INTO alerts (trip_id, refuel_id, alert_type, status, missing_litres)
        VALUES (l_trip_ids(i), l_refuels(i), c_type_overstated, c_status_confirmed, l_litres(i))
        RETURNING alert_id BULK COLLECT INTO l_alert_ids;

      FORALL i IN 1 .. l_overs.COUNT
        INSERT INTO audit_log (alert_id, old_status, new_status)
        VALUES (l_alert_ids(i), NULL, c_status_suspected);

      FORALL i IN 1 .. l_overs.COUNT
        INSERT INTO audit_log (alert_id, old_status, new_status)
        VALUES (l_alert_ids(i), c_status_suspected, c_status_confirmed);

      p_alerts_raised := p_alerts_raised + l_overs.COUNT;
    END LOOP;
    CLOSE cur_overstated;

  EXCEPTION
    WHEN OTHERS THEN
      IF cur_fuel_drops%ISOPEN THEN
        CLOSE cur_fuel_drops;
      END IF;
      IF cur_overstated%ISOPEN THEN
        CLOSE cur_overstated;
      END IF;
      ROLLBACK TO sp_scan_all;
      RAISE_APPLICATION_ERROR(c_err_unexpected,
        'The batch check stopped and nothing from it was saved: ' || SQLERRM);
  END scan_all_trips;

  -- A manager closes an alert. Status, history and note are saved together or not at all.
  PROCEDURE resolve_alert (
    p_alert_id   IN  alerts.alert_id%TYPE,
    p_new_status IN  alerts.status%TYPE,
    p_note       IN  alerts.resolution_note%TYPE,
    p_message    OUT VARCHAR2
  ) IS
    l_new_status alerts.status%TYPE;
    l_old_status alerts.status%TYPE;
    l_closed_at  alerts.closed_at%TYPE;
  BEGIN
    SAVEPOINT sp_resolve_alert;

    l_new_status := UPPER(TRIM(p_new_status));
    IF l_new_status IS NULL OR l_new_status NOT IN (c_status_confirmed, c_status_cleared) THEN
      RAISE_APPLICATION_ERROR(c_err_invalid_status,
        'An alert can only be closed as ' || c_status_confirmed || ' or ' || c_status_cleared || '.');
    END IF;

    SELECT status, closed_at
    INTO   l_old_status, l_closed_at
    FROM   alerts
    WHERE  alert_id = p_alert_id
    FOR UPDATE;

    IF l_closed_at IS NOT NULL THEN
      RAISE_APPLICATION_ERROR(c_err_alert_closed,
        'Alert ' || p_alert_id || ' was already closed on '
        || TO_CHAR(l_closed_at, 'DD-MON-YYYY HH24:MI') || '.');
    END IF;

    UPDATE alerts
    SET    status = l_new_status, closed_at = SYSDATE
    WHERE  alert_id = p_alert_id;

    IF l_new_status <> l_old_status THEN
      write_audit(p_alert_id, l_old_status, l_new_status);
    END IF;

    UPDATE alerts
    SET    resolution_note = p_note
    WHERE  alert_id = p_alert_id;

    p_message := 'Alert ' || p_alert_id || ' closed as ' || l_new_status || '.';

  EXCEPTION
    WHEN e_invalid_status OR e_alert_closed THEN
      ROLLBACK TO sp_resolve_alert;
      RAISE;
    WHEN NO_DATA_FOUND THEN
      ROLLBACK TO sp_resolve_alert;
      RAISE_APPLICATION_ERROR(c_err_alert_not_found,
        'Alert ' || NVL(TO_CHAR(p_alert_id), '(none)') || ' does not exist.');
    WHEN e_value_too_large THEN
      ROLLBACK TO sp_resolve_alert;
      RAISE_APPLICATION_ERROR(c_err_note_too_long,
        'The note is too long. Please shorten it. Nothing was changed.');
    WHEN OTHERS THEN
      ROLLBACK TO sp_resolve_alert;
      RAISE_APPLICATION_ERROR(c_err_unexpected,
        'Alert ' || p_alert_id || ' could not be closed: ' || SQLERRM);
  END resolve_alert;

END tankwatch_pkg;
/

SHOW ERRORS PACKAGE BODY tankwatch_pkg
