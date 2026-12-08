# Senior Analytics Consultant Trial Project: Submission

This submission follows the four-section reflection structure in Part 3 of the trial brief. The [detailed AI workflow log](docs/ai_workflow_log.md) contains the supporting prompts, modelling decisions, validation results and time breakdown. The client-facing advisory is in [docs/ai_advisory.md](docs/ai_advisory.md).

## AI Tools Used

### BigQuery console
**BigQuery console Querying (manual):** Used by me directly—without AI assistance—for initial table profiling (row counts, schemas, and distinct values) before bringing those findings to Claude Code.

### Claude Code (Claude Opus 5.5) 
In the terminal, connected to my repository and to BigQuery through my own `gcloud` login. Used across all three parts:
**Part 1:** read-only BigQuery profiling and data quality checks, drafting the dbt staging, intermediate and mart models, YAML descriptions and tests, and running `dbt debug`, `dbt compile` and `dbt build`.
**Part 2:** drafting the advisory document, then checking every figure in it against the dbt models.
**Part 3:** keeping the [workflow log](docs/ai_workflow_log.md), proofreading, and git work (commits, pull requests, merges).


## What AI Generated vs What I Changed

### Part 1: Analytics Engineering
- **AI Proposed:** Extra data quality checks, risk/ambiguity questions, dbt staging, intermediate and mart models (`fct_orders`, `fct_order_items`, and the three reporting models), generic/singular tests, and options for handling edge cases—including whether to keep or exclude 252 orphaned order items (£53,366) whose orders do not exist.
- **What I checked:** I paused before builds to inspect status tests and intermediate SQL (confirming how the 113 NULL-status orders behave since `accepted_values` ignores NULLs by design), verified how `fct_order_items` joins to both products and orders to prevent category-margin double counting, and checked the intermediate reconciliation before building marts.
- **What I changed/retained:** I retained the clean staging/intermediate/mart structure and join design, and steered/decided key rules: excluding orphaned order items from marts with a warn-level `relationships` test and documented 2.1% gap rather than silent exclusion or hard build failure; requiring an exact reconciliation check (£2,497,364.46 − £53,365.82 = £2,443,998.64 across 6,000 orders with £0.00 variance) before building marts; specifying singular tests including `total_price = quantity × unit_price` and weekly report reconciliation to `fct_orders`; and setting order-level channel/region, `completed`/`shipped` revenue recognition, and canonical email deduplication.

See [Part 1 workflow and validation](docs/ai_workflow_log.md#part-1-data-modelling-dbt-on-bigquery) for the detailed evidence.

### Part 2: Advisory Document
- **AI Proposed:** A draft advisory memo (~1,196 words total, ~1,160 in the body) recommending a governed semantic/metrics layer with structured query generation, supporting RAG for definitions, ruling out fine-tuning, and outlining PII boundaries, redaction, minimum group sizes, pre-go-live approvals, a ~50-question evaluation set, and closing guidance for the Head of Commercial—along with Claude's own figure/example self-corrections (`1.4–3.6%` unknown-customer revenue share and replacing the flawed `"last quarter"` example).
- **What I checked:** I set the brief upfront (three architecture options, ruling one out, 800–1,200 word limit, and real findings including PII, `unknown` customers, and `is_recognised` caveats), read the full draft, checked word count after edits, and verified that governance and evaluation guidance aligned with our warehouse caveats (such as ~£516k in unrecognised/unconfirmed order value).
- **What I changed/retained:** I retained the semantic-layer + structured-request architecture, ruling out fine-tuning, and the core governance and evaluation structure, while removing the `"Status: Draft for review"` label, adding my name (`Robin Dublon`) and date (`2026-12-07`), approving removal of internal trial references like `"Part 1"` during proofreading, fixing header formatting for GitHub, and logging Claude's self-corrections as AI catches rather than my own.

### Part 3: AI Reflections
- **AI Proposed:** Draft reflection wording and time estimates reconstructed from git timestamps, initially written directly into the submission file and summarised across prompts.
- **What I checked:** I reviewed how reflection drafts were placed in the file, checked git timestamps against actual effort (which missed earlier setup and time spent writing the detailed Part 1 prompt), and reviewed how prompts and session steps were logged.
- **What I changed/retained:** I rejected unreviewed AI-written reflection text in the submission file, asked for drafts to be shown in chat first, rewrote *"One Thing That Surprised Me"* in my own words, replaced the timestamp-derived estimates with my own candid time breakdown (acknowledging that Block 1 overran), and required prompts to be quoted in full rather than summarised.

## What I Would Do Differently With More Time

### Part 1: Analytics engineering build
I would investigate the 422 stale `processing` orders with the client, since recognised revenue is understated if they were actually fulfilled. I would also get order history from before October 2025, so the early repeat share isn't distorted by where the data starts, and add product cost history (a dbt snapshot) so margin uses the cost at the time of sale. I would add `dim_customers` and `dim_products` as planned, fill in zeros on the Q1 grid, model `raw_events` to check purchases against orders, and add freshness checks, CI and semantic-layer metric definitions. On time: setup and profiling took about 2h 50m against 45 minutes planned. The brief invites candidates to email so the clock can be paused for infrastructure problems, and I should have done that during the `.venv` problems instead of absorbing the time.

### Part 2: Responsible AI document
I would build a small prototype of the evaluation set, about 10 questions run against the real marts, to test metric routing, clarifying questions and refusals instead of only describing them. I would also apply my own advice to the AI agent that built this project. With real data, Claude Code would work through a least-privilege service account rather than my Owner login, with a query cost limit. Customer names would be dropped and emails hashed or excluded, recognising that hashed emails remain pseudonymised personal data under UK GDPR, with agent access restricted to approved aggregated outputs. The repository would be private, merges would need my review, and unused connected tools would be disabled.

See [time breakdown](docs/ai_workflow_log.md#time-breakdown) for breakdown of time utilised and planning.

## One Thing That Surprised Me

How well the AI checked my own work, not just its own. Before writing any SQL, it ran checks my profiling hadn't covered. It found 252 order items worth £53,366 with no matching order, and it corrected two of my own readings: the "blank" order statuses were actually NULL, and the "blank region" customer rows I reported don't exist (the 21 blanks were in `acquisition_channel`). It also flagged, without being asked, how heavily the dataset's start date distorts the retention curve. Repeat-customer revenue share rises from 15.6% in October to 85.4% in March, which reads like steady retention gains, but largely reflects order history beginning on 08-10-2025, so earlier buyers are classed as "new" on their first recorded order. That shaped Part 2: an accurate number can still mislead decision-makers if it appears without its caveats.
