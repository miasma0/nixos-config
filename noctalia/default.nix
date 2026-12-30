# Everything Noctalia: import with `imports = [ ./noctalia ];` in home.nix.
# Needs the flake inputs noctalia, noctalia-plugins and noctalia-community.
{ config, pkgs, inputs, lib, identity, ... }:

let
  home = config.home.homeDirectory;
  configHome = config.xdg.configHome;
  wallpapers = "${config.xdg.userDirs.pictures}/wallpapers";
in
{
  imports = [ inputs.noctalia.homeModules.default ];

  programs.noctalia = {
    enable = true;

    # Base layer (~/.config/noctalia/config.toml, read-only).
    # GUI changes land in ~/.local/state/noctalia/settings.toml and win.
    settings = lib.mkMerge [
      (builtins.fromTOML (builtins.readFile ./settings.toml))
      {
        idle.behavior.lock.timeout = lib.mkDefault 600; # laptop overrides this

        # Defaults only: the GUI can replace either one
        shell.avatar_path = "${./assets/avatar.png}";
        wallpaper.default.path = "${./assets/default-wallpaper.jpg}";
        wallpaper.directory = wallpapers; # what the picker browses

        widget.launcher.custom_image = "${./assets/launcher.png}";
        shell.screenshot.directory = "${config.xdg.userDirs.pictures}/screenshots";

        # Plugins come from flake.lock, not a download at runtime
        plugins = {
          enabled = [ "noctalia/kaomoji" ];
          auto_update = "none";
          source = [{
            name = "official";
            kind = "path";
            location = "${inputs.noctalia-plugins}";
          }];
        };

        theme.templates.user = {
          nvim = {
            input_path = "${configHome}/noctalia/nvim-template.lua";
            output_path = "${config.xdg.cacheHome}/nvim/noctalia.lua";
            post_hook = "pkill -SIGUSR1 nvim";
          };
          pywalfox = {
            input_path = "${./templates/pywalfox.json}";
            output_path = "${config.xdg.cacheHome}/wal/colors.json";
            post_action = "firefox-theme";
          };
          libreoffice = {
            input_path = "${configHome}/noctalia/libreoffice/Theme_Colors.xcu";
            output_path = "${config.xdg.stateHome}/noctalia/libreoffice-theme-staging/Theme_Colors.xcu";
            post_hook = "PATH=${lib.makeBinPath [ pkgs.python3 pkgs.zip pkgs.procps ]}:$PATH bash ${configHome}/noctalia/libreoffice/apply.sh";
          };
          fastfetch = {
            input_path = "${inputs.noctalia-community}/fastfetch/fastfetch-colors.jsonc";
            output_path = "${configHome}/fastfetch/themes/noctalia.jsonc";
            post_hook = "PATH=${lib.makeBinPath [ pkgs.jq pkgs.coreutils ]}:$PATH ${pkgs.bash}/bin/bash ${inputs.noctalia-community}/fastfetch/apply.sh";
          };
        };
      }
    ];
  };

  xdg.configFile."noctalia/libreoffice" = {
    source = ./templates/libreoffice;
    recursive = true;
  };

  xdg.configFile."noctalia/nvim-template.lua".text = ''
    require('base16-colorscheme').setup {
      base00 = '{{colors.surface.default.hex}}',
      base01 = '{{colors.surface_container.default.hex}}',
      base02 = '{{colors.surface_container_high.default.hex}}',
      base03 = '{{colors.outline.default.hex}}',
      base04 = '{{colors.on_surface_variant.default.hex}}',
      base05 = '{{colors.on_surface.default.hex}}',
      base06 = '{{colors.on_surface.default.hex}}',
      base07 = '{{colors.on_background.default.hex}}',
      base08 = '{{colors.terminal_normal_red.default.hex}}',
      base09 = '{{colors.terminal_bright_yellow.default.hex}}',
      base0A = '{{colors.terminal_normal_yellow.default.hex}}',
      base0B = '{{colors.terminal_normal_green.default.hex}}',
      base0C = '{{colors.terminal_normal_cyan.default.hex}}',
      base0D = '{{colors.terminal_normal_blue.default.hex}}',
      base0E = '{{colors.terminal_normal_magenta.default.hex}}',
      base0F = '{{colors.terminal_bright_magenta.default.hex}}',
    }
  '';

  # fastfetch's theme hook edits an existing config, so create one on a new machine
  home.activation.seedFastfetch = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -e "${configHome}/fastfetch/config.jsonc" ]; then
      run ${pkgs.fastfetch}/bin/fastfetch --gen-config
    fi
  '';

  # -- Shared wallpapers (desktop and laptop) --
  systemd.user.tmpfiles.rules = [ "d ${wallpapers} 0755 - - -" ];

  services.syncthing.settings = {
    devices.desktop.id = identity.syncthing.desktop;
    devices.laptop.id = identity.syncthing.laptop;
    folders.wallpapers = {
      path = wallpapers;
      devices = [ "desktop" "laptop" ];
    };
  };
}
