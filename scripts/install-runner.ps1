# Install or upgrade agentpilot-runner on Windows (amd64).
# Usage (PowerShell):
#   irm https://raw.githubusercontent.com/agailloty/agentpilot/main/scripts/install-runner.ps1 | iex
param(
    [string]$Version = $(if ($env:AGENTPILOT_VERSION) { $env:AGENTPILOT_VERSION } else { 'latest' }),
    [string]$InstallDir = $(if ($env:AGENTPILOT_INSTALL_DIR) { $env:AGENTPILOT_INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA 'agentpilot\bin' })
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$repo = 'agailloty/agentpilot'
$asset = 'agentpilot-runner_windows_amd64.zip'
$binName = 'agentpilot-runner.exe'

if ($env:OS -ne 'Windows_NT') {
    throw 'This script is for Windows. On Linux, use scripts/install-runner.sh.'
}
if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64') {
    throw "Unsupported architecture '$($env:PROCESSOR_ARCHITECTURE)' (only windows_amd64 is published)."
}

if ($Version -eq 'latest') {
    $baseUrl = "https://github.com/$repo/releases/latest/download"
} elseif ($Version -match '^v') {
    $baseUrl = "https://github.com/$repo/releases/download/$Version"
} else {
    $baseUrl = "https://github.com/$repo/releases/download/v$Version"
}

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("agentpilot-" + [System.IO.Path]::GetRandomFileName())
New-Item -ItemType Directory -Path $tmp | Out-Null

try {
    $checksumsPath = Join-Path $tmp 'checksums.txt'
    $zipPath = Join-Path $tmp $asset

    Write-Host "Downloading $asset ($Version)..."
    Invoke-WebRequest -Uri "$baseUrl/checksums.txt" -OutFile $checksumsPath -UseBasicParsing
    Invoke-WebRequest -Uri "$baseUrl/$asset" -OutFile $zipPath -UseBasicParsing

    $expected = $null
    foreach ($line in (Get-Content $checksumsPath)) {
        $parts = $line -split '\s+'
        if ($parts.Count -ge 2 -and $parts[1] -eq $asset) {
            $expected = $parts[0].ToLowerInvariant()
            break
        }
    }
    if (-not $expected) { throw "$asset not found in checksums.txt" }

    $actual = (Get-FileHash -Algorithm SHA256 -Path $zipPath).Hash.ToLowerInvariant()
    if ($expected -ne $actual) {
        throw "SHA-256 mismatch (expected $expected, got $actual)"
    }

    Expand-Archive -Path $zipPath -DestinationPath $tmp -Force
    $src = Join-Path $tmp $binName
    if (-not (Test-Path $src)) { throw "Archive does not contain $binName" }

    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    $dest = Join-Path $InstallDir $binName
    Copy-Item $src $dest -Force

    # Add InstallDir to user PATH and current session PATH if not already present.
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    $entries = @()
    if ($userPath) { $entries = $userPath -split ';' | Where-Object { $_ -ne '' } }
    if ($entries -notcontains $InstallDir) {
        $newPath = if ($userPath) { "$userPath;$InstallDir" } else { $InstallDir }
        [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
    }
    if (($env:Path -split ';') -notcontains $InstallDir) {
        $env:Path = "$InstallDir;$env:Path"
    }

    $installed = try { (& $dest --version 2>$null | Select-Object -First 1) } catch { $binName }
    Write-Host "Installed $installed to $dest"
    Write-Host ''
    Write-Host 'Start the runner:'
    Write-Host '  agentpilot-runner --server http://<SERVER_IP>:8080 --token <RUNNER_TOKEN> --roots C:\projects'
} finally {
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}
