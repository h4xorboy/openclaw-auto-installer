#!/bin/bash
# ============================================================
# OpenClaw Auto Installer - Uninstaller
# Usage: ./uninstall.sh
# ============================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}"
echo "  ╔══════════════════════════════════════════════╗"
echo "  ║       🦅 OpenClaw Uninstaller                ║"
echo "  ╚══════════════════════════════════════════════╝"
echo -e "${NC}"

read -rp "This will remove OpenClaw and all config. Continue? [y/N]: " confirm
if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
    echo "Aborted."
    exit 0
fi

# Stop gateway if running
if command -v openclaw &>/dev/null; then
    echo -e "${YELLOW}[⚠]${NC} Stopping OpenClaw gateway..."
    openclaw gateway stop 2>/dev/null || true
fi

# Remove npm package
if command -v openclaw &>/dev/null; then
    echo -e "${YELLOW}[⚠]${NC} Removing OpenClaw npm package..."
    npm uninstall -g openclaw 2>/dev/null || true
fi

# Remove config
if [ -d "$HOME/.openclaw" ]; then
    echo -e "${YELLOW}[⚠]${NC} Removing ~/.openclaw..."
    rm -rf "$HOME/.openclaw"
fi

# Remove git credentials (only if we created them)
if [ -f "$HOME/.git-credentials" ]; then
    echo -e "${YELLOW}[⚠]${NC} Removing git credentials..."
    rm -f "$HOME/.git-credentials"
fi

echo -e "${GREEN}[✓]${NC} OpenClaw has been completely removed."
echo ""
