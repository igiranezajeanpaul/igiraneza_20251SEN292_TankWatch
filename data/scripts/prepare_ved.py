# Name: Igiraneza Jean Paul
# Student ID: 20251SEN292
# Group: mon
# Project: TankWatch (vehicle fuel theft detection)

import sys
from pathlib import Path

import pandas as pd

COLS = ["DayNum", "VehId", "Trip", "Timestamp(ms)", "Vehicle Speed[km/h]", "MAF[g/sec]",
        "Fuel Rate[L/hr]", "Short Term Fuel Trim Bank 1[%]", "Long Term Fuel Trim Bank 1[%]"]

if __name__ == "__main__":
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    static, out, files = sys.argv[1], sys.argv[2], sorted(sys.argv[3:])
    ice = set(pd.read_excel(static).query("`Vehicle Type` == 'ICE'").VehId)
    data = pd.concat([pd.read_csv(f, usecols=COLS).query("VehId in @ice") for f in files],
                     ignore_index=True)
    per_car = data.groupby("VehId").agg(rows=("Trip", "size"), trips=("Trip", "nunique"),
                                        maf=("MAF[g/sec]", "count"), rate=("Fuel Rate[L/hr]", "count"))
    top = per_car[(per_car.maf + per_car.rate) / per_car.rows > 0.3].nlargest(5, "trips")
    data[data.VehId.isin(top.index)].to_csv(out, index=False)
    cars = pd.read_excel(static)
    cars = cars[cars.VehId.isin(top.index)].sort_values("VehId")
    cars = cars[["VehId", "Engine Configuration & Displacement", "Generalized_Weight"]]
    cars.columns = ["vehicle_id", "engine", "generalized_weight_lb"]
    cars.assign(tank_capacity_l_ASSUMED=50).to_csv(Path(out).with_name("vehicles.csv"), index=False)
    print("vehicles:", list(top.index))
