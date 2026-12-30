# Sway (installed system-wide in configuration.nix), including monitor layout
{ config, pkgs, lib, identity, ... }:
let
  mod = "Mod4";
  ipc = "noctalia msg";
  configHome = config.xdg.configHome;
in
{
  # GUI for arranging monitors; each device saves its own layout
  home.packages = [ pkgs.nwg-displays ];
  xdg.configFile."sway/outputs".source = config.lib.file.mkOutOfStoreSymlink
    "${config.home.homeDirectory}/.config/nix/hosts/${identity.machine}/sway-outputs";

  wayland.windowManager.sway = {
    enable = true;
    package = null;

    config = {
      modifier = mod;
      terminal = "kitty";
      bars = [ ];
      defaultWorkspace = "workspace number 1";
      startup = [
        { command = "noctalia"; }
        { command = "${pkgs.autotiling}/bin/autotiling"; }
      ];

      gaps = {
        inner = 6;
        outer = 6;
      };

      # Titlebars, borders, colors
      window = {
        border = 1;
        titlebar = false;
        commands = [
          {
            criteria = { app_id = "dev.noctalia.Noctalia"; };
            command = "floating enable, move position center";
          }
          {
            criteria.app_id = "quick";
            command = "floating enable, resize set 900 600";
          }
        ];
      };
      floating = {
        border = 1;
        titlebar = false;
      };

      keybindings = lib.mkOptionDefault {
        "${mod}+d" = "exec ${ipc} panel-toggle launcher";
        "${mod}+Tab" = "workspace next_on_output";
        "${mod}+Shift+Tab" = "workspace prev_on_output";
        "${mod}+grave" = "exec ${ipc} panel-toggle control-center";
        "${mod}+comma" = "exec ${ipc} settings-toggle";
        "${mod}+n" = "exec ${pkgs.kitty}/bin/kitty --class quick ${pkgs.zk}/bin/zk quick";
	"${mod}+Shift+H" = "move left";
        "${mod}+Shift+J" = "move down";
        "${mod}+Shift+K" = "move up";
        "${mod}+Shift+L" = "move right";
        "--locked XF86AudioRaiseVolume" = "exec ${ipc} volume-up";
        "--locked XF86AudioLowerVolume" = "exec ${ipc} volume-down";
        "--locked XF86AudioMute" = "exec ${ipc} volume-mute";
        "--locked XF86MonBrightnessUp" = "exec ${ipc} brightness-up";
        "--locked XF86MonBrightnessDown" = "exec ${ipc} brightness-down";

        # File manager
        "${mod}+i" = "exec luciole";
      };
    };

    extraConfig = ''
      # Border colors (written by Noctalia)
      include ${configHome}/sway/noctalia
      # Monitor layout (written by nwg-displays)
      include ${configHome}/sway/outputs
    '';
  };
}
