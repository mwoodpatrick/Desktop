**Yes — starting in Weston 15.0 (released in February 2026), Weston includes an official `lua-shell` plugin**.

While Weston's core compositor (`libweston`), backends, and renderers remain written in C, the `lua-shell` plugin embeds a Lua runtime so you can write custom window-management policies and shell behavior directly in Lua rather than compiling C shell plugins.

### Key Details of Weston's `lua-shell`

* **Purpose:** Unlike `desktop-shell` (which implements a traditional floating desktop) or `kiosk-shell` (which forces fullscreen apps), `lua-shell` is a programmable meta-shell with no hardcoded layout defaults—it delegates window placement, workspace/output management, focus rules, and keybindings to a user-provided Lua script.
* **Target Use Cases:** Particularly useful for embedded systems, appliances, automotive/IVI displays, and custom tiling or multi-monitor setups where writing a custom C shell plugin against `libweston` would be overly heavy.
* **How It Is Enabled:** You load it by specifying `shell=lua-shell.so` in `weston.ini` (or passing `--shell=lua-shell.so` on the command line) alongside the path to your Lua script in the `[lua-shell]` configuration section.

### Note for WSLg Users

If you are thinking of WSLg's built-in Weston instance on Windows 11, Microsoft's WSLg compositor runs an older customized Weston build using its own WSLg RAIL shell plugin (`wslgd` / RDP integration) rather than Weston 15's `lua-shell`—though you can install and run Weston 15+ standalone inside your NixOS-WSL distro (`nix-shell -p weston`) to experiment with `lua-shell`.

Weston's **`lua-shell`** plugin (introduced in Weston 15.0) turns Weston into a programmable meta-shell that delegates window placement, output management, input/keybindings, and workspace rules to a user-provided Lua script instead of hardcoded C layout logic.

---

### 1. Official Documentation & Reference Sources

Because `lua-shell` is a newer addition to upstream Weston (Weston 15.0+), its documentation lives primarily in Weston's man pages, Sphinx docs, and the source repository's built-in example script:

* **Man Pages (`weston(1)` and `weston.ini(5)`):**
* `weston(1)` documents `--shell=lua` (or `shell=lua-shell.so`) and the `--lua-script=<path>` CLI override.
* `weston.ini(5)` documents the `[core]` `shell=lua` setting and the `[lua-shell]` configuration section (`lua-script=/path/to/script.lua`).


* **Upstream Repository (`gitlab.freedesktop.org/wayland/weston`):**
* **`lua-shell/` directory in the Weston source tree:** Contains the C-to-Lua binding implementation (exposing Weston surfaces, views, outputs, seats, layers, and keybindings to Lua) alongside the **reference tiling shell Lua script** bundled with Weston 15+.
* **Sphinx Developer Documentation (`wayland.pages.freedesktop.org/weston/`):** Covers Weston's shell architecture, layer management, and `libweston` concepts that `lua-shell` wraps.


* **Release Notes & Architecture Overview:**
* Collabora's Weston 15.0 release announcement (*"Weston 15.0 is here: Lua shells, Vulkan rendering, and a smoother display stack"*) outlines the design goals and how the bundled tiling example works.



---

### 2. Configuration & CLI Examples

#### A. Running Weston with `lua-shell`

You can launch Weston with the bundled default Lua tiling script or point it directly to a custom script:

```bash
# Run with the default bundled Lua tiling script configured in weston.ini
weston --shell=lua

# Run nested inside an existing Wayland session (e.g., WSLg) with a custom Lua script
weston --shell=lua --lua-script=/path/to/my-shell.lua --width=1280 --height=800

```

*(In `weston` 15+, `--shell=lua` resolves to `lua-shell.so`, and `--lua-script=` overrides whatever script path is set in `weston.ini`.)*

#### B. Configuring `weston.ini`

In `~/.config/weston.ini` (or `/etc/xdg/weston/weston.ini`), set `shell=lua` under `[core]` and specify the script path under `[lua-shell]`:

```ini
[core]
shell=lua
xwayland=true

[lua-shell]
lua-script=/home/user/.config/weston/shell.lua

```

---

### 3. Inspecting Weston's Built-in Lua Example on NixOS

Weston 15+ ships with a complete working example (a basic tiling shell) installed alongside the Weston package. Because you are on NixOS, you can inspect both the installed Lua example script and Weston's man pages directly from the Nix store without cloning anything manually:

```bash
# 1. Inspect the bundled Lua example script(s) and share files in the Weston package
nix-shell -p weston --run 'find $(dirname $(which weston))/../share -name "*.lua" -exec head -n 120 {} +'

# 2. Read the local weston.ini(5) and weston(1) sections for lua-shell
nix-shell -p weston --run 'man -P cat weston.ini | grep -A 25 -i "lua-shell"'
nix-shell -p weston --run 'man -P cat weston | grep -A 15 -i "lua"'

```

*(Note: Ensure your `nixpkgs` channel/flake provides `weston >= 15.0.0`, as Weston 14.x and earlier do not include `lua-shell`.)*

---

### 4. How a `lua-shell` Script Is Structured

Unlike `desktop-shell` (which runs a separate `weston-desktop-shell` helper client for panels and backgrounds), `lua-shell` runs **in-process** inside the compositor and reacts to Weston lifecycle hooks:

1. **Initialization & Output Setup:** The script registers callbacks for output creation/resize (`wl_output` / `weston_output`) and sets up scene-graph layers (background, tiling/floating windows, overlays).
2. **Surface / View Lifecycle Hooks:** When a Wayland (`xdg_toplevel`) or XWayland client maps, focuses, resizes, or closes, Weston invokes Lua handlers that calculate coordinates and update the view's position and size.
3. **Input & Keybinding Registration:** The script binds compositor hotkeys (e.g., launching a terminal, cycling focus, toggling fullscreen/tiling splits, or closing a window) directly to Lua functions.
4. **External Lua Modules (Weston 16.0.2+):** Starting in Weston 16.0.2, `lua-shell` also initializes standard Lua module loading so scripts can `require` external Lua libraries.

If you'd like to inspect the exact Lua API functions exposed by `lua-shell` or test running Weston 15+ nested inside WSLg on NixOS, let me know which part you want to dive into next.

Weston's `--shell` option accepts either a **short built-in alias** (in Weston 14+) or the **shared library filename** (`.so`), and you can also pass a full path to a custom shell plugin:

| Short Alias | Shared Object (`--shell=...`) | Weston Version | Behavior / Purpose |
| --- | --- | --- | --- |
| **`desktop`** *(default)* | `desktop-shell.so` | All versions | Standard floating-window desktop with panel, wallpaper, and window decorations (spawns `weston-desktop-shell`). |
| **`kiosk`** | `kiosk-shell.so` | Weston 9.0+ | Fullscreen single-app / appliance shell with no panels, borders, or desktop chrome. |
| **`lua`** | `lua-shell.so` | Weston 15.0+ | Programmable Lua-scripted meta-shell configured via `--lua-script=<path>` or `[lua-shell]` in `weston.ini`.

 |
| **`ivi`** | `ivi-shell.so` | Legacy / optional | In-Vehicle Infotainment shell (requires an `ivi-controller` module such as `hmi-controller.so`; often disabled in modern distro builds). |
| **`fullscreen`** | `fullscreen-shell.so` | Legacy (removed in 14+) | Older single-surface fullscreen shell, superseded by `kiosk-shell.so` in modern Weston releases. |

### Notes & Verification

* **Short names vs. `.so` names:** Modern Weston resolves short names like `--shell=desktop`, `--shell=kiosk`, and `--shell=lua` automatically to `desktop-shell.so`, `kiosk-shell.so`, and `lua-shell.so` inside Weston's `libweston` module directory (you can also set `shell=...` under `[core]` in `weston.ini`).


* **Check exact shells installed in your Nix store build:**
```bash
nix shell nixpkgs#weston -c sh -c 'ls "$(dirname "$(which weston)")/../lib/weston/"*shell*.so && weston --help | grep -A 3 -- "--shell"'

```

[Shells](https://gemini.google.com/app/77b74259941ca756)

/nix/store/w71g5spcsr3llv8byjjsp7b5yjs0dg9j-weston-16.0.0/bin/../lib/weston/desktop-shell.so
/nix/store/w71g5spcsr3llv8byjjsp7b5yjs0dg9j-weston-16.0.0/bin/../lib/weston/ivi-shell.so
/nix/store/w71g5spcsr3llv8byjjsp7b5yjs0dg9j-weston-16.0.0/bin/../lib/weston/kiosk-shell.so
/nix/store/w71g5spcsr3llv8byjjsp7b5yjs0dg9j-weston-16.0.0/bin/../lib/weston/lua-shell.so

Weston's **`lua-shell`** plugin (introduced in Weston 15.0) turns Weston into a programmable meta-shell that delegates window placement, output management, input/keybindings, and workspace rules to a user-provided Lua script instead of hardcoded C layout logic.

---

### 1. Official Documentation & Reference Sources

Because `lua-shell` is a newer addition to upstream Weston (Weston 15.0+), its documentation lives primarily in Weston's man pages, Sphinx docs, and the source repository's built-in example script:

* **Man Pages (`weston(1)` and `weston.ini(5)`):**
* `weston(1)` documents `--shell=lua` (or `shell=lua-shell.so`) and the `--lua-script=<path>` CLI override.
* `weston.ini(5)` documents the `[core]` `shell=lua` setting and the `[lua-shell]` configuration section (`lua-script=/path/to/script.lua`).


* **Upstream Repository (`gitlab.freedesktop.org/wayland/weston`):**
* **`lua-shell/` directory in the Weston source tree:** Contains the C-to-Lua binding implementation (exposing Weston surfaces, views, outputs, seats, layers, and keybindings to Lua) alongside the **reference tiling shell Lua script** bundled with Weston 15+.
* **Sphinx Developer Documentation (`wayland.pages.freedesktop.org/weston/`):** Covers Weston's shell architecture, layer management, and `libweston` concepts that `lua-shell` wraps.


* **Release Notes & Architecture Overview:**
* Collabora's Weston 15.0 release announcement (*"Weston 15.0 is here: Lua shells, Vulkan rendering, and a smoother display stack"*) outlines the design goals and how the bundled tiling example works.



---

### 2. Configuration & CLI Examples

#### A. Running Weston with `lua-shell`

You can launch Weston with the bundled default Lua tiling script or point it directly to a custom script:

```bash
# Run with the default bundled Lua tiling script configured in weston.ini
weston --shell=lua

# Run nested inside an existing Wayland session (e.g., WSLg) with a custom Lua script
weston --shell=lua --lua-script=/path/to/my-shell.lua --width=1280 --height=800

```

*(In `weston` 15+, `--shell=lua` resolves to `lua-shell.so`, and `--lua-script=` overrides whatever script path is set in `weston.ini`.)*

#### B. Configuring `weston.ini`

In `~/.config/weston.ini` (or `/etc/xdg/weston/weston.ini`), set `shell=lua` under `[core]` and specify the script path under `[lua-shell]`:

```ini
[core]
shell=lua
xwayland=true

[lua-shell]
lua-script=/home/user/.config/weston/shell.lua

```

---

### 3. Inspecting Weston's Built-in Lua Example on NixOS

Weston 15+ ships with a complete working example (a basic tiling shell) installed alongside the Weston package. Because you are on NixOS, you can inspect both the installed Lua example script and Weston's man pages directly from the Nix store without cloning anything manually:

```bash
# 1. Inspect the bundled Lua example script(s) and share files in the Weston package
nix-shell -p weston --run 'find $(dirname $(which weston))/../share -name "*.lua" -exec head -n 120 {} +'

# 2. Read the local weston.ini(5) and weston(1) sections for lua-shell
nix-shell -p weston --run 'man -P cat weston.ini | grep -A 25 -i "lua-shell"'
nix-shell -p weston --run 'man -P cat weston | grep -A 15 -i "lua"'

```

*(Note: Ensure your `nixpkgs` channel/flake provides `weston >= 15.0.0`, as Weston 14.x and earlier do not include `lua-shell`.)*

---

### 4. How a `lua-shell` Script Is Structured

Unlike `desktop-shell` (which runs a separate `weston-desktop-shell` helper client for panels and backgrounds), `lua-shell` runs **in-process** inside the compositor and reacts to Weston lifecycle hooks:

1. **Initialization & Output Setup:** The script registers callbacks for output creation/resize (`wl_output` / `weston_output`) and sets up scene-graph layers (background, tiling/floating windows, overlays).
2. **Surface / View Lifecycle Hooks:** When a Wayland (`xdg_toplevel`) or XWayland client maps, focuses, resizes, or closes, Weston invokes Lua handlers that calculate coordinates and update the view's position and size.
3. **Input & Keybinding Registration:** The script binds compositor hotkeys (e.g., launching a terminal, cycling focus, toggling fullscreen/tiling splits, or closing a window) directly to Lua functions.
4. **External Lua Modules (Weston 16.0.2+):** Starting in Weston 16.0.2, `lua-shell` also initializes standard Lua module loading so scripts can `require` external Lua libraries.

If you'd like to inspect the exact Lua API functions exposed by `lua-shell` or test running Weston 15+ nested inside WSLg on NixOS, let me know which part you want to dive into next.

To inspect the exact Lua API functions exposed by Weston's `lua-shell` and run Weston 15+ nested inside WSLg on NixOS, use the reference script bundled with Weston 15+ alongside a wrapper that keeps WSLg's `wayland-0` socket intact while exposing `wayland-1` to child apps.

---

### 1. Inspecting the Exact Lua API Functions in `lua-shell`

Weston's `lua-shell` registers a global Lua table (typically `weston`) and userdata metatables (`output`, `view`, `surface`, `seat`, `layer`) in `lua-shell/lua-shell.c` and ships with a complete reference Lua script in `share/weston/`.

#### A. Inspect Your Local Nix Store Build Directly

Run a single `nix shell` command to print the bundled reference `.lua` script, check which Weston version `nixpkgs` provides, and dump any exported Lua symbol strings from `lua-shell.so`:

```bash
nix shell nixpkgs#weston nixpkgs#binutils -c bash -c '
  weston --version
  WESTON_PREFIX="$(dirname "$(dirname "$(which weston)")")"
  echo "=== Bundled Lua Scripts ==="
  find "$WESTON_PREFIX/share" -name "*.lua" -exec echo "--- {} ---" \; -exec cat {} +
  echo "=== Exported Lua Symbols in lua-shell.so ==="
  strings "$WESTON_PREFIX/lib/weston/lua-shell.so" | grep -E "^(weston_|luaopen_|on_|add_key|bind|layer|output|view|surface)" | sort -u
'

```

*(If your system's `nixpkgs` is pinned to Weston 14.x, replace `nixpkgs#weston` with `github:NixOS/nixpkgs/nixos-unstable#weston` to pull Weston 15+.)*

#### B. Core `lua-shell` API Surface & Lifecycle Callbacks

Weston's `lua-shell` exposes C bindings and expects your script to define lifecycle callbacks that Weston invokes as compositor events occur:

| API Category | Exposed Bindings / Callbacks | Role in Script |
| --- | --- | --- |
| **Compositor & Layers** | `weston.add_layer()`, `layer:set_position()`, `weston.spawn()` | Creates scene-graph layers (background, tiled/floating windows, overlays) and spawns initial clients (such as a terminal). |
| **Outputs (`wl_output`)** | `on_output_created(output)`, `on_output_resized(output)`, `on_output_destroyed(output)`, `output:geometry()` | Tracks monitor/nested window resolution changes and triggers layout recalculation. |
| **Views & Surfaces** | `on_view_mapped(view)`, `on_view_unmapped(view)`, `on_view_focus(view)`, `view:set_position(x, y)`, `view:set_size(w, h)`, `view:activate()`, `view:close()` | Places, resizes, focuses, and closes `xdg_toplevel` and XWayland windows when they open or change state. |
| **Input & Keybindings** | `weston.add_key_binding(modifiers, key, callback)` | Binds compositor shortcuts (e.g., `Super+Return` to launch a terminal, `Super+Q` to close a view, or focus/layout toggles) directly to Lua functions. |

---

### 2. Running Weston 15+ Nested Inside WSLg on NixOS

When nesting a second Wayland compositor inside WSLg on NixOS, avoid the two traps that affect nested compositors on WSL2:

1. **Never delete `/run/user/1000/wayland-0*`:** WSLg's host Wayland socket (`wayland-0`) is symlinked from `/mnt/wslg/runtime-dir/wayland-0`. Weston connects to `wayland-0` as a Wayland client and automatically binds `wayland-1` for its own child clients.


2. **Map a visible surface or background inside Weston:** On WSLg, a nested compositor window stays invisible on Windows 11 until it commits a buffer (either a background layer from Lua or a child Wayland client connected to `WAYLAND_DISPLAY=wayland-1`).



#### Step 1: Create a Minimal Test `weston.ini`

Save a test configuration in `/tmp/weston-lua.ini` (pointing `lua-script` to either the store's bundled script or your own copy):

```bash
WESTON_SHARE="$(nix build --no-link --print-out-paths nixpkgs#weston)/share/weston"
DEFAULT_LUA="$(find "$WESTON_SHARE" -name "*.lua" | head -n 1)"
echo "Using Lua script: $DEFAULT_LUA"

cat << EOF > /tmp/weston-lua.ini
[core]
shell=lua
xwayland=true

[lua-shell]
lua-script=$DEFAULT_LUA
EOF

```

#### Step 2: Launch Nested Weston 15+ Under WSLg

Use `nix shell` with `nixpkgs#weston` and `nixpkgs#vanilla-dmz` (so cursor themes resolve cleanly), explicitly targeting WSLg's `wayland-0` host display and opening `wayland-1`:

```bash
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
ln -sf /mnt/wslg/runtime-dir/wayland-0* "$XDG_RUNTIME_DIR/"
rm -f "$XDG_RUNTIME_DIR/wayland-1"*

WAYLAND_DISPLAY=wayland-0 \
nix shell nixpkgs#weston nixpkgs#vanilla-dmz -c env \
  XCURSOR_THEME=Vanilla-DMZ \
  XCURSOR_PATH="$(nix build --no-link --print-out-paths nixpkgs#vanilla-dmz)/share/icons" \
  weston \
    --config=/tmp/weston-lua.ini \
    --backend=wayland \
    --socket=wayland-1 \
    --width=1280 \
    --height=800 \
    --log=/tmp/weston-lua.log &

```

(If WSLg's D3D12 OpenGL context causes a black window or EGL error in nested mode, add `--renderer=pixman` to the `weston` flags to force software rendering.)

#### Step 3: Verify the Nested Socket and Launch a Client Into `wayland-1`

1. **Inspect Weston's startup log and verify `lua-shell.so` loaded:**
```bash
cat /tmp/weston-lua.log

```


*Verification:* The log shows `Loading module '.../lib/weston/lua-shell.so'`, your Lua script executing without syntax errors, and Weston listening on `wayland-1`.
2. **Launch a client explicitly into `wayland-1`:**
```bash
WAYLAND_DISPLAY=wayland-1 GALLIUM_DRIVER=d3d12 ghostty &
# Or with Konsole:
# WAYLAND_DISPLAY=wayland-1 QT_QPA_PLATFORM=wayland konsole --separate &

```


*Verification:* The 1280×800 nested Weston window appears on your Windows 11 desktop with your client managed by your Lua script's layout rules, and running `echo $WAYLAND_DISPLAY` inside that terminal prints `wayland-1`.
