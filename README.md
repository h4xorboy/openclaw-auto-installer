# 🦅 OpenClaw Auto Installer

One-click installer for [OpenClaw](https://github.com/openclaw/openclaw) — AI-powered personal assistant gateway.

## Quick Install (One-Liner)

```bash
curl -sSL https://raw.githubusercontent.com/dikurdikur/openclaw-auto-installer/main/install.sh | bash
```

## Manual Install

```bash
git clone https://github.com/dikurdikur/openclaw-auto-installer.git
cd openclaw-auto-installer
chmod +x install.sh
./install.sh
```

## What It Does

- ✅ Installs Node.js dependencies (if missing)
- ✅ Installs OpenClaw via npm
- ✅ Configures API keys (OpenRouter, NVIDIA, Telegram, GitHub)
- ✅ Sets up secure gateway token
- ✅ Configures model defaults (Owl Alpha)
- ✅ Optionally starts the gateway

## Requirements

- Linux / macOS / WSL
- `curl`, `git`
- Node.js v20+ (installer will warn if missing)

## Configuration

On first run, the installer will prompt you for:

| Key | Required | Description |
|-----|----------|-------------|
| OpenRouter API Key | ✅ Yes | Get from [openrouter.ai](https://openrouter.ai) |
| NVIDIA API Key | ❌ No | Get from [nvidia.com](https://integrate.api.nvidia.com) |
| Telegram Bot Token | ❌ No | Get from [@BotFather](https://t.me/BotFather) |
| Telegram User ID | ❌ No | Your Telegram numeric ID |
| GitHub Token | ❌ No | For private repo access |

Config is saved to `.env` in the repo directory for future runs.

## Uninstall

```bash
chmod +x uninstall.sh
./uninstall.sh
```

## After Install

```bash
openclaw gateway start    # Start the gateway
openclaw gateway stop     # Stop the gateway
openclaw gateway restart  # Restart the gateway
openclaw gateway status   # Check status
```

Dashboard: `http://localhost:18789`

## Repo Structure

```
openclaw-auto-installer/
├── install.sh       # Main installer
├── uninstall.sh     # Clean uninstaller
├── .env             # Your config (auto-generated, gitignored)
└── README.md        # This file
```

## License

MIT
