-- Staging: one row per organization (a facility or practice). Renames and casts only.
-- Dropped on purpose: Synthea's pre-computed `revenue` and `utilization` counters,
-- which contradict the actual data. Metrics come from the fact tables.

with source as (

    select * from {{ source('synthea_raw', 'organizations') }}

),

renamed as (

    select
        -- key
        {{ blank_to_null('id') }}                       as organization_id,

        -- descriptive (names are not unique across sites: group by id, never by name)
        {{ blank_to_null('name') }}                     as organization_name,
        {{ blank_to_null('phone') }}                    as phone,

        -- location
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
