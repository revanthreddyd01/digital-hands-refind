# Digital Hands for rEFInd · Release draft

![Selection moving between Windows and Linux in rEFInd under QEMU](selection.gif)

This candidate checks the EFI mount before installation and keeps the original menu available if copying the artwork fails. Restore archives unexpected files, including hidden files. The installer reports disabled Linux entries and UTF-8 byte order marks before installing.

## Try the candidate

Review the [compatibility table and setup guide](README.md#install-on-an-existing-refind-menu). Verify the extracted files with `sha256sum -c SHA256SUMS`. Back up the entire EFI partition off-device and test a recovery USB or another way to boot before installation.

The [boot captures](README.md#boot-screens) show rEFInd in virtual firmware. Independent Windows and Linux results are still pending. Follow the [hardware checklist](CONTRIBUTING.md#independent-dual-boot-checklist) to test.

## Maintainer checklist before publishing

- [ ] Check the final commit and CI results. Collect and review hardware reports.
- [ ] Choose a new version and update the download link to match. Leave v1.0.0 unchanged.
- [ ] Verify the contents of the tagged archive with `sha256sum -c SHA256SUMS`. Compute a separate SHA-256 for the exact downloadable archive and attach it to the release.
- [ ] Use version-pinned full URLs for images and guides in the GitHub release notes. Check the download while signed out.
