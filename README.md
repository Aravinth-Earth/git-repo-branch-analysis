# Git Repo Branch Analysis

Analyze remote branches to find commits that are unique to each branch, identify the top author for those unique commits, and show the last commit date. Output is a readable table sorted by oldest last commit first.

## Requirements

- Git installed and available on PATH
- Bash (e.g., Git Bash on Windows)
- Optional: `column` for aligned table output

## Usage

```bash
# current repo, origin remote (default)
./ba.sh

# another repo path, origin remote
./ba.sh "localPathToDifferentRepo"

# another repo path, specific remote
./ba.sh "localPathToDifferentRepo" upstream

# current repo, specific remote
./ba.sh upstream
```

## Output Columns

The script prints a tabular report with these columns:

- `branch`: remote branch name (e.g., `origin/feature/foo`)
- `exclusive_commits`: commits reachable from this branch and not from any other remote branch head
- `top_author`: author with the most exclusive commits on that branch
- `top_author_exclusive_commits`: number of exclusive commits for `top_author`
- `exclusive_authors`: count of authors with exclusive commits on that branch
- `last_commit_date`: last commit date on that branch (`YYYY-MM-DD`)

Rows are sorted by `last_commit_date` (oldest first).

## Notes

- The script runs `git fetch --all --prune --tags` before analysis.
- Merge commits are excluded (`--no-merges`) to avoid merges dominating ownership.
- If you want to count merges, edit `ba.sh` and remove `--no-merges`.
- Performance improves if your repo has a commit-graph and bitmaps; see the commented speedup commands inside `ba.sh`.

## License

AGPL-3.0-or-later. See `LICENSE`.
