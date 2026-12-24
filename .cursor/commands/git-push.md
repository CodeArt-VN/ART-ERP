---
name: git-push
description: Commit and push dirty ART-ERP repos via tools/git-push/git-push.sh, nested submodule first
---

# Git push

Commit and push only. Do not pull, rebase, merge, or force-push.

From the repo root on the Mac host:

1. Preview dirty repos and files:

```bash
./tools/git-push/git-push.sh --dry-run
```

2. For each `PLAN` repo, read `git status`, `git diff`, and recent `git log` in that repo. Write one commit subject that says what changed, in the same style as that repo's recent commits. Do not use a count such as "Save 5 local file changes".

3. Write `tools/temp/git-push/messages`, one line per dirty repo:

```
.<TAB>Add /git-push so dirty repos commit and push from nested submodule to root.
ART-DMS<TAB>Add health endpoint with version info.
```

The first field is the repo path from the `PLAN` line (`.` for ART-ERP).

4. Commit and push:

```bash
./tools/git-push/git-push.sh --messages tools/temp/git-push/messages
```

The script walks every git repo in the workspace, deepest first:

1. FE page submodules (`ART-ERP-FE/src/app/pages/*`).
2. Root submodules (`ART-DMS`, `ART-ERP-FE`, `ART-ERP-MCP`, `ART-ERP-n8n-package`, `ART-ERP-BE`).
3. ART-ERP itself.

For each dirty repo it fetches, commits the allowed paths, bumps the parent gitlink, then pushes the current branch. A branch with no upstream gets `git push -u origin HEAD`.

Skipped and never committed:

- `exports/`
- `.DS_Store`
- `ART-DMS/scripts/.be-deploy-state/`
- `ART-DMS/ClassLibrary/Model.edmx.*-base`
- `.env`, keys, and credential files

If the script exits non-zero, report the failing repo and its error, then stop. Do not push a repo the script did not push.

If a repo is behind its remote, or is detached HEAD with local changes, the script stops. Report that, then stop.

On success, report each `COMMIT` and `PUSH` line. Do not list skipped local files.
