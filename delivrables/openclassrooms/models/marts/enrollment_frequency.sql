-- Distribution of how many times each student enrolled across the 4 tracked
-- years (2022-2025). Answers "do students re-enroll?" at the population
-- level instead of the individual level.
-- RGPD: user_id is used only to group rows internally (one group per
-- student) — it never appears in the output. Grain: one row per distinct
-- enrollment count, e.g. "1 time -> 850 students".

{{ config(materialized='table') }}

with per_student as (

    select
        user_id,
        count(*) as times_enrolled
    from {{ ref('stg_students') }}
    group by user_id

)

select
    times_enrolled,
    count(*) as n_students
from per_student
group by times_enrolled
order by times_enrolled
