#! /usr/bin/env bash
# Launch a [Weston](https://gitlab.freedesktop.org/wayland/weston) NixOS GUI desktop nested inside the WSL-2 (WSLg) Wayland server.
# [Wayland](https://wayland.freedesktop.org)
# [Weston](https://gitlab.freedesktop.org/wayland/weston)
# [Bug reports](https://gitlab.freedesktop.org/wayland/weston/issues/)
# Note: Wayland isolates clipboards per compositor
# TODO:
#   Add support for X11 apps
#   Add support for debugging
#   Test Lua and other shells
#   Fix Firefox menu
#   Add support for restarting service if desktop terminates

set -euo pipefail
[[ -n "${WSL_DT_DEBUG:-}" ]] && set -x

WSL_DT_SHELL="desktop"

if [ $# -gt 0 ]; then
  WSL_DT_SHELL=$1
  shift
fi

args=(
  --backend=wayland
  --socket="nested-$WSL_DT"
  --scale="$WSL_DT_SCALE"
)

if [ "$WSL_DT_FULLSCREEN" = 1 ]; then
  args+=(--fullscreen)
else
  args+=(--width="$WSL_DT_WIDTH" --height="$WSL_DT_HEIGHT")
fi

args+=(--shell="$WSL_DT_SHELL")

if [ "$WSL_DT_DRY" = 1 ]; then
  echo "--dry specified $WSL_DT desktop launch args: ${args[*]}"
  exit 0
fi

# TODO: $XDG_CONFIG_HOME/systemd/user/ does not seem to work
systemdir="~/.config/systemd/user"
mkdir -p $systemdir
cp -sf $WSL_DT_DESKTOP_DIR/$WSL_DT_UNIT $systemdir

[[ -n "${WSL_DT_DEBUG:-}" ]] && echo "Starting $WSL_DT Desktop service"

if OUTPUT=$(systemd-analyze --user verify "$systemdir/$WSL_DT_UNIT" 2>&1); then
  [[ -n "${WSL_DT_DEBUG:-}" ]] && echo "OK: $WSL_DT_UNIT verified cleanly."
  systemctl --user daemon-reload
  systemctl --user set-environment WESTON_ARGS="${args[*]}"
  [[ -n "${WSL_DT_DEBUG:-}" ]] && systemctl --user show-environment
  systemctl --user restart $WSL_DT_UNIT
  # systemctl --user status $WSL_DT_UNIT --no-pager
  systemctl --user status $WSL_DT_UNIT --no-pager -n 5
else
  echo "ERROR: Verification failed for $WSL_DT_UNIT:" >&2
  echo "$OUTPUT" >&2
  exit 1
fi
