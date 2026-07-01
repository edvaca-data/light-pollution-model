-- Urban Light Pollution Study — Analytical Queries
-- Each query is written to demonstrate a specific SQL technique commonly
-- tested in data/analytics interviews, applied to real thesis data.

-- ============================================================
-- 1. Basic aggregation: summary stats per substrate
-- ============================================================
WITH ranked AS (
    SELECT
        m.substrate_id,
        m.lux_measured,
        ROW_NUMBER() OVER (PARTITION BY m.substrate_id ORDER BY m.lux_measured) AS rn,
        COUNT(*) OVER (PARTITION BY m.substrate_id) AS n
    FROM ground_truth_measurements m
)
SELECT
    s.substrate_name,
    COUNT(*)                            AS n_points,
    ROUND(MIN(m.lux_measured), 2)       AS min_lux,
    ROUND(MAX(m.lux_measured), 2)       AS max_lux,
    ROUND(AVG(m.lux_measured), 2)       AS mean_lux,
    ROUND(
        (SELECT AVG(lux_measured) FROM ranked r
         WHERE r.substrate_id = s.substrate_id
           AND r.rn IN ((r.n + 1) / 2, (r.n + 2) / 2)), 2
    )                                    AS median_lux
FROM ground_truth_measurements m
JOIN substrates s ON s.substrate_id = m.substrate_id
GROUP BY s.substrate_name
ORDER BY mean_lux DESC;

-- ============================================================
-- 2. Window functions: rank each measurement within its substrate
--    (e.g. "which points are brightness outliers within Field?")
-- ============================================================
SELECT
    m.point_id,
    s.substrate_name,
    m.lux_measured,
    RANK() OVER (
        PARTITION BY m.substrate_id
        ORDER BY m.lux_measured DESC
    )                                    AS brightness_rank,
    ROUND(
        m.lux_measured - AVG(m.lux_measured) OVER (PARTITION BY m.substrate_id), 2
    )                                    AS diff_from_substrate_mean
FROM ground_truth_measurements m
JOIN substrates s ON s.substrate_id = m.substrate_id
WHERE m.lux_measured > (
    SELECT AVG(lux_measured) * 3
    FROM ground_truth_measurements m2
    WHERE m2.substrate_id = m.substrate_id
)
ORDER BY s.substrate_name, brightness_rank;

-- ============================================================
-- 3. CTE + join: combine ground-truth data with model performance
--    to flag which substrate's model is least reliable
-- ============================================================
WITH substrate_stats AS (
    SELECT
        substrate_id,
        COUNT(*)                        AS n_measured,
        ROUND(AVG(lux_measured), 2)     AS mean_lux,
        ROUND(
            SQRT(AVG((lux_measured - avg_lux) * (lux_measured - avg_lux))), 2
        )                                AS stdev_lux
    FROM (
        SELECT *, AVG(lux_measured) OVER (PARTITION BY substrate_id) AS avg_lux
        FROM ground_truth_measurements
    )
    GROUP BY substrate_id
)
SELECT
    s.substrate_name,
    mp.r_squared,
    mp.fishers_exact_p_value,
    mp.polynomial_degree,
    ss.mean_lux,
    ss.stdev_lux,
    ROUND(ss.stdev_lux / NULLIF(ss.mean_lux, 0), 2) AS coefficient_of_variation,
    CASE
        WHEN mp.r_squared < 0.90 THEN 'Review — lower model fit'
        ELSE 'Acceptable fit'
    END AS model_flag
FROM model_parameters mp
JOIN substrates s ON s.substrate_id = mp.substrate_id
JOIN substrate_stats ss ON ss.substrate_id = mp.substrate_id
ORDER BY mp.r_squared ASC;

-- ============================================================
-- 4. Binning / histogram-style aggregation: lux distribution buckets
--    (the kind of query that feeds a dashboard bar chart)
-- ============================================================
SELECT
    s.substrate_name,
    CASE
        WHEN m.lux_measured < 5   THEN '0-5 lux'
        WHEN m.lux_measured < 20  THEN '5-20 lux'
        WHEN m.lux_measured < 50  THEN '20-50 lux'
        ELSE '50+ lux'
    END                                  AS lux_bucket,
    COUNT(*)                            AS n_points
FROM ground_truth_measurements m
JOIN substrates s ON s.substrate_id = m.substrate_id
GROUP BY s.substrate_name, lux_bucket
ORDER BY s.substrate_name,
    CASE lux_bucket
        WHEN '0-5 lux' THEN 1 WHEN '5-20 lux' THEN 2
        WHEN '20-50 lux' THEN 3 ELSE 4
    END;
