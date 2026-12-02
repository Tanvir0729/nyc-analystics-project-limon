-- Date dimension shared by DOT 311 requests and motor vehicle crashes

WITH stg_311 AS (
    SELECT * FROM {{ ref('stg_nyc_311_dot') }}
),

stg_crashes AS (
    SELECT * FROM {{ ref('stg_nyc_vehicle_crashes') }}
),

all_dates AS (
    SELECT CAST(created_date AS DATE) AS calendar_date
    FROM stg_311
    WHERE created_date IS NOT NULL

    UNION DISTINCT

    SELECT CAST(closed_date AS DATE) AS calendar_date
    FROM stg_311
    WHERE closed_date IS NOT NULL

    UNION DISTINCT

    SELECT crash_date AS calendar_date
    FROM stg_crashes
    WHERE crash_date IS NOT NULL

    UNION DISTINCT

    -- Include every date in the reporting period, even days with no events
    SELECT calendar_date
    FROM UNNEST(
        GENERATE_DATE_ARRAY(DATE '2021-01-01', DATE '2025-12-31')
    ) AS calendar_date
),

date_dimension AS (
    SELECT
        CAST(FORMAT_DATE('%Y%m%d', calendar_date) AS INT64) AS date_key,
        calendar_date,
        EXTRACT(YEAR FROM calendar_date) AS year_number,
        EXTRACT(MONTH FROM calendar_date) AS month_number,
        EXTRACT(DAY FROM calendar_date) AS day_of_month
    FROM all_dates
),

unknown_date AS (
    SELECT
        0 AS date_key,
        CAST(NULL AS DATE) AS calendar_date,
        CAST(NULL AS INT64) AS year_number,
        CAST(NULL AS INT64) AS month_number,
        CAST(NULL AS INT64) AS day_of_month
)

SELECT * FROM date_dimension
UNION ALL
SELECT * FROM unknown_date