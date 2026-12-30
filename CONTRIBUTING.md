# Contributing to Digital Hands

For code changes, run these checks from the project root without sudo.

```bash
shellcheck theme.sh test.sh
bash test.sh
```

Use a temporary directory for each test. Include a failing case and check the live menu, backup and any archived files after the operation. Update `SHA256SUMS` when a file listed there changes. Keep configuration examples free of personal paths and partition IDs.

## Independent dual-boot checklist

Testing is optional. Skip any machine you cannot recover yourself. A working install of Windows and Linux with a manual rEFInd menu is required.

### Before writing anything

- [ ] Confirm Windows and Linux both boot. Record the exact revision, laptop or board model, rEFInd version and firmware display mode if known.
- [ ] **Back up the entire EFI System Partition to a different drive** and verify that the copy is readable and includes the boot loaders and configuration. Back up every relevant ESP if the two systems use separate ones.
- [ ] **Test a recovery USB or another way to boot independently of this rEFInd menu.** Confirm you can access the backup and the EFI partition from there. Keep any drive recovery keys available privately. Stop if any prerequisite is missing.
- [ ] Review the scripts and follow the [installation guide](README.md#install-on-an-existing-refind-menu). Never induce failures or simulate a power loss on real hardware.

### During the test

- [ ] Check that both entries and the labels are readable, the hands frame the icons and the highlight follows the arrow keys. Compare both selected states.
- [ ] Boot Windows, restart and boot Linux. Record each outcome separately. If booting fails, use the recovery method and stop testing.
- [ ] Restore from Linux with the same revision. Compare the restored menu with the external backup and confirm both systems still start.

### Share results

Use the [hardware report](.github/ISSUE_TEMPLATE/hardware-test.md) as a checklist. Report only what you observed and mark skipped steps. A photo is optional. Remove personal details, disk IDs, serial numbers, keys and location metadata before sharing anything. Report the boot menu resolution separately from the camera image size. Never post an EFI backup.
