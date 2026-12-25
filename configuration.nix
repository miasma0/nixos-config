{ config, pkgs, options, inputs, lib, identity, ... }:

let
  user = identity.username;
in
{

  # -- Boot and encryption --
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;


  # -- Storage --
  services.gvfs.enable = true;


  # -- Networking (VPN, Syncthing) --
  networking.hostName = identity.hostname; 
  networking.networkmanager.enable = true;

  # Mullvad
  services = {
    resolved.enable = true;
    mullvad-vpn = {
      enable = true;
    };
  };
  { config, pkgs, ... }:   # already at the top of your file; `config` must be listed

{
  # ... your other settings ...

  # --- VPN ---
  services.mullvad-vpn = {
    enable = true;
    gui.enable = true;
  };
  systemd.services.mullvad-settings = {
    description = "Apply declared Mullvad settings";
    wantedBy = [ "multi-user.target" ];
    requires = [ "mullvad-daemon.service" ];
    after = [ "mullvad-daemon.service" ];
    path = [ config.services.mullvad-vpn.package ];
    serviceConfig.Type = "oneshot";
    script = ''
      # The daemon may need a moment before it accepts commands
      for attempt in $(seq 30); do
        mullvad status >/dev/null 2>&1 && break
        sleep 1
      done

      mullvad tunnel set daita on
      mullvad tunnel set quantum-resistant on
      mullvad tunnel set ipv6 on
      mullvad dns set default --block-ads --block-trackers --block-malware --block-gambling
      mullvad relay set multihop on
    '';
  };
}
  # Bluetooth
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = false;
  };

  # -- Time zone --
  time.timeZone = "America/Chicago";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = lib.genAttrs [
    "LC_ADDRESS"
    "LC_IDENTIFICATION"
    "LC_MEASUREMENT"
    "LC_MONETARY"
    "LC_NAME"
    "LC_NUMERIC"
    "LC_PAPER"
    "LC_TELEPHONE"
    "LC_TIME"
  ] (_: "en_US.UTF-8");


  # -- Nix --
  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ];      
      extra-substituters = [ "https://noctalia.cachix.org" ];
      extra-trusted-public-keys = [ "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=" ];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
    optimise.automatic = true;
  };
  nixpkgs.config.allowUnfree = true;


  # -- User --
  users.users.${user} = {
    isNormalUser = true;
    shell = pkgs.bash;
    description = user;
    extraGroups = [ "networkmanager" "wheel" ];
  };


  # -- Desktop (Sway, Noctalia, Login) --
  programs = {
    sway.enable = true;
    sway.extraPackages = lib.filter (
      p: lib.getName p != "foot"
    ) options.programs.sway.extraPackages.default;
    noctalia = {
      enable = true;
      recommendedServices.enable = true;
    };
  };
  services = {
    displayManager.noctalia-greeter.enable = true;
  
    # Logs in after unlocking disk at initial boot
    greetd.settings.initial_session = {
      command = "${config.programs.sway.package}/bin/sway";
      inherit user;
    };
  };


  # Qt apps follow color scheme
  qt = {
    enable = true;
    platformTheme = "qt5ct";
  };


  # -- Portals --
  xdg.portal = {
    enable = true;
    extraPortals = [
      inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
      pkgs.xdg-desktop-portal-gtk
    ];
    config.sway = {
      default = lib.mkForce [ "wlr" "gtk" ];
      "org.freedesktop.impl.portal.FileChooser" = [ "luciole" "gtk" ];
    };
  };


  # -- Applications and tools --
  programs.steam.enable = true; 
  environment.systemPackages = with pkgs; [
    wget
    git
    fastfetch
    bubblewrap
  ];


  # Bubblewrap would go here but maybe better to do taht later

  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.11"; 
}
