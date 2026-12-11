#!/usr/bin/env bash
set -euo pipefail

ensure_writable_x11_dir() {
  local top_opts
  top_opts="$(findmnt -no OPTIONS /tmp/.X11-unix 2>/dev/null | tail -n 1 || true)"

  if [[ "$top_opts" != *rw* ]]; then
    # Peel off any stacked read-only WSLg bind mount(s)
    while [[ "$(findmnt -no OPTIONS /tmp/.X11-unix 2>/dev/null | tail -n 1 || true)" == *ro* ]]; do
      sudo umount -l /tmp/.X11-unix 2>/dev/null || break
    done

    sudo mkdir -p /tmp/.X11-unix
    sudo mount -t tmpfs -o mode=1777,nosuid,nodev tmpfs /tmp/.X11-unix
  fi

  sudo chmod 1777 /tmp/.X11-unix
  if [[ -S /mnt/wslg/.X11-unix/X0 && ! -e /tmp/.X11-unix/X0 ]]; then
    sudo ln -sf /mnt/wslg/.X11-unix/X0 /tmp/.X11-unix/X0
  fi
}

start_nested_x11() {
  local wayland_sock="${1:-nested-weston}"
  local x_display="${2:-:1}"
  local logdir="${3:-${XDG_DATA_HOME:-$HOME/.local/share}/Desktop/logs}"
  local xinitrc="${WSL_DT_DIR}/xinitrc.bash"

  mkdir -p "$logdir"
  chmod 755 "$xinitrc"

  ensure_writable_x11_dir
  wait_for_weston "$wayland_sock" 100

  local xwayland_bin xinit_bin
  xwayland_bin="$(resolve_nix_bin Xwayland xwayland)"
  xinit_bin="$(resolve_nix_bin xinit xorg.xinit)"

  # Clean up any stale X11 lock/socket for the target display (e.g., :1)
  local disp_num="${x_display#:}"
  rm -f "/tmp/.X${disp_num}-lock" "/tmp/.X11-unix/X${disp_num}"

  # Launch xinit attached to nested-weston; pass -logfile to Xwayland and tee xinit output
  WAYLAND_DISPLAY="$wayland_sock" \
  DISPLAY="$x_display" \
    "$xinit_bin" "$xinitrc" -- \
      "$xwayland_bin" "$x_display" -rootless -logfile "$logdir/Xwayland.log" \
    > >(tee "$logdir/xinit.log") 2>&1 &
}

logdir=$XDG_DATA_HOME/Desktop/logs
log=$logdir/autostart.log
set -x
exec > >(tee "$log") 2>&1
echo "Executing autostart: $0"

ghostty --gtk-single-instance=false > "$logdir/ghostty.log" 2>&1 &

# WAYLAND_DISPLAY=nested-weston nix shell nixpkgs#xwayland -c Xwayland :1 -rootless -terminate &
# WAYLAND_DISPLAY=nested-weston Xwayland :1 -decorate 2>&1 | tee Xwayland.log &

start_nested_x11

# Resolve Xwayland from PATH, or fall back to building/fetching nixpkgs#xwayland
# if Xserver="$(command -v Xwayland 2>/dev/null)"; then
#   Xserver="$(readlink -f "$Xserver")"
# else
#   Xserver="$(nix build --no-link --print-out-paths nixpkgs#xwayland)/bin/Xwayland"
# fi
# 
# # Verify the binary exists and is executable, then export Xserver
# if [[ ! -x "$Xserver" ]]; then
#   echo "Error: Xwayland is not installed or not executable at '$Xserver'" >&2
#   exit 1
# fi
# 
# echo "Verified Xserver=$Xserver"
# 
# echo "Starting xinit Xserver=$Xserver ..."
# # Xwayland $DISPLAY -rootless 2>&1 | tee $XDG_DATA_HOME/Desktop/logs/Xwayland.log &
# 
# xinit "$WSL_DT_DIR/xinitrc.bash" -- \
#   "$Xserver" "$DISPLAY" -rootless -logfile "$logdir/Xwayland.log" \
#   > >(tee "$logdir/xinit.log") 2>&1
