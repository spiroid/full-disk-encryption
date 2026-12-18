# AGENTS.md

Helper scripts to boot, update and recover an Arch Linux workstation with full disk encryption.
A mistake here can leave the machine unbootable: read this before changing or running anything.

## System layout

- **USB boot stick**: partition 1 is the EFI partition (`/efi`), partition 2 is a LUKS container
  (`luks_boot`) holding `/boot`: kernel, initramfs, GRUB, and the LUKS headers and keyfiles of the main disk.
- **Main disk (NVMe)**: partition 1 is the root (`luks_root`), partition 2 the swap (`luks_swap`).
  Both use **detached LUKS headers**: without the files from the stick, the data cannot be read.
- **Root filesystem**: a single btrfs with the subvolumes `@`, `@var`, `@varlog`, `@snapshots`, `@home`,
  using `space_cache=v2` (free space tree).
- **`/boot` and `/efi` are normally not mounted**, and are deliberately commented out in `/etc/fstab`.
  `/boot` looks empty on the running system: this is expected.

The initramfs embeds `/boot/luks_{root,swap}_{header,keyfile}`, through custom mkinitcpio hooks
that live in `/etc/initcpio` and are not all tracked here. `hooks/encrypt` is a reference copy.

## Scripts

All of them run as root. Devices are whole disks (`/dev/sdX`, `/dev/nvmeXn1`), not partitions.

| Script | Purpose |
|---|---|
| `update-system.sh <usb>` | Full update: open the stick, upgrade packages, rebuild the boot files, close the stick |
| `update-boot-key.sh <usb> [bootloader-id]` | Rebuild the boot files on a stick, without a system upgrade |
| `update-boot-sequence.sh [bootloader-id]` | Kernel, initramfs and GRUB; the stick must already be mounted |
| `boot-open.sh <usb>` / `boot-close.sh` | Mount / unmount the stick |
| `sync-kernel-backup-drive.sh <usb> <backup-usb>` | Copy the kernel and its initramfs to a backup stick |
| `recovery/recovery_complete.sh <usb> <disk>` | From a live USB: unlock, mount everything and chroot |

## Rules

- **Never run `pacman -Syu`, install a kernel or run `mkinitcpio` without the stick mounted on `/boot` and `/efi`.**
  The resulting initramfs could not unlock the disk.
- **Never reboot after a failed update.** Scripts stop at the first error and leave the stick mounted:
  fix the error, run `update-boot-sequence.sh`, then `boot-close.sh`.
- Keep the checks in `update-boot-sequence.sh` (mount points, LUKS files in the initramfs).
- Never add `space_cache` or `space_cache=v1` to mount options: the filesystem uses v2.
- Never run `btrfs check --repair` without explicit approval.
- Update a backup stick only after a successful reboot with the main one.
- Device names change between boots: check with `lsblk` before passing one to a script.
- Never commit LUKS headers, keyfiles, passphrases, serial numbers or UUIDs.

**For agents**: do not run these scripts or any `sudo` command yourself. Give the command to the user,
whose interactive shell is fish, and let them run it.

## Conventions

- Bash, with `set -euo pipefail` and `IFS=$'\n\t'` at the top of every script.
- Comments and messages in English.
- Commit messages follow Conventional Commits: `fix(script): ...`, `feat(recovery): ...`.

## Checking a change

There is no test suite. At least check the syntax:

```sh
for f in *.sh recovery/*.sh; do bash -n "$f"; done
```

To exercise `update-boot-sequence.sh` safely, put stub versions of `sudo`, `mountpoint`, `mkinitcpio`,
`lsinitcpio`, `grub-mkconfig` and `grub-install` first in `PATH`.
