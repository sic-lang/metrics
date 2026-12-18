#!/usr/bin/env bash
# Stands in for gh in the check of the collector.
# It answers a request `api <endpoint>` or `api --paginate --slurp <endpoint>` with the files of
# answers that the line of the endpoint gives in the file requests of the case GH_CASE, the pages of
# a paginated request in their order, and fails on any other request.
set -o errexit -o nounset -o pipefail

if [[ $# -eq 2 && $1 == api ]]; then
  paginated=false
elif [[ $# -eq 4 && $1 == api && $2 == --paginate && $3 == --slurp ]]; then
  paginated=true
else
  echo "gh: unexpected arguments: $*" >&2
  exit 1
fi
endpoint=${*: -1}

while read -r requested answers; do
  if [[ $requested == "$endpoint" ]]; then
    read -r -a files <<<"$answers"
    files=("${files[@]/#/$GH_CASE/answers/}")
    if $paginated; then
      jq -s '.' "${files[@]}"
    elif [[ ${#files[@]} -eq 1 ]]; then
      cat "${files[0]}"
    else
      echo "gh: $endpoint is not paginated, and has ${#files[@]} pages" >&2
      exit 1
    fi
    exit
  fi
done <"$GH_CASE/requests"
echo "gh: no answer to $endpoint" >&2
exit 1
