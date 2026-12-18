# shellcheck shell=bash
# Appends to the branch records of the repository one commit that holds the files that collect added
# or changed in the records given as first argument, a checkout of that branch, since the commit of
# the branch given as second argument, which the commit must follow; prints the new commit.

if [[ $# -ne 2 ]]; then
  echo "usage: commit-records <records> <commit>" >&2
  exit 2
fi
records=$1
base=$2
repository=sic-lang/metrics

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# The changes of the tracked files since the commit, as pairs of a status and a path, and the files
# that Git does not track.
git -C "$records" diff --no-renames --name-status -z "$base" >"$work/changes"
mapfile -d '' -t changes <"$work/changes"
git -C "$records" ls-files -z --others --exclude-standard >"$work/untracked"
mapfile -d '' -t files <"$work/untracked"
for ((i = 0; i < ${#changes[@]}; i += 2)); do
  if [[ ${changes[i]} != M ]]; then
    echo "commit-records: ${changes[i + 1]} has the status ${changes[i]}," \
      "while collect only adds and changes files" >&2
    exit 1
  fi
  files+=("${changes[i + 1]}")
done
if [[ ${#files[@]} -eq 0 ]]; then
  echo "commit-records: $records has no change since $base" >&2
  exit 1
fi

# The contents of a file can exceed the length of an argument, so they reach jq through a file.
for file in "${files[@]}"; do
  base64 -w 0 "$records/$file" >"$work/contents"
  jq -n --arg path "$file" --rawfile contents "$work/contents" '{$path, $contents}'
done >"$work/additions"

start=$(mlr --icsv --onidx tail -n 1 "then" cut -f start "$records/collections.csv")
jq -n \
  --arg repository "$repository" \
  --arg base "$base" \
  --arg headline "Record the collection of $start" \
  --slurpfile additions "$work/additions" \
  '{
    query: "mutation($input: CreateCommitOnBranchInput!) {
      createCommitOnBranch(input: $input) { commit { oid } }
    }",
    variables: {
      input: {
        branch: {repositoryNameWithOwner: $repository, branchName: "records"},
        expectedHeadOid: $base,
        message: {$headline},
        fileChanges: {additions: $additions}
      }
    }
  }' |
  gh api graphql --input - --jq .data.createCommitOnBranch.commit.oid
