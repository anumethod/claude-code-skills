#!/bin/sh
# Install Claude Code on AlmaLinux/RHEL-based systems
# Usage: curl -fsSL <url> | sh
# Or: ANTHROPIC_API_KEY=sk-ant-xxx sh install-claude-code.sh

set -eu

main() {
    # Detect OS
    if [ ! -f /etc/os-release ]; then
        echo "Error: Cannot detect OS (no /etc/os-release)"
        exit 1
    fi

    . /etc/os-release

    case "$ID" in
        almalinux|rocky|rhel|centos|fedora)
            echo "Detected: $NAME $VERSION_ID"
            ;;
        *)
            echo "Warning: This script is designed for AlmaLinux/RHEL-based systems"
            echo "Detected: $ID - proceeding anyway..."
            ;;
    esac

    # Check for root/sudo
    SUDO=""
    if [ "$(id -u)" != "0" ]; then
        if command -v sudo >/dev/null 2>&1; then
            SUDO="sudo"
        else
            echo "Error: This script requires root privileges. Run as root or install sudo."
            exit 1
        fi
    fi

    echo "==> Installing dependencies..."

    # Install Node.js via NodeSource (LTS version)
    if ! command -v node >/dev/null 2>&1; then
        echo "==> Installing Node.js..."
        $SUDO dnf install -y nodejs npm || {
            # Fallback to NodeSource if dnf version is too old
            echo "==> dnf nodejs too old, installing from NodeSource..."
            curl -fsSL https://rpm.nodesource.com/setup_lts.x | $SUDO bash -
            $SUDO dnf install -y nodejs
        }
    else
        echo "==> Node.js already installed: $(node --version)"
    fi

    # Verify Node.js version (Claude Code requires Node 18+)
    NODE_VERSION=$(node -v | cut -d'v' -f2 | cut -d'.' -f1)
    if [ "$NODE_VERSION" -lt 18 ]; then
        echo "Error: Claude Code requires Node.js 18+. Found: $(node -v)"
        echo "Installing newer version from NodeSource..."
        curl -fsSL https://rpm.nodesource.com/setup_lts.x | $SUDO bash -
        $SUDO dnf install -y nodejs
    fi

    # Install Claude Code globally
    echo "==> Installing Claude Code..."
    $SUDO npm install -g @anthropic-ai/claude-code

    # Verify installation
    if command -v claude >/dev/null 2>&1; then
        echo ""
        echo "==> Claude Code installed successfully!"
        echo "    Version: $(claude --version 2>/dev/null || echo 'installed')"
        echo ""

        # Check for API key
        if [ -n "${ANTHROPIC_API_KEY:-}" ]; then
            echo "==> ANTHROPIC_API_KEY is set"
        else
            echo "==> To use Claude Code, set your API key:"
            echo "    export ANTHROPIC_API_KEY=sk-ant-your-key-here"
            echo ""
            echo "    Or add to ~/.bashrc:"
            echo "    echo 'export ANTHROPIC_API_KEY=sk-ant-xxx' >> ~/.bashrc"
        fi

        echo ""
        echo "==> Start Claude Code by running:"
        echo "    claude"
    else
        echo "Error: Installation may have failed. 'claude' command not found."
        exit 1
    fi
}

main
