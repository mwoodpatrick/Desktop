#! /usr/bin/env bash
# Launch a [Weston](https://gitlab.freedesktop.org/wayland/weston) NixOS GUI desktop nested inside the WSL-2 (WSLg) Wayland server.
# [Wayland](https://wayland.freedesktop.org)
# [Weston](https://gitlab.freedesktop.org/wayland/weston)
# [Bug reports](https://gitlab.freedesktop.org/wayland/weston/issues/)

# Wayland isolates clipboards per compositor

set -euo pipefail
set -x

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
UNIT="weston.service"
mkdir -p $systemdir
cp -sf $WSL_DT_DESKTOP_DIR/$UNIT $systemdir

echo "Starting $WSL_DT Desktop service"

if OUTPUT=$(systemd-analyze --user verify "$systemdir/$UNIT" 2>&1); then
  echo "OK: $UNIT verified cleanly."
  systemctl --user daemon-reload
  systemctl --user set-environment WESTON_ARGS="${args[*]}"
  systemctl --user show-environment
  systemctl --user restart $UNIT
  # systemctl --user status $UNIT --no-pager
  systemctl --user status $UNIT --no-pager -n 5
else
  echo "ERROR: Verification failed for $UNIT:" >&2
  echo "$OUTPUT" >&2
  exit 1
fi
