# Digital Hands · rEFInd

[![Theme checks](https://github.com/revanthreddyd01/digital-hands-refind/actions/workflows/checks.yml/badge.svg?branch=main)](https://github.com/revanthreddyd01/digital-hands-refind/actions/workflows/checks.yml)

A dark dual-boot theme for Windows and Linux. Two pixel-lit hands frame the operating systems, and a green glass highlight follows the selection.

![rEFInd switching between Windows and Linux in a 1280 × 720 UEFI virtual machine](selection.gif)

The animation alternates two actual rEFInd captures from QEMU. The [original concept](preview.png) shows the design before testing. Your existing Windows icon, tool row and labels may differ.

## Boot screens

| Boot mode | What I checked |
| --- | --- |
| [1920 × 1080](boot-1920.png) | Original wallpaper size. Both icons sit between the fingertips with room around the selection. |
| [1280 × 720](boot-1280.png) | Both selections and the label fit. The hands retain their proportions. |
| [1024 × 768](boot-1024.png) | Both icons fit with less space at the sides. Full-screen scaling stretches the hands vertically. |

![Linux highlighted on a 1920 × 1080 virtual boot screen](boot-1920.png)

These captures use rEFInd 0.14.2, QEMU and OVMF with a virtual FAT disk, a fallback EFI launcher and two stand-in loader entries. Each mode was checked with Windows and Linux selected. No operating system was launched in this test.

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

**Before installing, back up the entire EFI partition to another drive and test a recovery USB or another independent way to boot.** If you cannot recover the machine, stop here. An existing working setup can stay as it is.

### 1. Check compatibility

| Component | Supported by this installer |
| --- | --- |
| Host | Linux with Bash, GNU coreutils, awk, grep, find, and util-linux (`findmnt`, `lsblk`, `flock`). |
| Boot manager | Working x64 rEFInd with `refind.conf` and `refind_x64.efi`. Boot Windows and Linux successfully before applying the theme. |
| Mount | A directly mounted, writable `vfat` EFI System Partition with the GPT ESP type or MBR type `0xef`. The physical directory path must end in `/EFI/refind`. |
| Menu | One `scanfor manual`, one enabled entry named `"Linux"` and one icon in that entry. A leading UTF-8 BOM, includes, text mode and nested entries are unsupported. |
| Other layouts | Install stops if it cannot verify the partition. Restore and recovery still accept older paths. Check the target yourself before using either. |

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

Use the same revision of the scripts, assets and guide throughout. The [published v1.0.0 ZIP](https://github.com/revanthreddyd01/digital-hands-refind/archive/refs/tags/v1.0.0.zip) has its own [earlier instructions](https://github.com/revanthreddyd01/digital-hands-refind/blob/v1.0.0/README.md). To test this revision, use **Code → Download ZIP** on the branch you are reviewing and open a terminal in the extracted directory.

```bash
sha256sum -c SHA256SUMS
```

Every listed file should report `OK`. This manifest detects corruption or mixed versions. It does not authenticate the download. Read the installer and run the test without administrator privileges. The test uses a temporary directory.

```bash
cat theme.sh
bash test.sh
```

### 3. Check the EFI mount and back up

These examples assume your EFI partition is mounted at `/boot/efi`. Check the device against the EFI partition your firmware uses. If the mount or directory is missing, stop and confirm your setup.

```bash
findmnt -M /boot/efi -o SOURCE,FSTYPE,OPTIONS
lsblk -o NAME,FSTYPE,PARTTYPE,MOUNTPOINTS
sudo cat /boot/efi/EFI/refind/refind.conf
sudo du -sh /boot/efi
```

Connect a separate backup drive and confirm its mount and available space. Replace the example path below with its actual mount point. The archive includes **all files on the mounted ESP**. Keep it private. Repeat for each relevant EFI partition. Confirm you can access the backup from your tested recovery environment before continuing.

```bash
backup_drive=/media/your-user/BACKUP
archive="$backup_drive/efi-before-hands-$(date +%Y%m%d-%H%M%S).tar"
findmnt -M "$backup_drive" &&
  findmnt -M /boot/efi &&
  sudo tar --one-file-system -C /boot/efi -cf "$archive" . &&
  sudo tar -C /boot/efi -df "$archive"
```

Stop on any error or difference. A successful comparison is silent. Keep the archive outside the EFI partition even after a successful install.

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

Use recovery if installation stopped after making the backup but before switching menus, or if restore put the old menu back but failed during cleanup. The live configuration must still match the backup. If restore stopped while the themed menu is still active, correct the underlying error and retry restore. Make sure no other installer is running.

```bash
sudo bash theme.sh recover /boot/efi/EFI/refind
```

On success, the script prints the name of a new `hands-recovery.*` directory inside the rEFInd folder. It moves the backup and any partial theme folder there and leaves the live menu untouched. Keep the archive, check free space and retry step 4. If the files differ, the backup is missing or the menu mentions `digital-hands`, stop and inspect the files. For a completed installation use step 5 instead. Never replace a locally edited menu blindly.

Restore removes the known theme files and backup after putting the original menu back. Any unexpected files left in `digital-hands/` (for example `.DS_Store`) are preserved in a new `hands-recovery.*` archive so they cannot interrupt restore.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Mount or partition check fails | Confirm the exact mount point with `findmnt -M` and the device type with `lsblk`. A folder named `EFI/refind` alone is insufficient. Avoid overriding the check. |
| Striped square | Compare the installed icon with the copy in this repository using `sudo cmp Tux.png /boot/efi/EFI/refind/digital-hands/Tux.png`. A successful comparison produces no output. |
| No wallpaper | Check for a later `hideui banner` directive and confirm which rEFInd installation the firmware loaded. |
| Missing Windows entry | Confirm that Windows boots from firmware first. The theme only styles existing entries. |

## Testing and contributions

I tested the original visual design on an HP OMEN 16 with Pop!_OS and Windows 11. The current installer uses simulated mount metadata for positive tests and a real unmounted directory for a negative test. Independent physical dual-boot results for this revision are pending.

GitHub Actions runs `shellcheck theme.sh test.sh` and `bash test.sh` on pushes to `main` and on pull requests. Tests cover repeat installs, interrupted installs, rollback, changed assets, local edits, rejected install paths and menus, UTF-8 BOM detection, restore with leftover files, nested entries, stray braces and text mode.

The suite injects failures during backup, asset copying, menu replacement, restore and cleanup. See [contribution and hardware testing instructions](CONTRIBUTING.md) and the [release draft](RELEASE.md).

## Credits and license

Design direction, configuration and laptop testing by [@revanthreddyd01](https://github.com/revanthreddyd01). The penguin is inspired by Larry Ewing’s Tux. This independent theme requires [rEFInd](https://www.rodsbooks.com/refind/).

The [MIT License](LICENSE) covers the scripts and documentation text. The artwork and screen captures have no separate reuse license here. Third-party logos, reference artwork and rEFInd icons remain subject to their respective owners’ terms. This repository does not distribute boot loader binaries.
