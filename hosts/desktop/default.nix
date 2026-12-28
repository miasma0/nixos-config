{ identity, ... }:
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
