# Run in progress

The second attempt of a run is in progress, so the collection records the jobs of its first attempt only, with the start of that attempt read from the API.
The case [`full-rerun`](../full-rerun) records the second attempt once it is completed.

The answers are those of the API on 2026-12-18, trimmed and edited:

- `answers/repositories.json` keeps only `rfcs` among the public repositories of the organization.
- `answers/runs-2026-11-08.json` keeps one of the 45 runs of the day, with `total_count` set to 1, and its `status` set to `in_progress` and its `conclusion` to null.
- `answers/jobs-42434899237-1.json` keeps three of the 15 jobs of its attempt, with `total_count` set to 3.
