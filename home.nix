{ config, pkgs, inputs, ... }:
{
  imports = [
    inputs.luciole.homeModules.default
    ./modules/home/noctalia
    ./modules/home/sway.nix
    ./modules/home/firefox.nix
    ./modules/home/notes.nix
    ./modules/home/ublock.nix
    ./modules/home/syncthing.nix
    ./modules/home/music
    ./modules/rebuild.nix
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
    ladybird
    fzf
  ];


  # -- Terminal --
  programs.kitty = {
    enable = true;
    settings = {
      background_opacity = "0.70";
      window_padding_width = 10;
    };
    extraConfig = "include themes/noctalia.conf";
  };
  xdg.configFile."kitty/kitty.conf".force = true;

  # Shortcut to home.nix and configuration.nix
  programs.bash.enable = true;
  programs.bash.shellAliases = {
    hosts = "cd ~/.config/nix/hosts/ && ls";
    config = "cd ~/.config/nix/ && ls";
    quick = "zk quick";
    reddit = "~/documents/.scripts/reddit-connect.sh";
    status = "mullvad status";
    new = "zk new ~/documents/chronicon/inbox";
    scripts = "cd ~/documents/.scripts";
    tex = "cd ~/documents/txt";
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
    projects    = null;
  };

  # Folders that other settings point at
  systemd.user.tmpfiles.rules = [
    "d %h/documents/.keepass 0700 - - -"
    "d %h/pictures/wallpapers 0755 - - -"
    "d %h/pictures/icons 0755 - - -"
    "d %h/pictures/screenshots 0755 - - -"
  ];
}
