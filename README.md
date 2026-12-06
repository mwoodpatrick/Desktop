# Desktop
Desktops for NixOs distro

Bash scripts and Nix modules to create and manage the GUI desktops supported by
NixOS, nested under the WSL-2 (WSLg) Wayland server. Nothing is installed by default.

- `modules/desktops.nix` – NixOS module; enable desktops individually, e.g. `desktops.gnome.enable = true;`
- `bin/desktop-launch` – select and start a desktop:

```
desktop-launch gnome                      # fullscreen
desktop-launch --width 1280 --height 800 xfce
desktop-launch --list
```
