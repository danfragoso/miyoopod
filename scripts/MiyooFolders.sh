#!/bin/sh
# OnionOS / Miyoo Mini Plus. Copy this file to /.tmp_update/startup/.
# Restart, then open MiyooPod and select Scan Library.
# There is one UTF-8 M3U per directory, listing its direct audio files.
# Pass a music directory as the first argument to run manually.

export LC_ALL=C
root=${1:-/mnt/SDCARD/Media/Music}
[ -d "$root" ] || exit 0
root=$(cd "$root" && pwd) || exit 1
for tool in find sort sed cat mv rm mkdir rmdir; do
    command -v "$tool" >/dev/null 2>&1 || exit 1
done

work=/tmp/miyoo-folders-$$
(umask 077 && mkdir "$work") || exit 1
trap 'rm -f "$work/dirs" "$work/names" "$work/sorted" "$work/list"; rmdir "$work"' 0
trap 'exit 1' HUP INT TERM

marker='#MiyooFolders-v1'
owned() {
    [ -f "$1" ] && [ ! -L "$1" ] || return 1
    { IFS= read -r h1 && IFS= read -r h2; } < "$1" || return 1
    [ "$h1" = '#EXTM3U' ] && [ "$h2" = "$marker" ]
}

make_list() (
    cd "$1" || exit 1
    base=${1##*/}
    dest="./$base.m3u"
    [ ! -e "./$base.m3u8" ] || exit 0
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        owned "$dest" || exit 0
    fi

    # In a FAT directory entries have no embedded newlines. Keep UTF-8 names verbatim.
    for f in ./*; do
        case "$f" in
            ./__MACOSX*) continue ;;
            *.[mM][pP]3|*.[fF][lL][aA][cC]|*.[oO][gG][gG])
                [ -f "$f" ] && [ ! -L "$f" ] || continue
                printf '%s\n' "${f#./}" || exit 1 ;;
        esac
    done > "$work/names" || exit 1
    if [ ! -s "$work/names" ]; then
        if owned "$dest"; then rm -f "$dest" || exit 1; fi
        exit 0
    fi

    sort -n "$work/names" > "$work/sorted" || exit 1
    # A ./ prefix also protects file names beginning with a hash or space.
    { printf '%s\n' '#EXTM3U' "$marker" && sed 's|^|./|' "$work/sorted"; } > "$work/list" || exit 1
    if [ -f "$dest" ]; then
        if command -v cmp >/dev/null 2>&1; then
            cmp "$work/list" "$dest" >/dev/null 2>&1 && exit 0
        else
            [ "$(cat "$work/list")" = "$(cat "$dest")" ] && exit 0
        fi
    fi
    # Stage on the same volume. Never truncate a pre-existing temporary file.
    tmp="./.miyoo-folders-$$.tmp"
    [ ! -e "$tmp" ] && [ ! -L "$tmp" ] || exit 1
    (set -C; cat "$work/list" > "$tmp") || exit 1
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        owned "$dest" || { rm -f "$tmp"; exit 0; }
    fi
    mv -f "$tmp" "$dest" || { rm -f "$tmp"; exit 1; }
)

find "$root" -type d > "$work/dirs" || exit 1
status=0
while IFS= read -r dir; do
    case "$dir/" in
        */.*/*|*/__MACOSX*/*|*/lost+found/*) continue ;;
    esac
    make_list "$dir" || status=1
done < "$work/dirs"
exit "$status"
