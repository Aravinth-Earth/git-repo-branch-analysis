#!/usr/bin/env bash
# Branch analysis for Git repositories.
# Copyright (C) 2026 Aravinth-Earth
# SPDX-License-Identifier: AGPL-3.0-or-later
set -euo pipefail

REMOTE="origin"
REPO="."

if [[ $# -ge 1 ]]; then
  if [[ -d "$1" ]]; then
    if git -C "$1" rev-parse --git-dir >/dev/null 2>&1; then
      REPO="$1"
      REMOTE="${2:-origin}"
    else
      echo "error: '$1' is a directory but not a git repository" >&2
      exit 1
    fi
  else
    REMOTE="$1"
  fi
fi

if ! git -C "$REPO" rev-parse --git-dir >/dev/null 2>&1; then
  echo "error: '$REPO' is not a git repository" >&2
  exit 1
fi

GIT=(git -C "$REPO")

# Refresh
"${GIT[@]}" fetch --all --prune --tags

# Optional speedups (comment out if you don't want maintenance here)
# git commit-graph write --reachable --changed-paths
# git repack -ad --write-bitmap-index

# Collect remote branches (exclude origin/HEAD)
mapfile -t BRANCHES < <(
  "${GIT[@]}" for-each-ref "refs/remotes/${REMOTE}" \
    --format='%(refname:short)' | grep -vE "^${REMOTE}/HEAD$" | sort
)

if [[ ${#BRANCHES[@]} -eq 0 ]]; then
  echo "error: no remote branches found under '${REMOTE}' in '${REPO}'" >&2
  exit 1
fi

HEADER=$'branch\texclusive_commits\ttop_author\ttop_author_exclusive_commits\texclusive_authors\tlast_commit_date'
ROWS=()

for b in "${BRANCHES[@]}"; do
  # Build exclusion list: all other branches become "uninteresting" with ^
  # (Yes, this is O(branches^2) in arguments, but Git bitmaps/commit-graph keep it sane.)
  EXCLUDES=()
  for o in "${BRANCHES[@]}"; do
    [[ "$o" == "$b" ]] && continue
    EXCLUDES+=("^$o")
  done

  # shortlog groups by author and counts commits; --no-merges avoids merges dominating ownership
  STATS="$("${GIT[@]}" shortlog -sne --no-merges "$b" "${EXCLUDES[@]}")"

  LAST_DATE="$("${GIT[@]}" log -1 --format=%cs "$b")"

  if [[ -z "${STATS// }" ]]; then
    ROWS+=("$b"$'\t'0$'\t'"-"$'\t'0$'\t'0$'\t'"$LAST_DATE")
    continue
  fi

  # total exclusive commits = sum of first column
  TOTAL="$(awk '{s+=$1} END{print s+0}' <<< "$STATS")"
  TOP_LINE="$(head -n 1 <<< "$STATS")"
  TOP_COUNT="$(awk '{print $1}' <<< "$TOP_LINE")"
  TOP_AUTHOR="$(sed -E 's/^[[:space:]]*[0-9]+[[:space:]]+//' <<< "$TOP_LINE")"
  AUTHORS="$(wc -l <<< "$STATS" | tr -d ' ')"

  ROWS+=("$b"$'\t'"$TOTAL"$'\t'"$TOP_AUTHOR"$'\t'"$TOP_COUNT"$'\t'"$AUTHORS"$'\t'"$LAST_DATE")
done

if command -v column >/dev/null 2>&1; then
  printf '%s\n' "$HEADER"
  printf '%s\n' "${ROWS[@]}" \
    | sort -t $'\t' -k6,6 \
    | column -t -s $'\t'
else
  printf '%s\n' "$HEADER"
  printf '%s\n' "${ROWS[@]}" \
    | sort -t $'\t' -k6,6
fi
