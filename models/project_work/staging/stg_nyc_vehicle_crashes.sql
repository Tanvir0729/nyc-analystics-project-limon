-- Clean and standardize NYC motor vehicle crash data
-- One row per collision

WITH source AS (
    SELECT * FROM {{ source('raw', 'raw_nyc_crashes_v2') }}
),

cleaned AS (
    SELECT
        -- Keep collision IDs as text because some contain letters
        NULLIF(TRIM(CAST(collision_id AS STRING)), '') AS collision_id,

        -- Date and time
        SAFE_CAST(crash_date AS DATE) AS crash_date,
        COALESCE(
            SAFE_CAST(crash_time AS TIME),
            SAFE.PARSE_TIME('%H:%M', TRIM(CAST(crash_time AS STRING)))
        ) AS crash_time,

        -- Use the same borough labels as the 311 staging table
        CASE
            WHEN UPPER(TRIM(borough)) IN ('MANHATTAN', 'NEW YORK COUNTY') THEN 'Manhattan'
            WHEN UPPER(TRIM(borough)) IN ('BRONX', 'THE BRONX') THEN 'Bronx'
            WHEN UPPER(TRIM(borough)) IN ('BROOKLYN', 'KINGS COUNTY') THEN 'Brooklyn'
            WHEN UPPER(TRIM(borough)) IN ('QUEENS', 'QUEEN', 'QUEENS COUNTY') THEN 'Queens'
            WHEN UPPER(TRIM(borough)) IN ('STATEN ISLAND', 'RICHMOND COUNTY') THEN 'Staten Island'
            ELSE 'UNKNOWN or CITYWIDE'
        END AS borough,

        -- Apply the same ZIP cleanup rules as the 311 staging table
        CASE
            WHEN UPPER(TRIM(CAST(zip_code AS STRING))) IN ('N/A', 'NA') THEN NULL
            WHEN UPPER(TRIM(CAST(zip_code AS STRING))) = 'ANONYMOUS' THEN 'Anonymous'
            WHEN LENGTH(CAST(zip_code AS STRING)) = 5 THEN CAST(zip_code AS STRING)
            WHEN LENGTH(CAST(zip_code AS STRING)) = 9 THEN CAST(zip_code AS STRING)
            WHEN LENGTH(CAST(zip_code AS STRING)) = 10
                AND REGEXP_CONTAINS(CAST(zip_code AS STRING), r'^\d{5}-\d{4}$')
            THEN CAST(zip_code AS STRING)
            ELSE NULL
        END AS zip,

        -- Preserve missing injury counts as NULL
        SAFE_CAST(number_of_persons_injured AS INT64) AS persons_injured,
        SAFE_CAST(number_of_persons_killed AS INT64) AS persons_killed,
        COALESCE(
            NULLIF(TRIM(CAST(contributing_factor_vehicle_1 AS STRING)), ''),
            'Unknown'
        ) AS contributing_factor_vehicle_1,

        CURRENT_TIMESTAMP() AS _stg_loaded_at

    FROM source
)

SELECT * REPLACE (
    IF(persons_injured >= 0, persons_injured, NULL) AS persons_injured,
    IF(persons_killed >= 0, persons_killed, NULL) AS persons_killed
)
FROM cleaned
WHERE collision_id IS NOT NULL

-- Keep one row per collision ID
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY collision_id
    ORDER BY crash_date DESC, crash_time DESC, borough, zip,
             persons_injured, persons_killed, contributing_factor_vehicle_1
) = 1