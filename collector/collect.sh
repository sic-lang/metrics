# shellcheck shell=bash
# Appends to the records given as argument, a checkout of the branch records, the jobs of the
# workflow runs of the public repositories of the organization that they do not hold yet, then the
# row of the collection.
# JOBS_PROGRAM is the path of collector/jobs.jq.

if [[ $# -ne 1 ]]; then
  echo "usage: collect <records>" >&2
  exit 2
fi
records=$1
owner=sic-lang
collections=$records/collections.csv

now() {
  date -u +%Y-%m-%dT%H:%M:%SZ
}

# Appends the JSON objects of the standard input to the CSV file $1 as rows, under a header of their
# keys when the file does not exist.
append() {
  if [[ -f $1 ]]; then
    jq -r '[.[]] | @csv' >>"$1"
  else
    mkdir -p "$(dirname "$1")"
    jq -nr '[inputs] | (.[0] | keys_unsorted | @csv), (.[] | [.[]] | @csv)' >"$1"
  fi
}

start=$(now)
today=${start%T*}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# The rows of the jobs that the collection records, as JSON objects.
touch "$work/jobs"

first=
if [[ -f $collections ]]; then
  first=$(mlr --icsv --onidx head -n 1 "then" cut -f start "$collections")
fi

if [[ -n $first ]]; then
  # The days in UTC on which the runs that GitHub still holds and that the collection does not
  # ignore were created.
  day=$(date -u -d "$today - 91 days" +%F)
  if [[ ${first%T*} > $day ]]; then
    day=${first%T*}
  fi
  days=()
  while [[ ! $day > $today ]]; do
    days+=("$day")
    day=$(date -u -d "$day + 1 day" +%F)
  done

  # The attempts already recorded, which are among the jobs recorded since the first of the days.
  declare -A recorded=()
  files=()
  for day in "${days[@]}"; do
    file=$records/jobs/${day%%-*}/$day.csv
    if [[ -f $file ]]; then
      files+=("$file")
    fi
  done
  if [[ ${#files[@]} -gt 0 ]]; then
    attempts=$(mlr --icsv --onidx cut -o -f repository,run,attempt "${files[@]}")
    while read -r repository run attempt; do
      recorded["$repository/$run/$attempt"]=1
    done <<<"$attempts"
  fi

  repositories=$(
    gh api --paginate --slurp "orgs/$owner/repos?type=public&per_page=100" | jq -r '.[][].name'
  )
  for repository in $repositories; do
    : >"$work/runs"
    for day in "${days[@]}"; do
      query="created=${day}T00:00:00Z..${day}T23:59:59Z&per_page=100"
      pages=$(gh api --paginate --slurp "repos/$owner/$repository/actions/runs?$query")
      count=$(jq '.[0].total_count' <<<"$pages")
      # The API lists at most 1,000 of the runs that a query of runs by date matches.
      if [[ $count -ge 1000 ]]; then
        echo "collect: $repository has $count runs created on $day," \
          "and the API lists 1,000 at most" >&2
        exit 1
      fi
      jq -c --arg first "$first" '.[].workflow_runs[] | select(.created_at >= $first)' \
        <<<"$pages" >>"$work/runs"
    done

    # The runs come on a descriptor of their own, so that no command of the loop reads them.
    while read -r run <&3; do
      fields=$(jq -r '"\(.id) \(.run_attempt) \(.status)"' <<<"$run")
      read -r id latest status <<<"$fields"
      for ((attempt = 1; attempt <= latest; attempt++)); do
        if [[ -n ${recorded["$repository/$id/$attempt"]-} ]]; then
          continue
        fi
        if [[ $attempt -eq $latest ]]; then
          if [[ $status != completed ]]; then
            continue
          fi
          attempt_start=$(jq -r '.run_started_at' <<<"$run")
        else
          attempt_start=$(
            gh api "repos/$owner/$repository/actions/runs/$id/attempts/$attempt" |
              jq -r '.run_started_at'
          )
        fi
        # Pages of 30 jobs, the default size of GitHub, since it answers some pages of 100 jobs,
        # the size that gh asks for when it paginates, with an error.
        gh api --paginate --slurp \
          "repos/$owner/$repository/actions/runs/$id/attempts/$attempt/jobs?per_page=30" |
          jq -c --argjson run "$run" --arg attempt_start "$attempt_start" -f "$JOBS_PROGRAM" \
            >>"$work/jobs"
      done
    done 3<"$work/runs"
  done
fi

end=$(now)

jobs=$(jq -n '[inputs] | length' "$work/jobs")
if [[ $jobs -gt 0 ]]; then
  jq -c -n '[inputs] | sort_by(.repository, .run, .attempt, .job_id)[]' "$work/jobs" |
    append "$records/jobs/${today%%-*}/$today.csv"
fi
jq -c -n --arg start "$start" --arg end "$end" --argjson jobs "$jobs" '{$start, $end, $jobs}' |
  append "$collections"
