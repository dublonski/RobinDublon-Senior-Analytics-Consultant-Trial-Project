with source as (

    select * from {{ source('trial_ecommerce', 'raw_orders') }}

),

renamed as (

    select
        order_id,
        customer_id,
        lower(nullif(trim(status), '')) as order_status,
        case
            when lower(trim(status)) in ('completed', 'shipped') then 'recognised'
            when lower(trim(status)) = 'cancelled' then 'cancelled'
            when lower(trim(status)) = 'refunded' then 'refunded'
            when lower(trim(status)) = 'processing'
                 or nullif(trim(status), '') is null then 'unconfirmed'
        end as order_status_group,
        coalesce(lower(trim(status)) in ('completed', 'shipped'), false) as is_recognised,
        coalesce(nullif(trim(channel), ''), 'unknown') as order_channel,
        coalesce(nullif(trim(region), ''), 'unknown') as order_region,
        upper(trim(currency)) as currency,
        created_at as order_created_at,
        updated_at as order_updated_at,
        date(created_at) as order_date,
        date_trunc(date(created_at), isoweek) as order_week

    from source

)

select * from renamed
