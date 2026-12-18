# Full re-run

A run whose two attempts ran every job is recorded as a new attempt, whose jobs all start after the start of the attempt.
The records before the collection are those that the case [`in-progress`](../in-progress) leaves, which hold the first attempt, so the collection does not read it again.

The answers are those of the API on 2026-12-18, trimmed:

- `answers/repositories.json` keeps only `rfcs` among the public repositories of the organization.
- `answers/runs-2026-11-08.json` keeps one of the 45 runs of the day, with `total_count` set to 1.
- `answers/jobs-42434899237-2.json` keeps three of the 15 jobs of its attempt, with `total_count` set to 3.
