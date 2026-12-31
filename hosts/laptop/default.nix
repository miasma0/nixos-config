{ inputs, lib, ... }:
{
  imports = [
    ./hardware-configuration.nix
    # Enable after the fan replacement (it turns on throttled):
    # inputs.nixos-hardware.nixosModules.lenovo-thinkpad-t480
  ];

  # -- Boot --
  boot.initrd.luks.devices."luks-93a9f498-6ab0-45cf-b20e-cd192a3f0f7d".device = "/dev/disk/by-uuid/93a9f498-6ab0-45cf-b20e-cd192a3f0f7d";


  # -- Only TLP can manage charge t
  # Only TLP manages charge thresholds
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.UPower.enable-charging-limit") {
        return polkit.Result.NO;
      }
    });
  '';

  # Keep UPower's saved limit off, so it doesn't apply its own at startup
  systemd.tmpfiles.rules = [
    "f+ /var/lib/upower/charging-threshold-status 0644 root root - 0"
  ];


  # -- Power management --
  services.power-profiles-daemon.enable = false;
  services.tlp = {
    enable = true;
    pd.enable = true;
    settings = {
      # -- Manual select for profiles --
      TLP_AUTO_SWITCH = 2;
      TLP_PROFILE_AC = "PRF";
      TLP_PROFILE_BAT = "SAV";

      # -- How aggressively the CPU aims for performance / power --
      CPU_ENERGY_PERF_POLICY_ON_AC = "balance_performance";
      CPU_ENERGY_PERF_POLICY_ON_BAT = "balance_power";
      CPU_ENERGY_PERF_POLICY_ON_SAV = "power";

      # -- CPU turbo boost
      CPU_BOOST_ON_AC = 1;
      CPU_BOOST_ON_BAT = 1;
      CPU_BOOST_ON_SAV = 1;

      # -- Intel HWP dynamic boost
      CPU_HWP_DYN_BOOST_ON_AC = 1;
      CPU_HWP_DYN_BOOST_ON_BAT = 1;
      CPU_HWP_DYN_BOOST_ON_SAV = 0;

      # -- PCIE link power and runtime power management --
      PCIE_ASPM_ON_AC = "performance";
      PCIE_ASPM_ON_BAT = "powersave";
      PCIE_ASPM_ON_SAV = "powersupersave";
      RUNTIME_PM_ON_AC = "on";
      RUNTIME_PM_ON_BAT = "auto";

      # -- Wi-Fi, audio, USB, Ethernet --
      WIFI_PWR_ON_AC = "off";
      WIFI_PWR_ON_BAT = "off";
      SOUND_POWER_SAVE_ON_AC = 1;
      SOUND_POWER_SAVE_ON_BAT = 1;
      USB_AUTOSUSPEND = 1;
      WOL_DISABLE = "Y";

      # -- Battery threshold -- 
      START_CHARGE_THRESH_BAT0 = 80;
      STOP_CHARGE_THRESH_BAT0 = 85;
      START_CHARGE_THRESH_BAT1 = 80;
      STOP_CHARGE_THRESH_BAT1 = 85;    };
  };
  services.upower.enable = true;

  # -- Closing lid suspends, then hibernates after 3h --
  services.logind.settings.Login.HandleLidSwitch = "suspend-then-hibernate";
  systemd.sleep.settings.Sleep.HibernateDelaySec = "2h";

  home-manager.sharedModules = [ ./home.nix ];

  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion
  system.stateVersion = "26.11";
}
