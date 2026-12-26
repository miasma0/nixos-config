{ inputs, ... }:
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

  # -- Closing lid suspends, then hibernates after 3h --
  services.logind.settings.Login.HandleLidSwitch = "suspend-then-hibernate";
  systemd.sleep.settings.Sleep.HibernateDelaySec = "3h";
  
  # -- Noctalia's suspend also goes to hibernate after 3h --
  home-manager.sharedModules = [{
    xdg.configFile."noctalia/session.toml".text = ''
      [[shell.session.actions]]
      action = "lock"

      [[shell.session.actions]]
      action = "logout"

      [[shell.session.actions]]
      action = "lock_and_suspend"
      command = "systemctl suspend-then-hibernate"

      [[shell.session.actions]]
      action = "reboot"

      [[shell.session.actions]]
      action = "shutdown"
      destructive = true
    '';

    # -- Idle to suspend -- 
    xdg.configFile."noctalia/idle.toml".text = ''
        [idle.behavior.suspend]
        enabled = true
        timeout = 900   # 15 min idle, arbitrary
        action = "command"
        command = "systemctl suspend-then-hibernate"
      '';
  }];

  # -- Screenshots --
    home-manager.sharedModules = [
    {
      # ... your existing xdg.configFile."noctalia/session.toml" block ...
    }
    ({ lib, ... }: {
      wayland.windowManager.sway.config.keybindings = lib.mkOptionDefault {
        "Print" = "exec noctalia msg screenshot-region";
      };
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
