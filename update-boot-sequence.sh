#!/bin/bash
# Unofficial bash stric mode : http://redsymbol.net/articles/unofficial-bash-strict-mode/
set -euo pipefail
IFS=$'\n\t'

bootloaderid=${1:-archlinux}

echo "updating boot sequence with efi bootload id: ${bootloaderid}"

# The usb key must be mounted: the initramfs embeds the luks headers and keyfiles from /boot
for mount_dir in /boot /efi; do
    if ! mountpoint -q "$mount_dir"; then
        echo "error: $mount_dir is not mounted, run boot-open.sh first" >&2
        exit 1
    fi
done

# Reinstall / update kernel to latest version
# This ensures that the kernel is present and up to date on the usb-key boot partition
sudo pacman -S --noconfirm linux

# Update initramfs
mkinitcpio -p linux

# Check that the initramfs is able to unlock the disks
initramfs_files=$(lsinitcpio /boot/initramfs-linux.img)
for luks_file in luks_root_header luks_root_keyfile luks_swap_header luks_swap_keyfile; do
    if ! grep -qE "^/?boot/${luks_file}$" <<< "$initramfs_files"; then
        echo "error: $luks_file is missing from the initramfs, DO NOT REBOOT" >&2
        exit 1
    fi
done
echo "initramfs ok: luks headers and keyfiles are present"

# Update grub config and install on efi partition
grub-mkconfig -o /boot/grub/grub.cfg
grub-install --target=x86_64-efi --efi-directory=/efi --bootloader-id=$bootloaderid --removable --recheck
