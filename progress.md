# Progress

Newest session first. Each session: Done, Decisions (with a one-line why), Learned, Next.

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
