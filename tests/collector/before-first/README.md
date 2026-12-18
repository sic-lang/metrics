# Runs before the first collection

The collection ignores the runs created before the start of the first collection, at 21:00 on 2026-12-17, and records the jobs of those created after it.

The answers are those of the API on 2026-12-18, trimmed:

- `answers/repositories.json` keeps only `sic` among the public repositories of the organization.
- `answers/runs-2026-12-17.json` keeps two of the 53 runs of the day, one created at 20:54 and one at 21:04, with `total_count` set to 2.
