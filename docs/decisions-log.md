# Decisions Log

*A log of significant decisions made during this project. The point of this doc is so future-you (or a future Claude session) doesn't re-litigate decisions that have already been made — and so when someone in an interview asks "why did you choose Postgres for this?" you have the answer ready, with the alternatives you considered.*

Each decision is dated by approximate session, not exact timestamp. Decisions are listed roughly chronologically so you can read this top-to-bottom for the project's architectural narrative.

---

## Postgres over DuckDB for the warehouse

**Date**: Project kickoff, late April 2026.

**Alternatives considered**: DuckDB (single-process embedded analytics database), SQLite, MySQL, Snowflake free tier.

**Reasoning**: One of the things this project explicitly demonstrates is concurrent-user handling — query queueing, timeouts, row caps, audit logging across sessions. DuckDB is single-process by design and cannot host a multi-user concurrent workload. SQLite has the same problem. Snowflake free tier would work but adds cloud-account complexity and cost concerns for a personal project. Postgres is the closest match to what most healthcare warehouses actually look like in production (Postgres, SQL Server, Snowflake — SQL Server is most common in the industry). Running it locally on the M1 means free, fast, and offline-capable.

**Reversibility**: Moderate. Switching to a different SQL database would require swapping the dbt adapter (`dbt-postgres` → `dbt-snowflake` or similar), translating any Postgres-specific functions, and re-running the data load. A few hours of work, not days.

---

## Synthea over real CMS data for the dataset

**Date**: Project kickoff, late April 2026.

**Alternatives considered**: CMS public physician performance data, MIMIC-III/IV (requires credentialing), Kaggle healthcare datasets, generating fake data with Faker/Mockaroo.

**Reasoning**: Synthea produces EHR-shaped CSVs — patients, encounters, conditions, procedures, observations, medications, claims, claim line items, providers, payers — using realistic disease modules and clinical guidelines. This is the right shape for the project. CMS public data is more aggregate and less clinically rich; you can't ask "which patients have diabetes and hypertension and were prescribed metformin." MIMIC requires credentialing and a research-use license — overkill for a portfolio project. Kaggle datasets are mostly toy. Faker would have required hand-designing the schema and clinical relationships, defeating the purpose.

Trade-off accepted: Synthea simplifies real-world complexity. Most consequentially, encounters in real EHRs can have multiple provider roles (ordering, rendering, attending) with different business rules; Synthea collapses to a single `provider` per encounter. The README will call this out, and a marts model that simulates multi-provider semantics may be added later.

**Reversibility**: Easy at the data layer (regenerate with different params) but painful at the modeling layer (every staging and mart model is shaped to Synthea's column names). Switching datasets late would mean rewriting staging models. Don't switch.

---

## Generation parameters: seed 12345, 10K patients, Houston TX

**Date**: Project kickoff, late April 2026.

**Alternatives considered**: Larger patient counts (50K, 100K), no fixed seed (different data each run), other geographies.

**Reasoning**: 10K patients produces 9.5M `claims_transactions`, 6.9M `observations`, 1.6M `procedures` — large enough to demonstrate real query performance characteristics, small enough to load in <2 minutes and keep the warehouse at 7.5 GB on disk. Larger runs add load time without changing the architecture being demonstrated. Fixed seed (12345) is critical for reproducibility — the README documents the exact regeneration command, so anyone cloning the repo gets byte-identical data. Houston TX matches the personal context (and Synthea's geographic modeling handles it well — finite provider pool feels realistic).

**Reversibility**: Trivial. Regenerate at any time with different params. Worth doing later as a stress test (regenerate at 100K patients) to validate the materialization tradeoffs at higher scale.

---

## dbt over hand-written SQL/Python for the transformation layer

**Date**: Project kickoff, late April 2026.

**Alternatives considered**: Plain SQL scripts run sequentially, Python ETL with pandas/SQLAlchemy, stored procedures, an ELT-style "everything in one giant view," SQLMesh.

**Reasoning**: dbt is the de-facto industry standard for SQL transformation in 2026 and appears on most healthcare BI manager job descriptions. The project explicitly tries to make the eventual text-to-SQL agent work against clean, tested, documented marts — dbt produces all three for free (declarative tests in YAML, auto-generated docs site with lineage graph, dependency-managed builds). Hand-written SQL scripts would require building dependency management, testing, and documentation infrastructure from scratch. Python ETL is the wrong abstraction (the work is fundamentally SQL, not row-by-row Python). SQLMesh is newer and less battle-tested; mentioning dbt in interviews is a known signal.

A secondary consideration: the previous public GitHub had a dbt skeleton with placeholder text and no real models, which was a credibility gap visible to recruiters. Building an end-to-end dbt project closes that gap.

**Reversibility**: Hard. The whole project structure assumes dbt — switching would mean rewriting all model files, removing dbt config, and rebuilding the dependency-resolution and testing infrastructure manually. Don't switch.

---

## Staging materialization: views; Marts materialization: tables

**Date**: dbt scaffold session, May 2026.

**Alternatives considered**: All views, all tables, incremental for everything.

**Reasoning**: Standard dbt convention because it matches the actual cost characteristics. Staging models are thin (renames + casts only), so views are cheap to read — Postgres pushes filters through the view to the base table and uses base-table indexes. Marts contain joins and aggregations, which would re-execute on every query if materialized as views. Tables let those joins run once during `dbt run` and serve queries fast thereafter. Configured at the folder level in `dbt_project.yml`, overridable per-model with `{{ config(materialized='table') }}` if a specific staging model needs heavier transforms.

**Reversibility**: Trivial. Change a line in `dbt_project.yml` or a per-model config and re-run.

---

## Schema names: `synthea`, `synthea_staging`, `synthea_marts` (clean compound names)

**Date**: dbt scaffold session, May 2026.

**Alternatives considered**: Default dbt-init behavior (`synthea_marts_staging` and `synthea_marts_marts` with the suffix system), single schema for everything (`synthea_dbt`), no suffixes (drop `+schema:` entirely).

**Reasoning**: dbt's `+schema:` config in `dbt_project.yml` *appends* the value to the profile's base schema. With base schema set to `synthea_marts` (the dbt-init default) and `+schema: staging`, the actual schema becomes `synthea_marts_staging` — awkward, hard to read in DBeaver. Changing the base schema in `profiles.yml` to just `synthea` produces clean compound names. Took 30 seconds and avoids seeing ugly names every time we query.

**Reversibility**: Trivial. Change `schema:` in `~/.dbt/profiles.yml` and the suffixes in `dbt_project.yml`. dbt would build new schemas on next run; old ones could be dropped manually.

---

## LLM strategy: hosted API first, local Ollama (Qwen 2.5 Coder, Llama 3.3) eventually

**Date**: Architecture planning, late April 2026.

**Alternatives considered**: Local-only from the start, hosted-only end-to-end, multiple hosted providers (Anthropic, OpenAI, Bedrock).

**Reasoning**: Iteration speed matters early — hosted APIs have no setup cost and the highest accuracy out of the box. Build the eval harness against a hosted model first, get to a measurable accuracy baseline, then swap in local models and measure the accuracy delta. For real healthcare deployment, local-or-private-cloud inference is often required (HIPAA, BAA constraints, data residency), so the local LLM story isn't academic — it's the production-realism part of the portfolio narrative. The specific local models (Qwen 2.5 Coder for SQL, Llama 3.3 for general reasoning) are the current state-of-the-art for the M1 / 64 GB hardware target.

**Reversibility**: Easy. The agent's architecture separates the LLM call from everything else — swapping providers is a config change. The eval harness is what makes the swap measurable.

---

## Build at "scale to 50 concurrent users" architecture from day one

**Date**: Architecture planning, late April 2026.

**Alternatives considered**: Demo-first architecture (single-user, bolt on production concerns later), build only what's needed for the current single user.

**Reasoning**: The interesting parts of this project are exactly the things you'd need for 50 users — real auth, query queueing and timeouts, row caps, parsed-SQL validation, separation of metadata from inference layer, audit logging. Building a single-user demo first means doing all of that work later, and "later" usually means "never" for portfolio projects. The harder version of the architecture is what teaches you something. The demo version doesn't.

It's also the version that's defensible in interviews. Saying "I built this with auth and audit logging from day one because that's how production systems are built" reads better than "I built a demo and was planning to add those things."

**Reversibility**: Easy — strip out auth and queueing if you wanted a simpler demo. But there's no reason to.

---

## Auth, audit logging, and query guardrails from day one

**Date**: Architecture planning, late April 2026.

**Alternatives considered**: Add later when needed, no audit (just live execution), permissive guardrails.

**Reasoning**: All three are expensive to bolt on later. Auth means the user identity is in scope from the start, which affects how every other component is structured. Audit logging means every prompt, generated SQL, error code, and result count goes into a Postgres table — and that table doubles as the source of evaluation data later (every real prompt becomes a candidate test case). Guardrails mean SQL is parsed with `sqlparse` to enforce read-only, validated against an allowlist of objects, and capped at a row limit + 30-second timeout; without these, a typo from a user can crash production or pull a billion-row table. The cost of building these in early is small; the cost of retrofitting is high.

**Reversibility**: Hard once data flows have been built. Easy at the start. Hence "from day one."

---

## Manual scaffolding now, Claude Code for bulk work later

**Date**: dbt scaffold session, May 2026.

**Alternatives considered**: All Claude Code (delegate everything), all manual (avoid AI for legitimacy reasons).

**Reasoning**: Manual work is how you build muscle memory for a tool you don't know yet — every command typed and file edited reinforces what dbt actually does. Claude Code abstracts that learning. So for the first dbt model and first mart, manual is correct. Once the work becomes mechanical (write 17 more staging models following the same pattern, add YAML tests to every primary key), Claude Code is dramatically faster and there's nothing left to learn from typing it out by hand.

A meta-consideration: being deliberate about *when* to use AI agents versus when to do work yourself is itself a senior-engineering skill. The blog write-up will mention this — "I use AI coding agents thoughtfully" reads as more credible than "I use AI for everything" or "I avoid AI to prove I'm legitimate." Both extremes look junior.

**Reversibility**: Trivial — flip back and forth as needed.

---

## Secrets handling: env var via `~/.zshrc`, not plaintext in `profiles.yml`

**Date**: dbt scaffold session, May 2026.

**Alternatives considered**: Plaintext in `profiles.yml` (dbt-init default), `direnv` for project-scoped vars, a secrets manager (1Password CLI, Vault).

**Reasoning**: `profiles.yml` is a real file on disk that backup tools (Time Machine), sync tools (Dropbox/iCloud), and screen-shares can pick up. Even though it lives outside the repo at `~/.dbt/`, putting plaintext credentials in any file invites accidental exposure. Env vars via `~/.zshrc` are slightly less leaky — anyone with shell access can `echo $SYNTHEA_DB_PASSWORD`, but the surface area is smaller than a file backed up by three different tools.

`direnv` would be cleaner for project-scoped vars (auto-loads `.envrc` when you `cd` into the project directory) but adds a tool to install and manage. Not worth it for one variable. A real secrets manager is overkill for a local dev setup.

This decision applies to local dev only — production deployment will use a real secrets manager (AWS Secrets Manager, GCP Secret Manager, or whatever the deployment target uses).

**Reversibility**: Trivial.

---

## Postgres password rotation after paste-in-chat exposure

**Date**: dbt scaffold session, May 2026.

**Alternatives considered**: Leave it (low risk on localhost), full key rotation (overkill).

**Reasoning**: The password got pasted into a Claude conversation. Localhost-only Postgres has near-zero blast radius (the listener is bound to localhost, not exposed externally), but the discipline of rotating any exposed credential is a good habit. Generated a new password with `openssl rand -base64 24`, updated via `ALTER USER`, updated `.env` and `~/.zshrc`. Total cost: 5 minutes.

A separate (now-stopped) MySQL RDS instance also had its password exposed in the same paste — the instance was already shut down so the risk was zero, but the dead `dbt_mysql_project` block was removed from `~/.dbt/profiles.yml` to clean up.

**Reversibility**: Trivial.

---

## Public GitHub repo from day one (vs. private until polished)

**Date**: dbt scaffold session, May 2026.

**Alternatives considered**: Private until "ready" (some indeterminate future polish point), public from day one with honest in-progress framing.

**Reasoning**: Private repos don't show on the GitHub contribution graph in a way that's visible to recruiters. They count for streak purposes but aren't visible to anyone visiting your profile. The "1.5-year credibility gap" flagged in the career research report is partially closed by *commit history showing motion*, not just final code. Showing 8 weeks of consistent commits leading up to a polished v1 looks dramatically different from a single "drop everything" commit.

Public commitment also changes how you work — README gets written more carefully, commit messages get tighter, half-broken stuff doesn't get left lying around. Useful pressure.

The only real argument for private was "I don't want it judged before it's polished." That's addressable with an honest README: "Building in public, current state: dbt scaffold, staging models in progress." Recruiters who care about authentic engineering work respect that more than a polished-but-stale repo.

**Reversibility**: Trivial — flip a setting on github.com.

---

## Documentation strategy: four separate files, regenerated on demand

**Date**: dbt scaffold session, May 2026.

**Alternatives considered**: One mega-doc, no docs (just rely on conversation history), README-only.

**Reasoning**: The four docs serve different purposes and get consulted at different times — `project-state.md` for "where am I?", `command-reference.md` for "what was that command?", `concepts-covered.md` for "wait, what's a materialization again?", `decisions-log.md` for "why did I pick X?". A single mega-doc would bury each. The conversation history isn't reliable across sessions — it gets dropped, summarized, or out of context.

Regenerating the docs on demand (rather than incrementally maintaining them) is more robust — every session ends with a fresh snapshot, and `git diff` between versions is its own form of progress tracking.

**Reversibility**: Trivial. The prompt is reusable; regenerate at natural milestones (every 2–3 sessions, after major phases).

---

## Boundary: company schema details and production environment specifics never go into Claude

**Date**: Throughout, ongoing.

**Alternatives considered**: Share work-context for richer Claude responses, share generic redacted context.

**Reasoning**: This is a personal portfolio project built only on Synthea synthetic data. No employer schema names, table names, business rules or system details go into the project, its docs or Claude conversations.

This protects the employer (no leak of internal architecture), protects the project (the public artifact stays free of any "wait, this is suspiciously close to my actual job" smell), and keeps the boundary clear.

**Reversibility**: N/A — this is a discipline, not a technical choice.

---
## Three fact tables instead of unified fct_operation
**Date:** 2026-05-19

**Decision:** Split by grain into `fct_encounter` (573K), `fct_claim_line` (9.4M),
`fct_observation` (6.8M). Conditions / procedures / medications fold into
fct_encounter as aggregates + bridge tables.

**Why:**
- **Density forces it.** Claim lines avg 16.5/encounter, observations 22.9 —
  5–15× denser than conditions/procedures/meds. No single grain works.
- **The unified-fact pattern doesn't apply.** A single unified fact table earns
  its keep when harmonizing several heterogeneous EMR sources. Synthea is a
  single, already-harmonized source — nothing to unify.
- **OMOP-aligned.** Matches visit_occurrence / cost / measurement split. See
  concepts-covered.md.
- **Better agent routing.** Operational → fct_encounter, RCM → fct_claim_line,
  clinical → fct_observation. Single fct_operation risks wrong-grain aggregations
  (COUNT(*) vs COUNT(DISTINCT encounter_id)).

**Future relevance:** Physician productivity analytics (wRVUs, panel 
  mix) will live in a separate project on the same warehouse. dim_procedure 
  needs to be wRVU-ready (carry CPT code, not just SNOMED) when built.

**Tradeoff:** 5 tables + bridges vs 1, longer schema prompt. Worth it for grain
clarity and RCM defensibility.

---

## Multi-role providers: column-per-role on fct_claim_line
**Date:** 2026-05-25

Synthea claims tables expose three provider roles: billing (providerid), 
referring (referringproviderid), supervising (supervisingproviderid). 
Encounter table is single-provider only.

**Decision:** fct_encounter keeps single provider_id (the attending). 
fct_claim_line gets three named FKs to dim_provider: billing_provider_id, 
referring_provider_id, supervising_provider_id. No bridge table.

**Why:** Role set is finite and stable. LLM-generated SQL is dramatically 
cleaner against named FK columns than against bridge tables with role filters. 
Multi-FK-to-same-dim is standard dimensional design.

**Tradeoff:** Can't easily answer "distinct providers across all roles per 
claim" — accepted, not a common question.

## Implicit code systems made explicit in staging
**Date:** 2026-06-01

Synthea tags `system='SNOMED-CT'` on conditions and procedures, but
medications/observations/immunizations/allergies have no system column —
they use implicit code systems by table convention (RxNorm/LOINC/CVX/SNOMED).

**Decision:** Every staging model adds an explicit `code_system` literal.
SNOMED-CT for conditions/procedures/allergies (already tagged or by convention),
RxNorm for medications, LOINC for observations, CVX for immunizations.

**Why:** Eliminates ambiguity for the LLM and downstream models. Same pattern
real EHRs need when integrating across vendors — making implicit knowledge
explicit at the staging layer is dbt best practice.

## PHI separation: de-identified marts for the agent, identifiers in a restricted schema
**Date:** 2026-12-12

**Decision:** Staging keeps every column, including direct identifiers. Marts split
patients into `dim_patient` (de-identified, agent-facing) and `dim_patient_pii`
(restricted schema). The agent's database role can read only the agent-facing schema.
Quasi-identifiers are coarsened in `dim_patient` (birth year or age band instead of
birth date, county or 3-digit ZIP instead of ZIP, no latitude/longitude). Facts carry a
patient token (salted hash or crosswalk, decided at marts), not the raw patient ID.

**Alternatives considered:** Keep everything and control access later (A); drop
identifiers in staging (B).

**Why:**
- **Grants are the security boundary.** Hiding tables in prompts or BI models changes
  what people see, not what they can query. Defense in depth: grants, a SQL allowlist
  guardrail, and prompt metadata that leaves the restricted tables out.
- **Minimum necessary.** Aggregate questions ("cost per patient by county") need a
  patient key, not identity.
- **Staging stays faithful to the source.** Removing columns is a business decision,
  so it belongs in marts, not staging.
- **Patient lists are out of scope for the agent.** Identifiable extracts go through a
  governed request to the data team.

**Still to build:** small-cell suppression (counts 1–10) in the agent's result layer;
choose between a salted hash and a persisted crosswalk for the token.

**Reversibility:** Easy now, hard once the agent and its eval set depend on the schema.

---

## Staging keeps data-quality exceptions; tests and flags surface them
**Date:** 2026-12-12

**Decision:** Staging doesn't filter rows on business judgment. Example: 33 procedures
dated after the patient's death stay in the data. A warn-level dbt test reports them
on every build, and marts get an `is_post_death_event` flag.

**Why:** Those rows are evidence (a wrong death date, a patient identity mix-up or a
mapping error) and deleting them hides the problem. Some post-death events are
legitimate (death certification, autopsy, billing). A flag lets each analysis choose.

---

## Financial metrics come only from claims; encounter "cost" columns renamed as charges
**Date:** 2026-12-13

**Decision:** Revenue-type metrics (charges, payments, collections) are computed only from
`claims` and `claims_transactions`. In `stg_encounters`, Synthea's `base_encounter_cost`,
`total_claim_cost` and `payer_coverage` are renamed `base_encounter_charge`,
`total_claim_charge` and `payer_covered_amount`, and documented as non-authoritative.

**Why:**
- **One source of truth.** Encounter totals don't always match the sum of CHARGE
  transactions (one sampled encounter: $388.12 vs $269.36). Two sources for one number
  make the agent give two answers to one question.
- **The names were misleading.** Synthea's "cost" is a price, not the cost of delivering
  care. Column names are what the LLM reads; a column called "cost" invites a made-up
  profit calculation. Margin can't be computed from Synthea.

**Tradeoff:** Staging departs from source names, so it's less of a pure 1:1 copy. Accepted
because renames are staging's job and the meaning is documented in YAML.

**Synthea limitation noted:** total payments equal total charges ($1.82B each) and
adjustments are $0: no contractual adjustments, denials or bad debt. Denial and
collection-rate analytics need simulation (decide at marts).

---

## Timestamps: UTC in staging, local time in marts via a named time zone
**Date:** 2026-12-13

**Decision:** Staging keeps source UTC timestamps (`timestamptz`). Marts derive local
timestamps and service dates using a named zone (`America/Chicago`) from a seed mapping
state to time zone.

**Why:** A 9pm Houston visit is 3am the next day in UTC, so "visits per day" would
shift. A named zone handles daylight saving; a fixed offset is wrong half the year.

---

## Providers and organizations: drop source counters, keep synthetic names, no NPI
**Date:** 2026-12-16

**Decisions:**
- **Drop Synthea's pre-computed counters** (`providers.encounters`, `providers.procedures`,
  `organizations.revenue`, `organizations.utilization`) in staging. They contradict the data
  ($0 revenue on an ER with about $67M in charges; provider counts wrong for 1,031 of 1,136).
  Metrics come from the fact tables. Unlike the encounter charges (sometimes off, kept and
  labeled), these are wrong almost everywhere, and a column named `revenue` would get used.
- **Keep Synthea's numeric name suffixes.** They keep names obviously synthetic; stripping
  them could produce a real clinician's name in a public demo. Staging fixes formats, not values.
- **No NPI column.** Synthea has none, and staging doesn't invent columns. Made-up NPIs could
  collide with real ones in the public NPI registry (the same risk as the names).

**Synthea limitations recorded:** every provider is GENERAL PRACTICE; exactly one provider
per organization; organization names aren't unique (group by ID).

---

## Payers and coverage: self-pay as a payer, no snapshot needed, artifacts flagged
**Date:** 2026-12-17

**Decisions:**
- **NO_INSURANCE stays a payer (self-pay)** in payer mix and payment comparisons. "Self-pay
  patients" and "patient payments" (copays, deductibles from insured patients) are defined
  as separate metrics later.
- **No snapshot for coverage.** `payer_transitions` arrives effective-dated (Type 2 shape).
  Marts collapse the yearly renewal rows into continuous spans (gaps-and-islands).
- **Key = patient + coverage start + primary payer**, tested with
  `dbt_utils.unique_combination_of_columns`. First package dependency (`dbt_utils` 1.4.2).
- **Zero-length coverage rows kept and flagged.** All 16 overlaps and 15 gaps were the same
  31 artifacts: a zero-length Medicare/Medicaid row starting the same day as a year of
  NO_INSURANCE. Encounters in those periods were self-pay. Flagged with
  `is_zero_length_period`, reported by a warn-level test, excluded from spans in marts.
- **Payer statistics dropped** (same rule as provider and organization counters).
- **member_id and policyholder_name are PHI**, handled like patient identifiers.

**Why:** Checking the rows first showed the overlaps were an artifact, not job changes, so no
business rule was built around them. The real-world rule if overlaps appear: the newer plan
wins from its start date.

---

## Claim header: one row per claim, diagnoses wide, self-pay mapped in marts
**Date:** 2026-12-20

**Decisions:**
- **Grain is one row per claim; diagnoses stay wide (`diagnosis_1`..`8`) in staging.** Marts
  add one row per claim per diagnosis (`diagnosis_sequence`, `is_principal`), so "any
  diagnosis = X" is one filter. `diagnosis_1` is the principal diagnosis.
- **Primary, secondary and patient columns renamed by party** (`primary_*`, `secondary_*`,
  `patient_*`: status, outstanding balance, last billed date, claim type). BILLED = open
  accounts receivable; CLOSED = settled.
- **Empty primary insurer (114,193 claims) stays empty in staging.** Encounters record
  self-pay as the NO_INSURANCE payer; marts map both to self-pay.
- **`departmentid` / `patientdepartmentid` dropped** ("10" on every row).
- **`referring_provider_id` kept though always empty**, to keep the real-world claim shape
  for the multi-role provider design.

**Why:** Staging keeps the source grain; the reshape belongs in marts. Two tables recording
self-pay differently is the kind of mismatch that makes text-to-SQL answers disagree, so it
gets fixed once, in marts. Noted for marts: 1,041 claims are still BILLED (about $349K owed by
insurers, $166K by patients), spread back to 1943: aged A/R that feeds "days in A/R" metrics.

---

## Decisions deferred (still open)

These haven't been decided yet and are noted in `project-state.md` under "Open questions":

- **Repo name**: `synthea-text-to-sql` vs `healthcare-text-to-sql` vs alternatives.
- **Whether to build a `fct_operation` mart** as a unified fact table across all event types.
- **Whether to include a multi-provider semantics model** in marts to compensate for Synthea's single-provider simplification.
- **When to publish Part 1 of the blog write-up** publicly (current lean: hold until n8n + Claude artifact is also ready).
- **Eventual hosted LLM provider** for v1 of the agent (defer until eval harness exists, pick whichever scores best).

These are tracked here so they don't get lost — but no decision is needed yet.
