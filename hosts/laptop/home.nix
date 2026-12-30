# Laptop-only user settings. These win over the shared ones.
{ pkgs, lib, ... }:
{
  programs.noctalia.settings = {
    # Warn (with sound) when the combined charge reaches 40%
    battery.warning_threshold = 40;
    audio = {
      enable_sounds = true;
      enable_notification_sounds = true;
    };

    idle = {
      behavior_order = lib.mkForce [ "lock" "screen-off" "lock-and-suspend" "suspend" ];
      behavior.lock.timeout = 120;
      behavior.suspend = {
        enabled = true;
        timeout = 900;
        action = "command";
        command = "systemctl suspend-then-hibernate";
      };
    };

    shell.session.actions = lib.mkForce [
      { action = "lock"; enabled = true; shortcut = "1"; }
      { action = "logout"; enabled = false; shortcut = "2"; }
      { action = "lock_and_suspend"; enabled = true; shortcut = "3"; command = "systemctl suspend-then-hibernate"; }
      { action = "reboot"; enabled = true; shortcut = "4"; }
      { action = "shutdown"; enabled = true; shortcut = "5"; variant = "destructive"; }
    ];

    # Battery details panel: right-click the battery in the bar
    plugins = {
      enabled = [ "local/battery" ];
      source = [{
        name = "local";
        kind = "path";
        location = "${../../modules/home/noctalia/plugins}";
        enabled = true;
      }];
    };
    widget.battery.actions.right = "panel-toggle local/battery:panel";
  };

  # `battery` in a terminal
  home.packages = [
    (pkgs.writeShellApplication {
      name = "battery";
      runtimeInputs = [ pkgs.coreutils pkgs.gawk ];
      text = ''
        total_now=0
        total_full=0
        printf '%-8s %7s %8s %12s  %s\n' PACK CHARGE HEALTH "CAPACITY" STATUS
        for dir in /sys/class/power_supply/BAT*; do
          [[ -r $dir/energy_full ]] || continue
          now=$(cat "$dir/energy_now")
          full=$(cat "$dir/energy_full")
          design=$(cat "$dir/energy_full_design")
          awk -v n="''${dir##*/}" -v now="$now" -v full="$full" -v design="$design" \
              -v status="$(cat "$dir/status")" 'BEGIN {
            printf "%-8s %6.0f%% %7.0f%% %9.1f Wh  %s\n", n, 100*now/full, 100*full/design, full/1e6, status
          }'
          total_now=$((total_now + now))
          total_full=$((total_full + full))
        done
        if ((total_full > 0)); then
          awk -v now="$total_now" -v full="$total_full" 'BEGIN { printf "%-8s %6.0f%%\n", "TOTAL", 100*now/full }'
        else
          echo "No battery found."
        fi
      '';
    })
  ];

  wayland.windowManager.sway.config.keybindings = lib.mkOptionDefault {
    "Print" = "exec noctalia msg screenshot-region";
  };
}
