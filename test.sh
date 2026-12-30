#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
base=$(mktemp -d)
trap 'rm -rf "$base"' EXIT
d="$base/EFI/refind"
mkdir -p "$d"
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

wrong="$base/wrong-location"
mkdir "$wrong"
mkdir -p "$base/alias/EFI"
ln -s "$wrong" "$base/alias/EFI/refind"
cp "$d/original" "$wrong/refind.conf"
cp "$d/refind_x64.efi" "$wrong/refind_x64.efi"
if bash theme.sh install "$base/alias/EFI/refind" 2>"$d/error"; then exit 1; fi
grep -Fq 'real path ends in /EFI/refind' "$d/error"
cmp "$d/original" "$wrong/refind.conf"
[[ ! -e "$wrong/refind.conf.before-digital-hands" && ! -e "$wrong/digital-hands" ]]
cp "$d/themed" "$wrong/refind.conf"
cp "$d/original" "$wrong/refind.conf.before-digital-hands"
mkdir "$wrong/digital-hands"
cp "$d/themed" "$wrong/digital-hands/installed.conf"
bash theme.sh restore "$wrong"
cmp "$d/original" "$wrong/refind.conf"
cp "$d/original" "$wrong/refind.conf.before-digital-hands"
mkdir "$wrong/digital-hands"
echo partial > "$wrong/digital-hands/partial"
bash theme.sh recover "$wrong"
archive=( "$wrong"/hands-recovery.* )
cmp "$d/original" "${archive[0]}/refind.conf.before-digital-hands"
grep -Fxq partial "${archive[0]}/digital-hands/partial"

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
sed -i '/systemd-bootx64/a\\    disabled' "$d/refind.conf"
reject 'contains disabled'
sed -i '/systemd-bootx64/a\\    disabled' "$d/refind.conf"
sed -i 's/$/\r/' "$d/refind.conf"
reject 'contains disabled'
printf '\357\273\277' > "$d/refind.conf"
cat "$d/original" >> "$d/refind.conf"
reject 'UTF-8 BOM'

cp "$d/original" "$d/refind.conf"
sed -i '/systemd-bootx64/a\\    options "audit=disabled"' "$d/refind.conf"
cp "$d/refind.conf" "$d/expected"
bash theme.sh install "$d" > "$d/install.log"
grep -Fq 'options "audit=disabled"' "$d/refind.conf"
bash theme.sh restore "$d"
cmp "$d/expected" "$d/refind.conf"

cp "$d/original" "$d/refind.conf"
sed -i 's|loader /EFI/systemd/systemd-bootx64.efi|loader /EFI/systemd/systemd-bootx64.efi # not disabled|' "$d/refind.conf"
cp "$d/refind.conf" "$d/expected"
bash theme.sh install "$d" > "$d/install.log"
grep -Fq '# not disabled' "$d/refind.conf"
bash theme.sh restore "$d"
cmp "$d/expected" "$d/refind.conf"

cp "$d/original" "$d/refind.conf"
sed -i 's/menuentry "Linux" {/menuentry "Linux" { # disabled/' "$d/refind.conf"
cp "$d/refind.conf" "$d/expected"
bash theme.sh install "$d" > "$d/install.log"
grep -Fq 'menuentry "Linux" { # disabled' "$d/refind.conf"
bash theme.sh restore "$d"
cmp "$d/expected" "$d/refind.conf"
cp "$d/original" "$d/refind.conf"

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
printf 'Finder metadata' > "$d/digital-hands/.DS_Store"
cp "$d/digital-hands/.DS_Store" "$d/leftover.expected"
bash theme.sh restore "$d"
cmp "$d/original" "$d/refind.conf"
[[ ! -e "$d/digital-hands" && ! -e "$backup" ]]
archive=( "$d"/hands-recovery.* )
cmp "$d/leftover.expected" "${archive[0]}/digital-hands/.DS_Store"
echo "All tests passed."
