#!/bin/bash
# Unofficial bash stric mode : http://redsymbol.net/articles/unofficial-bash-strict-mode/
set -euo pipefail
IFS=$'\n\t'

# Note: ${BASH_SOURCE%/*} refers to this script location
# @see: https://stackoverflow.com/questions/6659689/referring-to-a-file-relative-to-executing-script

# Initialize script variables
usb_stick=${1:-}
if [[ -z "$usb_stick" ]]; then
    echo "usage: $0 usb_stick_device"
    exit 1
fi

# open usb boot stick
"${BASH_SOURCE%/*}/boot-open.sh" $usb_stick

# Update the keyring first, otherwise signatures may be rejected after a long time without updates
pacman -Sy --needed --noconfirm archlinux-keyring

# System upgrade
pacman -Su

# initramfs + grub updates
"${BASH_SOURCE%/*}/update-boot-sequence.sh"

# Unmount and close luks boot container
"${BASH_SOURCE%/*}/boot-close.sh"
