@echo off
setlocal enabledelayedexpansion

echo Setting up Reachy Mini MCP...

:: Find a python.org Python via Windows Launcher
set PYTHON_PATH=
for %%V in (3.11 3.12 3.10) do (
    if not defined PYTHON_PATH (
        py -%%V -c "import sys; print(sys.executable)" >"%TEMP%\pypath.txt" 2>nul
        if not errorlevel 1 (
            set /p PYTHON_PATH=<"%TEMP%\pypath.txt"
            echo Found Python %%V at: !PYTHON_PATH!
        )
    )
)

if not defined PYTHON_PATH (
    echo.
    echo ERROR: No Python found via Windows Launcher.
    echo Install Python 3.11 from https://python.org/downloads
    echo ^(NOT Microsoft Store, NOT uv^)
    echo Then re-run this script.
    pause
    exit /b 1
)

:: Remove broken venv
if exist ".venv" (
    echo Removing existing .venv...
    rmdir /s /q .venv
)

:: Create fresh venv
echo Creating virtual environment...
"!PYTHON_PATH!" -m venv .venv
if errorlevel 1 ( echo Failed to create venv & pause & exit /b 1 )

:: Install dependencies
echo Installing dependencies...
.venv\Scripts\pip install --upgrade pip
.venv\Scripts\pip install fastmcp openai "websockets>=13.0" nest-asyncio numpy httpx

:: Install reachy-mini SDK
echo Installing reachy-mini SDK (this may take a minute)...
.venv\Scripts\pip install "git+https://github.com/pollen-robotics/reachy_mini.git@develop#egg=reachy-mini[mujoco]"

if errorlevel 1 (
    echo Installation failed. Check the error above.
    pause
    exit /b 1
)

echo.
echo Done! Your .venv\Scripts\python.exe is ready.
echo Restart Claude Desktop to pick up the changes.
pause
