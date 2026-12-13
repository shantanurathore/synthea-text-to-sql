-- Staging: one row per patient. Renames and casts only; no filters, no joins.
-- Keeps every column, including direct identifiers (PHI). De-identification
-- happens in marts (dim_patient vs restricted dim_patient_pii).

with source as (

    select * from {{ source('synthea_raw', 'patients') }}

),

renamed as (

    select
        -- key
        {{ blank_to_null('id') }}                               as patient_id,

        -- dates
        {{ blank_to_null('birthdate') }}::date                  as birth_date,
        {{ blank_to_null('deathdate') }}::date                  as death_date,
        {{ blank_to_null('deathdate') }} is not null            as is_deceased,

        -- direct identifiers (PHI)
        {{ blank_to_null('ssn') }}                              as ssn,
        {{ blank_to_null('drivers') }}                          as drivers_license,
        {{ blank_to_null('passport') }}                         as passport,
        {{ blank_to_null('prefix') }}                           as name_prefix,
        {{ blank_to_null('first') }}                            as first_name,
        {{ blank_to_null('middle') }}                           as middle_name,
        {{ blank_to_null('last') }}                             as last_name,
        {{ blank_to_null('suffix') }}                           as name_suffix,
        {{ blank_to_null('maiden') }}                           as maiden_name,

        -- demographics
        {{ blank_to_null('marital') }}                          as marital_status,
        {{ blank_to_null('race') }}                             as race,
        {{ blank_to_null('ethnicity') }}                        as ethnicity,
        {{ blank_to_null('gender') }}                           as gender,
        {{ blank_to_null('birthplace') }}                       as birthplace,

        -- address (street, zip and lat/lon are PHI)
        {{ blank_to_null('address') }}                          as street_address,
        {{ blank_to_null('city') }}                             as city,
        {{ blank_to_null('state') }}                            as state,
        {{ blank_to_null('county') }}                           as county,
        {{ blank_to_null('fips') }}                             as county_fips,   -- text: keeps leading zeros
        {{ blank_to_null('zip') }}                              as zip_code,      -- text: keeps leading zeros
        {{ blank_to_null('lat') }}::numeric                     as latitude,
        {{ blank_to_null('lon') }}::numeric                     as longitude,

        -- lifetime financials (Synthea-simulated)
        {{ blank_to_null('healthcare_expenses') }}::numeric(14, 2) as lifetime_healthcare_expenses,
        {{ blank_to_null('healthcare_coverage') }}::numeric(14, 2) as lifetime_healthcare_coverage,
        {{ blank_to_null('income') }}::numeric(14, 2)              as annual_income

    from source

)

select * from renamed
