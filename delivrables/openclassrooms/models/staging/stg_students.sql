--config block explains what the modle is about 

-- -- Cleans and standardizes the raw internal student enrollment data.
-- One row per (student, year_path_started). Missing gender is standardized
-- to 'Not assigned' instead of left null.
{{ config (materialized = "table") }}

select
    sha2(user_id) as user_id,
    path_category_name,
    age_group,
    region,
    year_path_started,
    coalesce(gender, 'Not assigned') as gender
from {{ source ('openclassroom_students', 'students') }}
