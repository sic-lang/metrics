# Partial re-run

The second attempt of a run re-ran only its failed jobs, and the API lists the others with the times of the first attempt, so the collection records the job `list` of the second attempt with a start before the start of its attempt.
The collection records both attempts, with the start of the first one read from the API.

The answers are those of the API on 2026-12-18, trimmed:

- `answers/repositories.json` keeps only `devkit` among the public repositories of the organization.
- `answers/runs-2026-11-24.json` keeps one of the 73 runs of the day, with `total_count` set to 1.
- `answers/jobs-45400143140-1.json` and `answers/jobs-45400143140-2.json` keep three of the 115 jobs of their attempt, in one page, with `total_count` set to 3.
