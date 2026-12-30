{ config, pkgs, inputs, ... }:
let
  addons = inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system};

  common = {
    "extensions.autoDisableScopes" = 0; # enable the extensions installed here
    "browser.bookmarks.addedImportButton" = true; # don't add the import button
    "ui.systemUsesDarkTheme" = 1; # dark Firefox interface
    "layout.css.prefers-color-scheme.content-override" = 0; # ask sites for dark
  };
in
{
  programs.firefox = {
    enable = true;
    policies.DownloadDirectory = config.xdg.userDirs.download;
    policies.DisableProfileImport = true;

    profiles.main = {
      id = 0;
      isDefault = true;
      settings = common;
      extensions.packages = [ addons.pywalfox addons.ublock-origin ];
    };
    profiles.school = {
      id = 1;
      settings = common;
      extensions.packages = [ addons.ublock-origin ];
    };
  };

  xdg.desktopEntries.firefox-school = {
    name = "Firefox (School)";
    exec = "firefox -P school %U";
    icon = "firefox";
    categories = [ "Network" "WebBrowser" ];
  };
}
