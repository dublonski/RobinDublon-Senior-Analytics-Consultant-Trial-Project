# Senior Analytics Consultant Trial Project

Trial project for the Senior Analytics Consultant role at Rittman Analytics (2026).

This repository contains an analytics engineering build on a synthetic e-commerce dataset in BigQuery, a responsible-AI advisory document, and a reflection on how AI tools were used during the work.

> **Status:** Work in progress. The structure below describes what the repository will contain when complete.

---

## Scenario

The client is a mid-market e-commerce business that has just migrated its transactional data into BigQuery and has no existing analytics layer. The Head of Commercial wants a metrics foundation that reliably answers three questions:

1. **Revenue and order volume:** what is the trend over the past 90 days, by channel and region?
2. **Category margin:** which product categories drive the most and least margin?
3. **Customer retention:** what share of revenue comes from repeat customers each month?

Following the build, the Head of Data wants advice on adding a natural-language interface over the metrics layer, with concerns about PII and about trusting the numbers it returns.

---

## Repository contents

| Path | Contents |
|---|---|
| `models/staging/` | Staging models that clean and type-cast the raw source tables |
| `models/intermediate/` | Intermediate models (joins and reusable business logic) |
| `models/marts/` | BI-ready mart models answering the three business questions |
| `models/**/schema.yml` | Model and column descriptions, plus tests |
| `tests/` | Custom (singular) data quality tests |
| `docs/` | Part 2 advisory document and other client-facing outputs |
| `SUBMISSION.md` | AI workflow log, key decisions and reflection |
| `dbt_project.yml` | dbt project configuration |

---

## Source data

Synthetic e-commerce dataset, shared via BigQuery sharing (formerly Analytics Hub) as the linked dataset `trial_ecommerce`.

| Table | Description |
|---|---|
| `raw_customers` | Customer profiles, including acquisition channel and region |
| `raw_products` | Product catalogue with category, cost and active status |
| `raw_orders` | Order headers with status, timestamps and customer references |
| `raw_order_items` | Line items with product, quantity and unit price at time of order |
| `raw_events` | Web event stream with session, page and event type fields |

The dataset is synthetic and contains no real personal data. The advisory document nevertheless treats it as if it were real.

---

## Setup

### Prerequisites

- A GCP project (free tier is sufficient) subscribed to the trial dataset listing, with the linked dataset named `trial_ecommerce`
- [dbt-bigquery](https://docs.getdbt.com/docs/core/connect-data-platform/bigquery-setup)
- [Google Cloud CLI](https://cloud.google.com/sdk/docs/install) (`gcloud`)

### 1. Configure dbt

Add the following to `~/.dbt/profiles.yml`, replacing `your-project-id` with your GCP project ID:

```yaml
trial_project:
  target: dev
  outputs:
    dev:
      type: bigquery
      method: oauth
      project: your-project-id
      dataset: trial_dev
      location: EU
      threads: 4
      timeout_seconds: 300
```

### 2. Authenticate

```bash
gcloud auth application-default login
```

### 3. Set the source project

```bash
export DBT_BIGQUERY_PROJECT=your-project-id
```

### 4. Verify and run

```bash
dbt debug
dbt compile
dbt build    # runs models and tests
```

---

## Deliverables

### Part 1: Analytics engineering build

- [ ] At least three staging models that clean and type-cast the raw tables
- [ ] At least two intermediate or mart models producing the metrics above in a BI-ready form
- [ ] Tests for not-null and uniqueness, plus at least one custom data quality assertion
- [ ] `schema.yml` descriptions for every model and its key columns

### Part 2: Responsible AI advisory (800 to 1,200 words)

- [ ] Architecture recommendation (RAG, fine-tuning, structured query generation, or a combination), including one approach ruled out and why
- [ ] Data handling and governance: what can and cannot go to an LLM provider, redaction and anonymisation, and the client approval process
- [ ] Evaluation approach: a minimal evaluation set, metrics (factuality, relevance, out-of-scope refusal rate) and post-deployment monitoring
- [ ] Client-facing limitations summary addressed to the Head of Commercial

### Part 3: AI workflow reflection (`SUBMISSION.md`)

- [ ] AI tools used and what each was used for
- [ ] What AI generated vs what was changed (at least two specific instances per part)
- [ ] What I would do differently with more time
- [ ] One thing that surprised me

---

## Approach

AI coding assistants are used throughout, following a **generate, review, verify** pattern. Every generated model, test and paragraph is reviewed and validated before it is committed. Where AI output was overridden, extended or rejected, the decision is recorded in `SUBMISSION.md`.

The work is time-boxed to 5 hours, so depth is prioritised over breadth. Anything deliberately left out is noted, with the reason, in `SUBMISSION.md`.
