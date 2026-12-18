# shellcheck shell=bash
# Fails when the last collection of the records given as argument, a checkout of the branch records,
# started more than 24 hours after the one before it.

if [[ $# -ne 1 ]]; then
  echo "usage: freshness <records>" >&2
  exit 2
fi
starts=$(mlr --icsv --onidx tail -n 2 "then" cut -f start "$1/collections.csv")
mapfile -t starts <<<"$starts"
if [[ ${#starts[@]} -eq 2 ]]; then
  previous=$(date -u -d "${starts[0]}" +%s)
  last=$(date -u -d "${starts[1]}" +%s)
  gap=$((last - previous))
  if [[ $gap -gt $((24 * 60 * 60)) ]]; then
    printf -v duration '%d h %02d min' $((gap / 3600)) $((gap % 3600 / 60))
    echo "freshness: the collection of ${starts[1]} started $duration after the one before it," \
      "of ${starts[0]}" >&2
    exit 1
  fi
fi
