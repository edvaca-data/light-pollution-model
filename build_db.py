"""
Builds light_pollution.db from the thesis ground-truth dataset.
Run once to (re)create the database from scratch.
"""
import sqlite3
import pandas as pd
from pathlib import Path

ROOT = Path(__file__).parent
DB_PATH = ROOT / "data" / "light_pollution.db"
SOURCE_XLSX = "/home/claude/portfolio/light_pollution_dashboard_data.xlsx"

SUBSTRATE_DESCRIPTIONS = {
    "Field": "Open grassy area",
    "Cement": "Rigid concrete sidewalk/walkway",
    "Pavement": "Flexible black-top asphalt (roadway/parking)",
}

def build():
    DB_PATH.parent.mkdir(exist_ok=True)
    if DB_PATH.exists():
        DB_PATH.unlink()

    conn = sqlite3.connect(DB_PATH)
    conn.executescript((ROOT / "sql" / "01_schema.sql").read_text())

    gt = pd.read_excel(SOURCE_XLSX, sheet_name="Ground_Truth_Data")
    mp = pd.read_excel(SOURCE_XLSX, sheet_name="Model_Parameters")

    substrates = sorted(gt["substrate"].unique())
    sub_df = pd.DataFrame({
        "substrate_id": range(1, len(substrates) + 1),
        "substrate_name": substrates,
        "description": [SUBSTRATE_DESCRIPTIONS[s] for s in substrates],
    })
    sub_df.to_sql("substrates", conn, if_exists="append", index=False)
    name_to_id = dict(zip(sub_df.substrate_name, sub_df.substrate_id))

    mp = mp.rename(columns={"substrate": "substrate_name"})
    mp["substrate_id"] = mp["substrate_name"].map(name_to_id)
    mp = mp.drop(columns=["substrate_name", "regression_formula"])
    mp.to_sql("model_parameters", conn, if_exists="append", index=False)

    gt["substrate_id"] = gt["substrate"].map(name_to_id)
    gt_final = gt[["point_id", "substrate_id", "pixel_x", "pixel_y",
                    "lux_measured", "flight_date", "iso_setting_used"]]
    gt_final.to_sql("ground_truth_measurements", conn, if_exists="append", index=False)

    conn.commit()
    counts = conn.execute("SELECT COUNT(*) FROM ground_truth_measurements").fetchone()[0]
    print(f"Loaded {counts} measurements into {DB_PATH}")
    conn.close()

if __name__ == "__main__":
    build()
