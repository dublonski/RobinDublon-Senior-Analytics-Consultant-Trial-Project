with source as (

    select * from {{ source('trial_ecommerce', 'raw_products') }}

),

renamed as (

    select
        product_id,
        sku,
        name as product_name,
        coalesce(nullif(trim(category), ''), 'Uncategorised') as product_category,
        cast(price as numeric) as list_price,
        cast(cost as numeric) as unit_cost,
        is_active,
        created_at as product_created_at

    from source

)

select * from renamed
