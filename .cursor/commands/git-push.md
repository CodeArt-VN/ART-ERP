---
name: git-push
description: Commit and push dirty ART-ERP repos via tools/git-push/git-push.sh, nested submodule first
---

# Git push

Commit and push only. Pull, rebase, merge, or force-push if user asks. Do not fix bugs found in the scan.

From the repo root on the Mac host:

1. Preview dirty repos and files:

```bash
./tools/git-push/git-push.sh --dry-run
```

Dry-run reads local status only. It does not fetch. Fetch runs later, and only for repos that will commit or push.

If the dry-run prints `OK nothing to commit or push`, stop and report that. Do not scan, commit, or push.

2. For each `PLAN` repo, read `git status` and `git diff` (staged and unstaged, including untracked files that will be committed).

3. Scan those changes for bugs **before** writing any commit message. Do not fix code.

Critical (blocker — stop):

- Secret leak: API key, token, hardcoded password, `.env` or credential file
- Crash, null/undefined reference, unhandled exception on the main flow
- Security hole: SQL injection, XSS, command injection, missing permission/auth check
- Serious logic error: infinite loop, wrong boundary condition, race condition
- Poor performance: N+1 query, DB/API call inside a loop, memory leak
- Missing input validation, or swallowed error (`catch {}` empty)

Warning:

- Debug leftover: `console.log`, `debugger`, temporary print, sensitive `TODO`/`FIXME`

Output:

- No findings: reply with exactly one line `BUGBOT: PASS`, then continue. Write `BUGBOT: PASS` to `tools/temp/git-push/bugbot-pass`.
- Any finding: stop for the user to decide. Do not write messages, commit, or push. Print `BUGBOT: FAIL` and a table sorted from heavy to light:

```
| Severity | Location (file:line) | Finding |
|---|---|---|
```

4. After `BUGBOT: PASS`, for each `PLAN` repo read recent `git log`. Write one commit subject that says what changed, in the same style as that repo's recent commits. Do not use a count such as "Save 5 local file changes".

5. Write `tools/temp/git-push/messages`, one line per dirty repo:

```
.<TAB>Add /git-push so dirty repos commit and push from nested submodule to root.
ART-DMS<TAB>Add health endpoint with version info.
```

The first field is the repo path from the `PLAN` line (`.` for ART-ERP).

6. Commit and push:

```bash
./tools/git-push/git-push.sh --messages tools/temp/git-push/messages
```

The script refuses to commit unless `tools/temp/git-push/bugbot-pass` contains `BUGBOT: PASS`.

The script walks every git repo in the workspace, deepest first:

1. FE page submodules (`ART-ERP-FE/src/app/pages/*`).
2. Root submodules (`ART-DMS`, `ART-ERP-FE`, `ART-ERP-MCP`, `ART-ERP-n8n-package`, `ART-ERP-BE`).
3. ART-ERP itself.

For each dirty repo it fetches that repo, commits the allowed paths, bumps the parent gitlink, then pushes the current branch. A branch with no upstream gets `git push -u origin HEAD`. Clean repos are skipped without fetch.

Skipped and never committed:

- `exports/`
- `.DS_Store`
- `ART-DMS/scripts/.be-deploy-state/`
- `ART-DMS/ClassLibrary/Model.edmx.*-base`
- `.env`, keys, and credential files

If the script exits non-zero, report the failing repo and its error, then stop. Do not push a repo the script did not push.

If a repo is behind its remote, or is detached HEAD with local changes, the script stops. Report that, then stop.

On success, report each `COMMIT` and `PUSH` line. Do not list skipped local files.
