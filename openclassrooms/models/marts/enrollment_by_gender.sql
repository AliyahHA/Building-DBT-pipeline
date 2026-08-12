-- Gender composition of OC Data students per year, benchmarked against the
-- French population (INSEE) for the same year.
-- Restricted to DECLARED gender (F/M) so OC and France share the same denominator;
-- the volume of 'Not specified' is reported in enrollment_by_year instead.
-- gap_points = oc_pct - france_pct  (positive = gender over-represented at OC).
{{ config(materialized='table') }}

with oc as (
    select
        year_path_started,
        gender,
        count(*) as n_enrollments
    from {{ ref('stg_students') }}
    where gender in ('F', 'M')
    group by year_path_started, gender
),

oc_pct as (
    select
        year_path_started,
        gender,
        n_enrollments,
        round(
            100.0 * n_enrollments
            / sum(n_enrollments) over (partition by year_path_started), 1
        ) as oc_pct
    from oc
),

france_pct as (
    select
        year as year_path_started,
        gender,
        round(
            100.0 * sum(population)
            / sum(sum(population)) over (partition by year), 1
        ) as france_pct
    from {{ ref('stg_insee_population') }}
    group by year, gender
)

select
    o.year_path_started,
    o.gender,
    o.n_enrollments,
    o.oc_pct,
    f.france_pct,
    round(o.oc_pct - f.france_pct, 1) as gap_points
from oc_pct as o
left join france_pct as f
    on
        o.year_path_started = f.year_path_started
        and o.gender = f.gender
order by o.year_path_started, o.gender