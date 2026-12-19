-- Staging: one row per patient per coverage period (Synthea renews coverage yearly,
-- so most consecutive rows repeat the same plan). Renames and casts only.
-- History arrives from the source already effective-dated (Type 2 shape), so no
-- snapshot is needed. Marts collapse the yearly rows into continuous coverage spans.
-- Zero-length periods (start = end) are a known Synthea artifact: 31 rows, each a
-- Medicare/Medicaid row starting the same day as a year of NO_INSURANCE. Kept and
-- flagged here; excluded in marts.

with source as (

    select * from {{ source('synthea_raw', 'payer_transitions') }}

),

renamed as (

    select
        -- keys
        {{ blank_to_null('patient') }}                      as patient_id,
        {{ blank_to_null('payer') }}                        as primary_payer_id,
        {{ blank_to_null('secondary_payer') }}              as secondary_payer_id,

        -- coverage period (UTC)
        {{ blank_to_null('start_date') }}::timestamptz      as coverage_start_at,
        {{ blank_to_null('end_date') }}::timestamptz        as coverage_end_at,

        -- policy details (member_id and policyholder_name are PHI)
        {{ blank_to_null('memberid') }}                     as member_id,
        {{ blank_to_null('owner_name') }}                   as policyholder_name,
        {{ blank_to_null('plan_ownership') }}               as policyholder_relationship,

        -- data quality flag
        {{ blank_to_null('start_date') }}::timestamptz
            = {{ blank_to_null('end_date') }}::timestamptz  as is_zero_length_period

    from source

)

select * from renamed
