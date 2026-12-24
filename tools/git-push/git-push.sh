#!/usr/bin/env bash
# Commit and push every dirty ART-ERP git repo: nested submodule first, then parent, then root.
# Order: FE page submodules → ART-DMS / ART-ERP-FE / other root submodules → ART-ERP.
#
# Usage:
#   ./tools/git-push/git-push.sh             # commit dirty repos, then push
#   ./tools/git-push/git-push.sh --dry-run   # print the plan; nothing written
#
# Output: one block per repo that changed, then skipped paths, or the error only.
# Must stay compatible with macOS bash 3.2.
set -euo pipefail

die() { echo "ERROR: $*" >&2; exit 1; }

DRY_RUN=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    *) die "unknown argument: $arg" ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
cd "$REPO_ROOT"

is_git_repo() {
  local dir="$1"
  [[ -d "$dir/.git" || -f "$dir/.git" ]]
}

# Local artifacts that stay off git. Paths are relative to the repo being committed.
should_skip() {
  local rel="$1"
  case "$rel" in
    exports|exports/*) return 0 ;;
    .DS_Store|*/.DS_Store) return 0 ;;
    scripts/.be-deploy-state|scripts/.be-deploy-state/*) return 0 ;;
    ClassLibrary/Model.edmx.*-base) return 0 ;;
    .env|.env/*|*/.env|*/.env/*) return 0 ;;
    *.pem|*.p12|id_rsa|id_rsa.pub|credentials.json|*/credentials.json) return 0 ;;
  esac
  return 1
}

repo_label() {
  local repo="$1"
  if [[ "$repo" == "$REPO_ROOT" ]]; then
    echo "."
  else
    echo "${repo#$REPO_ROOT/}"
  fi
}

# Depth: nested FE pages (3+) first, then root submodules (1), then ART-ERP (0).
repo_depth() {
  local rel="$1"
  if [[ "$rel" == "." ]]; then
    echo 0
  else
    echo "$rel" | awk -F/ '{print NF}'
  fi
}

list_repos() {
  local gitpath dir rel
  echo "0	."
  find "$REPO_ROOT" \( -name .git \) \( -type d -o -type f \) \
    -not -path '*/node_modules/*' \
    -not -path '*/.git/*' \
    2>/dev/null | while IFS= read -r gitpath; do
    dir="$(dirname "$gitpath")"
    [[ "$dir" == "$REPO_ROOT" ]] && continue
    rel="${dir#$REPO_ROOT/}"
    is_git_repo "$dir" || continue
    echo "$(repo_depth "$rel")	$rel"
  done
}

# File paths to commit in this repo. Submodule gitlinks are added separately.
collect_file_paths() {
  local repo="$1"
  local label="$2"
  local line status path
  git -C "$repo" status --porcelain -u --untracked-files=all | while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    status="${line:0:2}"
    path="${line:3}"
    case "$path" in
      *" -> "*) path="${path##* -> }" ;;
    esac
    path="${path#\"}"
    path="${path%\"}"
    if should_skip "$path"; then
      echo "$label/$path" >> "$SKIPPED_FILE"
      continue
    fi
    if is_git_repo "$repo/$path"; then
      continue
    fi
    echo "$path"
  done
}

# Submodule paths whose checked-out HEAD differs from the parent gitlink.
collect_moved_submodules() {
  local repo="$1"
  local sub head recorded line
  git -C "$repo" submodule status 2>/dev/null | while IFS= read -r line; do
    sub="$(printf '%s\n' "$line" | awk '{print $2}')"
    [[ -n "$sub" ]] || continue
    is_git_repo "$repo/$sub" || continue
    head="$(git -C "$repo/$sub" rev-parse HEAD)"
    recorded="$(git -C "$repo" ls-tree HEAD -- "$sub" | awk '{print $3}')"
    if [[ -n "$recorded" && "$head" != "$recorded" ]]; then
      echo "$sub"
    fi
  done
}

only_submodules() {
  local repo="$1"
  local files="$2"
  local f
  [[ -n "$files" ]] || return 1
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    is_git_repo "$repo/$f" || return 1
  done <<< "$files"
  return 0
}

commit_message() {
  local repo="$1"
  local files="$2"
  local branch count
  branch="$(git -C "$repo" rev-parse --abbrev-ref HEAD)"
  if only_submodules "$repo" "$files"; then
    echo "Bump nested submodule commits on $branch."
  else
    count="$(printf '%s\n' "$files" | grep -c . || true)"
    echo "Save $count local file changes on $branch."
  fi
}

SKIPPED_FILE="$(mktemp -t git-push-skipped)"
REPO_LIST="$(mktemp -t git-push-repos)"
trap 'rm -f "$SKIPPED_FILE" "$REPO_LIST"' EXIT
: > "$SKIPPED_FILE"

list_repos | sort -t$'\t' -k1,1nr -k2,2 > "$REPO_LIST"

CHANGED=0
while IFS=$'\t' read -r depth rel; do
  [[ -n "${rel:-}" ]] || continue
  repo="$REPO_ROOT"
  [[ "$rel" == "." ]] || repo="$REPO_ROOT/$rel"
  label="$(repo_label "$repo")"

  is_git_repo "$repo" || die "not a git repo: $label"

  branch="$(git -C "$repo" rev-parse --abbrev-ref HEAD)"
  if [[ "$branch" == "HEAD" ]]; then
    if [[ -n "$(git -C "$repo" status --porcelain -u)" ]]; then
      die "$label is detached HEAD with local changes; checkout a branch first"
    fi
    continue
  fi

  git -C "$repo" fetch origin --quiet 2>/dev/null || git -C "$repo" fetch --quiet \
    || die "$label: git fetch failed"

  paths="$(collect_file_paths "$repo" "$label")"
  subs="$(collect_moved_submodules "$repo")"
  files="$(printf '%s\n%s\n' "$paths" "$subs" | awk 'NF && !seen[$0]++')"

  ahead=0
  upstream="$(git -C "$repo" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true)"
  if [[ -n "$upstream" ]]; then
    behind="$(git -C "$repo" rev-list --count "HEAD..$upstream")"
    ahead="$(git -C "$repo" rev-list --count "$upstream..HEAD")"
    if [[ "$behind" -gt 0 ]]; then
      die "$label is $behind commit(s) behind $upstream; pull or rebase first"
    fi
  fi

  if [[ -z "$files" && "$ahead" -eq 0 && -n "$upstream" ]]; then
    continue
  fi

  CHANGED=1
  msg=""
  [[ -n "$files" ]] && msg="$(commit_message "$repo" "$files")"

  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "PLAN $label ($branch)"
    if [[ -n "$files" ]]; then
      echo "  commit: $msg"
      printf '%s\n' "$files" | sed 's/^/    /'
    fi
    if [[ -n "$files" || "$ahead" -gt 0 || -z "$upstream" ]]; then
      echo "  push origin $branch"
    fi
    continue
  fi

  if [[ -n "$files" ]]; then
    printf '%s\n' "$files" | while IFS= read -r f; do
      [[ -z "$f" ]] && continue
      git -C "$repo" add -- "$f"
    done
    if ! git -C "$repo" diff --cached --quiet; then
      git -C "$repo" commit -m "$(cat <<EOF
$msg
EOF
)"
      echo "COMMIT $label $(git -C "$repo" rev-parse --short HEAD) $msg"
    fi
  fi

  ahead=0
  upstream="$(git -C "$repo" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true)"
  if [[ -n "$upstream" ]]; then
    ahead="$(git -C "$repo" rev-list --count "$upstream..HEAD")"
  fi
  if [[ -z "$upstream" || "$ahead" -gt 0 ]]; then
    if [[ -z "$upstream" ]]; then
      git -C "$repo" push -u origin HEAD
    else
      git -C "$repo" push
    fi
    echo "PUSH $label $branch $(git -C "$repo" rev-parse --short HEAD)"
  fi
done < "$REPO_LIST"

if [[ -s "$SKIPPED_FILE" ]]; then
  echo "SKIPPED"
  awk 'NF && !seen[$0]++' "$SKIPPED_FILE" | sed 's|^\./||; s|^/||; s/^/  /'
fi

if [[ "$CHANGED" -eq 0 ]]; then
  echo "OK nothing to commit or push"
elif [[ "$DRY_RUN" -eq 1 ]]; then
  echo "OK dry-run"
else
  echo "OK pushed"
fi
