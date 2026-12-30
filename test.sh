#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
echo placeholder > "$d/refind_x64.efi"
cat > "$d/original" <<'CONF'
timeout 0
scanfor manual
default_selection "Windows"
hideui banner
menuentry "Windows 11" {
    icon /EFI/refind/icons/os_win8.png
    volume "SYSTEM"
    loader /EFI/Microsoft/Boot/bootmgfw.efi
}
menuentry "Linux" {
    loader /EFI/systemd/systemd-bootx64.efi
    icon /EFI/refind/icons/os_linux.png
}
CONF
cp "$d/original" "$d/refind.conf"
bash theme.sh install "$d"
grep -Fx '    icon /EFI/refind/digital-hands/Tux.png' "$d/refind.conf"
cmp <(grep -E 'loader|volume|timeout|default_selection' "$d/original") <(grep -E 'loader|volume|timeout|default_selection' "$d/refind.conf")
backup="$d/refind.conf.before-digital-hands"
cp "$d/refind.conf" "$d/themed"
bash theme.sh install "$d"
cmp "$backup" "$d/original"
cmp "$d/refind.conf" "$d/themed"
printf 'changed locally' > "$d/digital-hands/Tux.png"
if bash theme.sh install "$d" 2>"$d/error"; then exit 1; fi
grep -Fq 'Asset mismatch for Tux.png' "$d/error"
grep -Fxq 'changed locally' "$d/digital-hands/Tux.png"
cmp "$backup" "$d/original"
cmp "$d/refind.conf" "$d/themed"
cp Tux.png "$d/digital-hands/Tux.png"
echo '# local edit' >> "$d/refind.conf"
for action in install restore recover; do
  if bash theme.sh "$action" "$d" 2>/dev/null; then exit 1; fi
  grep -q 'local edit' "$d/refind.conf"
  cmp "$backup" "$d/original"
done
cp "$d/themed" "$d/refind.conf"
bash theme.sh restore "$d"
cmp "$d/original" "$d/refind.conf"

reject() {
  cp "$d/refind.conf" "$d/input"
  if bash theme.sh install "$d" 2>"$d/error"; then exit 1; fi
  grep -Fiq "$1" "$d/error"
  cmp "$d/input" "$d/refind.conf"
  [[ ! -e "$backup" && ! -e "$d/digital-hands" ]]
  cp "$d/original" "$d/refind.conf"
}
printf 'menuentry "Linux" {\n}\n' >> "$d/refind.conf"
reject 'Multiple Linux'
echo '  INCLUDE extra.conf' >> "$d/refind.conf"
reject include
sed -i '/os_linux/d' "$d/refind.conf"
reject 'one icon'
sed -i '/os_linux/p' "$d/refind.conf"
reject 'one Linux icon'
sed -i '$d' "$d/refind.conf"
reject 'Unclosed'
echo 'scanfor internal' >> "$d/refind.conf"
reject scanfor
cp "$d/themed" "$d/refind.conf"
reject 'Existing Digital Hands'
echo 'textonly' >> "$d/refind.conf"
reject textonly
echo '}' >> "$d/refind.conf"
reject 'Unexpected closing brace'
sed -i '/os_linux/a\\    submenuentry "Recovery" {\\n    }' "$d/refind.conf"
reject 'Nested or inline'
sed -i '/os_linux/a\\    options "example={value}"' "$d/refind.conf"
reject 'Nested or inline'
sed -i 's/"Linux" {/"Other" { # "Linux" {/' "$d/refind.conf"
reject 'one Linux entry'

# Simulate an interruption before and after asset copying.
for stage in backup assets; do
  cp "$d/original" "$backup"
  if [[ "$stage" == assets ]]; then
    mkdir "$d/digital-hands"
    cp Tux.png "$d/digital-hands/"
  fi
  bash theme.sh recover "$d" > "$d/recovery.log"
  grep -Fxq "Digital Hands recovery complete." "$d/recovery.log"
  cmp "$d/original" "$d/refind.conf"
  [[ ! -e "$backup" && ! -e "$d/digital-hands" ]]
  archive=( "$d"/hands-recovery.* )
  cmp "$d/original" "${archive[0]}/refind.conf.before-digital-hands"
  if [[ "$stage" == assets ]]; then
    cmp Tux.png "${archive[0]}/digital-hands/Tux.png"
  fi
  mv "${archive[0]}" "$d/saved-$stage"
done
bash theme.sh install "$d"
bash theme.sh restore "$d"
cmp "$d/original" "$d/refind.conf"
echo "All tests passed."
