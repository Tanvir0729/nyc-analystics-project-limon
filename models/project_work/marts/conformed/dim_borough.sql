-- Borough dimension shared by DOT 311 requests and motor vehicle crashes

WITH stg_311 AS (
    SELECT borough FROM {{ ref('stg_nyc_311_dot') }}
),

stg_crashes AS (
    SELECT borough FROM {{ ref('stg_nyc_vehicle_crashes') }}
),

all_boroughs AS (
    SELECT borough FROM stg_311

    UNION DISTINCT

    SELECT borough FROM stg_crashes
),

borough_dimension AS (
    SELECT DISTINCT
        CASE borough
            WHEN 'Bronx' THEN 1
            WHEN 'Brooklyn' THEN 2
            WHEN 'Manhattan' THEN 3
            WHEN 'Queens' THEN 4
            WHEN 'Staten Island' THEN 5
        END AS borough_key,
        borough AS borough_name
    FROM all_boroughs
    WHERE borough IN ('Bronx', 'Brooklyn', 'Manhattan', 'Queens', 'Staten Island')
)

SELECT * FROM borough_dimension

UNION ALL

SELECT 0 AS borough_key, 'Unknown' AS borough_name