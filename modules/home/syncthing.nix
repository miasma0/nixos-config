# -- Syncthing --
{ config, lib, identity, ... }:

let
  home = config.home.homeDirectory;

  # The other devices. identity.syncthing holds desktop, laptop and phone;
  # removeAttrs drops the one matching this machine's name.
  peers = removeAttrs identity.syncthing [ identity.machine ];

  # Builds one folder entry. "path" starts from home.
  # "phone ? false" means the phone is left out unless you say otherwise.
  folder = path: { phone ? false }: {
    path = "${home}/${path}";

    # Share with every peer, skipping the phone unless phone = true
    devices = lib.filter (d: phone || d != "phone") (lib.attrNames peers);

    # When another device changes or deletes a file, keep the old copy
    # in .stversions inside the folder, thinning out older copies
    versioning = {
      type = "staggered";
      params.maxAge = "2592000"; # in seconds: 30 days
    };
  };
in

{
  # Runs Syncthing as your user. By default, devices and folders added
  # in the web page but not listed here are removed.
  services.syncthing = {
    enable = true;
    settings = {
      options = {
        localAnnounceEnabled = false;   # no discovery on the local network
        natEnabled = false;             # don't ask the router to open ports
        urAccepted = -1;                # decline usage reporting
        crashReportingEnabled = false;  # don't send crash reports
      };

      # Turns each peer's ID from the private flake into a device entry
      devices = lib.mapAttrs (_: id: { inherit id; }) peers;

      # Name on the left is the folder ID, which must match across devices
      folders = {
        notes = folder "documents/chronicon" { phone = true; }; # includes inbox/
        keepass = folder "documents/.keepass" { phone = true; };
        scripts = folder "documents/.scripts" { };              # computers only
	txt = folder "documents/txt" { phone = true; };
	music = folder "music/library" { phone = true; };

        # Template: any folder under home, e.g. "pictures/wallpapers"
        # name = folder "path/from/home" { phone = false; };
      };
    };
  };
}
