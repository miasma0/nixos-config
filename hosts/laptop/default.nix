{ ... }:
{
  imports = [ ./hardware-configuration.nix ];

  boot.initrd.luks.devices."luks-93a9f498-6ab0-45cf-b20e-cd192a3f0f7d".device = "/dev/disk/by-uuid/93a9f498-6ab0-45cf-b20e-cd192a3f0f7d";

}
