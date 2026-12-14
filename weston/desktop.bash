#! /usr/bin/env nix-shell
#! nix-shell -i bash -p weston xwayland xinit xcalc xterm openbox vanilla-dmz
# Launch a NixOS GUI desktop nested inside the WSL-2 (WSLg) Wayland server.
set -euo pipefail

function wait_for_xwayland() {
  # Wait up to 5 seconds for Xwayland :1 to finish binding
  echo "Waiting for Xwayland to start"
  for _ in $(seq 1 50); do
    [[ -S /tmp/.X11-unix/X1 ]] && break
    sleep 0.1
  done
  echo "Xwayland started"
}

set -x

# --xwayland
export WSL_DT_CMD=${WSL_DT_CMD:-"weston --config=/mnt/wsl/projects/git/dotfiles/Desktop/weston/weston.ini --backend=wayland --socket=nested-weston --scale=1  --log=/mnt/wsl/projects/data/Desktop/logs/weston.log --fullscreen --shell=desktop")}
export WSL_DT_DIR="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
export WAYLAND_DISPLAY=wayland-0
export DISPLAY=:1
export XCURSOR_THEME=Vanilla-DMZ
export DMZ_ICON="$(find /nix/store -maxdepth 4 -path "*/share/icons/Vanilla-DMZ" -print -quit 2>/dev/null)"
export XCURSOR_PATH="$(dirname "$DMZ_ICON")"

echo "launching desktop session: WSL_DT_DIR=$WSL_DT_DIR WSL_DT_DIR=$WSL_DT_CMD"
which Xwayland
which weston
env >$WSL_DT_DIR/desktop.env

# generate weston config file from template
envsubst < "$WSL_DT_DIR/weston.ini.in" > "$WSL_DT_DIR/weston.ini"

$WSL_DT_CMD

exit 0


