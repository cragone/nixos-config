#!/usr/bin/env bash
# Automated installer. Usage: autoinstall [--yes] [host] [disk]
# Wipes the chosen disk, partitions (GPT: 1G ESP + ext4 root), generates this
# machine's hardware config, and runs nixos-install from this flake.
set -euo pipefail

SRC="${NIXOS_CONFIG_SRC:-/etc/nixos-config}"
WORK=/tmp/cfg
YES=0
if [ "${1:-}" = "--yes" ]; then YES=1; shift; fi
HOST="${1:-}"
DISK="${2:-}"

[ "$(id -u)" -eq 0 ] || exec sudo -E "$0" "$@"

hosts=(desktop laptop server homeServer neo wrx)

if [ -z "$HOST" ]; then
  echo "Pick a host:"
  select HOST in "${hosts[@]}"; do [ -n "$HOST" ] && break; done
fi

case "$HOST" in
  desktop) HW=desktop ;;
  laptop) HW=laptop ;;
  server|homeServer) HW=M70s ;;
  neo) HW=neo ;;
  wrx) HW=wrx ;;
  *) echo "Unknown or non-installable host: $HOST (valid: ${hosts[*]})" >&2; exit 1 ;;
esac

if [ -z "$DISK" ]; then
  echo "Pick a disk to ERASE:"
  mapfile -t disks < <(lsblk -dnpo NAME,SIZE,MODEL,TYPE | awk '$NF=="disk"{$NF="";print}' | grep -v loop)
  select line in "${disks[@]}"; do [ -n "$line" ] && DISK="${line%% *}" && break; done
fi
[ -b "$DISK" ] || { echo "Not a block device: $DISK" >&2; exit 1; }

# Network
if ! ping -c1 -W3 github.com >/dev/null 2>&1; then
  echo "No network. Opening nmtui (connect, then quit)..."
  nmtui
  ping -c1 -W3 github.com >/dev/null || { echo "Still offline." >&2; exit 1; }
fi

echo
lsblk "$DISK"
echo "Host: $HOST   Disk: $DISK  (ALL DATA WILL BE LOST)"
if [ "$YES" -ne 1 ]; then
  read -rp "Type the disk path to confirm: " c
  [ "$c" = "$DISK" ] || { echo "Aborted."; exit 1; }
fi

read -rsp "Password for user charlie (and root): " PW; echo
[ -n "$PW" ] || { echo "Empty password." >&2; exit 1; }

# Partition
case "$DISK" in *[0-9]) P="${DISK}p" ;; *) P="$DISK" ;; esac
umount -R /mnt 2>/dev/null || true
swapoff -a || true
wipefs -af "$DISK"
parted -s "$DISK" -- mklabel gpt \
  mkpart ESP fat32 1MiB 1GiB set 1 esp on \
  mkpart root ext4 1GiB 100%
partprobe "$DISK"; udevadm settle
mkfs.fat -F32 -n boot "${P}1"
mkfs.ext4 -F -L nixos "${P}2"
mount /dev/disk/by-label/nixos /mnt
mkdir -p /mnt/boot
mount -o umask=0077 /dev/disk/by-label/boot /mnt/boot

# Config copy + fresh hardware config
rm -rf "$WORK"; cp -rL "$SRC" "$WORK"; chmod -R u+w "$WORK"
nixos-generate-config --root /mnt --show-hardware-config > "$WORK/hardware-configuration-$HW.nix"

nixos-install --no-root-passwd --flake "path:$WORK#$HOST"

# Passwords + leave a writable copy of the config for the user
echo "root:$PW" | nixos-enter --root /mnt -c chpasswd
echo "charlie:$PW" | nixos-enter --root /mnt -c chpasswd
mkdir -p /mnt/home/charlie
cp -r "$WORK" /mnt/home/charlie/nixos-config
nixos-enter --root /mnt -c 'chown -R charlie:users /home/charlie'

echo
echo "Done. New hardware config is in ~/nixos-config/hardware-configuration-$HW.nix (commit it)."
echo "Remove the USB and run: reboot"
