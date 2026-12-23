# Runs on the server. Merges the files in $Zip into the matching folders of $Root.
# Never deletes other server files. Replaced files are backed up and restored if anything fails.
param(
    [Parameter(Mandatory = $true)][string]$Root,
    [Parameter(Mandatory = $true)][string]$Zip,
    [Parameter(Mandatory = $true)][string]$EnvName,
    [Parameter(Mandatory = $true)][string]$Tag
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

# Absolute paths only: .NET file calls do not follow the PowerShell location.
$zipPath = Join-Path $PSScriptRoot $Zip
$extract = "$zipPath.extracted"
$backupRoot = Join-Path $PSScriptRoot "be-deploy-backup\$EnvName"
$backup = Join-Path $backupRoot $Tag
$offline = Join-Path $Root 'app_offline.htm'

function Copy-WithRetry([string]$From, [string]$To) {
    New-Item -ItemType Directory -Force -Path (Split-Path $To) | Out-Null
    for ($i = 1; ; $i++) {
        try { [IO.File]::Copy($From, $To, $true); return }
        catch { if ($i -ge 15) { throw }; Start-Sleep -Seconds 1 }
    }
}

$ownsOffline = $false
$replaced = @()
$created = @()
$code = 0
try {
    if (-not (Test-Path -LiteralPath $Root -PathType Container)) { throw "Remote dir not found: $Root" }
    Expand-Archive -LiteralPath $zipPath -DestinationPath $extract -Force
    $files = @(Get-ChildItem -LiteralPath $extract -Recurse -File -Force)
    if ($files.Count -eq 0) { throw 'Package is empty' }

    # Plan and back up before touching the site.
    $plan = @()
    foreach ($f in $files) {
        $rel = $f.FullName.Substring($extract.Length + 1)
        $dest = Join-Path $Root $rel
        $exists = Test-Path -LiteralPath $dest
        if ($exists) {
            if ((Get-FileHash -LiteralPath $f.FullName).Hash -eq (Get-FileHash -LiteralPath $dest).Hash) { continue }
            # Server-owned: create when missing, never overwrite.
            if ($rel -match '^(Uploads\\|[^\\]+\.config$)') { Write-Output "KEPT $rel"; continue }
            Copy-WithRetry $dest (Join-Path $backup $rel)
        }
        $plan += [pscustomobject]@{ Src = $f.FullName; Rel = $rel; Dest = $dest; Exists = $exists }
    }

    if ($plan.Count) {
        # app_offline.htm unloads the app so DLLs are replaced as one unit.
        if (-not (Test-Path -LiteralPath $offline)) {
            [IO.File]::WriteAllText($offline, 'Updating, please retry in a moment.')
            $ownsOffline = $true
            Start-Sleep -Seconds 2
        }
        foreach ($p in $plan) {
            if ($p.Exists) { $replaced += $p } else { $created += $p }
            Copy-WithRetry $p.Src $p.Dest
        }
        foreach ($p in $plan) {
            if ((Get-FileHash -LiteralPath $p.Src).Hash -ne (Get-FileHash -LiteralPath $p.Dest).Hash) {
                throw "Hash mismatch after copy: $($p.Rel)"
            }
        }
    }
    if ($replaced.Count) { Write-Output "Backup: $backup" }
    # Keep the 3 newest backups of this env.
    if (Test-Path -LiteralPath $backupRoot) {
        Get-ChildItem -LiteralPath $backupRoot -Directory | Sort-Object Name -Descending | Select-Object -Skip 3 |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Output "APPLY_OK replaced=$($replaced.Count) created=$($created.Count)"
} catch {
    $code = 1
    [Console]::Error.WriteLine("APPLY FAILED: $($_.Exception.Message)")
    $restoreFailed = @()
    foreach ($p in $replaced) {
        try {
            $old = Join-Path $backup $p.Rel
            if ((Get-FileHash -LiteralPath $old).Hash -ne (Get-FileHash -LiteralPath $p.Dest).Hash) { Copy-WithRetry $old $p.Dest }
        } catch { $restoreFailed += $p.Rel }
    }
    foreach ($p in $created) {
        try { if (Test-Path -LiteralPath $p.Dest) { Remove-Item -LiteralPath $p.Dest -Force } } catch { $restoreFailed += $p.Rel }
    }
    if ($restoreFailed.Count) { [Console]::Error.WriteLine("ROLLBACK INCOMPLETE: $($restoreFailed -join ', '). Backup: $backup") }
    else { [Console]::Error.WriteLine('Rolled back to the previous files.') }
} finally {
    if ($ownsOffline) { Remove-Item -LiteralPath $offline -Force -ErrorAction SilentlyContinue }
    Remove-Item -LiteralPath $extract -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $PSCommandPath -Force -ErrorAction SilentlyContinue
}
exit $code
