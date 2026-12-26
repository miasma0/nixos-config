{ inputs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    # Enable after the fan replacement (it turns on throttled):
    # inputs.nixos-hardware.nixosModules.lenovo-thinkpad-t480
  ];

  # -- Boot --
  boot.initrd.luks.devices."luks-93a9f498-6ab0-45cf-b20e-cd192a3f0f7d".device = "/dev/disk/by-uuid/93a9f498-6ab0-45cf-b20e-cd192a3f0f7d";

  # -- Battery management --
  services.power-profiles-daemon.enable = false;
  services.tlp = {
    enable = true;
    pd.enable = true;
    settings = {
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
      CPU_HWP_DYN_BOOST_ON_SAV = 1;

      # -- How aggressive devices like SSDs, Wi-Fi, and GPU go into low-power -- 
      PCIE_ASPM_ON_PRF = "performance";
      PCIE_ASPM_ON_BAL = "powersave";
      PCIE_ASPM_ON_SAV = "powersupersave";
    };
  };
  services.upower.enable = true;
  #services.powertop.enable = true;
}
