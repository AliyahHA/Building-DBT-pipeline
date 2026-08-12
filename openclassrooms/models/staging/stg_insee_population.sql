-- Cleaned INSEE population reference (from the insee_population seed), aligned
-- to the OpenClassrooms schema so it can be compared/joined to stg_students.
-- Grain: one row per (region, gender, year, age_group).
--
-- Alignment applied:
--   * region names -> OC labels ('Centre-Val-de-Loire' -> 'Centre-Val de Loire',
--     'DOM' -> 'DROM')
--   * age labels   -> OC style   ('20 à 24 ans' -> '20-24 ans', ...)
--   * aggregate rows and the 5 DROM components dropped (DOM already sums them)
{{ config(materialized='table') }}

select
    cast(Year as integer) as Year,

    Population,

    case
        when trim(Region) = 'Centre-Val-de-Loire' then 'Centre-Val de Loire'
        when trim(Region) = 'DOM' then 'DROM'
        else trim(Region)
    end as Region,

    upper(trim(Gender)) as Gender,

    case trim(Agegroup)
        when '20 à 24 ans' then '20-24 ans'
        when '25 à 29 ans' then '25-29 ans'
        when '30 à 34 ans' then '30-34 ans'
        when '35 à 39 ans' then '35-39 ans'
        when '40 à 44 ans' then '40-44 ans'
        when '45 à 49 ans' then '45-49 ans'
        when '50 à 54 ans' then '50-54 ans'
        when '55 à 59 ans' then '55-59 ans'
        else trim(Agegroup)  -- '60 ans ou plus' already matches OC
    end as Age_group

from {{ ref('insee_population') }}
-- drop France-level aggregates and the 5 DROM components (DOM sums them already)
where trim(Region) not in (
    'France métropolitaine', 'France métropolitaine et DOM',
    'Guadeloupe', 'Martinique', 'Guyane', 'La Réunion', 'Mayotte'
)