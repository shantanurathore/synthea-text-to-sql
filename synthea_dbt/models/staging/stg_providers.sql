-- Staging: one row per provider (the clinician who performs the service).
-- Renames and casts only. Provider names keep Synthea's numeric suffixes on purpose:
-- they keep the names obviously synthetic, so they can't match a real clinician.
-- Dropped on purpose: Synthea's pre-computed `encounters` and `procedures` counters,
-- which contradict the actual data. Metrics come from the fact tables.

with source as (

    select * from {{ source('synthea_raw', 'providers') }}

),

renamed as (

    select
        -- keys
        {{ blank_to_null('id') }}                       as provider_id,
        {{ blank_to_null('organization') }}             as organization_id,

        -- descriptive
        {{ blank_to_null('name') }}                     as provider_name,
        {{ blank_to_null('gender') }}                   as gender,
        {{ blank_to_null('speciality') }}               as specialty,

        -- practice location
        {{ blank_to_null('address') }}                  as street_address,
        {{ blank_to_null('city') }}                     as city,
        {{ blank_to_null('state') }}                    as state,
        {{ blank_to_null('zip') }}                      as zip_code,   -- 5 or 9 digits, text
        left({{ blank_to_null('zip') }}, 5)             as zip5,
        {{ blank_to_null('lat') }}::numeric             as latitude,
        {{ blank_to_null('lon') }}::numeric             as longitude

    from source

)

select * from renamed
