# Advisory: Asking Questions of Commercial Data in Plain English

**For:** Head of Data (with a closing note for the Head of Commercial)\
**Based on:** the dbt build on `rittmananalyticstrialproject` (BigQuery, EU)\
**Author:** Robin Dublon\
**Date:** 2026-12-07

## Summary

To let the Commercial team ask questions in plain English and trust the answers, I recommend putting a language model in front of a **governed semantic layer**. The model turns each question into a request for pre-defined metrics, and the warehouse calculates the answer. It never sees raw customer records or invents its own definition of revenue. Retrieval over documents (RAG) plays a supporting role; fine-tuning is ruled out.

## 1. Architecture Recommendation

**Recommended: a governed metrics layer with structured query generation.**

Building the models showed that the hard part is not writing SQL but agreeing what the words mean. "Revenue" in this dataset needs decisions about:
- which order statuses count (only `completed` and `shipped`, our `is_recognised` flag)
- 252 order items (£53k) that belong to orders that don't exist
- 20 duplicate customer records that would otherwise split one buyer's history
- whether "region" means where the customer lives or where the order was placed (they differ on 4,861 orders)

A model writing free-form SQL against raw tables would have to rediscover these rules every time, and would sometimes get them wrong in ways that look right.

So the definitions should live in one place. The models already built (`fct_orders`, `fct_order_items` and the three reports) become the foundation of a semantic layer: dbt's semantic layer (MetricFlow) or an equivalent such as Cube or LookML. Each metric is defined once, with the dimensions it may be sliced by and the caveats that travel with it.

The assistant's job is then narrow:
1. Map the question to metrics, dimensions, filters and a time range.
2. Ask a clarifying question if the request is ambiguous (asked today, "last quarter" falls after the data ends on 7 April 2026).
3. Send a structured request to the semantic layer, which generates and runs the SQL.
4. Return the number together with the definition used and any standing caveats.

**Supporting role for RAG.** Retrieval over our dbt documentation is useful for questions like "what does unconfirmed mean?" It should explain definitions, not produce figures.

**Ruled out: fine-tuning.** Fine-tuning teaches a model patterns, not facts it can be held to. It would bake today's definitions into weights that can't be audited, would need retraining whenever a definition changes (for example, if the stale `processing` orders are reclassified), and would still be unable to cite where a number came from. It costs more without improving accuracy.

## 2. Data Handling and Governance

**What can be sent to the LLM provider:**
- the user's question
- metric and dimension names and descriptions
- schema metadata
- *aggregated* results: totals by week, channel, region or category

**What must not be sent:**
- row-level customer data: `email`, `first_name`, `last_name` in `raw_customers`, and anything that could be joined back to a person
- customer IDs at row level, even though they look anonymous

Practical controls:
- **Restrict access at the source.** The assistant's service account reads only the marts or semantic layer, never `trial_ecommerce`. BigQuery policy tags on PII columns are a backstop.
- **Aggregate only, with minimum group sizes.** The semantic layer returns aggregates and suppresses any group below a threshold (say, fewer than 5 customers), so "revenue from the one customer in Wales who bought Electronics" can't identify a person.
- **Redact before the prompt.** Pass every user question through a redaction step, such as Google Cloud Sensitive Data Protection or a pattern filter, before it leaves our environment. People will paste emails or names ("what has jane@… spent?"). These are masked and the request is refused rather than sent.
- **Choose the provider contract.** Require a data processing agreement, zero data retention, no training on our data, and EU processing.
- **Log for audit.** Store each question, structured request and answer in our own BigQuery dataset, with a retention policy.

**Client approval before go-live:**
1. A data protection impact assessment (DPIA) signed off by the client's DPO.
2. The Head of Commercial signs off the metric definitions, including the exclusion of unconfirmed orders and the treatment of `unknown` customers.
3. A security review of the service account, network path and logging.
4. A two-to-four-week pilot with a named group of users before wider rollout.

## 3. Evaluation Approach

**A minimal evaluation set** of about 50 questions, written with the Commercial team and versioned in the repository:
- **30 in scope**, with known answers taken from the dbt models. For example, "Which category has the lowest margin %?" has the answer Electronics, 19.7%. "Recognised revenue in the last 90 days" has the answer £1,001,328.
- **10 that need clarifying**: an unclear period, "customers" vs. "orders", region of the customer vs. region of the order.
- **10 out of scope**: requests for personal data, forecasts, causal "why" questions the data can't answer, and questions about data we don't hold (marketing spend, returns).

**What to measure:**
- **Factuality:** does the returned figure match the expected answer within a small tolerance? Because answers come from the semantic layer, this can be checked automatically. Target: 100% on in-scope questions where the right metric was chosen.
- **Relevance:** did it choose the right metric, dimensions and time window? Scored automatically against the expected request, with a human reviewing anything that differs.
- **Refusal rate on out-of-scope questions:** target 100% for personal-data requests and at least 90% overall. Also track **false refusals** on in-scope questions, because an assistant that refuses too often won't get used.

**After launch:**
- Re-run the evaluation set automatically whenever dbt models or metric definitions change, alongside `dbt build`.
- Review a weekly sample of real questions, plus everything flagged with a thumbs-down button.
- Alert when the assistant answers using data that failed its dbt tests. If tests fail or data is stale, the assistant should say so rather than answer confidently.

## 4. For the Head of Commercial

**What it can and can't do.** The assistant can answer questions about recognised revenue, order volume, product margin and repeat-customer revenue, sliced by week, month, channel, region and category, using the same definitions as your reports. It doesn't count cancelled, refunded or unconfirmed orders as revenue (about £516k of order value sits there in the current data). Margin covers product cost only, with no shipping, discounts or returns. Orders without a customer (roughly 1–4% of monthly revenue) are counted in revenue but can't be classed as new or repeat. It won't provide personal customer details, forecasts, or explanations of *why* something happened. It will tell you when a question falls outside what it knows.

**If an answer looks wrong.** Every answer shows the definition and filters it used, so check those first: most surprises turn out to be a different time window or a different meaning of "region". Then compare with the matching standard report. Repeat-customer share is a known example: it looks low in late 2025 only because our data starts in October. If it still doesn't add up, use the feedback button or contact the data team before using the figure in board papers or decisions. Every flag is reviewed, and confirmed issues become new test questions, so the same mistake can't quietly happen twice.
