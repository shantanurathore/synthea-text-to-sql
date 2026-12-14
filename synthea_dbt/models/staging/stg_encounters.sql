-- Staging: one row per encounter (a visit). Renames and casts only.
-- Timestamps stay in UTC as in the source; local dates are derived in marts.
-- The three charge columns are encounter-level summaries and NOT authoritative:
-- financial metrics come from claims and claims_transactions.

with source as (

    select * from {{ source('synthea_raw', 'encounters') }}

),

renamed as (

    select
        -- key
        {{ blank_to_null('id') }}                                   as encounter_id,

        -- foreign keys
        {{ blank_to_null('patient') }}                              as patient_id,
        {{ blank_to_null('organization') }}                         as organization_id,
        {{ blank_to_null('provider') }}                             as provider_id,
        {{ blank_to_null('payer') }}                                as payer_id,

        -- timing (UTC)
        {{ blank_to_null('start') }}::timestamptz                   as encounter_start_at,
        {{ blank_to_null('stop') }}::timestamptz                    as encounter_stop_at,

        -- visit type
        {{ blank_to_null('encounterclass') }}                       as encounter_class,
        {{ blank_to_null('code') }}                                 as encounter_code,
        {{ blank_to_null('description') }}                          as encounter_description,
        'SNOMED-CT'                                                 as code_system,

        -- reason for visit (SNOMED-CT condition; often blank)
        {{ blank_to_null('reasoncode') }}                           as reason_code,
        {{ blank_to_null('reasondescription') }}                    as reason_description,

        -- encounter-level charge summaries (prices, not cost to deliver care)
        {{ blank_to_null('base_encounter_cost') }}::numeric(14, 2)  as base_encounter_charge,
        {{ blank_to_null('total_claim_cost') }}::numeric(14, 2)     as total_claim_charge,
        {{ blank_to_null('payer_coverage') }}::numeric(14, 2)       as payer_covered_amount

    from source

)

select * from renamed
