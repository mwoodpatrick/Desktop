#!/usr/bin/env bash
set -euo pipefail

ensure_writable_x11_dir() {
  if [[ ! -d /tmp/.X11-unix || ! -w /tmp/.X11-unix ]]; then
    echo "Error: /tmp/.X11-unix is not writable (check systemctl status tmp-.X11\\x2dunix.mount)" >&2
    return 1
  fi
}

resolve_nix_bin() {
  local bin_name="$1"
  local pkg_attr="$2"
  local resolved

  if resolved="$(command -v "$bin_name" 2>/dev/null)"; then
    readlink -f "$resolved"
  else
    echo "$(nix build --no-link --print-out-paths "nixpkgs#$pkg_attr")/bin/$bin_name"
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
  # wait_for_weston "$wayland_sock" 100

  local xwayland_bin xinit_bin
  xwayland_bin="$(resolve_nix_bin Xwayland xwayland)"
  xinit_bin="$(resolve_nix_bin xinit xorg.xinit)"

  # Create an executable wrapper so Xwayland logs go to Xwayland.log without -logfile
  xwayland_wrap="$logdir/xwayland-wrapper.sh"
  cat > "$xwayland_wrap" << EOF
#!/usr/bin/env bash
# exec "$xwayland_bin" "$DISPLAY" -rootless -shm > "$logdir/Xwayland.log" 2>&1
exec "$xwayland_bin" "$DISPLAY" -decorate > "$logdir/Xwayland.log" 2>&1
EOF
  chmod 755 "$xwayland_wrap"

  # Clean up any stale X11 lock/socket for the target display (e.g., :1)
  local disp_num="${x_display#:}"
  rm -f "/tmp/.X${disp_num}-lock" "/tmp/.X11-unix/X${disp_num}"

  # Launch xinit attached to nested-weston; pass -logfile to Xwayland and tee xinit output
  WAYLAND_DISPLAY="$wayland_sock" \
  DISPLAY="$x_display" \
    "$xinit_bin" "$xinitrc" -- \
      "$xwayland_wrap" "$x_display" -rootless \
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
