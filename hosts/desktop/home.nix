# Desktop-only user settings. These win over the shared ones.
{ lib, config, pkgs, ... }:
{
  programs.steam.enable = true;

  programs.noctalia.settings.notification.monitors = [ "DP-1" ];

  wayland.windowManager.sway.config = {
    keybindings = lib.mkOptionDefault {
      "--release Alt_R" = "exec noctalia msg screenshot-region";
    };
    # Start the main monitor on 1 and the side monitor on 2
    workspaceOutputAssign = [
      { workspace = "1"; output = "DP-1"; }
      { workspace = "2"; output = "HDMI-A-1"; }
    ];
  };
}
