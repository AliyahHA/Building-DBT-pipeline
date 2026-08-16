-- THE finalized deliverable dataset (single .csv).
-- A tidy, long indicators table stacking the three comparison marts into one
-- shape: one row per (dimension, category, year) with the OC share, the French
-- population benchmark (INSEE) and the gap. This is the analysis-ready output
-- the presentation is built on.
--
-- RGPD: fully aggregated, no individual rows, no USER_ID.
-- Note: gender rows are declared-only (F/M), so their denominator differs
-- slightly from age/region (which include everyone).
-- Materialized as an external CSV so the file regenerates on every `dbt build`.

{{ config(
    materialized='table'
) }}

with long_format as (

    select 'age' as dimension, age_group as category,
           year_path_started, n_enrollments, oc_pct, france_pct, gap_points
    from {{ ref('enrollment_by_age') }}

    union all

    select 'gender' as dimension, gender as category,
           year_path_started, n_enrollments, oc_pct, france_pct, gap_points
    from {{ ref('enrollment_by_gender') }}

    union all

    select 'region' as dimension, region as category,
           year_path_started, n_enrollments, oc_pct, france_pct, gap_points
    from {{ ref('enrollment_by_region') }}

)

select
    case when dimension = 'age'    then category end as age,
    case when dimension = 'gender' then category end as gender,
    case when dimension = 'region' then category end as region,
    year_path_started,
    n_enrollments,
    oc_pct,
    france_pct,
    gap_points
from long_format
order by dimension, category, year_path_started