#!/system/bin/sh
# Magisk late_start hook for the secure reverse client's certificate paths.
set -eu
umask 077

state=/data/adb/zhreverse/secure
runtime=/dev/zhreverse-secure
[ -d "$state" ] && [ ! -L "$state" ] && [ "$(stat -c '%u:%a' "$state")" = "0:700" ]
if [ ! -d "$runtime" ]; then
    mkdir -m 700 "$runtime"
fi
[ ! -L "$runtime" ] && [ "$(stat -c '%u:%a' "$runtime")" = "0:700" ]
for name in trust.pem phone-bundle.pem; do
    src=$state/$name
    [ -f "$src" ] && [ ! -L "$src" ] && [ "$(stat -c '%u:%a:%h' "$src")" = "0:600:1" ]
    tmp=$(mktemp "$runtime/.$name.XXXXXX")
    if ! cat "$src" > "$tmp" || ! mv -f "$tmp" "$runtime/$name"; then
        rm -f "$tmp"
        exit 1
    fi
done
