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

WSL_DT_LUA_SCRIPT="$WSL_DT_DESKTOP_DIR/shell.lua"

while [ $# -gt 0 ]; do
  case $1 in
  -l | --lua-script)
    shift
    WSL_DT_LUA_SCRIPT=$1
    ;;
  *)
    break
    ;;
  esac
  shift
done

WSL_DT_SHELL="desktop"

if [ $# -gt 0 ]; then
  WSL_DT_SHELL=$1
  shift
  case "$WSL_DT_SHELL" in
  desktop | ivi | kiosk | lua)
    ;;
  *)
    echo "Invalid shell: $WSL_DT_SHELL should be one of {desktop | ivi | kiosk | lua}" >&2
    exit 1
    ;;
  esac
fi

function weston::help {
  cat <<USAGE
Supported shells:
    desktop
USAGE
}

function weston::start {
  # TODO: add  --xwayland
  cmd=(
    weston
    --config=$WSL_DT_DESKTOP_DIR/weston.ini
    --backend=wayland
    --socket="nested-$WSL_DT"
    --scale="$WSL_DT_SCALE"
    --log=$WSL_DT_LOG_DIR/weston-test.log
  )

  if [ "$WSL_DT_FULLSCREEN" = 1 ]; then
    cmd+=(--fullscreen)
  else
    cmd+=(--width="$WSL_DT_WIDTH" --height="$WSL_DT_HEIGHT")
  fi

  cmd+=(--shell="$WSL_DT_SHELL")

  if [[ "${WSL_DT_SHELL:-}" == "lua" ]]; then
    echo "WSL_DT_SHELL is lua"
    cmd+=(--lua-script="$WSL_DT_LUA_SCRIPT")
  fi

  if [ "$WSL_DT_DRY" = 1 ]; then
    echo "--dry specified $WSL_DT desktop launch command: ${cmd[*]}"
    exit 0
  else
    echo "launching $WSL_DT desktop with command: ${cmd[*]}"
  fi

  # TODO: $XDG_CONFIG_HOME/systemd/user/ does not seem to work
  systemdir="~/.config/systemd/user"
  mkdir -p $systemdir
  cp -sf $WSL_DT_DESKTOP_DIR/$WSL_DT_UNIT $systemdir

  [[ -n "${WSL_DT_DEBUG:-}" ]] && echo "Starting $WSL_DT Desktop service"

  if OUTPUT=$(systemd-analyze --user verify "$systemdir/$WSL_DT_UNIT" 2>&1); then
    [[ -n "${WSL_DT_DEBUG:-}" ]] && echo "OK: $WSL_DT_UNIT verified cleanly."
    systemctl --user daemon-reload
    systemctl --user set-environment WSL_DT="${WSL_DT}"
    systemctl --user set-environment WSL_DT_CMD="${cmd[*]}"
    [[ -n "${WSL_DT_DEBUG:-}" ]] && systemctl --user show-environment
    systemctl --user restart $WSL_DT_UNIT
    # systemctl --user status $WSL_DT_UNIT --no-pager
    systemctl --user status $WSL_DT_UNIT --no-pager -n 5
  else
    echo "ERROR: Verification failed for $WSL_DT_UNIT:" >&2
    echo "$OUTPUT" >&2
    exit 1
  fi
}

case "$WSL_DT_ACTION" in
help)
  weston::help
  ;;
start)
  weston::start
  ;;
esac
