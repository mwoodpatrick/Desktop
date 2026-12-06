#!/usr/bin/env bash
# Launch a NixOS GUI desktop nested inside the WSL-2 (WSLg) Wayland server.
set -euo pipefail

echo "launching desktop session"

$WSL_DT_SESSION
