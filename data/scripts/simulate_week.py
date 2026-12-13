# Name: Igiraneza Jean Paul
# Student ID: 20251SEN292
# Group: mon
# Project: TankWatch (vehicle fuel theft detection)

import random
import sys
from pathlib import Path

import pandas as pd

sys.path.insert(0, str(Path(__file__).parent))
from simulate_fuel_events import build_trips, TANK_L, REFUEL_BELOW_L, NOISE_L

SEED = 2026
THEFT_CHANCE = 0.12
SLOPE_CHANCE = 0.15
OVERSTATE_CHANCE = 0.35


def simulate(trips, rnd):
    tank, refuels, events = [], [], []
    for veh, g in trips.sort_values(["vehicle_id", "day_num"]).groupby("vehicle_id"):
        level = round(rnd.uniform(10, 40), 2)
        for n, t in enumerate(g.itertuples()):
            if n and rnd.random() < THEFT_CHANCE and level > 10:
                stolen = round(rnd.uniform(5, min(15, level - 3)), 2)
                level -= stolen
                events.append((veh, t.trip_id, "THEFT_WHILE_PARKED", stolen))
            if level < max(REFUEL_BELOW_L, t.fuel_used_l + 2) or (level < 30 and rnd.random() < 0.15):
                before = round(level, 2)
                claimed = round(TANK_L - before, 2)
                if rnd.random() < OVERSTATE_CHANCE:
                    extra = round(rnd.uniform(5, 12), 2)
                    claimed = round(claimed + extra, 2)
                    events.append((veh, t.trip_id, "OVERSTATED_REFUEL", extra))
                refuels.append((veh, t.trip_id, before, TANK_L, claimed))
                level = TANK_L
            noisy = lambda x: round(min(max(x + rnd.uniform(-NOISE_L, NOISE_L), 0), TANK_L), 2)
            parked = level
            if n and rnd.random() < SLOPE_CHANCE and level > 10:
                error = round(rnd.uniform(4, 8), 2)
                parked = level - error
                events.append((veh, t.trip_id, "SLOPE_FALSE_DROP", error))
            settled = level
            level = max(level - t.fuel_used_l, 0)
            tank += [(veh, t.trip_id, "PARKED", noisy(parked)),
                     (veh, t.trip_id, "SETTLED", noisy(settled)),
                     (veh, t.trip_id, "END", noisy(level))]
    return tank, refuels, events


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    week, static, out = sys.argv[1], sys.argv[2], Path(sys.argv[3])
    ice = set(pd.read_excel(static).query("`Vehicle Type` == 'ICE'").VehId)
    trips = build_trips([week])
    trips = trips[trips.vehicle_id.isin(ice)]
    tank, refuels, events = simulate(trips, random.Random(SEED))
    out.mkdir(parents=True, exist_ok=True)
    pd.DataFrame(tank, columns=["vehicle_id", "ved_trip_no", "reading_point", "level_l"]).to_csv(
        out / "tank_readings_SIMULATED.csv", index=False)
    pd.DataFrame(refuels, columns=["vehicle_id", "ved_trip_no", "level_before_l", "level_after_l",
                                   "claimed_litres"]).to_csv(out / "refuels_SIMULATED.csv", index=False)
    pd.DataFrame(events, columns=["vehicle_id", "ved_trip_no", "event_type", "litres"]).to_csv(
        out / "simulated_events_SIMULATED.csv", index=False)
    print(f"petrol trips={len(trips)} tank readings={len(tank)} refuels={len(refuels)} events={len(events)}")
