-- Age-group composition of OC Data students per year, benchmarked against the
-- French population age structure (INSEE) for the same year.
-- oc_pct / france_pct = share of the age band within that year (both 20+, aligned).
-- gap_points = oc_pct - france_pct  (positive = age band over-represented at OC).
{{ config(materialized='table') }}

with oc as (
    select
        year_path_started,
        age_group,
        count(*) as n_enrollments
    from {{ ref('stg_students') }}
    group by year_path_started, age_group
),

oc_pct as (
    select
        year_path_started,
        age_group,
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
        age_group,
        round(
            100.0 * sum(population)
            / sum(sum(population)) over (partition by year), 1
        ) as france_pct
    from {{ ref('stg_insee_population') }}
    group by year, age_group
)

select
    o.year_path_started,
    o.age_group,
    o.n_enrollments,
    o.oc_pct,
    f.france_pct,
    round(o.oc_pct - f.france_pct, 1) as gap_points
from oc_pct as o
left join france_pct as f
    on
        o.year_path_started = f.year_path_started
        and o.age_group = f.age_group
order by o.year_path_started, o.age_group