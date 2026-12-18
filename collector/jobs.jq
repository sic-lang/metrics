# The rows of the jobs of one attempt of the run $run, which started at $attempt_start, from the
# pages of the answer of GitHub that list them; the order of the keys is that of the columns.
.[].jobs[]
| {
    repository: $run.repository.name,
    workflow: $run.path,
    run: $run.id,
    attempt: .run_attempt,
    attempt_start: $attempt_start,
    job_id: .id,
    job: .name,
    event: $run.event,
    branch: $run.head_branch,
    commit: $run.head_sha,
    conclusion: .conclusion,
    start: .started_at,
    end: .completed_at
  }
