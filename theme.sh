#!/usr/bin/env bash
# Digital Hands for an existing manual rEFInd menu
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
die() { echo "$*" >&2; exit 1; }
[ "$#" -eq 2 ] || die "Usage: bash theme.sh install|restore|recover /path/to/EFI/refind"
cd -- "$2"
if [[ "$1" == install && "$(pwd -P)" != */EFI/refind ]]; then
  die "Install requires a directory whose real path ends in /EFI/refind."
fi
if [[ ! -s refind.conf || ! -s refind_x64.efi ]]; then
  die "Expected an existing x64 rEFInd installation."
fi
backup=refind.conf.before-digital-hands
tmp=$(mktemp ./digital-hands.XXXXXX)
trap 'rm -f "$tmp"' EXIT
case "$1" in
  install)
    if [[ $(LC_ALL=C head -c 3 refind.conf) == $'\xEF\xBB\xBF' ]]; then
      die "refind.conf starts with a UTF-8 BOM, which this installer does not support."
    fi
    if [[ -e "$backup" || -e digital-hands ]]; then
      if [[ ! -s "$backup" ]] || ! cmp -s refind.conf digital-hands/installed.conf; then
        die "Incomplete install or changed menu. Inspect the backup before continuing."
      fi
      for file in wallpaper.png emerald.png Tux.png; do
        cmp -s "$src/$file" "digital-hands/$file" ||
          die "Asset mismatch for $file. Review and restore before reinstalling."
      done
      echo "Already installed. Original backup preserved."
      exit 0
    fi
    if grep -Eiq '^[[:space:]]*(include|textonly)([[:space:]=]|$)' refind.conf; then
      die "Unsupported include or textonly directive. Review refind.conf manually."
    fi
    if grep -Eiq '^[[:space:]]*(banner|selection_big|icon)[[:space:]].*digital-hands/' refind.conf; then
      die "Existing Digital Hands settings detected. Check your original backup."
    fi
    # Keep the user's boot paths, volume names, timeout and defaults intact.
    cat > "$tmp" <<'CONF'
banner digital-hands/wallpaper.png
banner_scale fillscreen
selection_big digital-hands/emerald.png
hideui hints,badges
CONF
    awk '
      function fail(msg) {
        print "refind.conf line " NR ": " msg > "/dev/stderr"
        failed=1
        exit 1
      }
      /^[[:space:]]*(#|$)/ {print; next}
      {
        key=tolower($1)
        if (key=="scanfor") {
          if (block || ++scans>1 || $0 !~ /^[[:space:]]*scanfor[[:space:]]+manual[[:space:]]*(#.*)?$/)
            fail("Expected a single scanfor manual directive")
        }
        if (key=="menuentry") {
          if (block || $0 !~ /^[[:space:]]*menuentry[[:space:]]+"[^"]+"[[:space:]]*[{][[:space:]]*(#.*)?$/)
            fail("Expected a quoted menu name and opening brace on one line")
          block=1
          target=($0 ~ /^[[:space:]]*menuentry[[:space:]]+"Linux"[[:space:]]*[{]/)
          if (target && tolower($0) ~ /disabled/) fail("Linux menu entry contains disabled")
          if (target && ++targets>1) fail("Multiple Linux menu entries")
        } else if ($0 ~ /^[[:space:]]*[}][[:space:]]*(#.*)?$/) {
          if (!block) fail("Unexpected closing brace")
          block=target=0
        } else if ($0 ~ /^[^#]*[{}]/ || key=="submenuentry") {
          fail("Nested or inline blocks are unsupported")
        } else if (!block && key ~ /^(banner|banner_scale|selection_big|hideui)$/) {
          next
        } else if (target && tolower($0) ~ /disabled/) {
          fail("Linux menu entry contains disabled")
        } else if (target && key=="icon") {
          if (NF<2 || $2 ~ /^#/ || ++icons>1) fail("Expected one Linux icon path")
          print "    icon /EFI/refind/digital-hands/Tux.png"
          next
        }
        print
      }
      END {
        if (failed) exit 1
        if (block) fail("Unclosed menu entry")
        if (scans!=1) fail("Missing scanfor manual")
        if (targets!=1 || icons!=1) fail("Expected one Linux entry with one icon")
      }
    ' refind.conf >> "$tmp"
    for file in wallpaper.png emerald.png Tux.png; do
      test -s "$src/$file" || die "Missing $file"
    done
    (set -C; cat refind.conf > "$backup")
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
  recover)
    # Only archive an interrupted installation if no menu change went live.
    if [[ ! -s "$backup" ]] || ! cmp -s refind.conf "$backup"; then
      die "Recovery requires the live menu to match the original backup."
    fi
    if grep -Fiq 'digital-hands' refind.conf; then
      die "Menu mentions digital-hands. Inspect manually before moving files."
    fi
    archive=$(mktemp -d ./hands-recovery.XXXXXX)
    if [[ -e digital-hands ]]; then
      mv digital-hands "$archive/"
    fi
    mv "$backup" "$archive/"
    echo "Archived unfinished installation in $archive. Live menu unchanged."
    ;;
  restore)
    [ -s "$backup" ] || die "Missing backup."
    cmp -s refind.conf digital-hands/installed.conf || die "Menu changed since installation. Review the backup manually."
    cp "$backup" "$tmp"
    cmp "$backup" "$tmp"
    mv -f "$tmp" refind.conf
    sync
    rm -f -- digital-hands/installed.conf digital-hands/wallpaper.png \
      digital-hands/emerald.png digital-hands/Tux.png
    if [[ -n "$(find digital-hands -mindepth 1 -maxdepth 1 -print -quit)" ]]; then
      archive=$(mktemp -d ./hands-recovery.XXXXXX)
      mv digital-hands "$archive/"
      echo "Archived leftover files in $archive/digital-hands."
    else
      rmdir digital-hands
    fi
    rm -f -- "$backup"
    ;;
  *) die "Use install, restore or recover." ;;
esac
sync
if [[ "$1" == recover ]]; then
  echo "Digital Hands recovery complete."
else
  echo "Digital Hands $1 complete."
fi
