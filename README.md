# metrics

Metrics of the repositories of the Sic programming language.
It holds the collector, which records the jobs of the workflow runs of the public repositories of the [organization](https://github.com/sic-lang) on the branch `records`, before GitHub deletes them, at most 90 days after they ran.
It holds the [page](https://sic-lang.github.io/metrics/) that shows the run time of these jobs, built with [Perspective](https://github.com/perspective-dev/perspective).
It also holds its development environment and the checks of its pull requests, built with the modules of [devkit](https://github.com/sic-lang/devkit), as [`CONTRIBUTING.md`](CONTRIBUTING.md) describes.

## Records

The branch `records` holds the records, as CSV files with a header row.
Each value is the one that the API gives when the collection reads it, and never changes: the files only grow, by the rows of each collection.
The records start with the first collection, and hold no run created before it.
The workflow [`collect.yml`](.github/workflows/collect.yml) runs a collection every six hours, commits the rows that it appends onto `records`, and fails when the collection started more than 24 hours after the one before it.

### Layout

The branch holds these files:

- `collections.csv`, with one row per collection.
- `jobs/{year}/{year}-{month}-{day}.csv`, with one row per job recorded by the collections that started that day, in UTC.
- `LICENSES/` and `REUSE.toml`, which give the license of the records.

A collection appends rows to `collections.csv` and to the file of the jobs of its day, and changes no other file.
It sorts the rows of the jobs that it appends by repository, run, attempt and job identifier.

### Jobs

A row of `jobs/` records the run of one job in one attempt of a workflow run, as the API of GitHub lists the [workflow runs](https://docs.github.com/en/rest/actions/workflow-runs) and their [jobs](https://docs.github.com/en/rest/actions/workflow-jobs).
The table gives its columns, in their order, where an empty field stands for a null value of the API.

| Column | Meaning |
| --- | --- |
| `repository` | The name of the repository of the run. |
| `workflow` | The path of the file of the workflow of the run, such as `.github/workflows/checks.yml`, which stays when a workflow changes its name. |
| `run` | The identifier of the run. |
| `attempt` | The number of the attempt of the run, from 1. |
| `attempt_start` | The date-time at which the attempt started. |
| `job_id` | The identifier of the job, unique across the attempts of the run. |
| `job` | The name of the job, such as `flake / check-lean`. |
| `event` | The event that triggered the run, such as `push`, `merge_group` or `pull_request`. |
| `branch` | The branch of the run, which is that of the fork for a pull request from a fork. |
| `commit` | The commit of the run. |
| `conclusion` | The conclusion of the job, such as `success`, `failure`, `cancelled` or `skipped`. |
| `start` | The date-time at which the job started. |
| `end` | The date-time at which the job ended, empty when GitHub gives none. |

A re-run of a run makes a new attempt of the run, whose jobs all have new identifiers.
A partial re-run lists every job of the workflow in its attempt, and those that it does not run again keep the times of their earlier attempt.
`attempt_start` tells them apart: a job ran in its attempt when its `start` is not before the `attempt_start` of its row.
The collection records every job of an attempt as GitHub lists it, so that the records keep the raw data whole and leave the choice to the views.

### Collections

A row of `collections.csv` records one collection, even when it records no job, so that a missed collection leaves a gap between the starts of two rows.
The table gives its columns, in their order.

| Column | Meaning |
| --- | --- |
| `start` | The date-time at which the collection started. |
| `end` | The date-time at which it finished reading the API. |
| `jobs` | The number of rows that it appended to the jobs. |

Every date-time is in UTC, in the form of the API, such as `2026-12-17T01:19:18Z`.

## Page

The [page](https://sic-lang.github.io/metrics/) shows the jobs of the records with the predefined views of [`views/`](views), which it lists in alphabetical order, restoring the first one at load and the one that the reader chooses.
The table gives the predefined views.

| View | Shows |
| --- | --- |
| `job-run-time` | The run time of each job in seconds over time, one point per run in a panel per job whose vertical scale fits its own run times, or is the scale shared by all jobs when its run times are all equal, for the successful jobs of the pushes to `main` of `sic` in the workflow `.github/workflows/checks.yml`, counting each job only in the attempt in which it ran. |

## License

Licensed under the [Apache License, Version 2.0](LICENSES/Apache-2.0.txt) with [LLVM Exceptions](LICENSES/LLVM-exception.txt) (`Apache-2.0 WITH LLVM-exception`).
