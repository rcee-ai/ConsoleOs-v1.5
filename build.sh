#!/usr/bin/env bash
# Builds the ConsoleOS live ISO. Run on Arch Linux (or use ./build-docker.sh elsewhere).
#
#   ./build.sh                 base image
#   ./build.sh --steam         + Steam, gamescope and 32-bit graphics libraries
#   ./build.sh --emulators     + RetroArch with a few cores
#   ./build.sh --prepare-only  assemble build/profile and stop (to inspect it)
#
# Needs: sudo pacman -S archiso   (installing to a disk later needs internet)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

RELENG="${RELENG_DIR:-/usr/share/archiso/configs/releng}"
PROFILE=build/profile
WORK=build/work
IMAGE_ROOT=build/hexplay-image-root
OUT=out
WITH_STEAM=0; WITH_EMU=0; PREPARE_ONLY=0; LEGACY_BIOS=0

for arg in "$@"; do
    case "$arg" in
        --steam) WITH_STEAM=1 ;;
        --emulators) WITH_EMU=1 ;;
        --prepare-only) PREPARE_ONLY=1 ;;
        --legacy-bios) LEGACY_BIOS=1 ;;
        -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; exit 1 ;;
    esac
done

[[ -d "$RELENG" ]] || { echo "archiso profile not found at $RELENG. Install it: sudo pacman -S archiso" >&2; exit 1; }
if (( ! PREPARE_ONLY )); then
    command -v mkarchiso >/dev/null || { echo "mkarchiso not found. Install it: sudo pacman -S archiso" >&2; exit 1; }
fi
SUDO=""; [[ $EUID -ne 0 ]] && SUDO="sudo"

echo "==> Assembling profile from archiso's releng template"
# Print each operation so a failure in this stage is visible in CI logs.
set -x
printf 'Working directory: %s\\nRELENG: %s\\nPROFILE: %s\\n' "$PWD" "$RELENG" "$PROFILE"
ls -ld "$RELENG" . build "$OUT" 2>&1 || true
$SUDO rm -rf "$PROFILE" "$WORK"
mkdir -p build "$OUT"
$SUDO rm -rf "$IMAGE_ROOT"
mkdir -p "$PROFILE"
cp -a "$RELENG/." "$PROFILE/"
AIROOT="$PROFILE/airootfs"
if (( LEGACY_BIOS )); then
    sed -i "s/^bootmodes=.*/bootmodes=('bios.syslinux')/" "$PROFILE/profiledef.sh"
    grep -q "bootmodes=('bios.syslinux')" "$PROFILE/profiledef.sh" || { echo "Failed to select BIOS-only boot mode" >&2; exit 1; }
    echo "==> Legacy BIOS-only ISO selected (not UEFI bootable)"
fi
# Keep tracing enabled through profile customization to identify any failing command in CI.

# --- branding -------------------------------------------------------------
sed -i -e 's/^iso_name=.*/iso_name="consoleos"/' \
       -e 's/"ARCH_/"CONSOLEOS_/' \
       -e 's/^iso_publisher=.*/iso_publisher="ConsoleOS"/' \
       -e 's/^iso_application=.*/iso_application="ConsoleOS live image"/' "$PROFILE/profiledef.sh"

# --- packages -------------------------------------------------------------
lists=(overlay/packages.txt)
(( WITH_STEAM )) && lists+=(overlay/packages-steam.txt)
(( WITH_EMU )) && lists+=(overlay/packages-emulators.txt)
{ cat "$PROFILE/packages.x86_64"; cat "${lists[@]}"; } | tr -d '\r' | sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^$/d' | sort -u > "$PROFILE/packages.x86_64.new"
mv "$PROFILE/packages.x86_64.new" "$PROFILE/packages.x86_64"

# 32-bit repo (only used by --steam, harmless otherwise)
sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' "$PROFILE/pacman.conf"

# --- files: system overlay + launcher -------------------------------------
cp -a overlay/airootfs/. "$AIROOT/"
mkdir -p "$AIROOT/opt/consoleos"
cp -a launcher sounds "$AIROOT/opt/consoleos/"
find "$AIROOT/opt/consoleos" -name __pycache__ -prune -exec rm -rf {} +
chmod +x "$AIROOT"/usr/local/bin/consoleos-* "$AIROOT/usr/local/bin/hexplay-installer" "$AIROOT/opt/consoleos/launcher/main.py"

# mkarchiso does not reliably keep executable bits, so declare them. (sudoers must be 0440 or sudo ignores it.)
for spec in /etc/sudoers.d/consoleos:440 /usr/local/bin/consoleos-session:755 /usr/local/bin/consoleos-wine:755 \
            /usr/local/bin/consoleos-install:755 /usr/local/bin/consoleos-update:755 \
            /usr/local/bin/hexplay-installer:755 /opt/consoleos/launcher/main.py:755; do
    sed -i "/^file_permissions=(/a\\  [\"${spec%%:*}\"]=\"0:0:${spec##*:}\"" "$PROFILE/profiledef.sh"
done
# Files that passed through Windows may have CRLF line endings, which breaks shell scripts and config files.
find "$AIROOT/etc" "$AIROOT/usr/local/bin" "$AIROOT/opt/consoleos/launcher" -type f -exec sed -i 's/\r$//' {} +
# list of system files the installer copies to the target disk
(cd overlay/airootfs && find etc usr -type f | sort) > "$AIROOT/opt/consoleos/system-files.txt"

# --- what the installer puts on the target disk ---------------------------
{ printf '%s\n' base linux linux-firmware intel-ucode amd-ucode; cat "${lists[@]}"; } \
    | sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^$/d' | sort -u > "$AIROOT/opt/consoleos/install-packages.txt"
cp "$PROFILE/pacman.conf" "$AIROOT/opt/consoleos/pacman.conf"
# We disable the stock mirror-ranking service, so ship a working mirror.
mkdir -p "$AIROOT/etc/pacman.d"
echo 'Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch' > "$AIROOT/etc/pacman.d/mirrorlist"

# --- build the installable Hexplay system image ----------------------------
# The live ISO and the installed system are built from the same package set and
# overlay. Installation therefore deploys a tested root filesystem instead of
# resolving packages on the user's machine.
mkdir -p "$IMAGE_ROOT"
mapfile -t TARGET_PKGS < <(
    { printf '%s\n' base linux linux-firmware intel-ucode amd-ucode; cat "${lists[@]}"; } |
    sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^$/d' | sort -u
)
echo "==> Preparing the installed Hexplay root filesystem"
$SUDO pacstrap -C "$PROFILE/pacman.conf" -c -K "$IMAGE_ROOT" "${TARGET_PKGS[@]}"
$SUDO cp -a overlay/airootfs/. "$IMAGE_ROOT/"
$SUDO mkdir -p "$IMAGE_ROOT/opt/consoleos"
$SUDO cp -a launcher sounds "$IMAGE_ROOT/opt/consoleos/"
$SUDO find "$IMAGE_ROOT/opt/consoleos" -name __pycache__ -prune -exec rm -rf {} +
$SUDO chmod +x "$IMAGE_ROOT"/usr/local/bin/consoleos-* "$IMAGE_ROOT/usr/local/bin/hexplay-installer" "$IMAGE_ROOT/opt/consoleos/launcher/main.py"
$SUDO mkdir -p "$IMAGE_ROOT/home/console" "$IMAGE_ROOT/etc/pacman.d"
$SUDO cp "$PROFILE/pacman.conf" "$IMAGE_ROOT/etc/pacman.conf"
echo 'Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch' | $SUDO tee "$IMAGE_ROOT/etc/pacman.d/mirrorlist" >/dev/null
$SUDO chmod 0440 "$IMAGE_ROOT/etc/sudoers.d/consoleos"
$SUDO sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' "$IMAGE_ROOT/etc/locale.gen"
$SUDO arch-chroot "$IMAGE_ROOT" locale-gen >/dev/null
$SUDO ln -sf /usr/share/zoneinfo/UTC "$IMAGE_ROOT/etc/localtime"
echo 'LANG=en_US.UTF-8' | $SUDO tee "$IMAGE_ROOT/etc/locale.conf" >/dev/null
echo 'KEYMAP=us' | $SUDO tee "$IMAGE_ROOT/etc/vconsole.conf" >/dev/null
$SUDO systemctl --root="$IMAGE_ROOT" enable NetworkManager.service bluetooth.service earlyoom.service nftables.service fstrim.timer >/dev/null
$SUDO mkdir -p "$IMAGE_ROOT/etc/systemd/user/sockets.target.wants" "$IMAGE_ROOT/etc/systemd/user/default.target.wants" "$IMAGE_ROOT/etc/systemd/user/pipewire.service.wants"
$SUDO ln -sfn /usr/lib/systemd/user/pipewire.socket "$IMAGE_ROOT/etc/systemd/user/sockets.target.wants/pipewire.socket"
$SUDO ln -sfn /usr/lib/systemd/user/pipewire-pulse.socket "$IMAGE_ROOT/etc/systemd/user/sockets.target.wants/pipewire-pulse.socket"
$SUDO ln -sfn /usr/lib/systemd/user/wireplumber.service "$IMAGE_ROOT/etc/systemd/user/default.target.wants/wireplumber.service"
$SUDO ln -sfn /usr/lib/systemd/user/wireplumber.service "$IMAGE_ROOT/etc/systemd/user/pipewire.service.wants/wireplumber.service"
# Build kernel images in the prepared root so deployment does not need package hooks.
$SUDO arch-chroot "$IMAGE_ROOT" mkinitcpio -P
$SUDO mksquashfs "$IMAGE_ROOT" "$AIROOT/opt/consoleos/system-image.squashfs" -noappend -comp zstd -Xcompression-level 15
$SUDO unsquashfs -s "$AIROOT/opt/consoleos/system-image.squashfs" >/dev/null
echo "==> Prepared image: $(du -h "$AIROOT/opt/consoleos/system-image.squashfs" | cut -f1)"

# --- services -------------------------------------------------------------
SYS="$AIROOT/etc/systemd/system"; USR="$AIROOT/etc/systemd/user"
mkdir -p "$SYS/multi-user.target.wants" "$USR/sockets.target.wants" "$USR/default.target.wants" "$USR/pipewire.service.wants"
ln -sfn /usr/lib/systemd/system/NetworkManager.service            "$SYS/multi-user.target.wants/NetworkManager.service"
ln -sfn /usr/lib/systemd/system/NetworkManager.service            "$SYS/dbus-org.freedesktop.NetworkManager.service"
ln -sfn /usr/lib/systemd/system/NetworkManager-dispatcher.service "$SYS/dbus-org.freedesktop.nm-dispatcher.service"
ln -sfn /usr/lib/systemd/system/bluetooth.service                 "$SYS/multi-user.target.wants/bluetooth.service"
ln -sfn /usr/lib/systemd/system/bluetooth.service                 "$SYS/dbus-org.bluez.service"
ln -sfn /usr/lib/systemd/system/earlyoom.service                  "$SYS/multi-user.target.wants/earlyoom.service"
ln -sfn /usr/lib/systemd/system/nftables.service                  "$SYS/multi-user.target.wants/nftables.service"
ln -sfn /usr/lib/systemd/user/pipewire.socket                     "$USR/sockets.target.wants/pipewire.socket"
ln -sfn /usr/lib/systemd/user/pipewire-pulse.socket               "$USR/sockets.target.wants/pipewire-pulse.socket"
ln -sfn /usr/lib/systemd/user/wireplumber.service                 "$USR/pipewire.service.wants/wireplumber.service"
ln -sfn /usr/lib/systemd/user/wireplumber.service                 "$USR/default.target.wants/wireplumber.service"
# The stock live image runs its own network stack and an SSH server; a console doesn't want them.
for unit in iwd.service systemd-networkd.service systemd-networkd.socket systemd-networkd-wait-online.service sshd.service reflector.service; do
    ln -sfn /dev/null "$SYS/$unit"
done

# --- boot menu: quiet boot, branding, short timeout -----------------------
PARAMS="quiet loglevel=3 systemd.show_status=0 vt.global_cursor_default=0 cow_spacesize=2G"
grep -rlE 'archisobasedir=%INSTALL_DIR%' "$PROFILE"/syslinux "$PROFILE"/grub "$PROFILE"/efiboot 2>/dev/null \
    | xargs -r sed -i "s|archisobasedir=%INSTALL_DIR%|$PARAMS archisobasedir=%INSTALL_DIR%|"
grep -rl 'Arch Linux install medium' "$PROFILE"/syslinux "$PROFILE"/grub "$PROFILE"/efiboot 2>/dev/null \
    | xargs -r sed -i 's/Arch Linux install medium/ConsoleOS/g'
sed -i 's/^set timeout=.*/set timeout=3/' "$PROFILE"/grub/*.cfg 2>/dev/null || true
sed -i 's/^timeout .*/timeout 3/' "$PROFILE"/efiboot/loader/loader.conf 2>/dev/null || true
sed -i 's/^TIMEOUT .*/TIMEOUT 30/' "$PROFILE"/syslinux/*.cfg 2>/dev/null || true

if (( PREPARE_ONLY )); then
    echo "==> Profile ready in $PROFILE (not building)"; exit 0
fi

echo "==> Building ISO (first build downloads ~1.5 GB of packages)"
$SUDO mkarchiso -v -w "$WORK" -o "$OUT" "$PROFILE"
echo
echo "Done:"; ls -lh "$OUT"/*.iso
