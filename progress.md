# Progress

Newest session first. Each session: Done, Decisions (with a one-line why), Learned, Next, Waiting on Shan.

---

## 2026-12-20: Claim header staging model
**Done**
- Committed and pushed the README status and roadmap update and the progress catch-up (`49740bb`). Added Q83 (half-open intervals) to the question bank.
- Built `stg_claims` (998,403 rows); 19 tests pass. Seven of 18 staging models built.

**Decisions**
- One row per claim; diagnoses kept wide in staging, unpivoted in marts. *Why:* staging keeps the source grain; marts make "any diagnosis" questions easy.
- Self-pay is an empty primary insurer on claims but `NO_INSURANCE` on encounters; marts map both to self-pay. *Why:* consistent payer mix across tables.
- Dropped the constant department columns. *Why:* no information.

**Learned**
- Coordination of benefits: primary insurer, then secondary, then patient. BILLED = open accounts receivable (A/R), CLOSED = settled. 1,041 claims sit open back to 1943: aged A/R a real team would write off.
- Effective-dated joins use half-open intervals (start included, end excluded); BETWEEN double-matches visits on a coverage switch.

**Next**
1. `stg_claims_transactions` design review (full session): charges, payments, transfers; decide whether to simulate adjustments and denials.

**Waiting on Shan:** Go-ahead to commit `stg_claims`, then a full session for claims transactions.

---

## 2026-12-19: Payer work pushed, how the tables fit together
**Done**
- Committed and pushed the payer models (`d4aafa9`) and the unpushed providers/organizations commit (`71c3823`).
- Walked through all six staging models by following one patient: patient → coverage periods → visits → provider and organization → payer, then previewed the raw billing and clinical tables that hang off one visit (2 claims, 40 claim transactions, 6 procedures, 6 observations, 1 medication).

**Decisions**
- None new.

**Learned**
- One $113.77 charge became five transaction rows: charge, insurer payment ($91.02, 80%), transfer out and in of the $22.75 balance to the patient, then the patient's payment. That is the revenue cycle `stg_claims_transactions` will have to model.

**Next**
1. Design review of `stg_claims` and `stg_claims_transactions` (in depth; decide whether to simulate adjustments and denials).
2. Then `stg_observations`, and the conditions/procedures/medications group.

**Waiting on Shan:** Go-ahead to start the `stg_claims` design review.

---

## 2026-12-17: Payers and insurance coverage
**Done**
- Built `stg_payers` (10 rows) and `stg_payer_transitions` (394,095 rows). Added `dbt_utils` 1.4.2, the first package dependency. 17 checks pass; one warning reports 31 zero-length periods, as expected.
- Added interview questions 80–82 (history and time) to the Obsidian question bank.

**Decisions**
- Self-pay (`NO_INSURANCE`) stays a payer in both payer mix and payment comparisons. *Why:* the business wants to compare what self-pay patients pay with what insurers pay.
- No dbt snapshot for coverage; marts collapse yearly rows into spans with gaps-and-islands. *Why:* the source already carries start and end dates, so history isn't lost.
- Key is patient + coverage start + primary payer; zero-length rows kept and flagged. *Why:* the two-column key had 31 duplicates, all generator artifacts.

**Learned**
- The 16 overlaps and 15 gaps were the same 31 zero-length Medicare/Medicaid rows. Looking at rows before writing a rule avoided logic for a problem that didn't exist.
- Visits that fall in coverage gaps are billed as NO_INSURANCE, confirming "gap = uninsured".

**Next**
1. Commit and push the payer work.

**Waiting on Shan:** Nothing (done on 2026-12-19).

---

## 2026-12-16: Providers and organizations; interview question bank
**Done**
- Built `stg_providers` and `stg_organizations` (1,136 rows each), plus relationship tests from encounters to both. 24 checks pass.
- Walked through every folder of the dbt project (models, tests, macros, seeds, snapshots, analyses, target).
- Created the Obsidian interview question bank section for this project (Q56–79).

**Decisions**
- Drop Synthea's pre-computed counters (provider encounters/procedures, organization revenue/utilization). *Why:* they're wrong almost everywhere, and the agent would use a column called `revenue`.
- Keep the numeric suffixes in synthetic names. *Why:* stripping them could produce a real person's name in a public demo, and staging fixes formats, not values.
- No NPI column. *Why:* Synthea has none, and a made-up NPI could match a real provider in the public registry.

**Learned**
- Provider identity isn't PHI, but provider performance is HR-sensitive, so it's a role-based access question for later.
- Organization names aren't unique (1,053 names across 1,136 sites): group by ID.

**Next**
1. Payers and coverage.

**Waiting on Shan:** Nothing (done on 2026-12-17).

---

## 2026-12-13: Encounters and where money figures come from
**Done**
- Built `stg_encounters` (573,725 rows), with the first relationship test (every visit's patient exists). 12 checks pass.

**Decisions**
- Money figures come only from the claims tables; the encounter cost columns are renamed as charges and labeled non-authoritative. *Why:* they're a summary and sometimes disagree with the claim lines ($388.12 vs $269.36 in one sample).
- Timestamps stay UTC in staging; marts convert to local time with a named zone (`America/Chicago`) from a seed. *Why:* a fixed offset is wrong half the year, and staging stays faithful to the source.

**Learned**
- Net revenue is an accrual estimate (charges minus contractual adjustments, expected denials and bad debt), trued up as remittances arrive. A denial is a status, not a loss.
- Synthea has no adjustments or denials: total payments equal total charges.

**Next**
1. Providers and organizations.

**Waiting on Shan:** Nothing (done on 2026-12-16).

---

## 2026-12-12: dbt explained, PHI design, first staging model
**Done**
- Worked through what dbt is: a build tool for SQL that compiles SELECTs into views and tables in dependency order and runs tests. Data never flows through dbt.
- Mapped a typical stored-procedure warehouse onto dbt layers, and a one-table-at-a-time migration path.
- Built `stg_patients` (view, 11,077 rows) with the `blank_to_null` macro; all 9 tests pass.

**Decisions**
- PHI separation (option C): staging keeps all columns; marts split into de-identified `dim_patient` and restricted `dim_patient_pii`; the agent's role is limited by grants. *Why:* grants are the real boundary, and aggregate questions need a key, not identity.
- Staging keeps data-quality exceptions (33 procedures after death); a warn test and a mart flag surface them. *Why:* those rows are evidence, and some post-death events are legitimate.
- Patient IDs in marts become a token (salted hash or crosswalk, to be decided at marts). *Why:* a raw MRN-like ID is a HIPAA identifier.

**Learned**
- Birth date + ZIP + gender re-identifies most people, so removing names isn't enough. Coarsen quasi-identifiers.
- Aggregates can leak too: plan for small-cell suppression (CMS suppresses 1–10).
- In dbt, a type change is absorbed in one staging model, but a new column you want downstream still goes in each layer; lineage shows where.
- Full refresh discards history; dbt snapshots (SCD Type 2) fix that.

**Next**
1. Review the `stg_patients` pattern, then generate the remaining 17 staging models from it.
2. Add `code_system` to coded tables and a warn-level test for procedures after death.

---

## 2026-12-10: Resumed with Claude Code
**Done**
- Confirmed that earlier sessions were guided chat in claude.ai, not Claude Code. This is the first Claude Code session in the repo.
- Added `CLAUDE.md` (project context plus a "design mentor" working style), `progress.md` and `changes.md`.
- Added eight interview topics to `CLAUDE.md` for Claude to bring in as the work reaches them: SCDs, incremental loads, semantic layer, eval methodology, PHI access control, testing/CI, leadership stories, practice drills.
- Committed and pushed the May–June data-quality SQL and docs (`180da05`, `c701281`).

**Decisions**
- Claude Code acts as a design mentor first and coder second: it asks for Shan's choice at design forks, pushes back, and frames decisions for interviews. *Why:* the goal is interview readiness, and owning the design matters more than typing the code.
- `changes.md` tracks *what* changed in the repo, `progress.md` tracks *sessions*, and `docs/decisions-log.md` tracks *why*. *Why:* each answers a different question, so none of them gets buried.

**Learned**
- About two weeks of May–June work had never been committed: data-quality SQL, the multi-role-provider and code-system decisions, the code-systems concept notes, and a Postgres recovery runbook.

**Next**
1. Design review of `stg_patients`: grain, key, types, `code_system`, tests. Then write it.
2. Generate the remaining 17 staging models from that pattern.

---

## 2026-05-19 to 2026-06-01: Data exploration and marts design (reconstructed from docs)
**Done**
- Data-quality exploration in DBeaver (`dataQualityChecks/dataQualityChecks.sql`).
- Marts design decided on paper. No models written yet.

**Decisions**
- Three fact tables split by grain: `fct_encounter`, `fct_claim_line`, `fct_observation`. *Why:* claim lines (~16.5 per encounter) and observations (~22.9 per encounter) are too dense to share one grain.
- Provider roles as named FKs (billing, referring, supervising) on `fct_claim_line`. *Why:* the LLM writes cleaner SQL against named columns than against a bridge table filtered by role.
- An explicit `code_system` column in every staging model. *Why:* removes ambiguity for the LLM and for downstream models.

**Learned**
- Synthea has no CPT codes, so revenue-cycle and wRVU (work relative value unit) analytics would need a SNOMED→CPT crosswalk.
- Code sets are small (about 300–400 codes per domain), small enough to put in a prompt without retrieval.

---

## 2026-04-28 to 2026-05-10: Pipeline and dbt scaffold (reconstructed from docs)
**Done**
- Generated 10k Synthea patients and loaded them into Postgres (`synthea_raw`, 18 tables, 7.5 GB).
- Scaffolded the dbt project, declared 18 sources, and published the repo and README.

**Decisions**
- Postgres, Synthea, dbt, views/tables split, secrets in env vars. See `docs/decisions-log.md`.

**Next (as planned then)**
- First staging model `stg_patients`, then switch to Claude Code for the rest.
