# house-rules

Four ast-grep rules report warnings on changed files in GitHub Actions.

| Rule | Warns about |
| --- | --- |
| `early-exit-reader` | A piped `grep -q` or match limit that can close the pipe early and fail under `pipefail`. |
| `early-exit-head` | A piped `head` that can close the pipe early and fail under `pipefail`. |
| `enter-while-composing` | An Enter handler that checks `isComposing` and misses Safari's key code 229. |
| `job-without-time-limit` | A GitHub Actions job with `runs-on` that has no `timeout-minutes`. |

## GitHub Actions

Use a `pull_request` workflow on a Linux runner with `contents: read` for checkout
and `pull-requests: read` to list changed files, including for fork pull requests.
Add this step after checkout. Both inputs are optional.

```yaml
- uses: OWNER/house-rules@FULL_COMMIT_OF_V1 # v1
  with:
    'off': early-exit-head job-without-time-limit
    exclude: |
      generated
      vendor/*.sh
```

The first tag is `v1`. Pin its full commit ID because a tag can move and a commit
ID always identifies the same commit. `off` takes space-separated rule names.
`exclude` takes one folder name, or one shell pattern that matches the whole file
path, per line: `packages/*/dist/*`, not `packages/*/dist`. On a push, the action scans
all tracked files. The pull request file list is capped at 3,000 files. GitHub
shows up to 10 warnings per step, and the step log has all of them.

## Run locally

Run from this checkout with ast-grep on your path.

```sh
git diff --name-only -z --diff-filter=d origin/main | scripts/scan-files.sh
```

To suppress one finding, put `ast-grep-ignore: rule-name` in a comment on the
line above or at the end of the matching line. Write the reason after the rule
name, as in `# ast-grep-ignore: early-exit-reader Input is bounded.`

Inside a YAML `run: |` block, put the comment at the end of the command's line. A
comment cannot silence a one-line `run:` value, so write it as a block first.

The shell rules look for Bash pipelines in scripts recognized by ast-grep,
including `.sh`, `.bash`, `.bats`, `.ksh`, and `.zsh` files. A script with no such ending is
not read. They also scan plain
and block `run:` values in YAML, including workflows and actions. They skip
quoted `run:` values. The Enter rule scans only `.tsx` files.

The shell rules report pipelines inside process substitutions, such as
`cat <(writer | grep -q x)`. Input redirection alone, as in
`grep -q x < <(writer)`, produces no warning. The head rule misses pipeline
stages like `writer | { head; }`, `writer | (head)`, and `writer | command head`.
The reader rule misses `sed q`, `awk` with `exit`, `read`, `grep -l`,
`xargs grep -q`, and `grep` behind `sudo`, `timeout`, or a variable. In a brace
group it checks only the last command for `grep`. Both shell rules report
findings regardless of the `pipefail` setting.

## Add a rule

Add a rule under `rules/` and good and bad examples under `tests/`. Show that it
reports the code before the repair, stays quiet after the repair, and run it over
all your repositories. After one real catch and no false alarms, a rule can block
the check by changing its severity to `error`. See [TESTING.md](TESTING.md).
