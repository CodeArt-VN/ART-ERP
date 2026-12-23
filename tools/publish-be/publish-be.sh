#!/usr/bin/env bash
# BE publish: build → hash → download server hash → compare → copy changed files straight into the
#             matching server folders → verify → push new hash → health check → clean up.
# Env comes from .env/worktree.env → CURRENT_ENV. Working files live in tools/temp/publish-be.
#
# Usage:
#   ./tools/publish-be/publish-be.sh             # Full publish
#   ./tools/publish-be/publish-be.sh --no-build  # Deploy the existing API/bin/publish
#   ./tools/publish-be/publish-be.sh --dry-run   # Compare only: no build, nothing written to the server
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
DMS_ROOT="$REPO_ROOT/ART-DMS"
PUBLISH_DIR="$DMS_ROOT/API/bin/publish"
WORK="$REPO_ROOT/tools/temp/publish-be"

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
for name in BE_DEPLOY_SSH_USER BE_DEPLOY_SSH_HOSTNAME SSH_BACKEND_PATH BE_DEPLOY_HEALTH_URL; do
  [[ -n "${!name:-}" ]] || die "$name is empty in $ENV_FILE"
done
# publish.pubxml is the only profile that writes to API/bin/publish.
[[ "${BE_PUBLISH_PROFILE:-publish}" == "publish" ]] || die "BE_PUBLISH_PROFILE must be 'publish'"

ENV_NAME="${CURRENT_ENV%.env}"
DEST="$BE_DEPLOY_SSH_USER@$BE_DEPLOY_SSH_HOSTNAME"
SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=15 -o StrictHostKeyChecking=accept-new)
REMOTE_ROOT="$(printf '%s' "$SSH_BACKEND_PATH" | tr '\\' '/')"
REMOTE_HASH="$REMOTE_ROOT/bin/deploy-hash.json"
# The FE root is a static page and answers 200 without the API, so ask the BE itself (HealthController).
HEALTH_URL="${BE_DEPLOY_HEALTH_URL%/}/api/v1/health?version"

# Run PowerShell on the server; stdin is passed through.
# EncodedCommand: no quoting or backslash handling between bash, cmd and PowerShell.
remote_ps() {
  local encoded
  encoded="$(printf '%s' "\$ErrorActionPreference='Stop'; \$ProgressPreference='SilentlyContinue'; \$root='${REMOTE_ROOT//\'/\'\'}'; $1" \
    | iconv -f UTF-8 -t UTF-16LE | base64 | tr -d '\n')"
  ssh "${SSH_OPTS[@]}" "$DEST" "powershell -NoProfile -EncodedCommand $encoded" | tr -d '\r'
}

cleanup() { rm -rf "$WORK"; rmdir "$REPO_ROOT/tools/temp" 2>/dev/null || true; }
trap cleanup EXIT
rm -rf "$WORK"
mkdir -p "$WORK/package"

# --- 1. Build ---
if [[ $BUILD -eq 1 ]] && ! "$DMS_ROOT/scripts/build-dms.sh" prod > "$WORK/build.log" 2>&1; then
  # Compiler/MSBuild errors only; fall back to the end of the log for other failures (VM, share...).
  tr -d '\r' < "$WORK/build.log" | grep -E '(: |^)(fatal )?error [A-Z]+[0-9]+' | sed 's/^ *//' | sort -u >&2 \
    || tail -3 "$WORK/build.log" >&2
  die "build failed; nothing was uploaded"
fi
[[ -f "$PUBLISH_DIR/bin/API.dll" && -f "$PUBLISH_DIR/Web.config" ]] || die "incomplete publish output: $PUBLISH_DIR"

# --- 2. Hash local files (list format: path|sha256) ---
(cd "$PUBLISH_DIR" && find . -type f ! -name '.DS_Store' ! -path './bin/deploy-hash.json' -exec shasum -a 256 {} +) \
  | sed -E 's/^([0-9a-f]{64}) [ *]\.\/(.*)$/\2|\1/' | LC_ALL=C sort > "$WORK/local.txt"
{
  echo '{"files":['
  awk -F'|' '{printf "%s  {\"path\":\"%s\",\"hash\":\"%s\"}", (NR>1 ? ",\n" : ""), $1, $2}' "$WORK/local.txt"
  printf '\n]}\n'
} > "$WORK/deploy-hash.json"

# --- 3. Download the server hash file ---
# A failed connection must stop here, not look like a first deploy.
STATE="$(remote_ps "if (Test-Path -LiteralPath \"\$root/bin/deploy-hash.json\") { 'HASH_FOUND' } else { 'HASH_MISSING' }" < /dev/null)" \
  || die "cannot reach server; nothing was uploaded"
case "$STATE" in
  HASH_FOUND)
    scp -q "${SSH_OPTS[@]}" "$DEST:$REMOTE_HASH" "$WORK/server-hash.json" || die "cannot download server hash"
    tr -d '\r' < "$WORK/server-hash.json" \
      | sed -nE 's/.*"path":"(\.\/)?([^"]+)","hash":"([0-9a-f]{64})".*/\2|\3/p' | LC_ALL=C sort > "$WORK/server.txt"
    [[ -s "$WORK/server.txt" ]] || die "server deploy-hash.json is unreadable; delete it to force a full deploy"
    ;;
  HASH_MISSING)
    : > "$WORK/server.txt"
    ;;
  *) die "unexpected reply from server: $STATE" ;;
esac

# --- 4. Compare ---
awk -F'|' -v old="$WORK/server.txt" '
  BEGIN { while ((getline line < old) > 0) { split(line, a, "|"); h[a[1]] = a[2] } }
  !($1 in h) { print "NEW|" $1; next }
  h[$1] != $2 { print "CHANGED|" $1 }
' "$WORK/local.txt" > "$WORK/changes.txt"
# Root *.config and Uploads/ belong to the server: create when missing, never overwrite.
{ grep -E '^[A-Z]+\|(Uploads/|[^/]+\.config$)' "$WORK/changes.txt" || true; } | cut -d'|' -f2- > "$WORK/protected.txt"
: > "$WORK/kept.txt"
if [[ -s "$WORK/protected.txt" ]]; then
  remote_ps "foreach (\$f in ([Console]::In.ReadToEnd() -split \"\`n\")) { if (\$f -and (Test-Path -LiteralPath \"\$root/\$f\")) { \$f } }; 'CHECK_OK'" \
    < "$WORK/protected.txt" > "$WORK/kept.txt" || die "cannot check server files; nothing was uploaded"
  grep -qx 'CHECK_OK' "$WORK/kept.txt" || die "server file check did not finish; nothing was uploaded"
fi
cut -d'|' -f2- "$WORK/changes.txt" \
  | awk -v kept="$WORK/kept.txt" 'BEGIN { while ((getline l < kept) > 0) k[l] } !($0 in k)' > "$WORK/upload.txt"
UPLOADS="$(wc -l < "$WORK/upload.txt" | tr -d ' ')"
SUMMARY="new=$(grep -c '^NEW|' "$WORK/changes.txt" || true) changed=$(grep -c '^CHANGED|' "$WORK/changes.txt" || true)"
{ grep -vx 'CHECK_OK' "$WORK/kept.txt" || true; } | sed 's/^/KEPT (server version not overwritten): /'

if [[ $DRY_RUN -eq 1 ]]; then
  cat "$WORK/changes.txt"
  echo "DRY RUN $ENV_NAME: $SUMMARY, $UPLOADS file(s) would be uploaded"
  exit 0
fi

if [[ "$UPLOADS" -gt 0 ]]; then
  # --- 5. Copy changed files to the temp package, keeping their folders ---
  while IFS= read -r file; do
    mkdir -p "$WORK/package/$(dirname "$file")"
    cp "$PUBLISH_DIR/$file" "$WORK/package/$file"
  done < "$WORK/upload.txt"

  # --- 6. Copy into the matching server folders (merge; nothing on the server is deleted) ---
  scp -q -r "${SSH_OPTS[@]}" "$WORK/package/"* "$DEST:$REMOTE_ROOT/" \
    || die "copy failed part-way; the server may have mixed files. Hash was not updated, so running again re-copies them"

  # --- 7. Verify every copied file on the server ---
  awk -F'|' 'NR==FNR { want[$0]; next } $1 in want' "$WORK/upload.txt" "$WORK/local.txt" > "$WORK/verify.txt"
  remote_ps "foreach (\$l in ([Console]::In.ReadToEnd() -split \"\`n\")) { if (-not \$l) { continue }; \$p, \$h = \$l -split '\|'; \$f = \"\$root/\$p\"; if (-not (Test-Path -LiteralPath \$f)) { \"BAD missing \$p\" } elseif ((Get-FileHash -LiteralPath \$f).Hash -ne \$h) { \"BAD hash \$p\" } }; 'VERIFY_DONE'" \
    < "$WORK/verify.txt" > "$WORK/verified.txt" || die "cannot verify files on server"
  if grep '^BAD' "$WORK/verified.txt" >&2; then die "some files are wrong on the server; hash was not updated"; fi
  grep -qx 'VERIFY_DONE' "$WORK/verified.txt" || die "verify did not finish; hash was not updated"

  # --- 8. Push the new hash for the next compare ---
  scp -q "${SSH_OPTS[@]}" "$WORK/deploy-hash.json" "$DEST:$REMOTE_HASH" \
    || die "files are deployed but the new hash was not saved; the next publish will copy them again"
fi

# --- 9. Health check (local temp files are removed by the EXIT trap) ---
CODE=000
for i in 1 2 3 4 5 6; do
  CODE="$(curl -s -o "$WORK/health.json" -H 'Accept: application/json' -w '%{http_code}' --connect-timeout 10 --max-time 60 "$HEALTH_URL" || true)"
  if [[ "$CODE" == "200" ]]; then break; fi
  if [[ $i -lt 6 ]]; then sleep 5; fi
done
[[ "$CODE" == "200" ]] || die "files are deployed but $HEALTH_URL returned HTTP $CODE"

health_field() { sed -nE "s/.*\"$1\":\"([^\"]*)\".*/\1/p" "$WORK/health.json" | head -1; }
echo "OK $ENV_NAME: $SUMMARY uploaded=$UPLOADS health=HTTP $CODE"
echo "version=$(health_field version) buildTime=$(health_field buildTime)"
