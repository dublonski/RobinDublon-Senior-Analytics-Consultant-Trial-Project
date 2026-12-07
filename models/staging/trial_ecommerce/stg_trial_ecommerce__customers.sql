with source as (

    select * from {{ source('trial_ecommerce', 'raw_customers') }}

),

renamed as (

    select
        customer_id,
        email,
        lower(trim(email)) as email_normalised,
        first_name,
        last_name,
        coalesce(nullif(trim(acquisition_channel), ''), 'unknown') as acquisition_channel,
        coalesce(nullif(trim(region), ''), 'unknown') as customer_region,
        created_at as customer_created_at,
        is_active

    from source

)

-- Duplicate customers are kept here; they are merged in int_customers__canonical.
select * from renamed
