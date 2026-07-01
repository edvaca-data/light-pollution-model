-- Urban Light Pollution Study — Database Schema
-- Source: Vaca, E. (2026) M.S. Thesis, Northeastern Illinois University

CREATE TABLE substrates (
    substrate_id    INTEGER PRIMARY KEY,
    substrate_name  TEXT NOT NULL UNIQUE,     -- Cement, Field, Pavement
    description     TEXT
);

CREATE TABLE model_parameters (
    substrate_id            INTEGER PRIMARY KEY REFERENCES substrates(substrate_id),
    polynomial_degree       INTEGER NOT NULL,
    iso_used                TEXT NOT NULL,
    r_squared               REAL NOT NULL,
    fishers_exact_p_value   REAL NOT NULL,
    n_ground_truth_points   INTEGER NOT NULL
);

CREATE TABLE ground_truth_measurements (
    point_id          TEXT PRIMARY KEY,       -- e.g. FIE-001
    substrate_id       INTEGER NOT NULL REFERENCES substrates(substrate_id),
    pixel_x            INTEGER NOT NULL,
    pixel_y            INTEGER NOT NULL,
    lux_measured        REAL NOT NULL,
    flight_date         TEXT NOT NULL,
    iso_setting_used    TEXT
);

CREATE INDEX idx_measurements_substrate ON ground_truth_measurements(substrate_id);
