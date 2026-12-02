-- Contributing factor recorded for vehicle 1
-- One row per distinct factor

WITH stg_crashes AS (
    SELECT contributing_factor_vehicle_1
    FROM {{ ref('stg_nyc_vehicle_crashes') }}
),

distinct_factors AS (
    SELECT DISTINCT
        TRIM(contributing_factor_vehicle_1) AS contributing_factor_name
    FROM stg_crashes
    WHERE NULLIF(TRIM(contributing_factor_vehicle_1), '') IS NOT NULL
      AND UPPER(TRIM(contributing_factor_vehicle_1)) NOT IN ('UNKNOWN', 'UNSPECIFIED')
)

SELECT
    FARM_FINGERPRINT(contributing_factor_name) AS contributing_factor_key,
    contributing_factor_name
FROM distinct_factors

UNION ALL

SELECT 0 AS contributing_factor_key, 'Unknown' AS contributing_factor_name