"""TankWatch: build trips from real VED records, then add SIMULATED tank, refuel and theft data.

Usage:  python simulate_fuel_events.py VED_week_file.csv [more files ...]
Needs:  pip install pandas
Give it petrol (ICE) vehicles; hybrids and EVs are not modelled separately.
"""
import random
import sys

import pandas as pd

SEED = 42                    # same seed = same results
TANK_L = 50.0                # assumed tank size
REFUEL_BELOW_L = 12.0
THEFT_CHANCE = 0.05          # per parked gap
OVERSTATE_CHANCE = 0.10      # per refuel
NOISE_L = 0.5                # sensor noise, +/- litres
SLOPE_CHANCE = 0.10          # parked on a hill: sensor reads low, nothing is missing
AFR, PETROL_G_PER_L = 14.08, 750.0   # AFR from the VED paper; density is an assumption


def build_trips(files):
    raw = pd.concat([pd.read_csv(f) for f in files], ignore_index=True)
    rows = []
    for (veh, trip), g in raw.groupby(["VehId", "Trip"]):
        g = g.sort_values("Timestamp(ms)")
        hours = g["Timestamp(ms)"].diff().shift(-1).clip(0, 10000).fillna(0) / 3_600_000
        fill = lambda c: g[c].ffill(limit=10) if c in g else pd.Series(float("nan"), index=g.index)
        trim = (fill("Short Term Fuel Trim Bank 1[%]").fillna(0)
                + fill("Long Term Fuel Trim Bank 1[%]").fillna(0))
        from_maf = fill("MAF[g/sec]") * (1 + trim / 100) / AFR * 3600 / PETROL_G_PER_L
        rate = fill("Fuel Rate[L/hr]").fillna(from_maf)
        if rate.notna().mean() < 0.8:        # too little fuel data: skip the trip
            continue
        km = (fill("Vehicle Speed[km/h]").fillna(0) * hours).sum()
        rows.append((veh, trip, g["DayNum"].iloc[0], round(km, 3),
                     round((rate.fillna(rate.mean()) * hours).sum(), 3)))
    return pd.DataFrame(rows, columns=["vehicle_id", "trip_id", "day_num", "distance_km", "fuel_used_l"])


def simulate(trips, seed=SEED):
    rnd = random.Random(seed)
    readings, refuels, truth = [], [], []
    for veh, g in trips.sort_values(["vehicle_id", "day_num"]).groupby("vehicle_id"):
        level = TANK_L
        for n, t in enumerate(g.itertuples()):
            if n and rnd.random() < THEFT_CHANCE and level > 8:
                stolen = round(rnd.uniform(5, min(15, level - 2)), 2)
                level -= stolen
                truth.append((veh, t.trip_id, "THEFT_WHILE_PARKED", stolen))
            if level < max(REFUEL_BELOW_L, t.fuel_used_l + 2):
                added = round(TANK_L - level, 2)
                claimed = added
                if rnd.random() < OVERSTATE_CHANCE:
                    extra = round(rnd.uniform(5, 12), 2)
                    claimed = round(added + extra, 2)
                    truth.append((veh, t.trip_id, "OVERSTATED_REFUEL", extra))
                refuels.append((veh, t.trip_id, round(level, 2), TANK_L, claimed, "SIMULATED"))
                level = TANK_L
            noisy = lambda x: round(x + rnd.uniform(-NOISE_L, NOISE_L), 2)
            parked = level
            if n and rnd.random() < SLOPE_CHANCE and level > 8:
                error = round(rnd.uniform(4, min(8, level)), 2)
                parked = level - error
                truth.append((veh, t.trip_id, "SLOPE_FALSE_DROP", error))
            start = level                # settled reading, after moving to level ground
            level = max(level - t.fuel_used_l, 0)
            readings.append((veh, t.trip_id, noisy(parked), noisy(start), noisy(level), "SIMULATED"))
    return (
        pd.DataFrame(readings, columns=["vehicle_id", "trip_id", "parked_level_l", "settled_level_l", "end_level_l", "data_source"]),
        pd.DataFrame(refuels, columns=["vehicle_id", "before_trip_id", "level_before_l", "level_after_l", "claimed_litres", "data_source"]),
        pd.DataFrame(truth, columns=["vehicle_id", "before_trip_id", "event_type", "litres"]),
    )


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    trips = build_trips(sys.argv[1:])
    readings, refuels, truth = simulate(trips)
    trips.assign(data_source="DERIVED_FROM_VED").to_csv("trips.csv", index=False)
    readings.to_csv("tank_readings_SIMULATED.csv", index=False)
    refuels.to_csv("refuels_SIMULATED.csv", index=False)
    truth.to_csv("ground_truth_SIMULATED.csv", index=False)
    print(f"trips={len(trips)} refuels={len(refuels)} ground_truth_rows={len(truth)}")
