#!/usr/bin/env bash
# Launch a [Weston](https://gitlab.freedesktop.org/wayland/weston) NixOS GUI desktop nested inside the WSL-2 (WSLg) Wayland server.
# [Wayland](https://wayland.freedesktop.org)
# [Weston](https://gitlab.freedesktop.org/wayland/weston)
# [Bug reports](https://gitlab.freedesktop.org/wayland/weston/issues/)

set -euo pipefail

dt_root="$WSL_DT_ROOT_DIR/$WSL_DT"
session_script="$dt_root/session_launch.bash"

cmd=(weston --backend=wayland --socket="nested-$WSL_DT" --width="$WSL_DT_WIDTH" --height="$WSL_DT_HEIGHT" --scale="$WSL_DT_SCALE")
[ "$WSL_DT_FULLSCREEN" = 1 ] && cmd+=(--fullscreen)
cmd+=(--shell=desktop)

if [ "$WSL_DT_DRY" = 1 ]; then
  echo "--dry specified $WSL_DT desktop launch command: $cmd"
  exit 0
fi

echo "Launching $WSL_DT Desktop"
export GDK_DEBUG=opengl,vulkan

# Start nested compositor, then run the desktop session inside it
"${cmd[@]}" &
comp=$!
trap 'kill "$comp" 2>/dev/null || true' EXIT
for _ in $(seq 50); do
  [ -S "$XDG_RUNTIME_DIR/nested-$WSL_DT" ] && break
  sleep 0.1
done
WAYLAND_DISPLAY="nested-$WSL_DT" XDG_SESSION_TYPE=wayland dbus-run-session "$session_script"

