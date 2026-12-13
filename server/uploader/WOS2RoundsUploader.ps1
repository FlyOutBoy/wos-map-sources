<#
WOS2 stats uploader: sends the files the map writes to YOUR server
(Documents\Warcraft III\CustomMapData\save\):
  WOS2_rounds_<id>_rNN.txt   per-round damage sources and builds
  WOS2_bot_match_<id>*.txt   the match report (also after WOS2 App renamed it to *_sent.txt);
                             includeMatchReports = false turns this off
Windows PowerShell 5.1, nothing to install. Files are only read: WOS2 App keeps sending the
match report to the ranking bot as before.

  powershell -NoProfile -ExecutionPolicy Bypass -File WOS2RoundsUploader.ps1          # loop
  powershell -NoProfile -ExecutionPolicy Bypass -File WOS2RoundsUploader.ps1 -Once    # one pass

Settings: uploader.config.json next to this script (serverUrl, uploadKey, intervalSeconds...).
At most one request per intervalSeconds (minimum 60 in loop mode); files are never renamed,
what was sent is remembered in %LOCALAPPDATA%\WOS2 RoundLog Uploader\sent.txt.
#>
param(
    [switch]$Once,
    [string]$Config = (Join-Path $PSScriptRoot 'uploader.config.json')
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$settings = Get-Content -LiteralPath $Config -Raw -Encoding UTF8 | ConvertFrom-Json
function Get-Setting([string]$Name, $Default) {
    if ($settings.PSObject.Properties.Name -contains $Name -and $null -ne $settings.$Name -and "$($settings.$Name)" -ne '') {
        return $settings.$Name
    }
    return $Default
}

$serverUrl = [string](Get-Setting 'serverUrl' '')
$uploadKey = [string](Get-Setting 'uploadKey' '')
$saveFolder = [Environment]::ExpandEnvironmentVariables([string](Get-Setting 'saveFolder' '%USERPROFILE%\Documents\Warcraft III\CustomMapData\save'))
$interval = [int](Get-Setting 'intervalSeconds' 60)
$maxFiles = [int](Get-Setting 'maxFilesPerRequest' 30)
$maxBytes = [int](Get-Setting 'maxBytesPerRequest' 900000)
$includeSolo = [bool](Get-Setting 'includeSolo' $false)
$includeReports = [bool](Get-Setting 'includeMatchReports' $true)
$stateFolder = [Environment]::ExpandEnvironmentVariables([string](Get-Setting 'stateFolder' '%LOCALAPPDATA%\WOS2 RoundLog Uploader'))
if (-not $Once -and $interval -lt 60) { $interval = 60 }
if ($serverUrl -eq '') { throw "serverUrl is empty in $Config" }

New-Item -ItemType Directory -Force -Path $stateFolder | Out-Null
$sentPath = Join-Path $stateFolder 'sent.txt'
$logPath = Join-Path $stateFolder 'uploader.log'
$clientPath = Join-Path $stateFolder 'client-id.txt'
if (-not (Test-Path -LiteralPath $clientPath)) {
    [IO.File]::WriteAllText($clientPath, [Guid]::NewGuid().ToString('N'))
}
$clientId = ([IO.File]::ReadAllText($clientPath)).Trim()

function Write-Log([string]$Text) {
    $line = '{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $Text
    Write-Host $line
    if ((Test-Path -LiteralPath $logPath) -and (Get-Item -LiteralPath $logPath).Length -gt 1MB) {
        Move-Item -LiteralPath $logPath -Destination ($logPath + '.old') -Force
    }
    [IO.File]::AppendAllText($logPath, $line + [Environment]::NewLine, [Text.Encoding]::UTF8)
}

function Get-Sent {
    $set = @{}
    if (Test-Path -LiteralPath $sentPath) {
        foreach ($line in [IO.File]::ReadAllLines($sentPath)) {
            $parts = $line.Split('|')
            if ($parts.Length -ge 2) { $set[$parts[0] + '|' + $parts[1]] = $true }
        }
    }
    return $set
}

function Get-Signature([IO.FileInfo]$File) {
    # A match report is remembered by its match id: WOS2 App renames it (_sent, _ignored...).
    if ($File.Name -match '^WOS2_bot_match_([0-9]+(-[0-9]+)*)') { return 'match:' + $Matches[1] + '|0' }
    return $File.Name + '|' + $File.Length + ':' + $File.LastWriteTimeUtc.Ticks
}

function Get-Pending([hashtable]$Sent) {
    if (-not (Test-Path -LiteralPath $saveFolder)) { return @() }
    $cutoff = (Get-Date).AddSeconds(-5)
    $files = @(Get-ChildItem -LiteralPath $saveFolder -Filter 'WOS2_rounds_*.txt' -File |
        Where-Object { $_.Name -match '^WOS2_rounds_.+_(r\d+|snap)\.txt$' } |
        Where-Object { $includeSolo -or $_.Name -notlike 'WOS2_rounds_solo_*' })
    if ($includeReports) {
        $files += @(Get-ChildItem -LiteralPath $saveFolder -Filter 'WOS2_bot_match_*.txt' -File)
    }
    $seen = @{}
    $pending = @($files | Sort-Object LastWriteTimeUtc | Where-Object {
        $signature = Get-Signature $_
        $fresh = $_.LastWriteTime -lt $cutoff -and -not $Sent.ContainsKey($signature) -and -not $seen.ContainsKey($signature)
        $seen[$signature] = $true
        $fresh
    })
    return $pending
}

function Send-Batch([object[]]$Files) {
    $items = @()
    $bytes = 0
    foreach ($file in $Files) {
        if ($items.Count -ge $maxFiles) { break }
        if ($items.Count -gt 0 -and $bytes + $file.Length -gt $maxBytes) { break }
        $text = [IO.File]::ReadAllText($file.FullName, [Text.Encoding]::UTF8)
        if ($text.IndexOf('Z|n=') -lt 0) { continue }   # still being written by the map
        $items += [pscustomobject]@{ name = $file.Name; text = $text; file = $file }
        $bytes += $file.Length
    }
    if ($items.Count -eq 0) { return }
    $payload = [ordered]@{
        action = 'upload'
        key = $uploadKey
        client = $clientId
        files = @($items | ForEach-Object { [ordered]@{ name = $_.name; text = $_.text } })
    }
    $json = $payload | ConvertTo-Json -Depth 5 -Compress
    $body = [Text.Encoding]::UTF8.GetBytes($json)
    $response = Invoke-RestMethod -Uri $serverUrl -Method Post -Body $body -ContentType 'application/json; charset=utf-8' -TimeoutSec 120
    if (-not $response.ok) {
        $retry = 0
        if ($response.PSObject.Properties.Name -contains 'retryAfter') { $retry = [int]$response.retryAfter }
        Write-Log ("server refused: {0} (retry after {1}s)" -f $response.error, $retry)
        return
    }
    $done = New-Object System.Collections.Generic.List[string]
    foreach ($result in $response.results) {
        $item = $items | Where-Object { $_.name -eq $result.name } | Select-Object -First 1
        if ($null -eq $item) { continue }
        $note = ''
        if ($result.PSObject.Properties.Name -contains 'error') { $note = ' ' + $result.error }
        Write-Log ("{0}: {1}{2}" -f $result.name, $result.status, $note)
        if (@('stored', 'duplicate', 'skipped_test', 'rejected') -contains $result.status) {
            $done.Add((Get-Signature $item.file) + '|' + $result.status)
        }
    }
    if ($done.Count -gt 0) { [IO.File]::AppendAllLines($sentPath, $done) }
}

Write-Log ("uploader started: {0} -> {1} (every {2}s)" -f $saveFolder, $serverUrl, $interval)
while ($true) {
    try {
        $pending = @(Get-Pending (Get-Sent))
        if ($pending.Count -gt 0) { Send-Batch $pending }
    } catch {
        Write-Log ("upload failed, will retry: " + $_.Exception.Message)
    }
    if ($Once) { break }
    Start-Sleep -Seconds $interval
}
