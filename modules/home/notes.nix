# Zettelkasten notes (zk) and their sync (Syncthing)
{ config, pkgs, identity, ... }:
{
  programs.zk = {
    enable = true;
    settings = {
      notebook.dir = "${config.home.homeDirectory}/documents/chronicon";
      note.language = "en";
      note.dir = "inbox";
      note.filename = "{{format-date now '%Y%m%d%H%M'}}-{{slug title}}";
      format.markdown.link-format = "markdown";
      alias = {
        edlast = "zk edit --limit 1 --sort modified- $@";
        recent = "zk edit --sort created- --created-after 'last two weeks' --interactive";
        lucky = "zk edit --sort random --limit 1";
        t = "zk edit --interactive --tag $@";
        quick = "${pkgs.writeShellScript "zk-quick" ''
          cd "${config.home.homeDirectory}/documents/chronicon" || exit 1
          read -r -p "Title: " title
          path=$(${pkgs.zk}/bin/zk new inbox --title "$title" --print-path) || exit 1
          exec ${config.programs.neovim.finalPackage}/bin/nvim + '+startinsert!' "$path"
        ''}";
      };
    };
  };

  services.syncthing = {
    enable = true;
    settings = {
      options = {
        localAnnounceEnabled = false;
        natEnabled = false;
        urAccepted = -1;
        crashReportingEnabled = false;
      };
      devices.phone.id = identity.syncthing.phone;
      folders.notes = {
        path = "${config.home.homeDirectory}/documents/chronicon";
        devices = [ "phone" ];
        versioning = {
          type = "staggered";
          params.maxAge = "2592000";
        };
      };
    };
  };

  systemd.user.tmpfiles.rules = [
    "d %h/documents/chronicon/inbox 0700 - - -"
  ];
}
