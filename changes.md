# Changes

What changed in the repo, newest first. For *why*, see `docs/decisions-log.md`; for session notes, see `progress.md`.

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
