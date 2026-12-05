#!/usr/bin/env bash
# Launch a NixOS GUI desktop nested inside the WSL-2 (WSLg) Wayland server.
set -euo pipefail

echo "launching desktop session"

# [ghostty config](https://ghostty.org/docs/config/reference)
GHOSTTY_LOG=error ghostty

