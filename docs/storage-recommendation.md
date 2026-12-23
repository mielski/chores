# Storage backend recommendation (homeserver)

Handoff note: captures a decision made with the user on the
`prepare-homeserver` branch, so a future session can pick it up and implement
it as one atomic PR.

## Decision

Keep the JSON file backend (`src/jsonfile_manager.py`) as the storage for the
homeserver Docker Compose deployment. Do not adopt Azure Cosmos DB, and do not
add a self-hosted database container (PostgreSQL etc.) at this time.

## Context

- Production target is a single Docker container on a home server
  (`docker-compose.yml`), fronted by an nginx reverse proxy on the external
  `proxy` Docker network. No port is published.
- The app runs as a single process (`gunicorn --workers 1` in the Dockerfile),
  so the `threading.RLock` in `jsonfile_manager.py` makes file writes safe
  within the process.
- Data volume is tiny: household chores plus allowance transactions
  (kilobytes).
- Current backends in `src/storage_factory.py`: Azure Cosmos DB
  (`src/cosmosdb_manager.py`, Azure SDK) and JSON files
  (`src/jsonfile_manager.py`). There is no driver for a self-hosted database;
  adding one means writing a new backend against the protocols defined in
  `storage_factory.py`.

## Rationale

- File storage has zero external dependencies, works offline, and backs up by
  copying the `./data` directory.
- Azure Cosmos DB is a cloud service: internet dependency, cost, key
  management, and data leaves the home. Its local emulator is dev/test only.
- A self-hosted DB container adds a second service to operate, upgrade and
  back up, for benefits (concurrent writers, queries) that a single-family,
  single-container app does not need.
- Revisit a self-hosted DB (e.g. PostgreSQL) if the app ever grows to multiple
  writing replicas, substantially more data, or a need to query history.

## Problem to fix (scope of the atomic PR)

`BaseJsonStore` in `src/jsonfile_manager.py` has two data-safety issues:

1. `save()` writes directly with `open(self._file_name, 'w')` + `json.dump`.
   This is not atomic: a crash or power loss mid-write can truncate the file.
2. `load()` catches `JSONDecodeError` and calls `_init_file()`, which
   overwrites the file with defaults. A corrupted file is therefore silently
   reset, losing chores and allowance history.

## Proposed implementation (one atomic PR)

1. `save()`: write to a temporary file in the same directory, then
   `os.replace()` it over the target (atomic on Windows and POSIX). Clean up
   the temp file on failure.
2. `load()`: on `JSONDecodeError`, do not reset silently. Rename the corrupt
   file to `<name>.corrupt-<timestamp>` so it is preserved for inspection, log
   a clear error, then initialize defaults.
3. Verify: save/load round-trip; simulate a corrupt file and confirm it is
   preserved while defaults load; confirm no temp-file leftovers. The repo has
   no test framework, so a small verification script or documented manual
   steps are acceptable — match existing repo conventions.
4. Keep the change confined to `src/jsonfile_manager.py` (plus verification
   artifacts if any) so the PR stays atomic.

## Also recommended (not code)

- Set up a periodic backup of the `./data` directory on the homeserver
  (simple copy, restic/borg, whatever fits) — cheap insurance on top of
  atomic writes.
- The homeserver `.env` must set `USE_COSMOS_DB=false`. The workstation `.env`
  uses the Cosmos emulator, and `env_file: .env` passes the variable through
  because the compose `environment:` section does not override it.
