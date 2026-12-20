-- Staging: one row per claim (the claim header). Renames and casts only.
-- A visit can produce more than one claim (about 1.7 per visit).
-- Billing order is coordination of benefits: primary insurer, then secondary,
-- then the patient ("p"). Each party has its own status, balance and last-billed date.
-- Diagnoses stay wide (diagnosis_1..8) to keep the source grain; marts unpivot them.
-- Dropped: departmentid and patientdepartmentid ("10" on every row, no information).

with source as (

    select * from {{ source('synthea_raw', 'claims') }}

),

renamed as (

    select
        -- key
        {{ blank_to_null('id') }}                                       as claim_id,

        -- foreign keys
        {{ blank_to_null('patientid') }}                                as patient_id,
        {{ blank_to_null('appointmentid') }}                            as encounter_id,
        {{ blank_to_null('providerid') }}                               as provider_id,
        {{ blank_to_null('supervisingproviderid') }}                    as supervising_provider_id,
        {{ blank_to_null('referringproviderid') }}                      as referring_provider_id,
        -- empty primary insurer = self-pay (encounters use the NO_INSURANCE payer instead)
        {{ blank_to_null('primarypatientinsuranceid') }}                as primary_payer_id,
        {{ blank_to_null('secondarypatientinsuranceid') }}              as secondary_payer_id,

        -- dates (UTC)
        {{ blank_to_null('servicedate') }}::timestamptz                 as service_at,
        {{ blank_to_null('currentillnessdate') }}::timestamptz          as current_illness_at,

        -- diagnoses (SNOMED-CT in Synthea; ICD-10 on real claims). diagnosis_1 = principal
        {{ blank_to_null('diagnosis1') }}                               as diagnosis_1,
        {{ blank_to_null('diagnosis2') }}                               as diagnosis_2,
        {{ blank_to_null('diagnosis3') }}                               as diagnosis_3,
        {{ blank_to_null('diagnosis4') }}                               as diagnosis_4,
        {{ blank_to_null('diagnosis5') }}                               as diagnosis_5,
        {{ blank_to_null('diagnosis6') }}                               as diagnosis_6,
        {{ blank_to_null('diagnosis7') }}                               as diagnosis_7,
        {{ blank_to_null('diagnosis8') }}                               as diagnosis_8,
        'SNOMED-CT'                                                     as diagnosis_code_system,

        -- primary insurer
        {{ blank_to_null('status1') }}                                  as primary_status,
        {{ blank_to_null('outstanding1') }}::numeric(14, 2)             as primary_outstanding,
        {{ blank_to_null('lastbilleddate1') }}::timestamptz             as last_billed_primary_at,
        {{ blank_to_null('healthcareclaimtypeid1') }}::smallint         as primary_claim_type_id,

        -- secondary insurer
        {{ blank_to_null('status2') }}                                  as secondary_status,
        {{ blank_to_null('outstanding2') }}::numeric(14, 2)             as secondary_outstanding,
        {{ blank_to_null('lastbilleddate2') }}::timestamptz             as last_billed_secondary_at,
        {{ blank_to_null('healthcareclaimtypeid2') }}::smallint         as secondary_claim_type_id,

        -- patient responsibility (copay, coinsurance, deductible, or self-pay)
        {{ blank_to_null('statusp') }}                                  as patient_status,
        {{ blank_to_null('outstandingp') }}::numeric(14, 2)             as patient_outstanding,
        {{ blank_to_null('lastbilleddatep') }}::timestamptz             as last_billed_patient_at

    from source

)

select * from renamed
