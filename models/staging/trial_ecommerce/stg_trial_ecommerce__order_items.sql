with source as (

    select * from {{ source('trial_ecommerce', 'raw_order_items') }}

),

renamed as (

    select
        order_item_id,
        order_id,
        product_id,
        cast(quantity as int64) as quantity,
        cast(unit_price as numeric) as unit_price,
        cast(total_price as numeric) as total_price

    from source

)

-- Items whose order_id has no matching order are kept here so the relationships test can flag them.
-- They are removed in the intermediate layer.
select * from renamed
