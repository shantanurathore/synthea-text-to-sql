-- A patient cannot die before they were born. Returns offending rows; zero rows = pass.
select
    patient_id,
    birth_date,
    death_date
from {{ ref('stg_patients') }}
where death_date < birth_date
