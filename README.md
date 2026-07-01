# Urban Light Pollution — SQL/Python Data Pipeline

A relational database and analytical SQL rebuild of the ground-truth dataset from my
M.S. thesis, *Two-Dimensional High-Resolution Mapping and Modeling of Light Pollution
in Urban Environments* (Northeastern Illinois University, 2026).

The original thesis analysis was built entirely in R. This project re-implements the
data layer in SQL and (next phase) the regression modeling in Python, to demonstrate
the same analytical work in the tools most commonly used in industry data roles.

## What's here

- `sql/01_schema.sql` — a normalized schema: a `substrates` lookup table plus a
  `ground_truth_measurements` fact table and a `model_parameters` table, joined by
  `substrate_id`. Chosen deliberately over one flat table to reflect how this data
  would actually be modeled in a production database.
- `sql/02_analysis_queries.sql` — four queries demonstrating aggregation, window
  functions, CTEs, and binning:
  1. Summary statistics (including a true median via `ROW_NUMBER()`, not an
     approximation) per substrate
  2. `RANK()` and windowed mean-deviation to flag brightness outliers within
     each substrate
  3. A CTE joining measured data against model performance metrics to
     automatically flag which substrate's model has the weakest fit
  4. Binned/histogram-style aggregation of lux readings, the kind of query
     that would feed a dashboard bar chart
- `build_db.py` — loads the source dataset (122 ground-truthed measurements
  collected via drone photography and a handheld lux meter) into a local
  SQLite database, `data/light_pollution.db`.

## Data

122 ground-truthed illuminance (lux) measurements across three urban substrates
(field, cement, pavement), each tied to a pixel coordinate from drone imagery and
validated against a substrate-specific polynomial regression model (R² 0.89–0.98).
Full methodology in the [thesis PDF](#) — collection method, drone/camera
specifications, and model-fitting approach are described in detail there.

## Running it

```bash
pip install pandas openpyxl
python build_db.py          # builds data/light_pollution.db
python -m sqlite3 data/light_pollution.db < sql/02_analysis_queries.sql
```

## Next phase

`notebooks/` will hold a Python (pandas/scikit-learn) rebuild of the substrate-specific
polynomial regression models originally built in R, validated against the same
122 held-out ground-truth points.

## Phase 2: Python regression modeling (`notebooks/spatial_regression_analysis.ipynb`)

Rebuilds the regression/validation methodology from the thesis in Python
(scikit-learn), using a real train/test split and cross-validated polynomial
degree selection. Because the original raster pixel-intensity data isn't part
of the exportable dataset, this notebook models illuminance from spatial
coordinates instead — a related but distinct (and honestly weaker) prediction
problem, useful for demonstrating generalization testing on real data rather
than reproducing the thesis's exact in-sample results.

Key finding: a log1p transform on the target (justified by right-skewed lux
distributions, skew 2.0-3.9) meaningfully improved prediction error across
substrates. Pavement generalizes well from coordinates alone (test R² = 0.96);
Field does not (test R² = -0.59), most likely because field brightness is driven
by proximity to discrete light fixtures rather than a smooth spatial gradient.

```bash
pip install scikit-learn matplotlib nbformat
jupyter notebook notebooks/spatial_regression_analysis.ipynb
```
