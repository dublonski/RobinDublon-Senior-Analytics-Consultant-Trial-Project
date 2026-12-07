Summary of Completed Setup Steps
Located the project repository: Confirmed the cloned trial project directory sits at ~/projects/RobinDublon-Senior-Analytics-Consultant-Trial-Project on your penguin Linux environment.

Created ~/.dbt/profiles.yml: Created the hidden .dbt folder in your home directory (~/.dbt) and configured profiles.yml with the trial_project profile targeting BigQuery (method: oauth, project: rittmananalyticstrialproject, dataset: trial_dev, location: EU, threads: 4, timeout_seconds: 300).

Authenticated with Google Cloud: Ran gcloud auth application-default login to save Application Default Credentials locally at ~/.config/gcloud/application_default_credentials.json.

Installed python3.13-venv and set up a virtual environment: Installed the missing python3.13-venv package via apt (sudo apt update && sudo apt install -y python3.13-venv), removed the incomplete .venv directory, created a fresh .venv inside the project folder, and activated it.

Installed dbt-bigquery: Upgraded pip inside .venv and installed dbt-bigquery along with its dependencies.

Created dbt_project.yml and set the environment variable: Created dbt_project.yml in the project root configured for trial_project, exported DBT_BIGQUERY_PROJECT=rittmananalyticstrialproject in your shell session, and verified connectivity with dbt debug (Connection test: [OK connection ok]) and dbt compile.

---

## Step 2: Connection Checks with Claude Code (2026-12-07)

**Prompt:** "Can you test your ability to connect to the Google cloud project RittmanAnalyticsTrialProject and interact with the trial_ecommerce data before we get started?"

**Actions:**
- Confirmed gcloud is signed in and found the project ID `rittmananalyticstrialproject`. The gcloud default project is a different one, so every command names the project explicitly.
- Listed the `trial_ecommerce` dataset (5 tables) and ran a row-count query against `__TABLES__`.
- Ran `dbt debug` from the project `.venv` with `DBT_BIGQUERY_PROJECT` set. All checks passed (dbt-bigquery 1.12.5).
- Confirmed `trial_ecommerce` is in the EU location, which matches the dbt target.
- Ran `dbt compile`. It found nothing to compile because no models exist yet.
- Committed `dbt_project.yml` (it was untracked before).

## Step 3: Data Quality Review Before Modelling (2026-12-07)

**Prompt (summary):** Part 1 of the trial: three business questions for the Head of Commercial (1. revenue and order trend over the last 90 days by channel and region, 2. product category margin, 3. share of revenue from repeat customers each month), plus my own profiling results (row counts, schemas, distinct values). The prompt asked Claude to find data quality risks, grain mismatches, nulls and blanks, orphan or null customer IDs, unclear order statuses, and edge cases for margin and repeat revenue, then ask clarifying questions before proposing any models.

**Actions:** Claude ran two batches of read-only checks in BigQuery, covering duplicates, orphan keys, price reconciliation, date ranges and categorical values.

**Additional findings from those checks:**

| Check | Result |
|---|---|
| Duplicate `order_id` / `order_item_id` / `product_id` / `sku` / `customer_id` | 0 |
| The "blank" order status | Actually NULL, not an empty string (113 orders) |
| Order items whose `order_id` has no matching row in `raw_orders` | **252 items / 252 orders / £53,366** (about 2.1% of item revenue) |
| Orders with no items | 0 |
| Orders whose `customer_id` is not in `raw_customers` | 0 (the only customer problem is the 154 NULLs) |
| `total_price = quantity × unit_price` | Holds on every row |
| `unit_price` different from the product's list `price` | 1,617 items, at 0.85 to 1.15 times list price (discounts and markups) |
| Items sold below cost | 3 |
| Product `cost` | Never null, never at or above price; margin ranges from 12% to 77% |
| Products with NULL category | 7 products, **463 items / £67,779** of revenue |
| Items sold on now-inactive products | 1,011 |
| Duplicate customers by email | **19 emails cover 39 customer rows** (20 extra rows). Names match in every case, and 30 of these customer IDs have placed orders |
| Emails with case or whitespace differences | 20 |
| Customer `acquisition_channel` | 21 NULLs (true NULLs, not blank strings) |
| Customer `region` | **No** NULLs or blanks |
| Order `channel` / `region` | No NULLs; 7 channels, 8 UK regions |
| Order region different from the customer's region | 4,861 orders |
| Currency | GBP only |
| Order date range | 2025-10-08 to **2026-04-07** (the data stops about 8 months before today) |
| Orders in the last 90 days, counted back from the latest order date | 2,987 |
| `processing` orders more than 14 days older than the latest order | 422 of 455 |
| Customers with no orders | 311 |
| `purchase` events with NULL `customer_id` | 1,443 |
| Order `updated_at` minus `created_at` | About 32 to 36 hours on average for every status, so it doesn't help tell statuses apart |

Claude's clarifying questions and my answers are recorded in the next step.

## Step 4: Modelling Decisions (2026-12-07)

**Prompt (summary):** I answered Claude's clarifying questions and asked for the decisions to be logged here, then for the staging, intermediate and mart models to be proposed one step at a time.

| # | Topic | Decision |
|---|---|---|
| 1 | Order status | `completed` and `shipped` count towards revenue and order volume. `cancelled` and `refunded` are excluded from revenue and volume (they can be tracked separately). `processing` and NULL are grouped as `unconfirmed` and excluded from recognised revenue. |
| 2 | 90-day window | Ends on the latest order date (`2026-04-07`) by default, set by a dbt `var` so it can be changed. |
| 3 | Q1 channel and region | Use the order's `channel` and `region`, not the customer's `acquisition_channel` and `region`. NULLs and blanks become `unknown`. |
| 4 | Order items with no matching order | Excluded from the core revenue and margin marts so the figures reconcile to orders. A dbt test flags these `order_id`s. |
| 5 | Duplicate customers | Merged by `LOWER(TRIM(email))`, with a fixed rule for choosing the single `customer_id` that represents each email. |
| 6 | Repeat customer | On a valid order, a customer is a repeat buyer if they have an earlier valid (`completed` or `shipped`) order anywhere in the history. Cancelled and refunded orders don't count as earlier orders. Orders with a NULL `customer_id` are labelled `unknown`: they stay in total revenue, and the denominator of the repeat share is documented. |
| 7 | Margin | Product margin = `total_price - (quantity * cost)`, using the current product `cost`. Shipping, discounts, returns and changes to product cost over time are not in the source tables. |
| 8 | Missing category | NULL or blank `category` becomes `Uncategorised`. Inactive products are kept so historical sales stay accurate. |
| 9 | Q1 time grain | Weekly buckets across the 90-day window. |

### Known gap: order items with no matching order
252 order items (on 252 distinct `order_id`s), worth **£53,365.82**, reference orders that don't exist in `raw_orders`. That is about **2.1%** of the £2,497,364.46 total item revenue. These items have no date, channel, region, customer or status, so they are left out of every mart. A `relationships` test on `stg_trial_ecommerce__order_items.order_id` (severity: warn) flags them on every `dbt build`.

## Step 5: Staging Layer (2026-12-07)

**Prompt (summary):** Write the staging layer, the sources and models YAML, and the `dbt_project.yml` updates as proposed, then run `dbt build` on staging. Keep `raw_events` out of scope.

**Scope choice: `raw_events` is excluded.** None of the three Part 1 questions (revenue trend, category margin, repeat revenue) needs the event data, so `raw_events` is neither declared as a source nor modelled. This keeps within the 2.5-hour budget. It could come back later (Part 2, or a cross-check of `purchase` events against orders), noting that 1,443 `purchase` events have a NULL `customer_id`.

**Files added (`models/staging/trial_ecommerce/`):**
- `_trial_ecommerce__sources.yml`: 4 raw tables; the project is set from the `DBT_BIGQUERY_PROJECT` environment variable.
- `stg_trial_ecommerce__orders.sql`: trims and lowercases status; adds `order_status_group` (recognised = completed or shipped; cancelled; refunded; unconfirmed = processing or NULL) and an `is_recognised` flag; NULL or blank `channel` and `region` become `unknown`; adds `order_date` and `order_week` (ISO week, starting Monday).
- `stg_trial_ecommerce__order_items.sql`: explicit types. Items with no matching order are kept so the test can flag them.
- `stg_trial_ecommerce__products.sql`: NULL or blank `category` becomes `Uncategorised`; inactive products are kept.
- `stg_trial_ecommerce__customers.sql`: adds `email_normalised = LOWER(TRIM(email))`; NULL or blank `acquisition_channel` becomes `unknown`. Duplicates are kept here and merged in the intermediate layer.
- `_trial_ecommerce__models.yml`: 26 tests (`unique` and `not_null` on keys, `accepted_values` on status and status group, `relationships` checks, and `not_null` on the columns given defaults).

**`dbt_project.yml`:** added `intermediate: +materialized: view` and the vars `analysis_end_date: '2026-04-07'` and `analysis_window_days: 90`.

**`dbt build --select staging` result:** `PASS=29 WARN=1 ERROR=0 SKIP=0`, 4 views built in `trial_dev`. The one warning is the expected flag on the order items with no matching order:
```
WARN 252 relationships_stg_trial_ecommerce__order_items_order_id__order_id__ref_stg_trial_ecommerce__orders_
[WARNING]: Got 252 results, configured to warn if != 0
```
Another, harmless, warning lists `intermediate` and `marts` as unused config paths. It goes away once those layers have models.
