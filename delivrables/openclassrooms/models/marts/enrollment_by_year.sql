{{ config(materialized='table') }}

with yearly_totals as (

    -- Step 1: Count total enrollments per year
    select
        year_path_started,
        count(*) as number_enrollments

    from {{ ref('stg_students') }}

    group by year_path_started

)

-- Step 2: Compare each year to the one before it
select
    year_path_started,
    number_enrollments,
    lag(number_enrollments) over (order by year_path_started) as previous_year_enrollments,

    round(
        (number_enrollments - lag(number_enrollments) over (order by year_path_started))
        / lag(number_enrollments) over (order by year_path_started) * 100
    , 1) as pct_change_vs_previous_year

from yearly_totals
order by year_path_started
