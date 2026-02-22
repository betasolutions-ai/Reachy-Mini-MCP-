# Reachy Mini MCP — Setup Guide & Troubleshooting

A practical guide to get the Reachy Mini MCP server working with Claude Desktop on Windows, plus solutions to every issue encountered during development.

---

## What This Does

Reachy Mini MCP is a Model-Context-Protocol (MCP) server that gives Claude (or any AI) control over a Pollen Robotics Reachy Mini robot. Once connected, Claude can:

- **Speak** (`speak`) — text-to-speech with optional synchronized motion markers like `[move:curious1]`
- **Listen** (`listen`) — speech-to-text via microphone
- **See** (`snap`) — capture a camera image
- **Move expressively** (`show`) — 12 built-in emotions + 81 professional Pollen choreographies
- **Look** (`look`) — precise head positioning (roll/pitch/yaw/z)
- **Rest** (`rest`) — put the robot into neutral, sleep, or wake it
- **Discover** (`discover`) — list available emotion/dance libraries

---

## Prerequisites

| Requirement | Notes |
|---|---|
| Python 3.10–3.12 | 3.13 is NOT supported |
| [Poetry](https://python-poetry.org/docs/#installation) | Dependency manager |
| [Reachy Mini SDK + Daemon](https://github.com/pollen-robotics/reachy_mini) | Must be running separately |
| [Claude Desktop](https://claude.ai/download) | The AI interface |
| Deepgram API key | Required for `listen()`; also used for TTS if no Grok key |
| Grok (xAI) API key | Optional — preferred TTS voice provider |

---

## Step 1 — Clone the Repository

```bash
git clone https://github.com/betasolutions-ai/Reachy-Mini-MCP-.git
cd Reachy-Mini-MCP-
```

---

## Step 2 — Install Dependencies

### Windows (Recommended)

Run the PowerShell setup script:

```powershell
.\setup.ps1
```

If PowerShell is blocked, use the CMD fallback:

```cmd
setup.bat
```

The script will:
- Find a compatible Python (3.10–3.12)
- Install/verify Poetry
- Run `poetry install` to pull all dependencies

### macOS / Linux

```bash
poetry install
```

> **macOS note:** Motor control works normally. For the MuJoCo simulator, use `mjpython` instead of `python` when starting the daemon.

---

## Step 3 — Start the Reachy Daemon

The daemon is the background service that exposes the robot's motor API. It must be running before starting the MCP server.

```bash
# Standard (Linux/Windows)
python -m reachy_mini.daemon.app.main

# macOS (MuJoCo requires mjpython)
mjpython -m reachy_mini.daemon.app.main
```

The daemon listens at `http://localhost:8000/api` by default.
To use a different port, set the environment variable:

```
REACHY_DAEMON_URL=http://localhost:8321/api
```

---

## Step 4 — Configure Claude Desktop

Open Claude Desktop's MCP configuration file:

| OS | Path |
|---|---|
| Windows | `%APPDATA%\Claude\claude_desktop_config.json` |
| macOS | `~/Library/Application Support/Claude/claude_desktop_config.json` |

Add the following block (adjust the path to match where you cloned the repo):

```json
{
  "mcpServers": {
    "reachy-mini": {
      "command": "poetry",
      "args": ["-C", "C:\\path\\to\\Reachy-Mini-MCP-", "run", "python", "src/server.py"],
      "env": {
        "DEEPGRAM_API_KEY": "your_deepgram_key_here",
        "XAI_API_KEY": "your_grok_key_here",
        "REACHY_MEDIA_BACKEND": "default_no_video"
      }
    }
  }
}
```

> **Windows path note:** Use double backslashes `\\` or forward slashes `/` in the path string.

### Environment Variables Reference

| Variable | Required | Default | Purpose |
|---|---|---|---|
| `DEEPGRAM_API_KEY` | Yes (for voice) | — | STT always; TTS if no Grok key |
| `XAI_API_KEY` | No | — | Grok Voice TTS (preferred, higher quality) |
| `GROK_VOICE` | No | `eve` | Grok voice: `ara`, `eve`, `leo`, `rex`, `sal` |
| `REACHY_DAEMON_URL` | No | `http://localhost:8000/api` | Daemon endpoint |
| `REACHY_MEDIA_BACKEND` | No | `no_media` | SDK backend; use `default_no_video` for audio-only |
| `REACHY_CONNECT_TIMEOUT` | No | `15` | SDK connection timeout in seconds |

---

## Step 5 — Restart Claude Desktop

After editing the config, fully quit and relaunch Claude Desktop. The `reachy-mini` tools will appear in the tool list.

---

## Step 6 — Test It

Ask Claude:

> "Use the reachy-mini tools to say hello and wave."

---

## Architecture Overview

```
Claude Desktop
    │ MCP Tool Call
    ▼
src/server.py  (FastMCP server)
    ├─ Motor tools (show, look, rest)
    │       └─► Daemon HTTP API  (http://localhost:8000/api)
    │                   └─► Robot / MuJoCo Simulator
    └─ Media tools (speak, listen, snap)
            └─► Reachy Mini SDK  (lazy singleton connection)
                        └─► Robot / Simulator
```

**Why two paths?**
Motor control was moved off the SDK and onto the daemon's HTTP API directly. This avoids SDK connection errors for movement commands and is faster and more reliable.

---

## Troubleshooting

### "SDK isn't installed or connected" error on `show()`

**Cause:** You are running an old version of the server where `show()` used the SDK.
**Fix:** Pull the latest code and restart Claude Desktop.

```bash
git pull origin claude/explain-codebase-mlwwfliy8m8rzk9p-FVM4M
```

Then restart Claude Desktop.

---

### Claude Desktop hangs / tools never respond

**Cause:** `get_robot()` was waiting indefinitely for an SDK connection.
**Fix:** This is resolved in the current codebase with a configurable timeout (`REACHY_CONNECT_TIMEOUT`, default 15 s). If it still hangs, check that the daemon is running.

---

### `show()` or `look()` returns a daemon connection error

**Cause:** The Reachy daemon isn't running, or it's on a different port.
**Fix:**
1. Start the daemon (see Step 3).
2. If using a non-default port, set `REACHY_DAEMON_URL` in the Claude Desktop config env block.

---

### Audio overlaps with movement during `speak()`

**Cause:** Moves were being dispatched simultaneously with speech in older builds.
**Fix:** Resolved — moves are now sequenced before speech chunks to prevent overlap.

---

### Echo heard in microphone after `speak()` when `listen_after` is set

**Cause:** `listen()` was capturing while the speaker was still active.
**Fix:** Resolved — the server now polls the daemon until all moves are complete before activating the microphone.

---

### `poetry` not found on Windows

**Cause:** Poetry is not on the system PATH for the user running Claude Desktop.
**Fix options:**
1. Use the full path to `poetry.exe` in the `"command"` field of `claude_desktop_config.json`.
2. Re-run `setup.ps1` which installs Poetry and adds it to the user PATH, then restart your terminal and Claude Desktop.

---

### `python` not found or wrong version

**Cause:** No Python 3.10–3.12 on PATH, or Python 3.13 is active.
**Fix:** Install Python 3.10, 3.11, or 3.12 from [python.org](https://www.python.org/downloads/) and ensure it is on your PATH. Run `setup.ps1` again — it will auto-detect the right version.

---

### Changes to `server.py` don't take effect

**Cause:** Claude Desktop caches the MCP server process.
**Fix:** Fully quit and relaunch Claude Desktop after any code or config change.

---

## Choreographed Speech

Embed motion markers directly in text passed to `speak()`:

```
"[move:curious1] Hmm, that's interesting. [move:excited1] Oh wow, I love it!"
```

The robot will perform each named move at the point in the sentence where it appears, synchronized with TTS playback.

Use `discover(library="emotions")` to see all available move names.

---

## Quick Reference

```bash
# 1. Start daemon
python -m reachy_mini.daemon.app.main

# 2. (Optional) Test server directly
poetry run python src/server.py

# 3. Restart Claude Desktop after config/code changes

# 4. Pull latest fixes
git pull origin claude/explain-codebase-mlwwfliy8m8rzk9p-FVM4M
```
