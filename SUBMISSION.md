# Senior Analytics Consultant Trial Project: Submission

## AI Tools Used

### BigQuery console
**BigQuery console Querying (manual):** Used by me directly—without AI assistance—for initial table profiling (row counts, schemas, and distinct values) before bringing those findings to Claude Code.

### Claude Code (Claude Opus 5.5) 
In the terminal, connected to my repository and to BigQuery through my own `gcloud` login. Used across all three parts:
**Part 1:** read-only BigQuery profiling and data quality checks, drafting the dbt staging, intermediate and mart models, YAML descriptions and tests, and running `dbt debug`, `dbt compile` and `dbt build`.
**Part 2:** drafting the advisory document, then checking every figure in it against the dbt models.
**Part 3:** keeping the workflow log in this file, proofreading, and git work (commits, pull requests, merges).


## What AI Generated vs What I Changed

### Part 1: Analytics Engineering
1. **Orders that don't match anything.** Claude found 252 order items (£53,366 worth) whose orders don't exist, and during this process asked what to do with them. I chose for them to be excluded from every mart so revenue reconciles to orders, keeping them visible as they flag a warning on a relationships test. The gap of 2.1% was documented, and a silent exclusion would have been invisible to the client, with a hard failure having been a block to every build.
2. **NULL order status.** The build was stopped to review the status tests and the intermediate SQL. Then I confirmed how the NULL-status orders flow through (113 of them), because by design `accepted_values` lets NULLs through. They showed as `unconfirmed`, and any *new* status value would fail the `not_null` test on `order_status_group` instead of being silently grouped.
3. **The reconciliation gate.** Before marts were built, I set an expected figure myself (£2,497,364.46 − £53,365.82 = £2,443,998.64 across 6,000 orders) and asked for an exact match. It matched with a £0.00 difference, which proved the item-to-order join didn't fan out or lose any items.
4. **Testing.** I tasked that `fct_order_items` should join items to products and orders, so there wasn't a double count for category margin. I asked for further singular tests beyond the usual ones, two of which I named (total_price = quantity × unit_price, and the weekly report reconciling to fct_orders`), these were built alongside 4 others.
5. **Definitions Input.** Channel and region come from the order, not the customer (there are differences on 4,861 orders). Only `completed` and `shipped` orders count as revenue. Duplicate customers are merged with a fixed rule, so repeat buyers aren't split across duplicate IDs.

### Part 2: Advisory Document
1. **Set the brief before drafting.** I fixed the three architecture options, the requirement to rule one out, the 800–1,200 word limit, and the project findings it had to use (PII, `unknown` customers, the `is_recognised` caveat). This stopped the draft from being a generic RAG explainer.
2. **Reviewed and edited before approval.** I read the full text before merging, removed the draft status label, and added authorship. In a final proofread I approved removing references to trial parts ("Part 1"), because a client's Head of Data wouldn't know what they mean. I also fixed the header so it displays properly on GitHub, and checked the word count after every change (final: 1,196).
3. **AI self-correction, recorded as such.** Claude's own check of the figures caught two errors in its draft: a wrong range for unknown-customer revenue (2–3%, actually 1.4–3.6%) and a wrong "last quarter" example. I logged these as AI catches rather than claiming them.

### Part 3: AI Reflections
1. **Rejected AI-written reflection text.** Claude first put draft reflection wording straight into this file. I had it removed, and asked for drafts to be shown in the chat only, so that everything here is text I've reviewed or written. I rewrote "One Thing That Surprised Me" in my own words.
2. **Overrode the AI's time estimates.** Claude reconstructed times from git timestamps, which missed both my setup on earlier days and the time spent writing the detailed Part 1 prompt. I replaced them with my own estimates, which show that block 1 overran. I would rather report that than understate it.
3. **Extended the log.** I asked for every prompt to be quoted in full rather than summarised, so a reviewer can see exactly what I asked for at each step.

## What I Would Do Differently With More Time

### Part 1: Analytics engineering build
I would investigate the 422 stale `processing` orders with the client, since recognised revenue is understated if they were actually fulfilled. I would also get order history from before October 2025, so the early repeat share isn't distorted by where the data starts, and add product cost history (a dbt snapshot) so margin uses the cost at the time of sale. I would add `dim_customers` and `dim_products` as planned, fill in zeros on the Q1 grid, model `raw_events` to check purchases against orders, and add freshness checks, CI and semantic-layer metric definitions. On time: setup and profiling took about 2h 50m against 45 minutes planned. The brief invites candidates to email so the clock can be paused for infrastructure problems, and I should have done that during the `.venv` problems instead of absorbing the time.

### Part 2: Responsible AI document
I would build a small prototype of the evaluation set, about 10 questions run against the real marts, to test metric routing, clarifying questions and refusals instead of only describing them. I would also apply my own advice to the AI agent that built this project. With real data, Claude Code would work through a least-privilege service account rather than my Owner login, with a query cost limit. Emails would be hashed and names dropped in staging, so the agent never sees row-level PII. The repository would be private, merges would need my review, and unused connected tools would be disabled.

## One Thing That Surprised Me

How well the AI checked my own work, not just its own. Before writing any SQL, it ran checks my profiling hadn't covered. It found 252 order items worth £53,366 with no matching order, and it corrected two of my own readings: the "blank" order statuses were actually NULL, and the "blank region" customer rows I reported don't exist (the 21 blanks were in `acquisition_channel`). It also flagged, without being asked, how heavily the dataset's start date distorts the retention curve. Repeat-customer revenue share rises from 15.6% in October to 85.4% in March, which reads like steady retention gains, but largely reflects order history beginning on 08-10-2025, so earlier buyers are classed as "new" on their first recorded order. That shaped Part 2: an accurate number can still mislead decision-makers if it appears without its caveats.
