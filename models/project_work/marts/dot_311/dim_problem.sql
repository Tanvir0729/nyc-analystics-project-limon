-- Problem dimension for DOT 311 requests
-- One row per complaint type and descriptor combination

WITH stg_311 AS (
    SELECT complaint_type, descriptor
    FROM {{ ref('stg_nyc_311_dot') }}
),

distinct_problems AS (
    SELECT DISTINCT
        TRIM(complaint_type) AS problem_name,
        COALESCE(NULLIF(TRIM(descriptor), ''), 'Unknown') AS problem_detail
    FROM stg_311
    WHERE NULLIF(TRIM(complaint_type), '') IS NOT NULL
      AND UPPER(TRIM(complaint_type)) != 'UNKNOWN'
)

SELECT
    FARM_FINGERPRINT(TO_JSON_STRING(STRUCT(problem_name, problem_detail))) AS problem_key,
    problem_name,
    problem_detail
FROM distinct_problems

UNION ALL

SELECT 0 AS problem_key, 'Unknown' AS problem_name, 'Unknown' AS problem_detail