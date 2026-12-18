# Gap of more than 24 hours

The collection starts 30 hours after the one before it, so `freshness` fails and gives the gap, while the gap of 24 hours between the two collections before does not count.

The answers are those of the API on 2026-12-18, trimmed:

- `answers/repositories.json` keeps only `metrics` among the public repositories of the organization.
- `answers/runs-empty.json`, the answer for the runs of `metrics` created on 2026-12-14, answers for every day, since `metrics` has no run on these days.
