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
