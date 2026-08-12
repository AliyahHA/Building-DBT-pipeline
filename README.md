# Building a DBT Pipeline — OpenClassrooms Student Socio-Demographic Analysis

A reproducible DBT + Snowflake pipeline analyzing the evolution of the socio-demographic profile
of OpenClassrooms Data-track students (2022–2025), benchmarked against French population data
from INSEE, with GDPR compliance built into the pipeline design.

## Context

OpenClassrooms wanted to understand how the age, gender, and regional profile of its Data-track
students has evolved over four years, to inform strategic thinking on accessibility and equal
opportunities. This project prepares, transforms, and validates the internal enrollment data,
enforces GDPR-compliant handling of student identifiers, and enriches the analysis with public
INSEE population data as a national benchmark.

## Data sources

| Source | Description |
|---|---|
| **Internal — `students` table** | OpenClassrooms Data-track enrollments: student ID, age group, gender, region, year path started. Loaded into Snowflake from `DATASET.csv`. |
| **External — INSEE** | French population estimates by region, sex, and 5-year age group (2022–2025), from [insee.fr](https://www.insee.fr/fr/statistiques/8331297). Downloaded as a raw workbook, filtered/reshaped, and loaded via `dbt seed` (`seeds/insee_population.csv`). |

## Pipeline architecture

```
sources                staging                          marts
────────               ──────────────────────           ─────────────────────────────
students        ──►    stg_students             ──┐      enrollment_by_age
                        (hash user_id, clean       │      enrollment_by_gender
                         gender, standardize)      ├──►   enrollment_by_region
                                                    │      enrollment_by_year
insee_population ──►   stg_insee_population    ──┘      enrollment_frequency
(dbt seed)              (relabel regions/ages           finalized_dataset  (the deliverable)
                         to match OC schema)
```

- **Staging** cleans and standardizes both sources onto a common schema (matching region and
  age-band labels between OC and INSEE).
- **Marts** aggregate OC enrollments by year and one demographic dimension at a time, and compute
  each dimension's share of the French population for the same year (`gap_points` = OC share −
  France share, in percentage points).
- **`finalized_dataset`** stacks the three demographic marts into a single tidy table — the
  analysis-ready deliverable exported as `.csv`.

## GDPR compliance

- `user_id` is **SHA-2 hashed** the moment it enters the pipeline (`stg_students.sql`) — no raw
  source identifier is ever used downstream.
- Every mart aggregates by **category + year**, never by individual — the finest grain in any
  output table is a group of students, never a single student.
- The only model that groups by `user_id` internally is `enrollment_frequency` (a repeat-enrollment
  distribution, e.g. "3,442 students enrolled once, 502 enrolled twice") — and even there,
  `user_id` never appears in the output, only aggregate counts.
- **58 automated dbt tests** (`not_null`, `accepted_values`, `unique`) run on every `dbt build`,
  catching data-quality or category drift automatically.
- The pipeline is fully reproducible from the source declarations alone — verified in practice by
  rebuilding the entire project from scratch on a new Snowflake account after the original trial
  expired, with identical results.

## Key findings

- **Volume**: enrollments dropped from 1,696 (2022) to 951 (2025), with a sharp decline through
  2024 followed by an +11.9% rebound in 2025.
- **Gender**: consistently male-skewed (~68–72% M vs. ~49% nationally), with the gap stable across
  all four years (+18 to +22 points).
- **Age**: the 25–34 age bands are consistently over-represented (+11 to +19 points); the 20–24
  gap has been narrowing over time (−6.3 → −1.9 points), suggesting a younger intake.
- **Region**: Île-de-France is strongly over-represented (+21 to +35 points vs. ~18–20% national
  share); Corse has zero OC students every year.

## Project structure

```
openclassrooms/
├── models/
│   ├── staging/        stg_students.sql, stg_insee_population.sql
│   └── marts/          enrollment_by_age/gender/region/year, enrollment_frequency, finalized_dataset
├── seeds/               insee_population.csv
├── dbt_project.yml
```

## Reproducing this pipeline

```bash
cd openclassrooms
dbt seed     # loads the INSEE population reference data
dbt build    # runs every model + all 58 tests, in dependency order
```

Requires a `~/.dbt/profiles.yml` with valid Snowflake credentials, and a `students` table already
present in the warehouse (loaded independently — see Data sources above).
