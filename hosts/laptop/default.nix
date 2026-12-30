{ inputs, lib, ... }:
{
  imports = [
    ./hardware-configuration.nix
    # Enable after the fan replacement (it turns on throttled):
    # inputs.nixos-hardware.nixosModules.lenovo-thinkpad-t480
  ];

  # -- Boot --
  boot.initrd.luks.devices."luks-93a9f498-6ab0-45cf-b20e-cd192a3f0f7d".device = "/dev/disk/by-uuid/93a9f498-6ab0-45cf-b20e-cd192a3f0f7d";

  # -- Power management --
  services.power-profiles-daemon.enable = false;
  services.tlp = {
    enable = true;
    pd.enable = true;
    settings = {
      TLP_PROFILE_BAT = "SAV";
      # -- Weigh speed vs power --
      CPU_ENERGY_PERF_POLICY_ON_PRF = "balance_performance";
      CPU_ENERGY_PERF_POLICY_ON_BAL = "balance_power";
      CPU_ENERGY_PERF_POLICY_ON_SAV = "power";

      # -- CPU turbo (cores can go above base clock for short bursts) --
      CPU_BOOST_ON_PRF = 1;
      CPU_BOOST_ON_BAL = 1;
      CPU_BOOST_ON_SAV = 0;

      # -- CPU Hardware P-state (CPU can temporarily increase performance if work gets sizeable speed boost) --
      CPU_HWP_DYN_BOOST_ON_PRF = 1;
      CPU_HWP_DYN_BOOST_ON_BAL = 1;
      CPU_HWP_DYN_BOOST_ON_SAV = 0;

      # -- How aggressive devices like SSDs, Wi-Fi, and GPU go into low-power --
      PCIE_ASPM_ON_PRF = "performance";
      PCIE_ASPM_ON_BAL = "powersave";
      PCIE_ASPM_ON_SAV = "powersupersave";
    };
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
