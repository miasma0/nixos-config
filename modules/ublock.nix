{ inputs, pkgs, ... }:
let
  id = "uBlock0@raymondhill.net";
  ublock = inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system}.ublock-origin;
in
{
  # Policies apply to every Firefox profile
  programs.firefox.policies = {
    ExtensionSettings.${id} = {
      installation_mode = "force_installed";
      install_url = "file://${ublock}/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}/${id}.xpi";
      updates_disabled = true;
      private_browsing = true;
    };

    # Replaces the list selection at every launch
    "3rdparty".Extensions.${id}.toOverwrite.filterLists = [
      # uBO defaults
      "user-filters" "ublock-filters" "ublock-badware" "ublock-privacy"
      "ublock-quick-fixes" "ublock-unbreak" "easylist" "easyprivacy"
      "urlhaus-1" "plowe-0"
      # Cookie notices
      "fanboy-cookiemonster" "ublock-cookies-easylist"
      # Social widgets and annoyances
      "fanboy-social" "easylist-annoyances" "easylist-chat"
      "fanboy-ai-suggestions" "easylist-newsletters"
      "easylist-notifications" "ublock-annoyances"
      "fanboy-thirdparty_social" 
    ];
  };
}
