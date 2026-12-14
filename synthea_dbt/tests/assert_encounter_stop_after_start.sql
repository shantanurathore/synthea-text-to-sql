-- An encounter cannot end before it starts. Zero rows = pass.
select
    encounter_id,
    encounter_start_at,
    encounter_stop_at
from {{ ref('stg_encounters') }}
where encounter_stop_at < encounter_start_at
