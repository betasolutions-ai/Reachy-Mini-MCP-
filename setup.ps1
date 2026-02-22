# Reachy Mini MCP - Windows Setup Script
# Run this once from PowerShell in the project folder:
#   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
#   .\setup.ps1

$ErrorActionPreference = "Stop"
$ProjectDir = $PSScriptRoot

Write-Host "Setting up Reachy Mini MCP..." -ForegroundColor Cyan

# Step 1: Find a python.org Python (not uv-managed)
$PythonPath = $null

# Try Windows Launcher first (python.org installs register here)
$PyVersions = @("3.11", "3.12", "3.10")
foreach ($ver in $PyVersions) {
    try {
        $candidate = & py "-$ver" -c "import sys; print(sys.executable)" 2>$null
        if ($candidate -and (Test-Path $candidate)) {
            # Skip uv-managed Pythons
            $pythonDir = Split-Path $candidate -Parent
            if (-not (Test-Path "$pythonDir\uv.exe") -and $candidate -notmatch "uv") {
                $PythonPath = $candidate
                Write-Host "Found Python $ver at: $PythonPath" -ForegroundColor Green
                break
            }
        }
    } catch {}
}

if (-not $PythonPath) {
    Write-Host "ERROR: No python.org Python found." -ForegroundColor Red
    Write-Host "Install Python 3.11 from https://python.org/downloads (not Microsoft Store, not uv)" -ForegroundColor Yellow
    Write-Host "Then re-run this script." -ForegroundColor Yellow
    exit 1
}

# Step 2: Remove any broken venv
$VenvPath = Join-Path $ProjectDir ".venv"
if (Test-Path $VenvPath) {
    Write-Host "Removing existing .venv..." -ForegroundColor Yellow
    Remove-Item $VenvPath -Recurse -Force
}

# Step 3: Create fresh venv with python.org Python
Write-Host "Creating virtual environment..." -ForegroundColor Cyan
& $PythonPath -m venv $VenvPath
if (-not $?) { Write-Host "Failed to create venv" -ForegroundColor Red; exit 1 }

$PipPath = Join-Path $VenvPath "Scripts\pip.exe"
$VenvPython = Join-Path $VenvPath "Scripts\python.exe"

# Step 4: Install dependencies
Write-Host "Installing dependencies..." -ForegroundColor Cyan
& $PipPath install --upgrade pip
& $PipPath install fastmcp openai "websockets>=13.0" nest-asyncio numpy httpx

# Step 5: Install reachy-mini SDK from git
Write-Host "Installing reachy-mini SDK (this may take a minute)..." -ForegroundColor Cyan
& $PipPath install "git+https://github.com/pollen-robotics/reachy_mini.git@develop#egg=reachy-mini[mujoco]"

if ($?) {
    Write-Host "`nDone! Virtual environment is ready at:" -ForegroundColor Green
    Write-Host "  $VenvPython" -ForegroundColor White
    Write-Host "`nYour Claude Desktop config should point to:" -ForegroundColor Cyan
    Write-Host "  `"command`": `"$VenvPython`"" -ForegroundColor White
    Write-Host "  `"args`": [`"$ProjectDir\src\server.py`"]" -ForegroundColor White
    Write-Host "`nRestart Claude Desktop to pick up the changes." -ForegroundColor Green
} else {
    Write-Host "Installation failed. Check the error above." -ForegroundColor Red
    exit 1
}
