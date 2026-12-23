#!/usr/bin/env bash
# FE publish: check server → build → check zip → upload zip → expand into V{ver} → verify →
#             switch version.json → check the live site → clean up.
# Env comes from .env/worktree.env → CURRENT_ENV. Working files live in tools/temp/publish-fe.
#
# Usage:
#   ./tools/publish-fe/publish-fe.sh             # Full publish (the build bumps the patch version)
#   ./tools/publish-fe/publish-fe.sh --no-build  # Deploy the existing version.json + V{ver}.zip
#   ./tools/publish-fe/publish-fe.sh --dry-run   # Checks only: no build, nothing written to the server
#
# Output: the result only, or the error only.
# Must stay compatible with macOS bash 3.2.
set -euo pipefail

die() { echo "ERROR: $*" >&2; exit 1; }

BUILD=1
DRY_RUN=0
for arg in "$@"; do
  case "$arg" in
    --no-build) BUILD=0 ;;
    --dry-run) BUILD=0; DRY_RUN=1 ;;
    *) die "unknown argument: $arg (to publish another env, change CURRENT_ENV in .env/worktree.env)" ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
FE_ROOT="$REPO_ROOT/ART-ERP-FE"
WORK="$REPO_ROOT/tools/temp/publish-fe"

# --- Environment ---
[[ -f "$REPO_ROOT/.env/worktree.env" ]] || die "missing .env/worktree.env"
CURRENT_ENV="$(sed -n 's/^CURRENT_ENV=//p' "$REPO_ROOT/.env/worktree.env" | head -1 | tr -d '[:space:]')"
[[ -n "$CURRENT_ENV" ]] || die "CURRENT_ENV is empty in .env/worktree.env"
ENV_FILE="$REPO_ROOT/.env/$CURRENT_ENV"
[[ -f "$ENV_FILE" ]] || die "env file not found: $ENV_FILE"
set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a
for name in FE_DEPLOY_SSH_USER FE_DEPLOY_SSH_HOSTNAME FE_DEPLOY_REMOTE_DIR PROD_FE_VERSION_URL; do
  [[ -n "${!name:-}" ]] || die "$name is empty in $ENV_FILE"
done

ENV_NAME="${CURRENT_ENV%.env}"
DEST="$FE_DEPLOY_SSH_USER@$FE_DEPLOY_SSH_HOSTNAME"
SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=15 -o ServerAliveInterval=15 -o StrictHostKeyChecking=accept-new)
REMOTE_ROOT="$(printf '%s' "$FE_DEPLOY_REMOTE_DIR" | tr '\\' '/')"
REMOTE_ROOT="${REMOTE_ROOT%/}"
SITE_URL="${PROD_FE_VERSION_URL%version.json}"

# Run PowerShell on the server. Failures are printed as "FAIL <message>".
# EncodedCommand: no quoting or backslash handling between bash, cmd and PowerShell.
remote_ps() {
  local encoded
  encoded="$(printf '%s' "\$ErrorActionPreference='Stop'; \$ProgressPreference='SilentlyContinue'; \$root='${REMOTE_ROOT//\'/\'\'}'; try { $1 } catch { 'FAIL ' + \$_.Exception.Message }" \
    | iconv -f UTF-8 -t UTF-16LE | base64 | tr -d '\n')"
  ssh "${SSH_OPTS[@]}" "$DEST" "powershell -NoProfile -EncodedCommand $encoded" < /dev/null | tr -d '\r'
}

sha() { shasum -a 256 "$1" | cut -d' ' -f1; }
json_version() { sed -nE 's/.*"latestVersion": *"([^"]+)".*/\1/p' "$1" | head -1; }
# HTTP status of $1, body saved to $2; 000 when the host cannot be reached.
fetch() { curl -sL -o "$2" -w '%{http_code}' --connect-timeout 10 --max-time 60 "$1" || true; }

cleanup() { rm -rf "$WORK"; rmdir "$REPO_ROOT/tools/temp" 2>/dev/null || true; }
trap cleanup EXIT
rm -rf "$WORK"
mkdir -p "$WORK"

# --- 1. Check the server and domain before spending time on a build ---
STATE="$(remote_ps "if (Test-Path -LiteralPath \$root -PathType Container) { 'ROOT_OK' } else { 'ROOT_MISSING' }")" \
  || die "cannot reach server $DEST; nothing was built or uploaded"
[[ "$STATE" == "ROOT_OK" ]] || die "remote dir check failed for $REMOTE_ROOT: $STATE"
LIVE_CODE="$(fetch "$PROD_FE_VERSION_URL?t=$(date +%s)" "$WORK/live.json")"
[[ "$LIVE_CODE" != "000" ]] || die "cannot open $PROD_FE_VERSION_URL; check PROD_FE_VERSION_URL in $ENV_FILE. Nothing was built or uploaded"
OLD_VER=none
if [[ "$LIVE_CODE" == "200" ]]; then OLD_VER="$(json_version "$WORK/live.json")"; fi

# --- 2. Build (bumps the patch version, writes version.json and V{ver}.zip) ---
if [[ $BUILD -eq 1 ]] && ! (cd "$FE_ROOT" && npm run build-web) < /dev/null > "$WORK/build.log" 2>&1; then
  # Compiler errors with their location; fall back to the end of the log for other failures.
  sed $'s/\033\\[[0-9;]*m//g' "$WORK/build.log" > "$WORK/build.txt"
  if grep -q '\[ERROR\]' "$WORK/build.txt"; then
    grep -A 6 '\[ERROR\]' "$WORK/build.txt" | awk 'NR <= 80' >&2
  else
    tail -15 "$WORK/build.txt" >&2
  fi
  die "build failed; nothing was uploaded"
fi

# --- 3. Check the build output ---
[[ -f "$FE_ROOT/version.json" ]] || die "missing ART-ERP-FE/version.json"
VER="$(json_version "$FE_ROOT/version.json")"
[[ "$VER" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "invalid latestVersion in ART-ERP-FE/version.json: '$VER'"
ZIP="$FE_ROOT/V$VER.zip"
[[ -f "$ZIP" ]] || die "missing $ZIP"
unzip -tqq "$ZIP" > /dev/null 2>&1 || die "zip is damaged: $ZIP"
# index.html must be at the zip root and point to this version's folder.
unzip -p "$ZIP" index.html > "$WORK/index.html" 2>/dev/null || die "index.html is not at the root of $ZIP"
grep -qF "/V$VER/" "$WORK/index.html" || die "index.html in $ZIP does not point to /V$VER/"
FILES="$(unzip -Z1 "$ZIP" | grep -vc '/$')"

if [[ $DRY_RUN -eq 1 ]]; then
  echo "DRY RUN $ENV_NAME: live=$OLD_VER local=$VER files=$FILES target=$REMOTE_ROOT/V$VER"
  exit 0
fi

# --- 4. Upload the zip ---
scp -q "${SSH_OPTS[@]}" "$ZIP" "$DEST:$REMOTE_ROOT/V$VER.zip" \
  || die "zip upload failed; the site still runs $OLD_VER"

# --- 5. Expand into V{ver} (never the site root), check every file size, remove the uploaded zip ---
RESULT="$(remote_ps "
  \$zip = \"\$root/V$VER.zip\"; \$dest = \"\$root/V$VER\"; \$n = 0
  if ((Get-FileHash -LiteralPath \$zip).Hash -ne '$(sha "$ZIP")') { throw 'uploaded zip hash mismatch' }
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  \$archive = [IO.Compression.ZipFile]::OpenRead(\$zip)
  try {
    foreach (\$e in \$archive.Entries) {
      if (\$e.FullName.EndsWith('/')) { continue }
      \$file = [IO.Path]::Combine(\$dest, \$e.FullName)
      [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName(\$file))
      [IO.Compression.ZipFileExtensions]::ExtractToFile(\$e, \$file, \$true)
      if ((New-Object IO.FileInfo \$file).Length -ne \$e.Length) { throw \"wrong size: \$(\$e.FullName)\" }
      \$n++
    }
  } finally { \$archive.Dispose() }
  Remove-Item -LiteralPath \$zip -Force
  \"EXPANDED \$n\"
")" || die "lost connection while expanding; the site still runs $OLD_VER"
[[ "$RESULT" == "EXPANDED $FILES" ]] || die "expand failed: ${RESULT:-no reply}; the site still runs $OLD_VER"

# --- 6. The new folder must be served correctly before clients are switched to it ---
CODE="$(fetch "${SITE_URL}V$VER/?t=$(date +%s)" "$WORK/served.html")"
[[ "$CODE" == "200" ]] || die "${SITE_URL}V$VER/ returned HTTP $CODE; version.json was not changed, the site still runs $OLD_VER"
[[ "$(sha "$WORK/served.html")" == "$(sha "$WORK/index.html")" ]] \
  || die "${SITE_URL}V$VER/ does not serve the new index.html; version.json was not changed, the site still runs $OLD_VER"

# --- 7. Switch clients to the new version ---
scp -q "${SSH_OPTS[@]}" "$FE_ROOT/version.json" "$DEST:$REMOTE_ROOT/version.json" \
  || die "V$VER is on the server but version.json upload failed; run again with --no-build"

# --- 8. Check the live version (local temp files are removed by the EXIT trap) ---
LIVE=""
for i in 1 2 3 4 5 6; do
  CODE="$(fetch "$PROD_FE_VERSION_URL?t=$(date +%s)" "$WORK/live.json")"
  if [[ "$CODE" == "200" ]]; then LIVE="$(json_version "$WORK/live.json")"; fi
  if [[ "$LIVE" == "$VER" ]]; then break; fi
  if [[ $i -lt 6 ]]; then sleep 5; fi
done
[[ "$LIVE" == "$VER" ]] || die "V$VER is deployed but $PROD_FE_VERSION_URL returned HTTP $CODE, version '${LIVE:-unknown}'"

echo "OK $ENV_NAME: $OLD_VER -> $VER files=$FILES"
echo "url=${SITE_URL}V$VER/ HTTP 200"
