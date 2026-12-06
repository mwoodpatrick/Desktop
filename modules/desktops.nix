# NixOS module: optional GUI desktops for use nested under the WSL-2 (WSLg) Wayland server.
# Nothing is enabled by default; enable what you want, e.g.
#   desktops.gnome.enable = true;
{ config, lib, pkgs, ... }:
let
  cfg = config.desktops;
  defs = {
    gnome      = { session = "gnome-session";            packages = with pkgs; [ gnome-session gnome-shell gnome-terminal nautilus ]; };
    plasma     = { session = "startplasma-wayland";      packages = with pkgs.kdePackages; [ plasma-workspace plasma-desktop konsole dolphin ]; };
    xfce       = { session = "startxfce4";               packages = with pkgs; [ xfce.xfce4-session xfce.xfwm4 xfce.xfce4-panel xfce.xfce4-terminal xfce.thunar ]; };
    cinnamon   = { session = "cinnamon-session";         packages = with pkgs; [ cinnamon-common cinnamon-session ]; };
    mate       = { session = "mate-session";             packages = with pkgs; [ mate.mate-session-manager mate.mate-panel mate.marco mate.mate-terminal ]; };
    lxqt       = { session = "startlxqt";                packages = with pkgs.lxqt; [ lxqt-session lxqt-panel pcmanfm-qt qterminal ]; };
    budgie     = { session = "budgie-desktop";           packages = with pkgs; [ budgie-desktop ]; };
    pantheon   = { session = "gala";                     packages = with pkgs.pantheon; [ gala wingpanel elementary-terminal ]; };
    enlightenment = { session = "enlightenment_start";   packages = with pkgs; [ enlightenment.enlightenment ]; };
  };
in
{
  options.desktops = lib.mapAttrs (name: d: {
    enable = lib.mkEnableOption "the ${name} desktop (launch with desktop-launch ${name})";
  }) defs // {
    nestingCompositor = lib.mkOption {
      type = lib.types.package;
      default = pkgs.weston;
      description = "Wayland compositor run nested under WSLg that hosts the desktop session.";
    };
  };

  config = {
    environment.systemPackages =
      [ (pkgs.writeShellScriptBin "desktop-launch" (builtins.readFile ../bin/desktop-launch)) ]
      ++ lib.optional (lib.any (n: cfg.${n}.enable) (lib.attrNames defs)) cfg.nestingCompositor
      ++ lib.concatLists (lib.mapAttrsToList (n: d: lib.optionals cfg.${n}.enable d.packages) defs);
  };
}
