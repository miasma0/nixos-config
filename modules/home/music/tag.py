"""Clean up and set tags: tag.py FILE VIDEO_ID TRACK ["Artist | Album | Title | Track | Year"]"""
import re
import sys

from mutagen.oggopus import OggOpus

path, video_id, index, meta = sys.argv[1:5]
audio = OggOpus(path)


def get(key):
    return "; ".join(audio.get(key, []))


def put(key, value):
    if value:
        audio[key] = [value]


artist = re.sub(r"\s+-\s+Topic$", "", get("artist"))          # "X - Topic" -> "X"
title = get("title")
title = re.sub(r"\s*[(\[]official[^)\]]*[)\]]", "", title, flags=re.I)  # "(Official Audio)"
title = re.sub(r"\b(ft|featuring|feat)\b\.?\s*", "feat. ", title, flags=re.I)

# Upload date, description and links are not wanted
for key in ("date", "description", "synopsis", "purl", "comment"):
    audio.pop(key, None)

# Values from the queue line win over what YouTube said
fields = [f.strip() for f in meta.split("|")] if meta else []
fields += [""] * (5 - len(fields))
artist = fields[0] or artist
title = fields[2] or title

put("artist", artist)
put("albumartist", artist.split(";")[0])  # first artist names the folder
put("album", fields[1])
put("title", title)
put("tracknumber", fields[3] or (index if index != "0" else ""))
put("date", fields[4])
audio["comment"] = [video_id]  # playlists find the file by this
audio.save()
