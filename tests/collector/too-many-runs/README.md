# Too many runs on a day

The API lists at most 1,000 of the runs created on a day, so the collection fails when it counts 1,000 runs on a day, and leaves the records unchanged.

The answers are those of the API on 2026-12-18, trimmed and edited:

- `answers/repositories.json` keeps only `sic` among the public repositories of the organization.
- `answers/runs-2026-12-17.json` keeps one of the 53 runs of the day, with `total_count` set to 1000.
