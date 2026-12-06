**Yes — starting in Weston 15.0 (released in February 2026), Weston includes an official `lua-shell` plugin**.

While Weston's core compositor (`libweston`), backends, and renderers remain written in C, the `lua-shell` plugin embeds a Lua runtime so you can write custom window-management policies and shell behavior directly in Lua rather than compiling C shell plugins.

### Key Details of Weston's `lua-shell`

* **Purpose:** Unlike `desktop-shell` (which implements a traditional floating desktop) or `kiosk-shell` (which forces fullscreen apps), `lua-shell` is a programmable meta-shell with no hardcoded layout defaults—it delegates window placement, workspace/output management, focus rules, and keybindings to a user-provided Lua script.
* **Target Use Cases:** Particularly useful for embedded systems, appliances, automotive/IVI displays, and custom tiling or multi-monitor setups where writing a custom C shell plugin against `libweston` would be overly heavy.
* **How It Is Enabled:** You load it by specifying `shell=lua-shell.so` in `weston.ini` (or passing `--shell=lua-shell.so` on the command line) alongside the path to your Lua script in the `[lua-shell]` configuration section.

### Note for WSLg Users

If you are thinking of WSLg's built-in Weston instance on Windows 11, Microsoft's WSLg compositor runs an older customized Weston build using its own WSLg RAIL shell plugin (`wslgd` / RDP integration) rather than Weston 15's `lua-shell`—though you can install and run Weston 15+ standalone inside your NixOS-WSL distro (`nix-shell -p weston`) to experiment with `lua-shell`.
