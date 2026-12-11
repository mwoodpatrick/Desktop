#!/usr/bin/env bash

echo "xinitrc $0"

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

# Start background utilities
xclock -geometry +10+10 &

# Launch window manager or desktop session in the foreground (never background this line)
exec openbox-session
# Or: exec startxfce4
# Or: exec startplasma-x11
