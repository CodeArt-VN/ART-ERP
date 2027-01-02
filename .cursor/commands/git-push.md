---
name: git-push
description: Commit and push dirty ART-ERP repos via tools/git-push/git-push.sh, nested submodule first
---

# Git push

Commit and push only. Pull, rebase, merge, or force-push if user asks. Do not fix bugs found in the scan.

1. Preview dirty repos and files: `./tools/git-push/git-push.sh --dry-run`.
   Dry-run reads local status only (no fetch). If it prints `OK nothing to commit or push`, stop and report — do not scan, commit, or push.

2. For each `PLAN` repo, read `git status` and `git diff` (staged + unstaged, including untracked files to be committed).

3. Scan changes for bugs **before** writing any commit message. Do not fix code.
   - **Critical (blocker):** secret leak, crash/null-ref/unhandled exception on main flow, security hole (SQLi/XSS/command injection/missing auth), serious logic error (infinite loop/wrong boundary/race condition), poor performance (N+1/DB call in loop/memory leak), missing input validation or swallowed error (`catch {}`).
   - **Warning:** debug leftover (`console.log`, `debugger`, temp print, sensitive TODO/FIXME). Skip logs already gated by `dogF` or `dog`.

   Output:
   - No findings → write `BUGBOT: PASS` to `tools/temp/git-push/bugbot-pass`, reply one line `BUGBOT: PASS`, continue.
   - Any finding → stop for user decision, print `BUGBOT: FAIL` and a severity-sorted table (heavy→light):

   ```
   | Severity | Location (file:line) | Finding |
   |---|---|---|
   ```

4. After `BUGBOT: PASS`, read recent `git log` per `PLAN` repo. Write one commit subject explaining the **purpose** (what problem solved or feature added). Do NOT list filenames, count files ("Save 5 changes"), or say "Update" without context.

5. Write `tools/temp/git-push/messages`, one line per dirty repo:

   ```bash
   printf '.\tRefactor cursor skills and hooks.\n' > tools/temp/git-push/messages
   printf 'ART-DMS\tAdd getCustom with IDJobTitle child expansion.\n' >> tools/temp/git-push/messages
   ```

   Each line: `<repo-path>\t<commit-message>` (`\t` = real tab, use `printf`, NOT literal `<TAB>`).
   First field is the repo path from the `PLAN` line (`.`, or nested like `ART-ERP-FE/src/app/pages/CRM`).
   **Every PLAN repo must have a message line or the script will fail.**

6. Commit and push: `./tools/git-push/git-push.sh --messages tools/temp/git-push/messages`.
   The script refuses to commit unless `tools/temp/git-push/bugbot-pass` contains `BUGBOT: PASS`.

   The script walks every git repo deepest-first:
   1. FE page submodules (`ART-ERP-FE/src/app/pages/*`)
   2. Root submodules (`ART-DMS`, `ART-ERP-FE`, `ART-ERP-MCP`, `ART-ERP-n8n-package`, `ART-ERP-BE`)
   3. ART-ERP itself

   For each dirty repo: fetch → commit allowed paths → bump parent gitlink → push current branch. Branch without upstream gets `-u`. Clean repos are skipped (no fetch).

   **Skipped:** `exports/`, `.DS_Store`, `ART-DMS/scripts/.be-deploy-state/`, `ART-DMS/ClassLibrary/Model.edmx.*-base`, `.env`/keys/credential files.

   - Script exits non-zero → report failing repo and error, then stop. Do not push repos the script didn't push.
   - Repo behind remote or detached HEAD with local changes → stop, report, then stop.
   - On success → report each `COMMIT` and `PUSH` line. Do not list skipped local files.
