-- Grain: one row per raw customer_id (2,020 rows).
-- Maps every customer record to a single canonical_customer_id per normalised email,
-- so duplicate records (19 emails cover 39 records) don't split one person's purchase history.
-- Rule: the earliest customer_created_at wins; if two records were created at the same time, the lowest customer_id wins.

with customers as (

    select * from {{ ref('stg_trial_ecommerce__customers') }}

),

mapped as (

    select
        customer_id,
        email_normalised,
        customer_created_at,
        first_value(customer_id) over (
            -- Guard: a record with no email forms its own group rather than merging with others.
            partition by coalesce(email_normalised, customer_id)
            order by customer_created_at, customer_id
        ) as canonical_customer_id,
        count(*) over (
            partition by coalesce(email_normalised, customer_id)
        ) as records_for_email

    from customers

)

select
    customer_id,
    canonical_customer_id,
    email_normalised,
    customer_id = canonical_customer_id as is_canonical_record,
    records_for_email > 1 as has_duplicate_records

from mapped
