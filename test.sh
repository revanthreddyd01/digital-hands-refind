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
if bash theme.sh install "$d" 2>/dev/null; then exit 1; fi
bash theme.sh restore "$d"
cmp "$d/original" "$d/refind.conf"
sed -i 's/"Linux"/"Other"/' "$d/refind.conf"
if bash theme.sh install "$d" 2>/dev/null; then exit 1; fi
echo "All tests passed."
