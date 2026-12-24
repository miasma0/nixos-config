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
  
}
