#!/bin/sh
# Run with sh scripts/test-miyoo-folders.sh from the repository root.
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
music="$work/Music"
mix="$music/Night Drive"
list="$mix/Night Drive.m3u"

generate() {
    sh scripts/MiyooFolders.sh "$music"
}

generate  # Missing music directory
mkdir -p "$mix/Live" "$music/Manual" "$music/Other" "$music/.hidden"
touch "$mix/10 - Łódź.FLAC" "$mix/2 - Ночь.mp3" "$mix/Live/#1.ogg" \
    "$mix/cover.jpg" "$mix/._hidden.mp3" "$music/.hidden/song.mp3" \
    "$music/Manual/a.mp3" "$music/Other/b.mp3"
printf './a.mp3\n' > "$music/Manual/Manual.m3u"
printf './b.mp3\n' > "$music/Other/Other.m3u8"

generate
printf '%s\n' '#EXTM3U' '#MiyooFolders-v1' './2 - Ночь.mp3' './10 - Łódź.FLAC' > "$work/expected"
diff "$work/expected" "$list"
grep -Fx './#1.ogg' "$mix/Live/Live.m3u"
[ ! -e "$music/Music.m3u" ]
[ ! -e "$music/.hidden/.hidden.m3u" ]
[ "$(cat "$music/Manual/Manual.m3u")" = './a.mp3' ]
[ "$(cat "$music/Other/Other.m3u8")" = './b.mp3' ]
[ ! -e "$music/Other/Other.m3u" ]

# Repeated scans should leave an unchanged playlist in place.
ln "$list" "$work/original"
generate
[ "$list" -ef "$work/original" ]

rm "$mix/Live/#1.ogg" "$mix/2 - Ночь.mp3"
touch "$mix/3.mp3"
generate
[ ! -e "$mix/Live/Live.m3u" ]
printf '%s\n' '#EXTM3U' '#MiyooFolders-v1' './3.mp3' './10 - Łódź.FLAC' > "$work/expected"
diff "$work/expected" "$list"
echo 'Folder playlist tests passed'
