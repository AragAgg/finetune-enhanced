#!/usr/bin/env bash
set -euo pipefail

# FineTune Enhanced — Single-line installer
# Usage: curl -fsSL https://raw.githubusercontent.com/<org>/FineTune-Enhanced/main/install.sh | bash

REPO="https://github.com/ronitsingh10/FineTune.git"
INSTALL_DIR="/Applications"
CLONE_DIR="${TMPDIR:-/tmp}/finetune-build-$$"

echo ""
echo "  FineTune Enhanced Installer"
echo "  ─────────────────────────────"
echo ""

# Check prerequisites
if ! command -v xcodebuild &>/dev/null; then
    echo "Error: Xcode is required but not installed."
    echo "Install from: https://apps.apple.com/app/xcode/id497799835"
    exit 1
fi

if ! command -v git &>/dev/null; then
    echo "Error: git is required but not installed."
    echo "Install Xcode Command Line Tools: xcode-select --install"
    exit 1
fi

# Check Xcode license
if ! xcodebuild -checkFirstLaunchStatus &>/dev/null 2>&1; then
    echo "Note: You may need to accept the Xcode license agreement."
    echo "Run: sudo xcodebuild -license accept"
fi

# Kill existing FineTune if running
if pgrep -x "FineTune" &>/dev/null; then
    echo "  Stopping existing FineTune..."
    killall "FineTune" 2>/dev/null || true
    sleep 1
fi

# Clone
echo "  Cloning repository..."
git clone --depth 1 "$REPO" "$CLONE_DIR" 2>&1 | tail -1

cd "$CLONE_DIR"

# Build
echo "  Building (this may take a few minutes)..."
make build-release 2>&1 | tail -3

# Install
echo "  Installing to $INSTALL_DIR..."
if [ -d "$INSTALL_DIR/FineTune.app" ]; then
    rm -rf "$INSTALL_DIR/FineTune.app"
fi
cp -R ".build/Build/Products/Release/FineTune.app" "$INSTALL_DIR/"

# Cleanup
echo "  Cleaning up build files..."
rm -rf "$CLONE_DIR"

echo ""
echo "  FineTune Enhanced installed successfully!"
echo "  Open from Applications or Spotlight."
echo ""
