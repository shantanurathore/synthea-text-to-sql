-- Coverage cannot end before it starts. Zero rows = pass.
select
    patient_id,
    primary_payer_id,
    coverage_start_at,
    coverage_end_at
from {{ ref('stg_payer_transitions') }}
where coverage_end_at < coverage_start_at
