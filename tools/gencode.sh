#!/usr/bin/env bash
# Run T4 GenCode from ClassLibrary/Model.edmx, merge outputs into ClassLibrary, API, and FE.
#
# Usage:
#   ./tools/gencode.sh              # Build + GenCode (stage + apply)
#   ./tools/gencode.sh --dry-run    # Preview only (stage, no apply)
#   ./tools/gencode.sh --no-build   # Skip build, only run GenCode
#   ./tools/gencode.sh --baseline-edmx C:\Temp\Model-baseline.edmx
#
# From the repo root on the Mac host.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DMS_ROOT="$REPO_ROOT/ART-DMS"

# Load env
ENV_FILE="$REPO_ROOT/.env/$(sed -n 's/^CURRENT_ENV=//p' "$REPO_ROOT/.env/worktree.env")"
if [[ -f "$ENV_FILE" ]]; then
  set -a; source "$ENV_FILE"; set +a
fi

VM_NAME="${VM_NAME:-Win11}"
NO_BUILD="${NO_BUILD:-0}"
DRY_RUN=0
BASELINE_EDMX=""

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --no-build) NO_BUILD=1 ;;
    --baseline-edmx*) BASELINE_EDMX="${arg#--baseline-edmx=}" ;;
  esac
done

# Ensure VM is running
ensure_vm() {
  local status
  status="$(prlctl status "$VM_NAME" 2>/dev/null || true)"
  if echo "$status" | grep -qi 'running'; then
    return 0
  fi
  echo ">> Starting VM: $VM_NAME"
  prlctl start "$VM_NAME"
  for _ in $(seq 1 60); do
    if prlctl exec "$VM_NAME" cmd /c "echo ok" >/dev/null 2>&1; then
      return 0
    fi
    sleep 2
  done
  echo "VM did not become ready in time" >&2
  exit 1
}

# Build solution (Debug) if not skipping
do_build() {
  ensure_vm
  local MSBUILD="C:\Program Files\Microsoft Visual Studio\18\Community\MSBuild\Current\Bin\MSBuild.exe"
  local SLN_WIN
  # Map SLN to Windows path via Parallels share
  local abs_sln="$DMS_ROOT/DMS-Server.sln"
  local best_path="" best_name="" line name path
  while IFS= read -r line; do
    if [[ "$line" =~ ^[[:space:]]*([^[:space:]]+)[[:space:]]+\(\+\)[[:space:]]+path=\'([^\']+)\' ]]; then
      name="${BASH_REMATCH[1]}"
      path="${BASH_REMATCH[2]}"
      path="${path/#\~/$HOME}"
      if [[ "$abs_sln" == "$path"/* && ${#path} -gt ${#best_path} ]]; then
        best_path="$path"
        best_name="$name"
      fi
    fi
  done < <(prlctl list -i "$VM_NAME" 2>/dev/null || true)

  if [[ -n "$best_name" ]]; then
    local rel="${abs_sln#"$best_path"/}"
    SLN_WIN="\\\\Mac\\${best_name}\\${rel}"
  else
    SLN_WIN="\\\\Mac\\Home\\${abs_sln#"$HOME"/}"
  fi

  echo ">> Building DMS-Server.sln (Debug)..."
  set +e
  prlctl exec "$VM_NAME" cmd /c "\"$MSBUILD\" \"$SLN_WIN\" /t:Build /p:Configuration=Debug /m /v:minimal /nologo"
  local code=$?
  set -e

  if [[ $code -eq 0 ]]; then
    echo ">> Build OK"
  else
    echo ">> Build FAILED (exit $code)" >&2
    exit $code
  fi
}

# Run GenCode T4 templates
run_gencode() {
  ensure_vm

  local ps1_path="$DMS_ROOT/scripts/gencode-main.ps1"
  local abs_ps1="$ps1_path"
  local best_path="" best_name="" line name path

  while IFS= read -r line; do
    if [[ "$line" =~ ^[[:space:]]*([^[:space:]]+)[[:space:]]+\(\+\)[[:space:]]+path=\'([^\']+)\' ]]; then
      name="${BASH_REMATCH[1]}"
      path="${BASH_REMATCH[2]}"
      path="${path/#\~/$HOME}"
      if [[ "$abs_ps1" == "$path"/* && ${#path} -gt ${#best_path} ]]; then
        best_path="$path"
        best_name="$name"
      fi
    fi
  done < <(prlctl list -i "$VM_NAME" 2>/dev/null || true)

  local win_ps1
  if [[ -n "$best_name" ]]; then
    local rel="${abs_ps1#"$best_path"/}"
    win_ps1="\\\\Mac\\${best_name}\\${rel}"
  else
    win_ps1="\\\\Mac\\Home\\${abs_ps1#"$HOME"/}"
  fi

  local mode="apply"
  [[ $DRY_RUN -eq 1 ]] && mode="stage"

  local args="-Mode $mode"
  [[ -n "$BASELINE_EDMX" ]] && args="$args -BaselineEdmx \"$BASELINE_EDMX\""

  echo ">> Running GenCode (mode=$mode, baseline=$BASELINE_EDMX)..."
  prlctl exec "$VM_NAME" powershell -NoProfile -ExecutionPolicy Bypass \
    -File "$win_ps1" $args
}

# Main
echo ">> GenCode from $DMS_ROOT (VM=$VM_NAME, env=$ENV_FILE)"

if [[ "$NO_BUILD" == "0" ]]; then
  do_build
else
  ensure_vm
fi

run_gencode
