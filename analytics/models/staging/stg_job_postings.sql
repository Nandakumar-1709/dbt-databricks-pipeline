{% set extension_keywords = [ 
    "No degree mentioned",
    "Health insurance",
    "Dental insurance",
    "Paid time off"
    ]
-%}

WITH source AS (
    SELECT *
    FROM {{ source('jobs', 'raw_job_postings') }}
    WHERE error IS NOT TRUE AND job_id IS NOT NULL  -- Filter out rows flagged with errors in raw data
),

-- Parse raw JSON extensions into an array<string> for downstream flag generation
parsed AS (
    SELECT
        *,
        FROM_JSON(job_extensions_raw, 'array<string>') AS job_extensions
    FROM source
),

cleaned AS (
    SELECT
        job_id,
        job_title,
        TRIM(company_name) AS company_name,
        job_location,
        REGEXP_REPLACE(job_via, '^via', '') AS source_platform,
        job_posted_at,
        job_schedule_type,
        job_work_from_home,
        -- job_detected_extensions_raw,
        search_time AS searched_at,
        search_date,
        search_term,
        search_location,
        -- job_extensions_raw,
        job_salary,
        -- Lower bound: number before any dash/hyphen, times its K or M suffix
        {{ parse_salary('job_salary', 'min') }} AS salary_min,
        -- Lower bound: number before any dash/hyphen, times its K or M suffix        
        {{ parse_salary('job_salary', 'max') }} AS salary_max,
        ({{ parse_salary('job_salary', 'min') }} + {{ parse_salary('job_salary', 'max') }} ) / 2 AS salary_avg,
        -- Pay period: handles 'a year', 'an hour', '/hr', 'per year', etc.
        CASE LOWER(REGEXP_EXTRACT(job_salary, '(?:an?|per|/)\\s*(year|yr|hour|hr|month|mo|day|week|wk)s?\\b', 1))
            WHEN 'yr' THEN 'year'
            WHEN 'hr' THEN 'hour'
            WHEN 'mo' THEN 'month'
            WHEN 'wk' THEN 'week'
            ELSE NULLIF(
                LOWER(REGEXP_EXTRACT(job_salary, '(?:an?|per|/)\\s*(year|yr|hour|hr|month|mo|day|week|wk)s?\\b', 1)),
                ''
            )
        END AS salary_period,
        -- Currency marker: only stamped on rows containing a digit; checks leading symbol/code, then trailing ISO code, else USD
        CASE
            WHEN job_salary RLIKE '[0-9]' THEN COALESCE(
                NULLIF(TRIM(REGEXP_EXTRACT(job_salary, '^([^0-9]+)', 1)), ''),
                NULLIF(REGEXP_EXTRACT(job_salary, '[0-9][0-9,.KkMm]*\\s*([A-Z]{3})\\b', 1), ''),
                'USD'
            )
        END AS salary_currency,
        {% for keyword in extension_keywords -%}
        ARRAY_CONTAINS(job_extensions, "{{ keyword }}") AS has_{{ slugify(keyword) }}
        {{- ',' if not loop.last }}
        {% endfor -%}
    FROM parsed
)

SELECT *
FROM cleaned