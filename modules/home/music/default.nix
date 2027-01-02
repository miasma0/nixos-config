# -- Music: queue -> yt-dlp -> tags -> beets -> ~/music/library --
{ config, pkgs, lib, ... }:

let
  music = config.xdg.userDirs.music; # ~/music, set in home.nix

  # -- Filter config: edit these to change what gets rejected --
  filter = {
    # Whole words, matched against titles, ignoring case
    rejectWords = "live|remix|cover|mashup|karaoke|instrumental|sped[ -]?up|slowed|8d|reaction|music video";
    minSeconds = 60;    # shorter is rejected
    maxSeconds = 1200;  # longer than 20 minutes is rejected
  };

  # Python with mutagen, which writes the tags inside .opus files
  python = pkgs.python3.withPackages (ps: [ ps.mutagen ]);

  script = pkgs.writeShellApplication {
    name = "music";
    # Tools the script can call. mullvad comes from the system PATH.
    runtimeInputs = with pkgs; [ yt-dlp ffmpeg jq gawk coreutils gnugrep config.programs.beets.package python ];
    # Settings from above become variables, then the script follows
    text = ''
      MUSIC_DIR=${lib.escapeShellArg music}
      # Tag script sits next to this file
      TAGGER=${./tag.py}
      REJECT=${lib.escapeShellArg filter.rejectWords}
      MIN_SECONDS=${toString filter.minSeconds}
      MAX_SECONDS=${toString filter.maxSeconds}
      # Main script, also next to this file
    '' + builtins.readFile ./music.sh;
  };
in
{
  # `music` command, plus yt-dlp and ffmpeg for manual use
  home.packages = [ script pkgs.yt-dlp pkgs.ffmpeg ];

  # Beets organizes the library. Installs `beet` and writes its config.
  programs.beets = {
    enable = true;
    settings = {
      directory = "${music}/library";                     # where finished files go
      library = "${config.xdg.dataHome}/beets/library.db"; # beets' own index
      plugins = [ "musicbrainz" ];                        # online metadata lookup
      import = {
        move = true;               # move out of staging, don't copy
        write = true;              # save tags into the files
        quiet_fallback = "skip";   # unsure match: leave it in staging
        duplicate_action = "keep"; # never silently drop a second version
      };
      paths = {
        default = "$albumartist/$album/%if{$track,$track - }$title";
        singleton = "$albumartist/%if{$album,$album,Singles}/%if{$track,$track - }$title";
        comp = "Compilations/$album/%if{$track,$track - }$title";
      };
    };
  };

  # Folders the script needs (beets also needs its data folder)
  systemd.user.tmpfiles.rules = [
    "d ${music}/library 0755 - - -"
    "d ${music}/staging 0755 - - -"
    "d ${config.xdg.dataHome}/beets 0755 - - -"
  ];
}
