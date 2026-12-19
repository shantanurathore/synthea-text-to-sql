-- Reports zero-length coverage periods (a known Synthea artifact: 31 rows expected).
-- Warns instead of failing, so the count is visible on every build without blocking it.
{{ config(severity = 'warn') }}

select
    patient_id,
    primary_payer_id,
    coverage_start_at
from {{ ref('stg_payer_transitions') }}
where is_zero_length_period
