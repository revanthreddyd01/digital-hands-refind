# Digital Hands · rEFInd

[![Theme checks](https://github.com/revanthreddyd01/digital-hands-refind/actions/workflows/checks.yml/badge.svg?branch=main)](https://github.com/revanthreddyd01/digital-hands-refind/actions/workflows/checks.yml)

A dark dual-boot theme for Windows and Linux. Two pixel-lit hands frame the operating systems, and a green glass highlight follows the selection.

![Digital Hands concept with Windows and Linux framed by green pixel art](preview.png)

*Design preview. The installed menu uses your existing Windows icon, tool row and labels. The final penguin and selection tile are shown below.*

| Linux icon | Selection tile | Background |
| :---: | :---: | :---: |
| ![Tux](Tux.png) | ![Green glass](emerald.png) | <img src="wallpaper.png" width="260" alt="Digital hands wallpaper"> |

## Why I built it

I wanted my HP OMEN to ask me which operating system to start every time I turned it on. My Pop!_OS boot menu only listed Linux, even though the firmware could start Windows 11. The two systems had separate EFI partitions.

1. **Find the working boot paths.** I compared the entries from `bootctl list` and `efibootmgr -v`. I kept Windows Boot Manager and used the existing systemd-boot loader for Pop!_OS.
2. **Simplify the menu.** rEFInd detected multiple ways to start Linux. I configured two manual entries and set `timeout 0` so I could choose at my own pace.
3. **Design for the selection.** I chose a black background with green hands and left space between the fingertips. A separate transparent tile makes the highlight move with the arrow keys.
4. **Fix the disappearing penguin.** The original penguin blended into the wallpaper when Windows was selected. One replacement showed up as a striped square. I checked the copied file and icon path, then verified the new outlined Tux on the laptop after rebooting.

## Install on an existing rEFInd menu

**Already using the original Digital Hands theme?** Keep your working setup. You do not need to reinstall it to share this repository.

### 1. Check compatibility

This Bash installer targets x64 rEFInd whose **real directory path ends in `/EFI/refind`** on a mounted EFI partition; install rejects other paths because its Linux icon path is fixed to `/EFI/refind`. Restore and recovery are not restricted to that path. It expects a working manual menu with `scanfor manual` and a `menuentry "Linux" {` block containing one `icon` line, and refuses a Linux menu entry containing `disabled`. A `refind.conf` beginning with a UTF-8 BOM is also rejected. Both operating systems should already boot. Configurations with includes or text mode require manual review.

**Example of the supported format** · Compare this snippet with your own configuration. Keep your working loader paths and Windows entry.

```conf
scanfor manual
menuentry "Linux" {
    loader /EFI/systemd/systemd-bootx64.efi
    icon /EFI/refind/icons/os_linux.png
}
```

Use one lowercase `scanfor manual` line. Each entry needs a quoted name, an opening brace on the same line and a closing brace on its own line. Other OS entries can coexist. The installer rejects duplicate Linux entries, missing or duplicate Linux icons, nested blocks, active `include` directives and text mode before writing the backup. It only supports this simple format.

**Quoted braces.** The parser checks ordinary directive lines for `{` and `}` before the first `#`, including inside quotes. For example, it rejects `options "example={value}"`. If a working boot option contains braces, keep it intact and configure the theme manually.

The installer changes the wallpaper, selection tile, hidden interface elements and Linux icon. It preserves loader paths, volumes, timeout and OS defaults. It does not install rEFInd or change firmware boot order.

### 2. Download and test

[Download Digital Hands v1.0.0 (ZIP)](https://github.com/revanthreddyd01/digital-hands-refind/archive/refs/tags/v1.0.0.zip) and open a terminal inside the extracted folder, or clone it with Git.

```bash
git clone https://github.com/revanthreddyd01/digital-hands-refind.git
cd digital-hands-refind
```

Read the installer and run the test without administrator privileges. The test uses a temporary directory.

```bash
cat theme.sh
bash test.sh
```

### 3. Check the EFI mount and back up

These commands assume Linux mounts the EFI partition at `/boot/efi`. If the mount or directory is missing, stop and confirm your setup. Keep the backup outside the EFI partition.

```bash
findmnt /boot/efi
sudo cat /boot/efi/EFI/refind/refind.conf
sudo cp -i /boot/efi/EFI/refind/refind.conf "$HOME/refind-before-hands.conf"
```

### 4. Apply and verify

```bash
sudo bash theme.sh install /boot/efi/EFI/refind
```

**Running install twice** · If the menu and all three assets still match the installed version and the backup exists, the second run succeeds without changing the files. If the menu or assets differ, or the installation looks incomplete, it stops and preserves the original backup. Review any edits before restoring and reinstalling.

Wait for the completion message. Save your work, restart and use the arrow keys to highlight each icon. Press Enter to boot. The theme keeps your current countdown setting. My setup uses `timeout 0` to wait indefinitely.

### 5. Restore the previous menu

Run this from the project folder.

```bash
sudo bash theme.sh restore /boot/efi/EFI/refind
```

The installer keeps `refind.conf.before-digital-hands` beside the live configuration. If you edit the menu after installation, automatic restore stops to protect those edits. Compare the backup with the live file before restoring manually. If rEFInd is inaccessible, use your firmware boot menu to start your existing Linux entry and recover the backup.

### 6. Recover an interrupted installation

If installation stopped after creating the backup but before switching the menu, both install and restore can refuse to continue. Make sure no other installer is running. The recovery command checks that the live menu matches the backup before moving any files.

```bash
sudo bash theme.sh recover /boot/efi/EFI/refind
```

On success, the script prints the name of a new `hands-recovery.*` directory inside the rEFInd folder. It moves the backup and any partial theme folder there and leaves the live menu untouched. Keep the archive, check free space and retry step 4. If the files differ, the backup is missing or the menu mentions `digital-hands`, stop and inspect the files. For a completed installation use step 5 instead. Never replace a locally edited menu blindly.

Restore removes the known theme files and backup after putting the original menu back. Any unexpected files left in `digital-hands/` (for example `.DS_Store`) are preserved in a new `hands-recovery.*` archive so they cannot interrupt restore.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Striped square | Compare the installed icon with the copy in this repository using `sudo cmp Tux.png /boot/efi/EFI/refind/digital-hands/Tux.png`. A successful comparison produces no output. |
| No wallpaper | Check for a later `hideui banner` directive and confirm which rEFInd installation the firmware loaded. |
| Missing Windows entry | Confirm that Windows boots from firmware first. The theme only styles existing entries. |

## Testing and contributions

I tested the visual design on an HP OMEN 16 with Pop!_OS and Windows 11. The packaged installer and rollback were tested in a simulated EFI folder. Other firmware and resolutions may display the menu differently.

GitHub Actions runs `shellcheck theme.sh test.sh` and `bash test.sh` on pushes to `main` and on pull requests. Tests cover repeat installs, interrupted installs, rollback, changed assets, local edits, rejected install paths and menus, UTF-8 BOM detection, restore with leftover files, nested entries, stray braces and text mode.

To contribute, fork this repository, run `bash test.sh` and open a pull request. For display issues, include your resolution and rEFInd version. Remove personal details and disk identifiers from screenshots.

## Credits and license

Design direction, configuration and laptop testing by [@revanthreddyd01](https://github.com/revanthreddyd01). The penguin is inspired by Larry Ewing’s Tux. This independent theme requires [rEFInd](https://www.rodsbooks.com/refind/).

The code and documentation are available under the [MIT License](LICENSE). Third-party trademarks and rights in the reference artwork remain with their owners. This repository does not distribute boot loader binaries.
