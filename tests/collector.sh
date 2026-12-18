# shellcheck shell=bash
# Runs the commands of the collector on each case of tests/collector, with the stand-in for gh of
# tests/gh.sh, which the check puts first on PATH, and fails when a command ends with another
# status or writes another error output than the case gives, or when the records that they leave
# differ from those that the case gives.

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

failed=0
for directory in tests/collector/*/; do
  directory=${directory%/}
  name=${directory##*/}
  records=$work/records/$name
  mkdir -p "$records"
  if [[ -d $directory/before ]]; then
    cp -R "$directory/before/." "$records"
  fi
  # The time of the case, which stands still while the commands run.
  frozen=$(date -u -d "$(<"$directory/time")" '+%F %T')
  while read -r command expected; do
    status=0
    GH_CASE=$PWD/$directory TZ=UTC faketime -f "$frozen" "$command" "$records" \
      </dev/null 2>"$work/stderr" || status=$?
    if [[ $status -ne $expected ]]; then
      echo "$name: $command exited with $status instead of $expected" >&2
      failed=1
    fi
    if [[ -f $directory/$command.stderr ]]; then
      cp "$directory/$command.stderr" "$work/expected"
    else
      : >"$work/expected"
    fi
    if ! diff -u --label "$directory/$command.stderr" --label "$command" "$work/expected" \
      "$work/stderr" >&2; then
      echo "$name: $command wrote another error output" >&2
      failed=1
    fi
  done <"$directory/outcomes"
  if ! diff -r -u "$directory/after" "$records" >&2; then
    echo "$name: the records differ from $directory/after" >&2
    failed=1
  fi
done
exit "$failed"
