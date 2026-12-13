-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Read-only views for the Power BI dashboard. Run as igiraneza_admin.
-- Power BI reads these views and nothing else, so the dashboard never touches the tables directly.

SET ECHO ON

CREATE OR REPLACE VIEW vw_bi_alerts AS
SELECT a.alert_id,
       t.vehicle_id,
       t.ved_trip_no,
       TRUNC(t.start_time) AS trip_day,
       a.alert_type,
       a.status,
       a.missing_litres,
       CASE WHEN a.closed_at IS NULL THEN 'OPEN' ELSE 'CLOSED' END AS review_state,
       a.closed_at,
       a.resolution_note
FROM   alerts a
JOIN   trips t ON t.trip_id = a.trip_id
WITH READ ONLY;

CREATE OR REPLACE VIEW vw_bi_vehicle_loss AS
SELECT v.vehicle_id,
       v.vehicle_type,
       v.tank_capacity_l,
       COUNT(DISTINCT t.trip_id) AS trips,
       COUNT(CASE WHEN a.alert_type = 'FUEL_DROP' AND a.status = 'CONFIRMED' THEN 1 END) AS confirmed_drops,
       NVL(SUM(CASE WHEN a.alert_type = 'FUEL_DROP' AND a.status = 'CONFIRMED' THEN a.missing_litres END), 0) AS litres_lost,
       COUNT(CASE WHEN a.alert_type = 'OVERSTATED_REFUEL' THEN 1 END) AS overstated_refuels
FROM   vehicles v
JOIN   trips t ON t.vehicle_id = v.vehicle_id
LEFT   JOIN alerts a ON a.trip_id = t.trip_id
WHERE  EXISTS (SELECT 1 FROM tank_readings r WHERE r.trip_id = t.trip_id)
GROUP  BY v.vehicle_id, v.vehicle_type, v.tank_capacity_l
WITH READ ONLY;

CREATE OR REPLACE VIEW vw_bi_daily_loss AS
SELECT trip_day,
       trips,
       confirmed_drops,
       cleared_drops,
       litres_lost,
       SUM(litres_lost) OVER (ORDER BY trip_day) AS running_litres_lost
FROM  (SELECT TRUNC(t.start_time) AS trip_day,
              COUNT(DISTINCT t.trip_id) AS trips,
              COUNT(CASE WHEN a.alert_type = 'FUEL_DROP' AND a.status = 'CONFIRMED' THEN 1 END) AS confirmed_drops,
              COUNT(CASE WHEN a.alert_type = 'FUEL_DROP' AND a.status = 'CLEARED' THEN 1 END) AS cleared_drops,
              NVL(SUM(CASE WHEN a.alert_type = 'FUEL_DROP' AND a.status = 'CONFIRMED' THEN a.missing_litres END), 0) AS litres_lost
       FROM   trips t
       LEFT   JOIN alerts a ON a.trip_id = t.trip_id
       WHERE  EXISTS (SELECT 1 FROM tank_readings r WHERE r.trip_id = t.trip_id)
       GROUP  BY TRUNC(t.start_time))
WITH READ ONLY;

CREATE OR REPLACE VIEW vw_bi_change_attempts AS
SELECT audit_id,
       TRUNC(action_time) AS action_day,
       CAST(action_time AS DATE) AS action_time,
       db_user,
       table_name,
       operation,
       result,
       rule_date,
       reason
FROM   dml_audit_log
WITH READ ONLY;

SELECT view_name, read_only FROM user_views WHERE view_name LIKE 'VW_BI%' ORDER BY view_name;
