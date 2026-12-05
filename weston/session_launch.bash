#!/usr/bin/env bash
# Launch a NixOS GUI desktop nested inside the WSL-2 (WSLg) Wayland server.
set -euo pipefail

echo "launching desktop session"

# [ghostty config](https://ghostty.org/docs/config/reference)
export GHOSTTY_LOG=off # error 
ghostty

