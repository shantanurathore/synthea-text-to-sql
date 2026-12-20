# Changes

What changed in the repo, newest first. For *why*, see `docs/decisions-log.md`; for session notes, see `progress.md`.

## 2026-12-20
- `stg_claims` (view, 998,403 rows) with `_stg_claims.yml` (19 tests: keys, relationships to patients, encounters, providers and payers, status and claim-type values). `departmentid`/`patientdepartmentid` dropped.
- `docs/decisions-log.md`: claim header decisions.

## 2026-12-19
- Pushed `71c3823` (providers and organizations) and `d4aafa9` (payers and coverage).
- `progress.md`: added sessions for Dec 13, 16, 17 and 19.
- `README.md`: status updated to December 2026; roadmap rewritten to match the current plan (three fact tables instead of `fct_operation`, semantic layer and CI stage, read-only role and small-count suppression in guardrails).

## 2026-12-17
- `packages.yml` / `package-lock.yml`: added `dbt_utils` 1.4.2.
- `stg_payers` (10 rows) and `stg_payer_transitions` (394,095 rows) with `_stg_payers.yml`; `is_zero_length_period` flag.
- Tests: `assert_coverage_end_after_start.sql`, `warn_zero_length_coverage_periods.sql` (warn, 31 expected).
- `docs/decisions-log.md`: payers and coverage decisions.

## 2026-12-16
- `stg_organizations` and `stg_providers` (views, 1,136 rows each) with `_stg_providers_organizations.yml`; source counters dropped; `zip5` added.
- `_stg_encounters.yml`: relationships tests from encounters to providers and organizations.
- `docs/decisions-log.md`: providers and organizations decisions.

## 2026-12-13
- `stg_encounters` (view, 573,725 rows) with `_stg_encounters.yml` (11 schema tests, including the first relationships test) and `tests/assert_encounter_stop_after_start.sql`.
- `docs/decisions-log.md`: claims as the only source for financial metrics; UTC-to-local in marts.

## 2026-12-12
- `synthea_dbt/models/staging/stg_patients.sql`: first staging model (renames, casts, `is_deceased`). Built as a view in `synthea_staging`; 11,077 rows.
- `synthea_dbt/models/staging/_stg_patients.yml`: column docs and 8 schema tests.
- `synthea_dbt/tests/assert_patient_death_after_birth.sql`: singular test.
- `synthea_dbt/macros/blank_to_null.sql`: macro that turns '' into NULL, reused by every staging model.
- `docs/decisions-log.md`: PHI separation; staging keeps data-quality exceptions.

## 2026-12-10
- Added `CLAUDE.md` (with interview-topic guidance), `progress.md`, `changes.md`.
- Committed and pushed the May–June work (`180da05`, `c701281`).
- Committed `CLAUDE.md`, `progress.md`, `changes.md` (`314de51`).
- Removed employer references from `docs/decisions-log.md`, `docs/project-state.md`, `docs/concepts-covered.md` (old wording remains in git history).

## 2026-05-19 to 2026-06-01 (committed 2026-12-10)
- `dataQualityChecks/dataQualityChecks.sql`: expanded exploration queries (patient lifecycle, encounter fan-out, etc.).
- `docs/decisions-log.md`: added multi-role providers and explicit code systems.
- `docs/concepts-covered.md`: added a healthcare code systems table.
- `docs/command-reference.md`: added a Postgres-after-reboot recovery runbook.

## 2026-05-19
- Three-fact-table decision, OMOP concept notes, first data-quality SQL (`a5ebfcd`).

## 2026-05-05 to 2026-05-10
- dbt project scaffold with `_sources.yml` for 18 `synthea_raw` tables (`3aabf83`).
- Project docs: state, command reference, concepts, decisions (`23575fd`, `b93e349`).
- README (`62f195b`).

## 2026-04-28
- Initial scaffold: Synthea → Postgres loader (`9b4013a`).
