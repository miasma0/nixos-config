{ config, pkgs, inputs, lib, identity, ... }: 

let
  mod = "Mod4";
  ipc = "noctalia msg";
  configHome = config.xdg.configHome;

  # KeePassXC is Qt; qt5ct and qt6ct take the same settings
  qtctConfig = dir: ''
    [Appearance]
    color_scheme_path=${configHome}/${dir}/colors/noctalia.conf
    custom_palette=true
    style=Fusion
  '';
in
{
  imports = [ 
    inputs.noctalia.homeModules.default
    inputs.luciole.homeModules.default
    ./rebuild.nix 
  ];

  home.stateVersion = "26.11";

  # -- Packages --
  home.packages = with pkgs; [ 
    keepassxc
    signal-desktop
    komikku
    btop
    libreoffice
    thunderbird
    fzf
  ];

  # -- Noctalia --
  programs.noctalia = {
    enable = true;
    settings.idle.behavior.lock = {
      enabled = true;
      action = "lock";
      timeout = 120;
    };
    settings.theme = {
      mode = "dark";
      source = "wallpaper";
      templates = {
        enable_builtin_templates = true;
	builtin_ids = [ "kitty" "sway" "btop" "qt" ];
	enable_community_templates = false;
	community_ids = [ "pywalfox" "libreoffice" ];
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
  };
  
  
  # -- Libreoffice -- 
  xdg.configFile."noctalia/libreoffice" = {   # NEW
    source = ./templates/libreoffice;
    recursive = true;
  };


  # -- Noctalia color scheme --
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

  xdg.configFile."qt5ct/qt5ct.conf".text = qtctConfig "qt5ct";
  xdg.configFile."qt6ct/qt6ct.conf".text = qtctConfig "qt6ct";


  # -- Terminal -- 
  programs.kitty = {
    enable = true;
    settings = {
      background_opacity = "0.70";
      window_padding_width = 10;
    };
    extraConfig = ''
      include ${configHome}/sway/noctalia
    '';
  };
  xdg.configFile."kitty/kitty.conf".force = true;
  xdg.configFile."qt5ct/qt5ct.conf".force = true;
  xdg.configFile."qt6ct/qt6ct.conf".force = true;

  # Shortcut to home.nix and configuration.nix
  programs.bash.enable = true;
  programs.bash.shellAliases = {
    home = "vim ~/.config/nix/home.nix";
    config = "vim ~/.config/nix/configuration.nix";
    quick = "zk quick";
  };


  # -- Neovim --
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    plugins = with pkgs; [ 
      vimPlugins.base16-nvim
      vimPlugins.telescope-nvim 
      {
        plugin = vimPlugins.zk-nvim;
	type = "lua";
	config = ''require("zk").setup({ picker = "telescope" })'';
      }
    ];
    extraPackages = [ pkgs.wl-clipboard ];
    initLua = ''
      vim.opt.termguicolors = true
      vim.keymap.set("v", "<C-c>", '"+y', { desc = "Copy to system clipboard" })

      local function apply_theme()
        local theme = vim.fn.stdpath("cache") .. "/noctalia.lua"
        if vim.uv.fs_stat(theme) then dofile(theme) end

        -- Transparency: drop backgrounds so kitty shows through
        for _, group in ipairs({ "Normal", "NormalNC", "NormalFloat", "SignColumn", "LineNr", "EndOfBuffer" }) do
          local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
          hl.bg = nil
          vim.api.nvim_set_hl(0, group, hl)
        end
      end

      apply_theme()
      vim.api.nvim_create_autocmd("Signal", {
        pattern = "SIGUSR1",
        callback = vim.schedule_wrap(apply_theme),
      })
    '';
  };


  # Zettlekasten
  programs.zk = {
    enable = true;
    settings = {
      notebook.dir = "${config.home.homeDirectory}/documents/chronicon";
      note.language = "en";
      note.dir = "inbox";
      note.filename = "{{format-date now '%Y%m%d%H%M'}}-{{slug title}}";
      format.markdown.link-format = "markdown";
      alias = {
        edlast = "zk edit --limit 1 --sort modified- $@";
        recent = "zk edit --sort created- --created-after 'last two weeks' --interactive";
        lucky = "zk edit --sort random --limit 1";
        t = "zk edit --interactive --tag $@";
        quick = "${pkgs.writeShellScript "zk-quick" ''
          cd "${config.home.homeDirectory}/documents/chronicon" || exit 1
          read -r -p "Title: " title
          path=$(${pkgs.zk}/bin/zk new inbox --title "$title" --print-path) || exit 1
          exec ${config.programs.neovim.finalPackage}/bin/nvim + '+startinsert!' "$path"
        ''}";
      };
    };
  };

  # -- Browser --

  programs.firefox = {
    enable = true;
    policies.DownloadDirectory = config.xdg.userDirs.download;
    policies.ExtensionSettings."pywalfox@frewacom.org" = {
      installation_mode = "normal_installed";
      install_url = "file://${inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system}.pywalfox}/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}/pywalfox@frewacom.org.xpi";
      updates_disabled = true;
    };
  };



  # Syncthing
  services.syncthing = {
    enable = true;
    settings = {
      options = {
        localAnnounceEnabled = false;
	natEnabled = false;
	urAccepted = -1;
	crashReportingEnabled = false;
      };
      devices.phone.id = identity.syncthing.phone;
      folders.notes = {
        path = "${config.home.homeDirectory}/documents/chronicon";
        devices = [ "phone" ];
        versioning = {
          type = "staggered";
          params.maxAge = "2592000";
        };
      };
    };
  };


  # -- PDF/EPUB reader --
  programs.zathura = {
    enable = true;
    package = pkgs.zathura.override {
      plugins = with pkgs.zathuraPkgs; [
        zathura_pdf_mupdf
	# zathura_cb this does comic books supposedly
      ];
    };
  };


  # -- Files (luciole) --
  programs.luciole.enable = true;
  xdg.mimeApps = {
    enable = true;
    defaultApplications."inode/directory" = "luciole.desktop";
  };

  # -- Default directories --
  xdg.userDirs = let home = config.home.homeDirectory; in {
    enable = true;
    createDirectories = true;
    documents   = "${home}/documents";
    download    = "${home}/downloads";
    music       = "${home}/music";
    pictures    = "${home}/pictures";
    videos      = "${home}/videos";
    desktop     = null;
    templates   = null;
    publicShare = null;
    projects     = null;
  };

  # -- Quick tempfiles location --
  systemd.user.tmpfiles.rules = [
    "d %h/documents/chronicon/inbox 0700 - - -"
  ];


  # -- Sway (installed sys wide in configuration.nix)
  wayland.windowManager.sway = {
    enable = true;
    package = null;

    config = {
      modifier = mod;
      terminal = "kitty";
      bars = [ ];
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
        "${mod}+Tab" = "exec ${ipc} panel-toggle control-center";
        "${mod}+comma" = "exec ${ipc} settings-toggle";
	"${mod}+n" = "exec ${pkgs.kitty}/bin/kitty --class quick ${pkgs.zk}/bin/zk quick";
        "--locked XF86AudioRaiseVolume" = "exec ${ipc} volume-up";
        "--locked XF86AudioLowerVolume" = "exec ${ipc} volume-down";
        "--locked XF86AudioMute" = "exec ${ipc} volume-mute";
        "--locked XF86MonBrightnessUp" = "exec ${ipc} brightness-up";
        "--locked XF86MonBrightnessDown" = "exec ${ipc} brightness-down";

	# File manager
	"${mod}+i" = "exec luciole";
      };
    };

    # Border colors
    extraConfig = ''
      include ${configHome}/.config/sway/noctalia
    '';
  };  

}

