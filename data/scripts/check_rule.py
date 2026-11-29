"""Evaluate the planned TankWatch detection rule against the simulated ground truth.

Usage:  python check_rule.py FOLDER_WITH_THE_CSV_FILES
The rule itself never reads the ground truth; it is only used to score the result.
"""
import sys
from pathlib import Path

import pandas as pd

LIMIT_L = 3.0

folder = Path(sys.argv[1])
readings = pd.read_csv(folder / "tank_readings_SIMULATED.csv")
refuels = pd.read_csv(folder / "refuels_SIMULATED.csv")
truth = pd.read_csv(folder / "ground_truth_SIMULATED.csv")

readings["prev_end"] = readings.groupby("vehicle_id").end_level_l.shift()
before = {(r.vehicle_id, r.before_trip_id): r.level_before_l for r in refuels.itertuples()}
suspected, confirmed = set(), set()
for r in readings.dropna(subset=["prev_end"]).itertuples():
    key = (r.vehicle_id, r.trip_id)
    if r.prev_end - r.parked_level_l > LIMIT_L:
        suspected.add(key)
    # after moving: if a refuel happened during the stop, compare with the level before it
    if r.prev_end - before.get(key, r.settled_level_l) > LIMIT_L:
        confirmed.add(key)


def events(kind):
    return {(r.vehicle_id, r.before_trip_id) for r in truth.itertuples() if r.event_type == kind}


theft, slope, over = events("THEFT_WHILE_PARKED"), events("SLOPE_FALSE_DROP"), events("OVERSTATED_REFUEL")
flagged_over = {(r.vehicle_id, r.before_trip_id) for r in refuels.itertuples()
                if r.claimed_litres > r.level_after_l - r.level_before_l + LIMIT_L}
alerts = suspected | confirmed
print(f"simulated: theft={len(theft)} slope={len(slope)} overstated={len(over)} refuels={len(refuels)}")
print(f"alerts raised={len(alerts)} confirmed={len(confirmed)} cleared={len(alerts - confirmed)}")
print(f"thefts confirmed={len(theft & confirmed)} false confirmations={len(confirmed - theft)}")
print(f"suspected at parking time={len(suspected)}; thefts missed at parking time={len(theft - suspected)}")
print(f"slope drops={len(slope)}, of which suspected={len(slope & suspected)}, wrongly confirmed={len(slope & confirmed)}")
print(f"overstated refuels found={len(over & flagged_over)} false={len(flagged_over - over)}")
