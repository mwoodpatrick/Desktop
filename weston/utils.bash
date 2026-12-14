# Launch a [Weston](https://gitlab.freedesktop.org/wayland/weston) NixOS GUI desktop nested inside the WSL-2 (WSLg) Wayland server.
# [Wayland](https://wayland.freedesktop.org)
# [Weston](https://gitlab.freedesktop.org/wayland/weston)
# [Bug reports](https://gitlab.freedesktop.org/wayland/weston/issues/)
# Note: Wayland isolates clipboards per compositor
# TODO:
#   Test Lua and other shells
#   Fix Firefox menu
#   Test support for restarting service if desktop terminates

WSL_DT_LUA_SCRIPT="$WSL_DT_DESKTOP_DIR/shell.lua"

# Guard for missing debug function when sourced alone
if ! declare -F debug >/dev/null; then
  echo "$0: debug not defined!"
  exit 1
fi

function weston::usage {
  cat <<USAGE
Supported shells:
    desktop
    ivi
    kiosk
    lua
USAGE
}

function weston::start {
  # TODO: add  --xwayland

  if [[ ! -f "$WSL_DT_DESKTOP_DIR/weston.ini" ]]; then
    error "Error: Weston config not found at $WSL_DT_DESKTOP_DIR/weston.ini" >&2
  fi

  if [[ ! -d "$WSL_DT_LOG_DIR" ]]; then
    error "Error: Weston log directory not found at $WSL_DT_LOG_DIR" >&2
  fi

  cmd=(
    weston
    --config=$WSL_DT_DESKTOP_DIR/weston.ini
    --backend=wayland
    --socket="nested-$WSL_DT"
    --scale="$WSL_DT_SCALE"
  )
    # --log=$WSL_DT_LOG_DIR/launch_weston.log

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

  # Export a *quoted* command string that keeps spaces and special characters intact.

  # shellcheck disable=SC2034
  export WSL_DT_CMD="$(printf '%q ' "${cmd[@]}")"
}

debug "sourced ${BASH_SOURCE[0]} args: $@"

# Ensure a default shell before building the command
WSL_DT_SHELL="desktop"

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

if [ $# -gt 0 ]; then
  WSL_DT_SHELL=$1
  shift
  case "$WSL_DT_SHELL" in
  desktop | ivi | kiosk | lua)
    ;;
  *)
    error "Invalid shell: $WSL_DT_SHELL should be one of {desktop | ivi | kiosk | lua}" >&2
    ;;
  esac
fi
