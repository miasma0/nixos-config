{ config, pkgs, identity, ... }:
{
  imports = [ ./hardware-configuration.nix ];


  # -- Encryption -- 
  boot.initrd.luks.devices."luks-de03c81d-e26f-42f1-8cb3-74a308049a99".device = "/dev/disk/by-uuid/de03c81d-e26f-42f1-8cb3-74a308049a99";


  # -- Storage (external SATA drive) --
  fileSystems."/mnt/sata-drive" = {
    device = "/dev/disk/by-uuid/ba04c7ef-b301-481d-b336-64eef9892e67";
    fsType = "ext4";
    options = [ "nofail" "noatime" "x-gvfs-show" "x-gvfs-name=Sata%20Drive" ];
  };


  # -- NVIDIA (RTX 3070) -- NEW
  services.xserver.videoDrivers = [ "nvidia" ];   # applies to Wayland too
  hardware.nvidia = {
    open = true;                    # NVIDIA's open kernel modules
    modesetting.enable = true;      # required for Wayland
    powerManagement.enable = true;  # preserves video memory across suspend

    # Pinned: "rebuild update" will not change the driver version
    package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
      version = "620.85.02";
      sha256_64bit = "sha256-fk2KHmkMo9S5vVZQ0ZRQuGTvlw600Kizp038uEOV5TQ=";
      openSha256 = "sha256-pMAfJikevW482raBJdRBfqMwP9tJemA2znTVJRumPCo=";
      settingsSha256 = "sha256-FNI2CPrH4Bwde4lHH4jiR8veuZLkz9mzJqnYfRRkMws=";
      persistencedSha256 = "sha256-VpnStvOPKS7teaUY3enObBuDSaS4F1p71ZyXBV8T8as=";
    };
  };
  # Sway refuses to start on NVIDIA's driver without this flag
  programs.sway.extraOptions = [ "--unsupported-gpu" ];


  # -- Disk write monitoring -- NEW
  environment.systemPackages = with pkgs; [ smartmontools iotop-c ];


  # -- Forgor --
  systemd.tmpfiles.rules = [
    "d /mnt/sata-drive 0700 ${identity.username} users -"
  ];
  

  # -- Shared modules --
  home-manager.sharedModules = [
    ({ lib, config, pkgs, ... }: {
      wayland.windowManager.sway.config.keybindings = lib.mkOptionDefault {
        "--release Alt_R" = "exec noctalia msg screenshot-region";
      };
      # GUI for multimonitor setups
      home.packages = [ pkgs.nwg-displays ];

      xdg.configFile."sway/outputs".source = config.lib.file.mkOutOfStoreSymlink
        "${config.home.homeDirectory}/.config/nix/hosts/desktop/sway-outputs";

      # NEW: Sway loads the saved layout (replaces the hardcoded output block)
      wayland.windowManager.sway.extraConfig = ''
        include ${config.xdg.configHome}/sway/outputs
      '';
    })
  ];

  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion
  system.stateVersion = "26.11";
}
