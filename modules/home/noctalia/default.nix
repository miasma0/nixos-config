# Noctalia shell and theming. Import with: ./modules/home/noctalia
# Needs `inputs.noctalia` and `inputs.noctalia-plugins` from the flake.
{ config, pkgs, inputs, lib, ... }:
let
  home = config.home.homeDirectory;
  configHome = config.xdg.configHome;
  wallpaper = ./wallpapers/keeper-of-the-flock.jpg;

  # KeePassXC is Qt; qt5ct and qt6ct take the same settings
  qtctConfig = dir: ''
    [Appearance]
    color_scheme_path=${configHome}/${dir}/colors/noctalia.conf
    custom_palette=true
    style=Fusion
  '';
in
{
  imports = [ inputs.noctalia.homeModules.default ];

  # The shell font
  fonts.fontconfig.enable = true;
  home.packages = [ pkgs.noto-fonts-cjk-serif ];

  # Values in lib.mkDefault / lists may be changed by hosts/<device>/home.nix
  programs.noctalia = {
    enable = true;
    settings = {
      accessibility.font_scale = 1.1;
      audio.spectrum_frame_rate = 165;

      bar.default = {
        background_opacity = 0.85;
        start = [ "launcher" "workspaces" ];
        end = [
          "notifications" "spacer_2" "media" "spacer_3" "clipboard" "spacer_4"
          "network" "spacer_5" "bluetooth" "spacer_6" "volume" "audio_visualizer"
          "brightness" "battery" "spacer_7" "screenshot" "spacer_8" "session"
        ];
        font_weight = 380;
        margin_ends = 0;
        panel_overlap = 0;
        radius = 0;
        scale = 0.95;
        thickness = 25;
        widget_spacing = 10;
      };

      widget = {
        launcher.custom_image = "${home}/pictures/icons/nixos.png";
        media.peek = true;
        spacer_2.type = "spacer";
        spacer_3.type = "spacer";
        spacer_4.type = "spacer";
        spacer_5.type = "spacer";
        spacer_6.type = "spacer";
        spacer_7 = { type = "spacer"; enabled = false; };
        spacer_8.type = "spacer";
        sysmon.visualization = "graph";
        workspaces.style = "minimal";
      };

      bluetooth.connection_notifications = true;
      brightness.sync_all_monitors = true;
      location.address = "Chicago";
      weather.unit = "imperial";
      lockscreen.fingerprint = false;
      nightlight = {
        enabled = true;
        force = true;
        temperature_day = 5200;
        temperature_night = 5200;
      };

      idle = {
        behavior_order = lib.mkDefault [ "lock" "screen-off" "lock-and-suspend" ];
        behavior = {
          lock = { action = "lock"; enabled = true; timeout = lib.mkDefault 600; };
          screen-off = { action = "screen_off"; enabled = false; timeout = 660; };
          lock-and-suspend = { action = "lock_and_suspend"; enabled = false; timeout = 900; };
        };
      };

      plugins = {
        enabled = [ "noctalia/kaomoji" ];
        source = [
          {
            name = "official";
            kind = "path";
            location = "${inputs.noctalia-plugins}";
            enabled = true;
          }
          # A custom source list replaces the defaults, so keep community listed
          {
            name = "community";
            kind = "git";
            location = "https://github.com/noctalia-dev/community-plugins";
            enabled = true;
          }
        ];
      };

      shell = {
        avatar_path = "${home}/pictures/icons/angry-kaomoji.png";
        button_borders = false;
        card_borders = false;
        circular_avatar = false;
        corner_radius_scale = 0.0;
        font_family = "Noto Serif CJK TC";
        input_borders = false;
        lang = "en";
        popup_borders = false;
        screen_time_enabled = true;
        greeter_sync.auto_sync = true;
        launcher = {
          app_grid = true;
          compact = true;
          layout = "startmenu";
          panels.ignored = [ "polkit" "setup-wizard" "test" ];
        };
        panel.transparency_mode = "soft";
        screenshot.directory = "${home}/pictures/screenshots";
        session.actions = lib.mkDefault [
          { action = "lock"; enabled = true; shortcut = "1"; }
          { action = "logout"; enabled = false; shortcut = "2"; }
          { action = "lock_and_suspend"; enabled = true; shortcut = "3"; }
          { action = "reboot"; enabled = true; shortcut = "4"; }
          { action = "shutdown"; enabled = true; shortcut = "5"; variant = "destructive"; }
        ];
      };

      theme = {
        builtin = "Kanagawa";
        community_palette = "Oxocarbon";
        mode = "dark";
        shell_mode = "dark";
        source = "wallpaper";
        wallpaper_scheme = "m3-content";
        templates = {
          enable_builtin_templates = true;
          builtin_ids = [ "btop" "gtk3" "gtk4" "kitty" "luciole" "qt" "sway" ];
          enable_community_templates = true;
          community_ids = [ "pywalfox" "neovim" "steam" "fastfetch" ];
          user.nvim = {
            input_path = "${configHome}/noctalia/nvim-template.lua";
            output_path = "${config.xdg.cacheHome}/nvim/noctalia.lua";
            post_hook = "pkill -SIGUSR1 nvim";
          };
          user.pywalfox = {
            input_path = "${./templates/pywalfox.json}";
            output_path = "${config.xdg.cacheHome}/wal/colors.json";
            post_action = "firefox-theme";
          };
          user.libreoffice = {
            input_path = "${configHome}/noctalia/libreoffice/Theme_Colors.xcu";
            output_path = "${config.xdg.stateHome}/noctalia/libreoffice-theme-staging/Theme_Colors.xcu";
            post_hook = "PATH=${lib.makeBinPath [ pkgs.python3 pkgs.zip pkgs.procps ]}:$PATH bash ${configHome}/noctalia/libreoffice/apply.sh";
          };
        };
      };

      # Sway only re-reads its border colors on reload
      hooks.colors_changed = "swaymsg reload";

      wallpaper = {
        directory = "${home}/pictures/wallpapers";
        transition = [ "crt" "diamond" "disc" "fade" "golden" "honeycomb" "melt" "pixel" "stripes" "vortex" "wipe" "zoom" ];
        automation.recursive = true;
      }
      # Skipped until the image has been added to the repo
      // lib.optionalAttrs (builtins.pathExists wallpaper) {
        default.path = "${wallpaper}";
      };
    };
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

  xdg.configFile."qt5ct/qt5ct.conf" = { text = qtctConfig "qt5ct"; force = true; };
  xdg.configFile."qt6ct/qt6ct.conf" = { text = qtctConfig "qt6ct"; force = true; };
}
