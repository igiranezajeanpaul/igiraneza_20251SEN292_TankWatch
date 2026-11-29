"""Select the 5 petrol (ICE) cars used by TankWatch from the VED weekly files.

Also writes vehicles.csv next to OUTPUT_CSV.

Usage:  python prepare_ved.py STATIC_XLSX OUTPUT_CSV WEEK_CSV [more WEEK_CSV ...]
Needs:  pip install pandas openpyxl
STATIC_XLSX is VED_Static_Data_ICE&HEV.xlsx; WEEK_CSV files come from VED_DynamicData_Part1.7z.
GPS columns are never read, so the output has no location data.
"""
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
    # the 5 cars with the most trips among those that report fuel data often enough
    top = per_car[(per_car.maf + per_car.rate) / per_car.rows > 0.3].nlargest(5, "trips")
    data[data.VehId.isin(top.index)].to_csv(out, index=False)
    # one row per car (engine from VED; the 50 L tank size is our assumption, VED does not give it)
    cars = pd.read_excel(static)
    cars = cars[cars.VehId.isin(top.index)].sort_values("VehId")
    cars = cars[["VehId", "Engine Configuration & Displacement", "Generalized_Weight"]]
    cars.columns = ["vehicle_id", "engine", "generalized_weight_lb"]
    cars.assign(tank_capacity_l_ASSUMED=50).to_csv(Path(out).with_name("vehicles.csv"), index=False)
    print("vehicles:", list(top.index))
