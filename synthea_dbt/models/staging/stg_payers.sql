-- Staging: one row per payer (insurer, government program, or self-pay).
-- NO_INSURANCE is kept as a payer on purpose: it is self-pay, and payer-mix and
-- payment comparisons need it alongside the insurers.
-- Dropped on purpose: Synthea's pre-computed statistics (amount_covered, revenue,
-- member_months, covered_*/uncovered_*, unique_customers, qols_avg). Metrics come
-- from the fact tables.

with source as (

    select * from {{ source('synthea_raw', 'payers') }}

),

renamed as (

    select
        -- key
        {{ blank_to_null('id') }}                       as payer_id,

        -- descriptive
        {{ blank_to_null('name') }}                     as payer_name,
        {{ blank_to_null('ownership') }}                as payer_ownership,
        {{ blank_to_null('phone') }}                    as phone,

        -- headquarters
        {{ blank_to_null('address') }}                  as street_address,
        {{ blank_to_null('city') }}                     as city,
        {{ blank_to_null('state_headquartered') }}      as state,
        {{ blank_to_null('zip') }}                      as zip_code

    from source

)

select * from renamed
