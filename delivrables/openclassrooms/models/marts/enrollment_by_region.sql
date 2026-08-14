-- Regional composition of OC Data students per year, benchmarked against each
-- region's share of the French adult (20+) population (INSEE) for the same year.
-- Full outer join: Corse exists in France but has no OC students (oc_pct = 0).
-- gap_points = oc_pct - france_pct  (positive = region over-represented at OC,
-- e.g. Île-de-France).
{{ config(materialized='table') }}

with oc as (
    select
        year_path_started,
        region,
        count(*) as n_enrollments
    from {{ ref('stg_students') }}
    group by year_path_started, region
),

oc_pct as (
    select
        year_path_started,
        region,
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
        region,
        round(
            100.0 * sum(population)
            / sum(sum(population)) over (partition by year), 1
        ) as france_pct
    from {{ ref('stg_insee_population') }}
    group by year, region
)

select
    coalesce(o.year_path_started, f.year_path_started) as year_path_started,
    coalesce(o.region, f.region) as region,
    coalesce(o.n_enrollments, 0) as n_enrollments,
    coalesce(o.oc_pct, 0) as oc_pct,
    coalesce(f.france_pct, 0) as france_pct,
    round(coalesce(o.oc_pct, 0) - coalesce(f.france_pct, 0), 1) as gap_points
from oc_pct as o
full outer join france_pct as f
    on
        o.year_path_started = f.year_path_started
        and o.region = f.region
order by year_path_started asc, oc_pct desc