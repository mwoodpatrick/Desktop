#!/usr/bin/env bash

echo "xinitrc $0"

logdir=$XDG_DATA_HOME/Desktop/logs

# Merge user Xresources and keymap if present
[ -f "$HOME/.Xresources" ] && xrdb -merge "$HOME/.Xresources"
[ -f "$HOME/.Xmodmap" ] && xmodmap "$HOME/.Xmodmap"

# Source system xinitrc.d scripts (e.g., D-Bus / systemd user environment import)
if [ -d /etc/X11/xinit/xinitrc.d ]; then
  for f in /etc/X11/xinit/xinitrc.d/?*.sh; do
    [ -x "$f" ] && . "$f"
  done
  unset f
fi

# Launch window manager or desktop session in the foreground (never background this line)
# openbox-session is called by a login manager (LightDM, SDDM, GDM) or at the end of ~/.xinitrc (exec openbox-session) to run a standalone Openbox desktop.
# If you want openbox to automatically run ~/.config/openbox/environment and ~/.config/openbox/autostart, replace openbox in xinitrc.bash with exec openbox-session (and place xclock & inside ~/.config/openbox/autostart, which runs after Openbox is ready).
# openbox-session (the session wrapper script): Runs the full Openbox session lifecycle in order:
# # 
# Sources ~/.config/openbox/environment (or $XDG_CONFIG_HOME/openbox/environment) so you can export session-wide environment variables before anything launches.
# 
# Executes ~/.config/openbox/autostart (and /etc/xdg/openbox/autostart) in the background for startup programs (panels, wallpapers, daemons, or test apps like xclock).
# 
# Runs openbox-autostart to launch standard XDG .desktop entries from ~/.config/autostart/ and /etc/xdg/autostart/ (unless --disable-xdg-autostart is passed).
# 
# Executes openbox --startup ... via exec, replacing the wrapper process with the openbox window manager.
# exec openbox-session
# Or: exec startxfce4
# Or: exec startplasma-x11
#
#
# openbox (the bare window manager binary): Only manages windows, titlebars, 
# borders, menus, and keybindings (rc.xml / menu.xml). 
# It does not run startup scripts or XDG autostart entries.
# Openbox acts as a minimal reparenting window manager for Xwayland :1 
# without triggering global ~/.config/autostart/*.desktop apps,
openbox > $logdir/openbox.log 2>&1 &
WM_PID=$!

# Wait until Openbox registers itself as the active EWMH window manager on :1
for _ in $(seq 1 50); do
  nix shell nixpkgs#xprop -c xprop -root _NET_SUPPORTING_WM_CHECK 2>/dev/null | grep -q "window id #" && break
  sleep 0.1
done

# Start background utilities
xclock -update 1 -geometry 200x200+100+100 > /mnt/wsl/projects/data/Desktop/logs/xclock.log 2>&1 &
# xclock -geometry +10+10 &

wait "$WM_PID"


