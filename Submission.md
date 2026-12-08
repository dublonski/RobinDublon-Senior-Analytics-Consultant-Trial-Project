# Senior Analytics Consultant Trial Project: Submission

# Part 1: Data Modelling (dbt on BigQuery)

## Initial Setup Notes

Setup done before working with Claude Code:

- **Located the project repository:** Confirmed the cloned trial project directory sits at ~/projects/RobinDublon-Senior-Analytics-Consultant-Trial-Project on my penguin Linux environment.
- **Created ~/.dbt/profiles.yml:** Created the hidden .dbt folder in my home directory (~/.dbt) and configured profiles.yml with the trial_project profile targeting BigQuery (method: oauth, project: rittmananalyticstrialproject, dataset: trial_dev, location: EU, threads: 4, timeout_seconds: 300).
- **Authenticated with Google Cloud:** Ran gcloud auth application-default login to save Application Default Credentials locally at ~/.config/gcloud/application_default_credentials.json.
- **Installed python3.13-venv and set up a virtual environment:** Installed the missing python3.13-venv package via apt (sudo apt update && sudo apt install -y python3.13-venv), removed the incomplete .venv directory, created a fresh .venv inside the project folder, and activated it.
- **Installed dbt-bigquery:** Upgraded pip inside .venv and installed dbt-bigquery along with its dependencies.
- **Created dbt_project.yml and set the environment variable:** Created dbt_project.yml in the project root configured for trial_project, exported DBT_BIGQUERY_PROJECT=rittmananalyticstrialproject in my shell session, and verified connectivity with dbt debug (Connection test: [OK connection ok]) and dbt compile.

---

## Step 1: Connection Checks with Claude Code (07-12-2026)

**Prompt:** "Can you test your ability to connect to the Google cloud project RittmanAnalyticsTrialProject and interact with the trial_ecommerce data before we get started?"

**Other prompts in this step:**

> Never mind the output, but yes if you could include the untracked dbt_project.yml file in the commit that would be great
>
> ---
>
> This is how I have used dbt so far:
>
> ```
> robindublon@penguin:~/projects/RobinDublon-Senior-Analytics-Consultant-Trial-Project$ cd ~/projects/RobinDublon-Senior-Analytics-Consultant-Trial-Project
> source .venv/bin/activate
> (.venv) robindublon@penguin:~/projects/RobinDublon-Senior-Analytics-Consultant-Trial-Project$ export DBT_BIGQUERY_PROJECT=rittmananalyticstrialproject
> (.venv) robindublon@penguin:~/projects/RobinDublon-Senior-Analytics-Consultant-Trial-Project$ dbt debug
> dbt compile
> dbt build
> ```

**Actions:**
- Confirmed gcloud is signed in and found the project ID `rittmananalyticstrialproject`. The gcloud default project is a different one, so every command names the project explicitly.
- Listed the `trial_ecommerce` dataset (5 tables) and ran a row-count query against `__TABLES__`.
- Ran `dbt debug` from the project `.venv` with `DBT_BIGQUERY_PROJECT` set. All checks passed (dbt-bigquery 1.12.5).
- Confirmed `trial_ecommerce` is in the EU location, which matches the dbt target.
- Ran `dbt compile`. It found nothing to compile because no models exist yet.
- Committed `dbt_project.yml` (it was untracked before).

## Step 2: Data Quality Review Before Modelling (07-12-2026)

**Prompt (summary):** Part 1 of the trial: three business questions for the Head of Commercial (1. revenue and order trend over the last 90 days by channel and region, 2. product category margin, 3. share of revenue from repeat customers each month), plus my own profiling results (row counts, schemas, distinct values). The prompt asked Claude to find data quality risks, grain mismatches, nulls and blanks, orphan or null customer IDs, unclear order statuses, and edge cases for margin and repeat revenue, then ask clarifying questions before proposing any models.

**Full prompt:**

> As discussed, with any actions and prompts input to the github Submission.md file that is there,
>
> I am completing Part 1 (~2.5h) of the Rittman Analytics Senior Analytics Consultant trial project on BigQuery (EU) using dbt.
> The Head of Commercial needs answers to three questions:
> 1. Revenue and order volume trend over the past 90 days, by channel and region.
> 2. Which product categories are driving the most and least margin.
> 3. Customer retention: what share of revenue comes from repeat customers each month.
>
> Here are the actual profiling results from my BigQuery checks on `rittmananalyticstrialproject.trial_ecommerce`:
>
> Row counts:
> - raw_customers: 2,020
> - raw_events: 60,000
> - raw_order_items: 12,882
> - raw_orders: 6,000
> - raw_products: 200
>
> Column schemas:
> - raw_customers: customer_id (STRING, NOT NULL), email (STRING), first_name (STRING), last_name (STRING), acquisition_channel (STRING), region (STRING), created_at (TIMESTAMP), is_active (BOOL)
> - raw_events: event_id (STRING, NOT NULL), session_id (STRING), customer_id (STRING), event_type (STRING), page_path (STRING), channel (STRING), device_type (STRING), occurred_at (TIMESTAMP)
> - raw_order_items: order_item_id (STRING, NOT NULL), order_id (STRING), product_id (STRING), quantity (INT64), unit_price (NUMERIC), total_price (NUMERIC)
> - raw_orders: order_id (STRING, NOT NULL), customer_id (STRING), status (STRING), channel (STRING), region (STRING), created_at (TIMESTAMP), updated_at (TIMESTAMP), currency (STRING)
> - raw_products: product_id (STRING, NOT NULL), sku (STRING), name (STRING), category (STRING), price (NUMERIC), cost (NUMERIC), is_active (BOOL), created_at (TIMESTAMP)
>
> Distinct values:
> 1) raw_orders by status:
> - completed: 3,503 orders (76 with null customer_id)
> - shipped: 1,212 orders (46 with null customer_id)
> - cancelled: 472 orders (16 with null customer_id)
> - processing: 455 orders (8 with null customer_id)
> - refunded: 245 orders (4 with null customer_id)
> - blank/empty status: 113 orders (4 with null customer_id)
>
> 2) raw_customers by acquisition_channel and region:
> - Regions seen include UK regions (London, South East, North West, Midlands, Scotland, Yorkshire, South West, Wales), plus blank/empty acquisition_channel rows (e.g., 5 in Yorkshire, 4 in Midlands, 3 in London, 3 in North West, 2 in Scotland, 2 in South West, 1 in South East, 1 in Wales) and blank/empty region rows (e.g., 2 under affiliate South West).
>
> 3) raw_products by category and is_active:
> - Active (true): Beauty (32), Accessories (29), Footwear (26), Clothing (25), Sports (23), Electronics (22), Homeware (20), blank/empty category (7)
> - Inactive (false): Footwear (3), Beauty (3), Accessories (3), Sports (3), Clothing (2), Electronics (1), Homeware (1)
>
> 4) raw_events by event_type:
> - page_view: 23,964 events (23,010 distinct sessions)
> - product_view: 14,828 events (14,252 distinct sessions)
> - add_to_cart: 9,060 events (8,724 distinct sessions)
> - checkout_start: 4,867 events (4,681 distinct sessions)
> - purchase: 4,213 events (4,047 distinct sessions)
> - search: 3,068 events (2,962 distinct sessions)
>
> Before writing any SQL models:
> 1. Identify data quality risks, grain mismatches, null/blank values, orphan/null customer_ids, order status ambiguities (especially blank/empty status, refunded, cancelled, shipped, processing, completed), and margin/repeat-revenue edge cases.
> 2. Ask me clarifying questions about anything ambiguous in these findings before proposing models.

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
| Order date range | 2025-10-08 to **2026-04-07** (the data stops about 8 months before this submission, December 2026) |
| Orders in the last 90 days, counted back from the latest order date | 2,987 |
| `processing` orders more than 14 days older than the latest order | 422 of 455 |
| Customers with no orders | 311 |
| `purchase` events with NULL `customer_id` | 1,443 |
| Order `updated_at` minus `created_at` | About 32 to 36 hours on average for every status, so it doesn't help tell statuses apart |

Claude's clarifying questions and my answers are recorded in the next step.

## Step 3: Modelling Decisions (07-12-2026)

**Prompt (summary):** I answered Claude's clarifying questions and asked for the decisions to be logged here, then for the staging, intermediate and mart models to be proposed one step at a time.

**Full prompt:**

> Thanks—those findings are clear. Here are my decisions for Part 1 (please log these in SUBMISSION.md as well):
>
> 1. Statuses: Count `completed` and `shipped` toward revenue and order volume. Exclude `cancelled` and `refunded` from revenue/volume metrics (we can track refunds/cancellations separately if needed). Group `processing` and `NULL` status as `unconfirmed` and exclude from recognised revenue.
> 2. 90-day window: Anchor to the latest order date (`2026-04-07`) by default, parameterized via a dbt `var` so it can be overridden easily.
> 3. Channel & region for Q1: Use the order's `channel` and `region` (not customer acquisition_channel/region), normalising blanks/nulls to `unknown` where appropriate.
> 4. Orphaned order items (252 items / £53k): Exclude from core revenue and margin marts so figures reconcile cleanly to orders, add a dbt test to flag orphaned `order_id`s, and document the £53k / 2.1% gap in `SUBMISSION.md`.
> 5. Duplicate customers: Canonicalise customers by `LOWER(TRIM(email))` with a deterministic canonical `customer_id` mapping so repeat-purchase counts aren't split across duplicate records.
> 6. Repeat customer & null customer_id: A customer is a "repeat" buyer on a valid order if they have an earlier valid (`completed` or `shipped`) order in history. Exclude cancelled/refunded orders from qualifying prior orders. Label orders with `NULL` `customer_id` as `unknown` (keep in total revenue; compute repeat share clearly and document the denominator).
> 7. Margin: Calculate product margin as `total_price - (quantity * cost)` using product `cost`, and explicitly document that shipping, discounts, returns, and historical product cost changes are not present in the source tables.
> 8. Missing product category: Coalesce `NULL`/blank `category` to `Uncategorised` and retain inactive products for historical accuracy.
> 9. Q1 time grain: Use weekly buckets across the 90-day window to reduce daily noise.
>
> Please update `SUBMISSION.md` with these decisions and propose the staging (`models/staging/`) and intermediate/mart (`models/intermediate/`, `models/marts/`) models one step at a time.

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

## Step 4: Staging Layer (07-12-2026)

**Prompt (summary):** Write the staging layer, the sources and models YAML, and the `dbt_project.yml` updates as proposed, then run `dbt build` on staging. Keep `raw_events` out of scope.

**Full prompt:**

> Yes, go ahead and write the staging layer (`models/staging/trial_ecommerce/`), `_trial_ecommerce__sources.yml`, `_trial_ecommerce__models.yml`, and update `dbt_project.yml` as proposed, then run `dbt build` on the staging models and show me the exact output and any warnings.
>
> Keep `raw_events` out of the build for now to protect our 2.5-hour budget, and log that conscious scope choice in `Submission.md`.

**Scope choice: `raw_events` is excluded.** None of the three Part 1 questions (revenue trend, category margin, repeat revenue) needs the event data, so `raw_events` is neither declared as a source nor modelled. This keeps the work within the 2.5-hour budget. It could come back later (Part 2, or a cross-check of `purchase` events against orders), noting that 1,443 `purchase` events have a NULL `customer_id`.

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

## Step 5: Intermediate Layer and Reconciliation (07-12-2026)

**Prompt (summary):** Before building, show the status tests and how NULL `status` is handled, plus the intermediate SQL (how join fan-out is prevented, how the items with no matching order are excluded, and how revenue, cost, margin and `order_number` are calculated). Then build and reconcile.

**Full prompt:**

> Before running `dbt build` on Step 2, show me:
> 1. The `order_status` and `order_status_group` test definitions in `models/staging/trial_ecommerce/_trial_ecommerce__models.yml` and how `NULL` raw `status` is handled.
> 2. The SQL for `int_customers__canonical` and `int_orders__enriched`, highlighting how you prevent join fan-out, exclude the 252 orphaned items, and compute item revenue, cost, margin, and repeat-order sequence (`order_number`).

The build and reconciliation in this step were requested in the first paragraph of the Step 6 prompt.

**Handling NULL `status`:** `order_status` stays NULL. dbt's `accepted_values` doesn't flag NULLs, so only an unexpected non-NULL value fails. `order_status_group` maps NULL to `unconfirmed`, and `is_recognised` is coalesced to `false`. Any new status value would get a NULL `order_status_group` and fail its `not_null` test.

**Models:**
- `int_customers__canonical`: one row per raw `customer_id`, mapped with `first_value()` over the normalised email (earliest `created_at`, then lowest `customer_id`). 2,020 rows map to 2,000 canonical customers; 10 canonical customers have orders under more than one raw ID.
- `int_orders__enriched`: items are summed to order level *before* joining to orders, so the join can't fan out. The products and customer-map joins are many-to-one onto keys tested as unique. An inner join to orders drops the items with no matching order. `order_number` is a `row_number()` over the canonical customer's recognised orders only.

**`dbt build --select intermediate`:** `PASS=10 WARN=0 ERROR=0`.

**Reconciliation (BigQuery):**

| Check | Value |
|---|---|
| Orders in `int_orders__enriched` / distinct `order_id` | 6,000 / 6,000 |
| Raw item revenue | £2,497,364.46 |
| Revenue of items with no matching order | £53,365.82 |
| Expected (raw minus those items) | £2,443,998.64 |
| `int_orders__enriched` item revenue | **£2,443,998.64 (difference £0.00)** |
| Items: raw / no matching order / counted | 12,882 / 252 / 12,630 |
| Recognised orders / revenue | 4,715 / £1,927,970.92 |
| `customer_order_type` | new 1,579 · repeat 3,014 · unknown 122 · not_recognised 1,285 |

## Step 6: Marts, Reports and Tests (07-12-2026)

**Prompt (summary):** Build `fct_orders`, `fct_order_items` and one report per question (`rpt_revenue_trend_weekly`, `rpt_category_margin`, `rpt_repeat_revenue_monthly`); write descriptions for a business reader in `schema.yml`; add `unique`, `not_null` and `relationships` tests plus singular tests in `tests/`; run `dbt build` and log catches, edge cases and trade-offs.

**Full prompt:**

> Show me the exact `dbt build --select intermediate` output, test results, and the BigQuery reconciliation numbers (£2,497,364.46 minus £53,365.82 = £2,443,998.64 across 6,000 orders) before moving on.
>
> Once those reconcile, proceed to Step 3 (marts & quality tests) with a tight scope for our ~2.5h budget:
> 1. Build `fct_orders`, `fct_order_items` (joining items to `stg_trial_ecommerce__products` and `stg_trial_ecommerce__orders` so category-level margin can be computed cleanly without fan-out), and the three reporting models:
>    - `rpt_revenue_trend_weekly` (Q1: weekly revenue and order volume over the 90 days ending `var('analysis_end_date')`, using `order_channel` and `order_region` and recognised orders)
>    - `rpt_category_margin` (Q2: product category revenue, cost, margin, and margin % across recognised orders/items, with `Uncategorised` preserved)
>    - `rpt_repeat_revenue_monthly` (Q3: monthly revenue split by `new`, `repeat`, `unknown`, and `not_recognised` / repeat share)
> 2. Add clear model and key-column descriptions in `schema.yml` for a business/analytics reader who didn't build the models, plus `unique`, `not_null`, `relationships`, and at least one custom/singular test in `tests/` (for example, verifying `total_price = quantity * unit_price` or checking that `rpt_revenue_trend_weekly` sums match `fct_orders` over the 90-day window).
> 3. Run `dbt build` and log any catches, edge cases, or trade-offs in `Submission.md`.

**Models (`models/marts/`, built as tables):**
- `fct_orders`: one row per order (6,000), every status included and flagged with `is_recognised`.
- `fct_order_items`: one row per item that has a matching order (12,630), joined many-to-one to products and orders, with item-level revenue, cost and margin.
- `rpt_revenue_trend_weekly` (Q1): week × order channel × order region, recognised orders only, for the 90 days ending `var('analysis_end_date')`. Has a `days_in_window` column for partial weeks.
- `rpt_category_margin` (Q2): one row per category, recognised items, full history; includes `margin_pct`, share of total margin and a rank.
- `rpt_repeat_revenue_monthly` (Q3): one row per month, revenue split into new, repeat, unknown and not_recognised. Shows two repeat shares (with and without unknown customers in the denominator) and flags partial and first months.

**Singular tests (`tests/`):**
- `assert_order_item_total_price_equals_quantity_x_unit_price`: checks that revenue = quantity × unit price.
- `assert_weekly_trend_reconciles_to_fct_orders`: the Q1 report's orders and revenue in the window equal `fct_orders`.
- `assert_category_margin_reconciles_to_fct_orders`: the Q2 report's revenue and margin equal recognised `fct_orders` (catches double counting at item level).
- `assert_repeat_revenue_monthly_reconciles_to_fct_orders`: the Q3 report's recognised revenue and all-order counts equal `fct_orders`.
- `assert_rpt_revenue_trend_weekly_grain_is_unique`: one row per week × channel × region.
- `assert_customer_has_single_first_order`: each customer has exactly one `new` order, and `order_number` runs 1..n with no gaps.

**`dbt build` (full project):** `PASS=78 WARN=1 ERROR=0 SKIP=0 TOTAL=79` (11 models, 68 tests). The only warning is the intended flag on the 252 items with no matching order.

### Headline results

**Q1: last 90 days (2026-01-08 to 2026-04-07).** 2,354 recognised orders, £1,001,328 revenue. Full weeks run at about 160–204 orders and £67k–£88k. By channel: organic search £272k, paid search £201k, email £196k, social £159k, direct £96k, referral £45k, affiliate £33k. By region: London £288k, ahead of the South East at £177k; Wales is smallest at £32k.

**Q2: category margin (recognised items, full history).**

| Category | Revenue | Margin | Margin % | Share of margin |
|---|---|---|---|---|
| Beauty | £334,009 | £222,681 | 66.7% | 24.3% |
| Accessories | £284,479 | £176,270 | 62.0% | 19.3% |
| Footwear | £287,326 | £126,585 | 44.1% | 13.8% |
| Sports | £291,422 | £122,914 | 42.2% | 13.4% |
| Clothing | £218,879 | £107,862 | 49.3% | 11.8% |
| Homeware | £210,689 | £84,900 | 40.3% | 9.3% |
| Electronics | £249,853 | £49,147 | **19.7%** | 5.4% |
| Uncategorised | £51,316 | £24,402 | 47.6% | 2.7% |

Beauty and Accessories bring in 44% of margin. Electronics is the weakest: mid-table on revenue but under 20% margin.

**Q3: repeat share of recognised revenue by month.** Oct 15.6%*, Nov 46.5%, Dec 62.1%, Jan 74.9%, Feb 78.0%, Mar 85.4%, Apr 89.4%* (*partial month).

### Catches, edge cases and trade-offs
1. **The rising repeat share is largely caused by where the data starts.** History begins on 2025-10-08, so anyone who bought before then shows as "new" on their first order in the data. The early months therefore understate repeat revenue, and the share is bound to climb as the history builds up. The trend shouldn't be read as better retention without data from before October. The months from January onwards (75–85%) are the more reliable range. The model flags `is_first_month_of_history`.
2. **The Q1 breakdown is too thin at week × channel × region.** The report has 606 rows with a median of 3 orders each, and 258 rows have 2 orders or fewer. The grain was kept so it can be sliced flexibly, but trends should be read by channel *or* by region, or at a monthly grain for channel × region. Combinations with no orders in a week have no row rather than a zero; filling in zeros was left out to save time.
3. **Partial weeks:** the window starts on a Thursday (2026-01-08) and ends on a Tuesday (2026-04-07), so the first week has 4 days in the window and the last has 2. Use `days_in_window` before comparing week totals.
4. **About a fifth of order value isn't recognised.** Cancelled, refunded and unconfirmed orders total about £516k against £1.93m recognised. In particular, 422 `processing` orders are more than 14 days old, which suggests their status was never updated. If they are really fulfilled, recognised revenue is understated. This is worth raising with the client.
5. **Margin is product margin only:** price paid minus *current* product cost. Shipping, discounts, returns and cost history aren't in the source. Three recognised items were sold below cost (−£7.64 in total), and are kept.
6. **Channel and region come from the order.** They differ from the customer's home region on 4,861 orders, so these figures don't match a customer-based view.
7. **Repeat share has two denominators.** The headline divides by all recognised revenue, including orders with no customer (1.4–3.6% of revenue a month). `repeat_share_of_identified_revenue` leaves those out.
8. **Q2 covers the full history**, not the 90-day window, so that small categories have more data behind them. A date filter can be added if the business wants the two windows aligned.

## Part 1 Reflections
### AI Tools Used
**Claude Code(Claude Opus 5.5)** 
Read-only access BigQuery profiling and data quality checks, drafted dbt staging as well as intermediate and mart models, YAML descriptions blurbs and test. Also ran `dbt debug`, `dbt compile` and `dbt build`.

## What AI Generated vs What I Changed
1. **Orders that don't match anything** Claude found 252 order items (£53,366 worth) whose orders don't exist, and during this process asked what to do with them. I chose for them to be excluded from every mart so revenue reconciles to orders, keeping them visible as they flag a warning on 'relationship' test. The gap of 2.1% was documented, and a silent exclusion would have been invisible to the client, with a hard failure having been a block to every build.
2. **NULL order status** The build was stopped to review the status tests and the intermediate SQL. Then I confirmed how the NULL-status orders flow through (113 of them), because by design `accepted_values` lets NULLs through. They showed as `unconfirmed`, and any *new* status value would fail the `not_null` test on `order_status_group` instead of being silently grouped.
3. **The reconciliation gate** Before marts were built, I set an expected figure myself  (£2,497,364.46 − £53,365.82 = £2,443,998.64 across 6,000 orders) and asked for an exact match. It matched with a £0.00 difference, which proved the item-to-order join maintained a 1:1 relationship.
4. **Testing** I tasked that `fct_order_items` should join items to products and orders, so there wasn't a double count for category margin. I asked for further singular tests beyond the usual ones, two which I named total_price = quantity × unit_price`, and the weekly report reconciling to `fct_orders` which were buit alongside 4 others.
5. **Definitions Input** Channel and region come from the order, not the customer (there are differences on 4,861 orders). Only `completed` and `shipped` orders count as revenue. Duplicate customers are merged with a fixed rule, so repeat buyers aren't split across duplicate IDs.


## What I Would Do Differently With More Time

I would investigate the 422 stale `processing` orders with the client, since recognised revenue is understated if they were actually fulfilled. I would also get order history from before October 2025, so the early repeat share isn't distorted by where the data starts, and add product cost history (a dbt snapshot) so margin uses the cost at the time of sale.

## One Thing That Surprised Me

How well the AI checked my own work, not just its own. Before writing any SQL, it ran checks my profiling hadn't covered. It found 252 order items worth £53,366 with no matching order, and it corrected two of my own readings: the "blank" order statuses were actually NULL, and the "blank region" customer rows I reported don't exist (the 21 blanks were in `acquisition_channel`). 

---

# Part 2: AI Advisory

## Step 1: Merge Part 1 and Draft the Advisory Document (07-12-2026)

**Prompt (summary):** Merge the Part 1 branch into `main` and confirm the working tree is clean. Then draft an 800–1,200 word advisory document in `docs/` for a technical but non-specialist Head of Data, covering architecture, data handling and governance, and evaluation, with two closing paragraphs for the Head of Commercial. Use real findings from Part 1.

**Full prompt:**

> Merge `add-dbt-project-config` into `main` (or open a PR and merge it so `main` has the complete Part 1 build and `Submission.md`), and verify `git status` is clean.
>
> Then let's start Part 2 (~1.5h): draft an 800–1,200 word advisory document in `docs/` written for a technical but non-specialist Head of Data (plus two closing paragraphs addressed directly to the Head of Commercial), using our real findings from this project (e.g., customer PII like email/name, `unknown`/null customer IDs, `is_recognised` / unconfirmed order caveats, and trusted metric definitions). Include:
> 1. Architecture recommendation (governed semantic/metrics layer + structured SQL generation vs. RAG over docs vs. fine-tuning, clear choice + reasoning, and one approach explicitly ruled out with why).
> 2. Data handling and governance (what can/cannot be sent to an LLM provider, pre-prompt redaction/anonymisation of PII, and recommended client approval steps before go-live).
> 3. Evaluation approach (minimal eval set, measuring factuality, relevance, and refusal rate on out-of-scope questions, plus post-deployment monitoring).
> 4. Two short paragraphs addressed directly to the Head of Commercial on capabilities, limits, and what to do if an answer looks questionable.
>
> Log this Part 2 work and your review edits in `Submission.md` as we go.

**Actions:**
- Opened [PR #1](https://github.com/dublonski/RobinDublon-Senior-Analytics-Consultant-Trial-Project/pull/1) from `add-dbt-project-config` and merged it into `main` (merge commit `419bedf`). `git status` on `main` showed `nothing to commit, working tree clean`.
- Created the branch `part-2-advisory` for Part 2.
- Drafted `docs/ai_advisory.md` (about 1,160 words in the body, 1,196 including the header block).

**Content of the advisory:**
- **Architecture:** recommends a governed semantic layer (dbt MetricFlow or equivalent) built on the Part 1 marts, with the LLM producing *structured metric requests* rather than free-form SQL. RAG over dbt docs is used only to explain definitions. **Fine-tuning is ruled out**: the definitions can't be audited, retraining is needed whenever a definition changes, and answers can't be traced to a source.
- **Governance:** only questions, metadata and aggregated results go to the provider. Email, names and row-level customer IDs never do. Controls: a service account limited to the marts, BigQuery policy tags, minimum group sizes, redaction before the prompt, and a provider contract with a DPA, zero retention and EU processing. Before go-live: DPIA, sign-off of the metric definitions, a security review, and a pilot.
- **Evaluation:** about 50 questions (30 in scope with known answers from the Part 1 models, 10 needing clarification, 10 out of scope). Measures factuality, relevance, refusal rate and false refusals. The set is re-run on every model change, with weekly sampling and feedback review after launch.
- **Head of Commercial:** two paragraphs on what it can and can't do (recognised revenue only, product margin only, unknown customers, no PII, no forecasts) and what to do when an answer looks wrong.

**Real findings used:** PII in `raw_customers`; 252 items / £53k with no matching order; 20 duplicate customer records; order vs. customer region differing on 4,861 orders; about £516k of value in orders that aren't recognised; repeat share understated by where the data starts; `unknown` customers; product-only margin; example answers (Electronics 19.7% margin; £1,001,328 recognised revenue in the 90-day window).

**Review edits by Claude before handing over:**
1. Cut the first draft from 1,309 to 1,192 words (shorter summary and architecture paragraphs, merged provider and logging bullets, removed a duplicate caveat-coverage metric).
2. Checked every figure against the models. Fixed "unknown customers about 2–3% of monthly revenue" to "roughly 1–4%" (actual range 1.4%–3.6%), and made the same fix in Part 1 Step 6, caveat 7.
3. Replaced a wrong example ("last quarter is calendar Q1"): asked today, "last quarter" falls after the data ends on 7 April 2026, which is the real reason to ask for clarification.

## Step 2: Final Review and Merge (07-12-2026)

**Prompt (summary):** Final review of `part-2-advisory` before merging: show the full advisory text and confirm the word count, move the reflection sections so they cover both parts, then merge into `main` after approval and verify.

**Full prompt:**

> Let's do a final review and wrap-up pass on `part-2-advisory` before merging into `main`:
> 1. Show me the full text of `docs/ai_advisory.md` so I can read it and tell you any edits I want to make (and confirm whether the word count is within 800–1,200 words).
> 2. Move the four reflection sections (`AI Tools Used`, `What AI Generated vs What I Changed`, `What I Would Do Differently With More Time`, and `One Thing That Surprised Me`) so they cover the full submission (both Part 1 and Part 2) clearly, and remove `[DRAFT: needs my review]` markers once I confirm my edits.
> 3. After I approve, merge `part-2-advisory` into `main` and verify `git status` and `git log -n 3 --oneline` on `main`.

**Actions:**
- Shared the full text of `docs/ai_advisory.md` for review: 1,196 words including the header block, about 1,160 in the body, so within 800–1,200.
- Moved the reflection sections to the end of this file so they cover both parts. They were left blank to be completed by me afterwards.

**Approval:** I approved `docs/ai_advisory.md` with two small edits.

**Full prompt:**

> Approved with two small edits: remove "Status: Draft for review" from `docs/ai_advisory.md` (and add my name Robin Dublon and date 2026-12-07), log that approval under Part 2 Step 2 in `Submission.md`, and merge `part-2-advisory` into `main`.
>
> After merging, show me `git status` and `git log -n 3 --oneline` on `main`.

**Edits made:**
1. Removed the line "**Status:** Draft for review" from the header.
2. Added "**Author:** Robin Dublon" and "**Date:** 07-12-2026" to the header.

**Merge:** `part-2-advisory` was merged into `main` through a pull request, and `git status` and `git log -n 3 --oneline` were checked on `main` afterwards.

---

# Time Breakdown

## Planned (5-Hour Time-Boxed Work Plan)

| Block | Time | Deliverable | Focus & Exit Criteria |
|---|---|---|---|
| 1. Setup & Data Profiling | 0:00 – 0:45 (45m) | Repo & BigQuery | Read README.md carefully, connect dbt to BigQuery, profile the synthetic e-commerce tables (grain, keys, nulls, order status edge cases), and log your initial AI prompts/decisions. |
| 2. Core dbt Build & Tests | 0:45 – 2:30 (1h 45m) | Part 1: dbt Build | Build clean staging models (stg_*) and core dimensional marts (dim_customers, dim_products, fct_orders, fct_order_items or equivalent). Run dbt build with schema tests (unique, not_null, relationships, accepted values) and verify row counts/revenue totals directly in BigQuery. |
| 3. Metrics-Layer AI Advisory Memo | 2:30 – 3:45 (1h 15m) | Part 2: Advisory Doc | Draft a concise, client-ready memo on adding an AI assistant to the metrics layer. Cover architecture/grounding, metric governance, ambiguity & failure modes, permissions/access control, and a phased rollout. |
| 4. Critical Review & Hardening | 3:45 – 4:25 (40m) | All Deliverables | Audit AI-generated SQL, tests, and memo prose as a senior reviewer. Catch subtle issues (fan-out joins, refund/cancelled order handling, vague AI claims) and record those specific catches for SUBMISSION.md. |
| 5. SUBMISSION.md & Final Wrap | 4:25 – 5:00 (35m) | Part 3: SUBMISSION.md | Write SUBMISSION.md detailing your AI workflow, where AI helped, what you corrected or rejected, remaining trade-offs due to the 5-hour cap, and clean repo verification. Hard stop at 5:00. |

## Actual

Times come from git commit and `dbt` log timestamps (UTC). They show when work was recorded, not every minute spent. Block 1 uses my own estimates: the setup happened on earlier days, and my own BigQuery profiling and the writing of the detailed Part 1 prompt have no timestamps.

| Block | Planned | Recorded window | Approx. time | Sections in this file |
|---|---|---|---|---|
| 1. Setup & Data Profiling | 45m | **Setup (earlier days):** the environment, including several attempts at the initial `.venv`, setting up Claude Code and connecting to BigQuery; notes committed 2026-12-06, 23:33–23:37. **Profiling and the initial prompt (2026-12-07):** from about 13:00–14:00, profiling the tables myself and writing the detailed Part 1 prompt, alongside the connection checks (`dbt debug` at 15:19). The data quality review was logged at 15:22. | ~1h 50m (30m setup + 1h 20m profiling and the initial prompt) | Initial Setup Notes; Part 1 Steps 1–2 |
| 2. Core dbt Build & Tests | 1h 45m | 15:22–15:44: decisions logged 15:28, staging built 15:32, intermediate built 15:41, marts and tests built 15:44. | ~22m | Part 1 Steps 3–6 |
| 3. Metrics-Layer AI Advisory | 1h 15m | 16:02–16:40: draft committed 16:04, approved and merged 16:40. | ~38m (includes my review) | Part 2 Steps 1–2 |
| 4. Critical Review & Hardening | 40m | Interleaved with blocks 2 and 3: the pre-build SQL and test review (15:32–15:41), the reconciliation gate (15:44), the figure checks and fixes in the advisory (16:04), and the advisory review (16:04–16:40). | Within blocks 2–3 | Part 1 Steps 5–6; Part 2 Steps 1–2 |
| 5. SUBMISSION.md & Final Wrap | 35m | 15:44–16:02 (full prompts, setup notes, Part headings), then 16:40–~17:20 (reflection, time breakdown and the final repo checks). **Update** Another 10mins to review on 08-12-2026| ~58m | Time Breakdown; Reflection |
| **Total** | **5h** | Setup on earlier days; on 2026-12-07, about 13:00–14:00 to ~17:20, and then another 10mins review on 08-12-2026 | **5h** | |

---
 
# Reflection

### AI Tools Used
**Claude Code(Claude Opus 5.5)** 
drafting the advisory document, then checking every figure in it against the dbt models.

### What AI Generated vs What I Changed
**Part 1: Analytics Engineering**
1. **Orders that don't match anything** Claude found 252 order items (£53,366 worth) whose orders don't exist, and during this process asked what to do with them. I chose for them to be excluded from every mart so revenue reconciles to orders, keeping them visible as they flag a warning on 'relationship' test. The gap of 2.1% was documented, and a silent exclusion would have been invisible to the client, with a hard failure having been a block to every build.
2. **NULL order status** The build was stopped to review the status tests and the intermediate SQL. Then I confirmed how the NULL-status orders flow through (113 of them), because by design `accepted_values` lets NULLs through. They showed as `unconfirmed`, and any *new* status value would fail the `not_null` test on `order_status_group` instead of being silently grouped.
3. **The reconciliation gate** Before marts were built, I set an expected figure myself  (£2,497,364.46 − £53,365.82 = £2,443,998.64 across 6,000 orders) and asked for an exact match. It matched with a £0.00 difference, which proved the item-to-order join maintained a 1:1 relationship.
4. **Testing** I tasked that `fct_order_items` should join items to products and orders, so there wasn't a double count for category margin. I asked for further singular tests beyond the usual ones, two which I named total_price = quantity × unit_price`, and the weekly report reconciling to `fct_orders` which were buit alongside 4 others.
5. **Definitions Input** Channel and region come from the order, not the customer (there are differences on 4,861 orders). Only `completed` and `shipped` orders count as revenue. Duplicate customers are merged with a fixed rule, so repeat buyers aren't split across duplicate IDs.

**Part 2: Advisory Document**
1. **Set the brief before drafting.** I fixed the three architecture options, the requirement to rule one out, the 800–1,200 word limit, and the project findings it had to use (PII, `unknown` customers, the `is_recognised` caveat). This stopped the draft from being a generic RAG explainer.
2. **Reviewed and edited before approval.** I read the full text before merging, removed the draft status label, and added authorship. In a final proofread I approved removing references to trial parts ("Part 1"), because a client's Head of Data wouldn't know what they mean. I also fixed the header so it displays properly on GitHub, and checked the word count after every change (final: 1,196).
3. **AI self-correction, recorded as such.** Claude's own check of the figures caught two errors in its draft: a wrong range for unknown-customer revenue (2–3%, actually 1.4–3.6%) and a wrong "last quarter" example. I logged these as AI catches rather than claiming them.

**Part 3: AI Reflections**
1. **Rejected AI-written reflection text.** Claude first put draft reflection wording straight into this file. I had it removed, and asked for drafts to be shown in the chat only, so that everything here is text I've reviewed or written. I rewrote "One Thing That Surprised Me" in my own words.
2. **Overrode the AI's time estimates.** Claude reconstructed times from git timestamps, which missed both my setup on earlier days and the time spent writing the detailed Part 1 prompt. I replaced them with my own estimates, which show that block 1 overran. I would rather report that than understate it.
3. **Extended the log.** I asked for every prompt to be quoted in full rather than summarised, so a reviewer can see exactly what I asked for at each step.

### What I Would Do Differently With More Time

**Part 1: Analytics engineering build** 
I would investigate the 422 stale `processing` orders with the client, since recognised revenue is understated if they were actually fulfilled. I would also get order history from before October 2025, so the early repeat share isn't distorted by where the data starts, and add product cost history (a dbt snapshot) so margin uses the cost at the time of sale. I would add `dim_customers` and `dim_products` as planned, fill in zeros on the Q1 grid, model `raw_events` to check purchases against orders, and add freshness checks, CI and semantic-layer metric definitions. On time: setup and profiling took about 2h 50m–3h 50m against 45 minutes planned. The brief invites candidates to email so the clock can be paused for infrastructure problems, and I should have done that during the `.venv` problems instead of absorbing the time.

**Part 2: Responsible AI document** 
I would build a small prototype of the evaluation set, about 10 questions run against the real marts, to test metric routing, clarifying questions and refusals instead of only describing them. I would also apply my own advice to the AI agent that built this project. With real data, Claude Code would work through a least-privilege service account rather than my Owner login, with a query cost limit. Emails would be hashed and names dropped in staging, so the agent never sees row-level PII. The repository would be private, merges would need my review, and unused connected tools would be disabled.

### One Thing That Surprised Me

How well the AI checked my own work, not just its own. Before writing any SQL, it ran checks my profiling hadn't covered. It found 252 order items worth £53,366 with no matching order, and it corrected two of my own readings: the "blank" order statuses were actually NULL, and the "blank region" customer rows I reported don't exist (the 21 blanks were in `acquisition_channel`). It also flagged, without being asked, how heavily the dataset's start date distorts the retention curve. Repeat-customer revenue share rises from 15.6% in October to 85.4% in March, which reads like steady retention gains, but largely reflects order history beginning on 8 October 2025, so earlier buyers are classed as "new" on their first recorded order. That shaped Part 2: an accurate number can still mislead decision-makers if it appears without its caveats.

**Advisory document:**

With more time, I would build a small working prototype of the evaluation set—running roughly 10 test questions against the real mart outputs—to test metric routing, clarification prompts and refusal behaviour empirically rather than relying solely on a written evaluation framework.

## Trade-offs

**Setup overran:** Setup and profiling took about 2h 50m against the 45 minutes planned. Around 1h 30m went on environment setup on earlier days (the initial `.venv` needed several attempts, plus setting up Claude Code and the BigQuery connection). The rest went on profiling the tables myself and writing the detailed Part 1 prompt, which took the longest of any single step. This brought the total close to the 5-hour cap. To keep the later blocks short, I cut scope: `raw_events` was left out; the marts were kept to two fact tables and three reports, with no separate `dim_customers` or `dim_products`; review was done inside the build and advisory steps rather than as its own block; and the evaluation set stayed a written framework rather than a working prototype. The detailed prompt meant the modelling rules were settled once, up front, and the dbt build itself then took about 22 minutes.

## One Thing That Surprised Me
How heavily the dataset's starting boundary distorts the retention curve. Repeat-customer revenue share rises from 15.6% in October to 85.4% in March, which initially reads like steady retention gains, yet largely stems from order history beginning on 8 October 2025—meaning repeat buyers whose earlier purchases fell before that date get classified as "new" on their first recorded order. That finding directly shaped Part 2: an accurate number can still misinform decision-makers if it appears without its underlying caveats.

## What Claude Code Had Access To
| Access | How | What Claude Code used it for | What it would have allowed |
|---|---|---|---|
| Google Cloud / BigQuery | My personal gcloud login. On the trial project I hold roles/owner | Reading the raw tables, profiling queries, creating 11 views and tables in trial_dev | Anything on the project: reading every dataset, deleting tables, changing IAM, running up costs. My login also sees 4 projects, not just this one. |
| dbt | ~/.dbt/profiles.yml with OAuth through my login | dbt build into trial_dev | The same Owner rights. maximum_bytes_billed is unset, so no query has a cost limit. |
| The repository is PUBLIC | - | Submission.md and the advisory hold aggregate figures (revenue by region, channel and category; margins), the project ID and my name | Anyone can read them. |
| Local Machine | A shell with network access, running in auto mode, so commands ran without me approving each one | Repo files, .venv, reading profiles.yml | Home directory, including the Google credentials file at ~/.config/gcloud/application_default_credentials.json. |
| Personal data in the data itself | raw_customers.email, first_name, last_name | Counting duplicate emails and checking names matched. Only counts came back, never the actual names or emails. | Any query that selected those columns would have sent real personal data to Anthropic as the model provider. |
| What reached Anthropic | Everything in the context | Schemas, aggregate results, 5 sample order_ids, file contents, inputted prompts | - |
| Connected tools that weren't used | Google Drive, Docs, Sheets and Slides, Claude artifacts and Docs | Not used | Reading and writing my Google files. |
| Claude Code memory | ~/.claude/.../memory/ | Two notes about my preferences, with no data | These persist into future sessions. |

## What Might Be Done Differently With Real Data
1. **Service Account:** Would have created an account with limited access to the raw data, and another for the dev dataset (`trial_dev`).
2. **Personal Data In Staging:** Would have hashed emails, and dropped any names in stg_customers.
3. **Aggregate the data:** Make it so the AI agent can't see row level data.
4. **Private Repo:** Make it so the repository is not a public one.
5. **Merges to Repo:** Would not let the AI agent merge with my GitHub repo automatically, and potentially no writing without a second-line review first.
6. **Remove connected tools that are not needed:** Since this is my repository, my Claude, it wouldn't need the extra tools and risk.

