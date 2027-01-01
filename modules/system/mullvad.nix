{ config, pkgs, lib, ... }:
{
  # -- VPN (mullvad) --
  services.resolved.enable = true;
  services.mullvad-vpn.enable = true;

  # -- Settings --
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

  # -- Steam outside the VPN (delete this block to disable) --
  home-manager.sharedModules = lib.mkIf config.programs.steam.enable [
    {
      xdg.dataFile."applications/steam.desktop".text = ''
        [Desktop Entry]
        Type=Application
        Name=Steam (outside VPN)
        Exec=/run/wrappers/bin/mullvad-exclude steam %U
        Icon=steam
        Categories=Game;
        MimeType=x-scheme-handler/steam;x-scheme-handler/steamlink;
      '';
    }
  ];
}
