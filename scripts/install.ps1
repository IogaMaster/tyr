$ErrorActionPreference = "Stop"

$Repo = "https://github.com/IogaMaster/tyr.git"

if (-not (Get-Command odin -ErrorAction SilentlyContinue)) {
    Write-Error "Error: 'odin' is not installed or not in PATH."
    exit 1
}

$OdinRoot = (odin root).Trim().TrimEnd('\', '/')
$SharedDir = Join-Path $OdinRoot "shared"
$Dest = Join-Path $SharedDir "tyr"
$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("tyr-install-" + [guid]::NewGuid().ToString())

try {
    git clone --depth 1 --filter=blob:none --sparse $Repo $TmpDir | Out-Null
    git -C $TmpDir sparse-checkout set tyr | Out-Null

    if (Test-Path $Dest) {
        Write-Host "Updating tyr in $Dest..."
        Remove-Item -Recurse -Force $Dest
    } else {
        Write-Host "Installing tyr to $Dest..."
    }

    New-Item -ItemType Directory -Force -Path $SharedDir | Out-Null
    Copy-Item -Recurse -Force (Join-Path $TmpDir "tyr") $SharedDir
} finally {
    if (Test-Path $TmpDir) {
        Remove-Item -Recurse -Force $TmpDir
    }
}

Write-Host 'Done! You can now use: import "shared:tyr"'
