#!/usr/bin/env bash
# Digital Hands for an existing manual rEFInd menu
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
die() { echo "$*" >&2; exit 1; }
[ "$#" -eq 2 ] || die "Usage: bash theme.sh install|restore /path/to/EFI/refind"
cd -- "$2"
[ -s refind.conf ] && [ -s refind_x64.efi ] || die "Expected an existing x64 rEFInd installation."
backup=refind.conf.before-digital-hands
tmp=$(mktemp ./digital-hands.XXXXXX)
trap 'rm -f "$tmp"' EXIT
case "$1" in
  install)
    [ ! -e "$backup" ] && [ ! -e digital-hands ] || die "Previous installation found. Restore first."
    grep -Eq '^scanfor[[:space:]]+manual[[:space:]]*$' refind.conf || die "Manual scanning required."
    if grep -Eq '^[[:space:]]*(include|textonly)[[:space:]]*' refind.conf; then
      die "Review includes or text mode before installing."
    fi
    # Keep the user's boot paths, volume names, timeout and defaults intact.
    cat > "$tmp" <<'CONF'
banner digital-hands/wallpaper.png
banner_scale fillscreen
selection_big digital-hands/emerald.png
hideui hints,badges
CONF
    awk '
      /^[[:space:]]*(banner|banner_scale|selection_big|hideui)([[:space:]]|$)/ {next}
      /^[[:space:]]*menuentry[[:space:]]/ {in_linux = ($0 ~ /"Linux"[[:space:]]*[{]/)}
      /^[[:space:]]*}/ {in_linux=0}
      in_linux && /^[[:space:]]*icon[[:space:]]/ {
        print "    icon /EFI/refind/digital-hands/Tux.png"
        changed++
        next
      }
      {print}
      END {if (changed != 1) exit 1}
    ' refind.conf >> "$tmp" || die 'Expected one icon in menuentry "Linux".'
    for file in wallpaper.png emerald.png Tux.png; do
      test -s "$src/$file" || die "Missing $file"
    done
    cp refind.conf "$backup"
    cmp refind.conf "$backup"
    mkdir digital-hands
    for file in wallpaper.png emerald.png Tux.png; do
      cp "$src/$file" digital-hands/
      cmp "$src/$file" "digital-hands/$file"
    done
    cp "$tmp" digital-hands/installed.conf
    sync
    mv -f "$tmp" refind.conf
    ;;
  restore)
    [ -s "$backup" ] || die "Missing backup."
    cmp -s refind.conf digital-hands/installed.conf || die "Menu changed since installation. Review the backup manually."
    cp "$backup" "$tmp"
    cmp "$backup" "$tmp"
    mv -f "$tmp" refind.conf
    sync
    rm digital-hands/{installed.conf,wallpaper.png,emerald.png,Tux.png}
    rmdir digital-hands
    rm "$backup"
    ;;
  *) die "Use install or restore." ;;
esac
sync
echo "Digital Hands $1 complete."
