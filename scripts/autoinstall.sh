#!/usr/bin/env bash
# Usage: autoinstall [--auto] [--yes] [host] [disk]
#   --auto : hands-off. Picks the biggest internal disk, 15s cancel window,
#            random password (shown at the end), reboots when done.
#   --yes  : skip the typed disk confirmation.
# Wipes the disk (GPT: 1G ESP + ext4 root), generates this machine's hardware
# config, and runs nixos-install from this flake.
set -euo pipefail

SRC="${NIXOS_CONFIG_SRC:-/etc/nixos-config}"
WORK=/tmp/cfg
AUTO=0; YES=0
while [ "${1:-}" = "--auto" ] || [ "${1:-}" = "--yes" ]; do
  [ "$1" = "--auto" ] && AUTO=1 && YES=1
  [ "$1" = "--yes" ] && YES=1
  shift
done
HOST="${1:-}"
DISK="${2:-}"

[ "$(id -u)" -eq 0 ] || exec sudo -E "$0" "$@"

hosts=(desktop laptop server homeServer neo wrx webserver)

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
  webserver) HW=webserver ;;
  *) echo "Unknown or non-installable host: $HOST (valid: ${hosts[*]})" >&2; exit 1 ;;
esac

# Network (wired comes up by itself; Wi-Fi needs nmtui)
until ping -c1 -W3 github.com >/dev/null 2>&1; do
  echo "No internet. Opening nmtui: connect to a network, then quit."
  nmtui || true
done

if [ -z "$DISK" ]; then
  if [ "$AUTO" -eq 1 ]; then
    # Biggest non-removable, non-USB disk that isn't the boot media.
    iso_src="$(findmnt -no SOURCE /iso 2>/dev/null || true)"
    iso_disk="$(lsblk -no PKNAME "$iso_src" 2>/dev/null | head -n1 || true)"
    DISK="$(lsblk -dbnpo NAME,SIZE,TYPE,RM,TRAN | awk '$3=="disk" && $4==0 && $5!="usb"{print $2, $1}' \
      | sort -rn | awk '{print $2}' | grep -v "^/dev/${iso_disk:-NONE}$" | head -n1 || true)"
    [ -n "$DISK" ] || { echo "No internal disk found." >&2; exit 1; }
  else
    echo "Pick a disk to ERASE:"
    mapfile -t disks < <(lsblk -dnpo NAME,SIZE,MODEL,TYPE | awk '$NF=="disk"{$NF="";print}')
    select line in "${disks[@]}"; do [ -n "$line" ] && DISK="${line%% *}" && break; done
  fi
fi
[ -b "$DISK" ] || { echo "Not a block device: $DISK" >&2; exit 1; }

echo
lsblk "$DISK"
echo "Host: $HOST   Disk: $DISK  (ALL DATA WILL BE LOST)"
if [ "$AUTO" -eq 1 ]; then
  echo "Installing in 15s. Press any key to CANCEL."
  if read -rsn1 -t 15; then echo "Cancelled."; exit 1; fi
elif [ "$YES" -ne 1 ]; then
  read -rp "Type the disk path to confirm: " c
  [ "$c" = "$DISK" ] || { echo "Aborted."; exit 1; }
fi

if [ "$AUTO" -eq 1 ]; then
  PW="$(head -c9 /dev/urandom | base64 | tr -d '/+=')"
else
  read -rsp "Password for user charlie (and root): " PW; echo
  [ -n "$PW" ] || { echo "Empty password." >&2; exit 1; }
fi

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

echo "root:$PW" | nixos-enter --root /mnt -c chpasswd
echo "charlie:$PW" | nixos-enter --root /mnt -c chpasswd
mkdir -p /mnt/home/charlie
# Leave a real git checkout with this machine's generated hardware config
# committed locally, so later `nixos-rebuild --flake` uses the right file.
REPO=/mnt/home/charlie/nixos-config
if git clone -q https://github.com/cragone/nixos-config "$REPO" 2>/dev/null; then
  cp "$WORK/hardware-configuration-$HW.nix" "$REPO/"
  git -C "$REPO" add -A
  git -C "$REPO" -c user.name=autoinstall -c user.email=autoinstall@localhost \
    commit -qm "Add generated hardware config for $HOST" || true
else
  cp -r "$WORK" "$REPO"
fi
printf '%s\n' "$PW" > /mnt/home/charlie/FIRST-PASSWORD.txt
chmod 600 /mnt/home/charlie/FIRST-PASSWORD.txt
nixos-enter --root /mnt -c 'chown -R charlie:users /home/charlie && su charlie -c "git config --global --add safe.directory /home/charlie/nixos-config"' || true

echo
echo "=============================================="
echo " DONE.  Host: $HOST"
echo " Login: charlie / $PW   (also root)"
echo " Saved in ~/FIRST-PASSWORD.txt - change it with passwd."
echo " New hardware config: ~/nixos-config/hardware-configuration-$HW.nix (commit it)"
echo "=============================================="
if [ "$AUTO" -eq 1 ]; then
  echo "Rebooting in 60s (Enter = now). Remove the USB."
  read -rt 60 || true
  reboot
else
  echo "Remove the USB and run: reboot"
fi
