# Body of the `music` command. music.nix sets the variables used here.
QUEUE=${MUSIC_QUEUE:-$MUSIC_DIR/queue.txt}   # override to test with another file
LIBRARY=$MUSIC_DIR/library
STAGING=$MUSIC_DIR/staging
ARCHIVE=$MUSIC_DIR/archive.txt               # what yt-dlp already downloaded
FAILURES=$MUSIC_DIR/failures.log
PLAYLISTS=$MUSIC_DIR/playlists.tsv           # playlist name <TAB> video ID

usage() {
  echo "music add <URL or 'Artist - Album'> | run [--dry-run] | playlists"
  exit 1
}

trim() { sed 's/^[[:space:]]*//; s/[[:space:]]*$//' <<<"$1"; }

# Search line -> URL of the first matching YouTube Music album
find_album() {
  local query
  query=$(jq -rn --arg q "$1" '$q|@uri')
  yt-dlp --flat-playlist --playlist-end 1 --print url \
    "https://music.youtube.com/search?q=$query#albums" </dev/null | head -n 1
}

# New Mullvad server. MUSIC_MULLVAD_LIST optionally names a custom list.
reconnect() {
  command -v mullvad >/dev/null || return 1
  [[ $(mullvad status) == Connected* ]] || return 1
  echo "YouTube refused this server, switching..."
  if [[ -n ${MUSIC_MULLVAD_LIST:-} ]]; then
    mullvad relay set custom-list "$MUSIC_MULLVAD_LIST"
  fi
  mullvad reconnect --wait
}

# Run yt-dlp; if the server looks blocked, reconnect and retry
download() {
  local log attempt status
  log=$(mktemp)
  for attempt in 1 2 3 4 5; do
    status=0
    yt-dlp "$@" </dev/null 2>&1 | tee "$log" || status=$?
    grep -qiE "confirm you.{1,3}re not a bot|HTTP Error (403|429)" "$log" || break
    status=1
    if (( attempt == 5 )) || ! reconnect; then break; fi
  done
  rm -f "$log"
  return "$status"
}

process() {
  local line=$1 dry=$2 url meta="" kind=single work file id index
  # Split "URL | Artist | Album | Title | Track | Year"
  if [[ $line == http* ]]; then
    url=$(trim "${line%%|*}")
    [[ $line == *"|"* ]] && meta=${line#*|}
  else
    url=$(find_album "$line") || url=""
    if [[ -z $url ]]; then
      echo "no match: $line" | tee -a "$FAILURES"
      return
    fi
    kind=album
  fi
  [[ $url == *list=* ]] && kind=album

  local args=(
    --download-archive "$ARCHIVE"
    -f 'bestaudio[acodec=opus]/bestaudio'
    --sleep-requests 1
  )
  # The filter applies to searches and albums. A single link is your own pick.
  if [[ $kind == album ]]; then
    args+=(--match-filters "title!~='(?i)\b($REJECT)\b' & duration>=?$MIN_SECONDS & duration<=?$MAX_SECONDS")
  fi

  if (( dry )); then
    download "${args[@]}" --simulate --no-quiet --print 'KEEP: %(title)s (%(duration)ss)' "$url" ||
      echo "failed: $line"
    return
  fi

  work=$(mktemp -d "$STAGING/XXXXXX")
  download "${args[@]}" \
    -x --audio-format opus --audio-quality 0 \
    --embed-metadata --parse-metadata ':(?P<meta_date>)' \
    --embed-thumbnail --convert-thumbnails png \
    --ppa 'ThumbnailsConvertor+ffmpeg_o:-vf crop=ih:ih' \
    -o "$work/%(playlist_index|0)s~%(id)s.%(ext)s" "$url" ||
    echo "download failed: $line" | tee -a "$FAILURES"

  shopt -s nullglob
  for file in "$work"/*.opus; do
    id=${file##*~}; id=${id%.opus}
    index=${file##*/}; index=${index%%~*}
    python3 "$TAGGER" "$file" "$id" "$index" "$meta" || continue
    if [[ $kind == single ]]; then
      if [[ -n $meta ]]; then
        beet import -q -s -A "$file" </dev/null || true   # trust the line's metadata
      else
        beet import -q -s "$file" </dev/null || true      # ask MusicBrainz
      fi
    fi
  done
  # Albums are imported together, which is how MusicBrainz finds the year
  if [[ $kind == album ]]; then
    local files=("$work"/*.opus)
    if (( ${#files[@]} )); then beet import -q "$work" </dev/null || true; fi
  fi
  for file in "$work"/*.opus; do
    echo "left in staging: $file ($line)" | tee -a "$FAILURES"
  done
  rmdir "$work" 2>/dev/null || true
}

# Write one .m3u8 per playlist, with paths relative to the library
write_playlists() {
  [[ -f $PLAYLISTS ]] || return 0
  rm -f "$LIBRARY"/*.m3u8
  beet ls -f $'$comments\t$path' | awk -F'\t' -v lib="$LIBRARY" '
    NR == FNR { path[$1] = substr($2, length(lib) + 2); next }
    {
      out = lib "/" $1 ".m3u8"
      if ($2 in path) print path[$2] >> out
      else missing++
    }
    END { if (missing) print missing " playlist entries not in the library yet" }
  ' - "$PLAYLISTS"
}

mkdir -p "$LIBRARY" "$STAGING"
case ${1:-} in
  add)
    shift
    (( $# )) || usage
    printf '%s\n' "$*" >>"$QUEUE"
    ;;
  run)
    dry=0
    [[ ${2:-} == --dry-run ]] && dry=1
    while IFS= read -r line <&3 || [[ -n $line ]]; do
      line=$(trim "${line%$'\r'}")
      [[ -z $line || $line == \#* ]] && continue
      process "$line" "$dry"
    done 3<"$QUEUE"
    (( dry )) || write_playlists
    ;;
  playlists) write_playlists ;;
  *) usage ;;
esac
