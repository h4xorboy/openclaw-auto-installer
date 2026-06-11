#!/bin/bash
# ============================================================
# OpenClaw Auto Installer
# One-liner: curl -sSL https://raw.githubusercontent.com/dikurdikur/openclaw-auto-installer/main/install.sh | bash
# ============================================================

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$REPO_DIR/.env"

# ============================================================
# Banner
# ============================================================
banner() {
    echo -e "${CYAN}"
    echo "  ╔══════════════════════════════════════════════╗"
    echo "  ║       🦅 OpenClaw Auto Installer             ║"
    echo "  ║       One-click setup & deployment           ║"
    echo "  ╚══════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# ============================================================
# Utility Functions
# ============================================================
log_info()    { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[✓]${NC} $1"; }
log_warn()    { echo -e "${YELLOW}[⚠]${NC} $1"; }
log_error()   { echo -e "${RED}[✗]${NC} $1"; }

check_command() {
    command -v "$1" &>/dev/null
}

load_config() {
    if [ -f "$CONFIG_FILE" ]; then
        set -a
        source "$CONFIG_FILE"
        set +a
        return 0
    fi
    return 1
}

save_config() {
    cat > "$CONFIG_FILE" <<EOF
# OpenClaw Auto Installer Configuration
# Generated on $(date -u +"%Y-%m-%d %H:%M:%S UTC")

OPENROUTER_API_KEY=${OPENROUTER_API_KEY:-}
NVIDIA_API_KEY=${NVIDIA_API_KEY:-}
TELEGRAM_BOT_TOKEN=${TELEGRAM_BOT_TOKEN:-}
TELEGRAM_ALLOWED_ID=${TELEGRAM_ALLOWED_ID:-}
GITHUB_TOKEN=${GITHUB_TOKEN:-}
EOF
    chmod 600 "$CONFIG_FILE"
    log_success "Config saved to $CONFIG_FILE"
}

# ============================================================
# Pre-flight Checks
# ============================================================
preflight() {
    log_info "Running pre-flight checks..."

    local missing=()

    check_command curl || missing+=("curl")
    check_command git || missing+=("git")
    check_command node || missing+=("node")
    check_command npm || missing+=("npm")

    if [ ${#missing[@]} -gt 0 ]; then
        log_error "Missing required tools: ${missing[*]}"
        echo ""
        echo "Install them first:"
        echo "  Ubuntu/Debian: sudo apt update && sudo apt install -y curl git nodejs npm"
        echo "  macOS: brew install curl git node"
        echo "  Or install Node.js from https://nodejs.org (v20+ recommended)"
        exit 1
    fi

    local node_version
    node_version=$(node -v | cut -d'v' -f2 | cut -d'.' -f1)
    if [ "$node_version" -lt 20 ]; then
        log_warn "Node.js version is $node_version. Recommended: v20+"
    fi

    log_success "All pre-flight checks passed"
}

# ============================================================
# Configuration
# ============================================================
configure() {
    echo ""
    echo -e "${CYAN}═══ Configuration Setup ═══${NC}"
    echo ""

    load_config

    # OpenRouter API Key
    if [ -n "$OPENROUTER_API_KEY" ]; then
        echo -e "OpenRouter API Key: ${GREEN}already set${NC}"
        read -rp "Change? [y/N]: " change
        if [[ "$change" =~ ^[Yy]$ ]]; then
            read -rp "Enter OpenRouter API Key (sk-or-...): " OPENROUTER_API_KEY
        fi
    else
        read -rp "Enter OpenRouter API Key (sk-or-...): " OPENROUTER_API_KEY
    fi

    # NVIDIA API Key (optional)
    if [ -n "$NVIDIA_API_KEY" ]; then
        echo -e "NVIDIA API Key: ${GREEN}already set${NC}"
        read -rp "Change? [y/N]: " change
        if [[ "$change" =~ ^[Yy]$ ]]; then
            read -rp "Enter NVIDIA API Key (nvapi-..., or press Enter to skip): " NVIDIA_API_KEY
        fi
    else
        read -rp "Enter NVIDIA API Key (nvapi-..., or press Enter to skip): " NVIDIA_API_KEY
    fi

    # Telegram Bot Token (optional)
    if [ -n "$TELEGRAM_BOT_TOKEN" ]; then
        echo -e "Telegram Bot Token: ${GREEN}already set${NC}"
        read -rp "Change? [y/N]: " change
        if [[ "$change" =~ ^[Yy]$ ]]; then
            read -rp "Enter Telegram Bot Token: " TELEGRAM_BOT_TOKEN
            read -rp "Enter your Telegram User ID: " TELEGRAM_ALLOWED_ID
        fi
    else
        read -rp "Enter Telegram Bot Token (or press Enter to skip): " TELEGRAM_BOT_TOKEN
        if [ -n "$TELEGRAM_BOT_TOKEN" ]; then
            read -rp "Enter your Telegram User ID: " TELEGRAM_ALLOWED_ID
        fi
    fi

    # GitHub Token (optional)
    if [ -n "$GITHUB_TOKEN" ]; then
        echo -e "GitHub Token: ${GREEN}already set${NC}"
        read -rp "Change? [y/N]: " change
        if [[ "$change" =~ ^[Yy]$ ]]; then
            read -rp "Enter GitHub Token: " GITHUB_TOKEN
        fi
    else
        read -rp "Enter GitHub Token (or press Enter to skip): " GITHUB_TOKEN
    fi

    save_config
    echo ""
}

# ============================================================
# Install OpenClaw
# ============================================================
install_openclaw() {
    log_info "Installing OpenClaw..."

    if check_command openclaw; then
        log_warn "OpenClaw is already installed"
        openclaw --version 2>/dev/null || true
        read -rp "Reinstall/Update? [y/N]: " reinstall
        if [[ ! "$reinstall" =~ ^[Yy]$ ]]; then
            return
        fi
    fi

    log_info "Installing OpenClaw via npm..."
    npm install -g openclaw

    if check_command openclaw; then
        log_success "OpenClaw installed successfully"
        openclaw --version 2>/dev/null || true
    else
        log_error "OpenClaw installation failed"
        exit 1
    fi
}

# ============================================================
# Setup OpenClaw Config
# ============================================================
setup_config() {
    log_info "Setting up OpenClaw configuration..."

    local config_dir="$HOME/.openclaw"
    local config_file="$config_dir/openclaw.json"

    mkdir -p "$config_dir"

    # Generate secure token
    local auth_token
    auth_token=$(openssl rand -hex 32 2>/dev/null || head -c 64 /dev/urandom | xxd -p | head -1)

    # Build env section
    local env_block="\"OPENROUTER_API_KEY\": \"$OPENROUTER_API_KEY\""
    if [ -n "$NVIDIA_API_KEY" ]; then
        env_block="$env_block,\n    \"NVIDIA_API_KEY\": \"$NVIDIA_API_KEY\""
    fi

    # Build telegram section
    local telegram_block=""
    if [ -n "$TELEGRAM_BOT_TOKEN" ]; then
    telegram_block=",\n  \"channels\": {\n    \"telegram\": {\n      \"enabled\": true,\n      \"botToken\": \"$TELEGRAM_BOT_TOKEN\",\n      \"dmPolicy\": \"allowlist\",\n      \"allowFrom\": [\"$TELEGRAM_ALLOWED_ID\"],\n      \"groups\": {\n        \"*\": { \"requireMention\": true }\n      },\n      \"groupAllowFrom\": [\"$TELEGRAM_ALLOWED_ID\"]\n    }\n  },\n  \"commands\": {\n    \"ownerAllowFrom\": [\"telegram:$TELEGRAM_ALLOWED_ID\"],\n    \"useAccessGroups\": false\n  }"
    fi

    # Build auth profiles
    local auth_profiles="\"openrouter:default\": { \"provider\": \"openrouter\", \"mode\": \"api_key\" }"
    local auth_order="\"openrouter\": [\"openrouter:default\"]"
    if [ -n "$NVIDIA_API_KEY" ]; then
        auth_profiles="$auth_profiles,\n      \"nvidia:default\": { \"provider\": \"nvidia\", \"mode\": \"api_key\" }"
        auth_order="$auth_order,\n      \"nvidia\": [\"nvidia:default\"]"
    fi

    # Build model providers
    local providers="\"openrouter\": { \"baseUrl\": \"https://openrouter.ai/api/v1\", \"api\": \"openai-completions\", \"models\": [] }"
    if [ -n "$NVIDIA_API_KEY" ]; then
        providers="$providers,\n      \"nvidia\": { \"baseUrl\": \"https://integrate.api.nvidia.com/v1\", \"api\": \"openai-completions\", \"timeoutSeconds\": 300, \"models\": [] }"
    fi

    # Build plugins
    local plugins="\"openrouter\": { \"enabled\": true }"
    if [ -n "$NVIDIA_API_KEY" ]; then
        plugins="$plugins,\n      \"nvidia\": { \"enabled\": true }"
    fi

    cat > "$config_file" <<EOF
{
  "gateway": {
    "mode": "local",
    "port": 18789,
    "auth": { "token": "$auth_token" },
    "controlUi": {
      "allowedOrigins": ["*"],
      "dangerouslyDisableDeviceAuth": true
    }
  },
  "env": {
    $(echo -e "$env_block")
  },
  "auth": {
    "profiles": {
      $(echo -e "$auth_profiles")
    },
    "order": {
      $(echo -e "$auth_order")
    }
  },
  "models": {
    "providers": {
      $(echo -e "$providers")
    }
  },
  "agents": {
    "defaults": {
      "workspace": "~/.openclaw/workspace",
      "model": {
        "primary": "openrouter/owl-alpha",
        "fallbacks": ["openrouter/owl-alpha"]
      },
      "models": {
        "openrouter/owl-alpha": { "alias": "Owl Alpha" }
      }
    },
    "list": [
      {
        "id": "main",
        "default": true,
        "model": {
          "primary": "openrouter/owl-alpha",
          "fallbacks": ["openrouter/owl-alpha"]
        }
      }
    ]
  },
  "tools": {
    "exec": { "security": "full", "ask": "off" },
    "elevated": { "enabled": true },
    "profile": "full"
  },
  "plugins": {
    "entries": {
      $(echo -e "$plugins")
    }
  }$(echo -e "$telegram_block")
}
EOF

    chmod 600 "$config_file"
    log_success "Config written to $config_file"
}

# ============================================================
# Setup GitHub Token (git credential)
# ============================================================
setup_github() {
    if [ -n "$GITHUB_TOKEN" ]; then
        log_info "Configuring GitHub token..."

        # Configure git credential helper
        git config --global credential.helper store 2>/dev/null || true

        # Store token for github.com
        echo "https://x-access-token:${GITHUB_TOKEN}@github.com" > "$HOME/.git-credentials"
        chmod 600 "$HOME/.git-credentials"

        # Set default git user if not set
        if [ -z "$(git config --global user.name 2>/dev/null)" ]; then
            git config --global user.name "openclaw"
        fi
        if [ -z "$(git config --global user.email 2>/dev/null)" ]; then
            git config --global user.email "openclaw@localhost"
        fi

        log_success "GitHub token configured"
    fi
}

# ============================================================
# Start OpenClaw
# ============================================================
start_openclaw() {
    echo ""
    read -rp "Start OpenClaw now? [Y/n]: " start_now
    if [[ ! "$start_now" =~ ^[Nn]$ ]]; then
        log_info "Starting OpenClaw..."
        openclaw gateway start &
        sleep 3
        log_success "OpenClaw started on port 18789"
        echo ""
        echo -e "  Dashboard: ${CYAN}http://localhost:18789${NC}"
        echo -e "  Token:     ${YELLOW}check $HOME/.openclaw/openclaw.json${NC}"
    fi
}

# ============================================================
# Post-install Summary
# ============================================================
summary() {
    echo ""
    echo -e "${CYAN}╔══════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║           ✅ Installation Complete!           ║${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "  ${GREEN}OpenClaw${NC} is ready to use."
    echo ""
    echo -e "  ${YELLOW}Quick commands:${NC}"
    echo -e "    openclaw gateway start    — Start gateway"
    echo -e "    openclaw gateway stop     — Stop gateway"
    echo -e "    openclaw gateway restart  — Restart gateway"
    echo -e "    openclaw gateway status   — Check status"
    echo -e "    openclaw --version        — Check version"
    echo ""
    echo -e "  ${YELLOW}Config:${NC}"
    echo -e "    ~/.openclaw/openclaw.json"
    echo -e "    ~/.openclaw/workspace/"
    echo ""
    echo -e "  ${YELLOW}To reconfigure:${NC}"
    echo -e "    cd $REPO_DIR && ./install.sh"
    echo ""
}

# ============================================================
# Main
# ============================================================
main() {
    banner
    preflight
    configure
    install_openclaw
    setup_config
    setup_github
    start_openclaw
    summary
}

main "$@"
