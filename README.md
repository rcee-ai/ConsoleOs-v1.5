# ConsoleOS

A Linux-based, controller-first console operating system. It boots straight into a game launcher
(no desktop, no login) the way SteamOS or Batocera do.

```
 power on -> bootloader -> Linux -> autologin -> cage (kiosk compositor) -> launcher UI
```

- **Launcher:** Python + Qt Quick (PySide6). Home rail of games, Settings (Wi-Fi, Bluetooth, volume, about),
  power menu, on-screen keyboard, UI sounds, startup animation. The whole interface takes its colour
  from the selected game.
- **Controller input:** any SDL-mapped gamepad (Xbox, PlayStation, Switch Pro, 8BitDo...). Keyboard works too.
- **Base:** Arch Linux, built into a bootable ISO with `archiso`.

## 1. Build the ISO

On Arch Linux:

```bash
sudo pacman -S archiso
bash build.sh                 # base image
bash build.sh --steam         # + Steam (Big Picture), gamescope, 32-bit graphics libraries
bash build.sh --emulators     # + RetroArch and a few cores
bash build.sh --legacy-bios   # BIOS-only image for older legacy firmware (not UEFI bootable)
```

On GitHub (no software to install): put this project at the root of a repository, save `github-workflow/build-iso.yml`
as `.github/workflows/build-iso.yml`, then open the repo's **Actions** tab > *Build ConsoleOS ISO* > **Run workflow**
(tick Steam / emulators if you want them; tick **legacy_bios** for the BIOS-only image for older firmware). After about 20 to 40 minutes, download the ISO from the run's **Artifacts** section.

On anything else with Docker (Ubuntu, Fedora, macOS, Windows with WSL2):

```bash
bash build-docker.sh [--steam] [--emulators]
```

The ISO lands in `out/consoleos-<date>-x86_64.iso`. The first build downloads about 1.5 GB.
If a package name is rejected (Arch renames things now and then), remove or fix that line in
`overlay/packages*.txt` and build again.

## 2. Test it

Virtual machine (QEMU, with 3D so Qt and Wayland are happy):

```bash
qemu-system-x86_64 -enable-kvm -cpu host -smp 4 -m 4G \
  -device virtio-vga-gl -display gtk,gl=on \
  -cdrom out/consoleos-*.iso -boot d
```

VirtualBox: choose Linux > Arch Linux (64-bit), 4 GB RAM, graphics controller VMSVGA with 3D acceleration on, EFI on.

Real hardware: write the ISO to a USB stick with Ventoy, Rufus (DD mode) or `sudo dd if=out/consoleos-*.iso of=/dev/sdX bs=4M status=progress`, then boot from it.

## 3. Install it to a disk (needed to keep games)

The recommended method is the controller-operated **Install Hexplay** option on the live home screen:

1. Boot the ISO and choose **Install Hexplay**.
2. Select the internal HDD or SSD. USB/removable drives, the live boot drive, mounted drives, and disks smaller than 32 GiB are excluded.
3. Review the selected drive and confirm. Hexplay uses the largest contiguous unallocated region; existing partitions are preserved.
4. The prepared Hexplay system image is deployed locally. An internet connection is not required to install the operating system.
5. When installation completes, shut down, remove the USB stick / ISO, then start the computer.

The graphical installer passes the exact selected device path to the installer, which validates it again before partitioning. The target must use GPT and contain one contiguous unallocated region large enough for a 512 MiB EFI partition (UEFI) or 1 MiB BIOS-boot partition (Legacy BIOS), plus at least 30 GiB for Hexplay. It adds partitions only inside that free region and formats only the new Hexplay partitions. MBR disks, damaged GPT layouts, and insufficient free space are rejected without automatic conversion. It locks the root account on this graphical install; use the live USB for recovery and maintenance that requires a root shell.

A terminal-based installer remains available for debugging:

1. Boot the ISO. In a VM, first add a **virtual disk of 60 GB or more** (more room for games is better).
2. Press **Ctrl+Alt+F2** (VirtualBox: Input > Keyboard > Insert Ctrl-Alt-F2) to get a text login.
3. Log in as `root` (no password on the live image), then run:
   ```
   consoleos-install
   ```
4. Pick the disk, type its name to confirm, choose a root password. It deploys the prepared system image from the USB, so internet is not required for the operating-system installation.
5. When it says Done: remove the ISO (VirtualBox: Devices > Optical Drives > Remove disk from virtual drive), then type `reboot`.

**Back up important data before changing partitions.** The installer deploys a pre-built SquashFS system image, then configures the target filesystem and bootloader. It is designed to preserve existing partitions, but it has not yet passed a real hardware installation test. Test first in a VM using a GPT virtual disk with an existing partition and a separate 35 GiB or larger unallocated region. Do not proceed if the installer reports MBR, invalid GPT, or insufficient free space.

## 4. Hexplay ID

The launcher includes an optional Hexplay ID account screen under **Home > Account**.
Players can register with an email address, password, display name, and optional username,
confirm their email when prompted, sign in, request a password-reset email, and sign out.
A successful sign-in displays the player's permanent `HX-XXXXXXXX` identifier.

Hexplay ID uses the hosted Supabase Auth service over HTTPS. The client ships only the
publishable API key; it never contains a service-role key. A refresh token is stored in
the signed-in Linux user's home directory at
`~/.local/share/hexplay/identity-session.json` with owner-only file permissions so the
session can be restored after reboot. The installed system's `/home/console` directory
lives on the target HDD/SSD, so this session survives power-off and reboot. Signing out
removes the local session. If the network is unavailable, the account screen reports the
connection problem and the launcher remains usable offline.

The account is optional: Hexplay does not require an online account to boot, launch local
games, or use the installed console. Cloud saves and cross-device synchronisation are not
implemented yet.

## 5. Adding your Windows games from a flash drive

1. Plug the flash drive into the machine (VirtualBox: Devices > USB, tick your drive; USB 2 and 3 need the free Extension Pack).
2. In ConsoleOS: **Settings > Add games**, open the drive, choose a game, press A. It copies the folder to `~/Games`
   on the console's disk and adds it to the home screen. NTFS, exFAT and FAT32 drives all work.
3. Start it from the home screen. Windows games run through Wine. The **first launch of each game takes up to a minute**
   while it sets itself up; the screen shows "Starting <game>".

The launcher picks the game's `.exe` automatically (the biggest one that isn't an uninstaller or crash handler).
If a game doesn't start, look at `~/.local/state/consoleos/session.log`.

Hollow Knight, Neva and Rain World are all Unity games, which generally run well under Wine, but I couldn't test them here.
If one runs badly, the upgrade path is Proton: install Steam (`--steam`), choose "Add a Non-Steam Game", and force Proton in its properties.

## 5. What's tuned for memory, disks, security and Wi-Fi

Linux already provides the core machinery (virtual memory, filesystems, the Wi-Fi stack, user permissions).
ConsoleOS configures it for a game console:

| Area | What's set up | Where |
|---|---|---|
| Memory | Swap lives in compressed RAM (zram, zstd, up to 4 GB): fast, no SSD wear. `earlyoom` kills the biggest memory hog (the game) before the system freezes, never the UI. Kernel memory settings tuned for zram and Windows games (`vm.max_map_count`). | `overlay/airootfs/etc/systemd/zram-generator.conf`, `etc/default/earlyoom`, `etc/sysctl.d/99-consoleos.conf` |
| Disk | ext4 with `noatime`, weekly TRIM for SSDs (`fstrim.timer`), a **Storage** screen showing free space and per-game size, with removal (also deletes the game's Wine data). | installer, `StoragePanel.qml` |
| Files | Games are copied to `~/Games` on the console's own disk; each game gets its own Wine prefix so games can't break each other. | `consoleos-wine`, `GamesPanel.qml` |
| Security | Firewall blocks all inbound connections (nftables). No SSH server. The console user has no password and can only: manage Wi-Fi, mount USB drives, shut down or restart, and run the one update command. Kernel hardening (hidden kernel pointers and logs, BPF restrictions, anti-spoofing). Installer sets a root password for terminal installs; the graphical installer locks root. | `etc/nftables.conf`, `etc/polkit-1/rules.d/`, `etc/sudoers.d/`, `etc/sysctl.d/` |
| Wi-Fi | Wi-Fi power saving off (no lag spikes), random MAC while scanning, country code can be set during terminal installation; graphical installation currently keeps the system default, band shown per network, saved networks can be forgotten (X), clear message when there's no adapter. | installer, `WifiPanel.qml` |

Not covered: full-disk encryption (it would stop unattended boot), Secure Boot, a partition editor, dual-boot.
Windows games run in Wine, which is **not a sandbox**: only copy games you trust.
Steam Remote Play streaming to this machine is blocked by the firewall until you add a rule in `etc/nftables.conf`.

## 6. Try the UI without building anything

On any desktop with Python 3.10+:

```bash
pip install PySide6 pygame
python3 launcher/main.py --windowed --demo
```

`--windowed` never powers your machine off. `--demo` fills in sample games and fake Wi-Fi and Bluetooth.
`--no-intro` skips the startup animation.

## Controls

| Controller | Keyboard | Does |
|---|---|---|
| D-pad / left stick | Arrow keys | Move |
| A | Enter | Select |
| B | Esc | Back |
| X | X | Show password / mute |
| Y | Y | Rescan / delete a character |
| Start | Menu key | Power menu / Done |
| LB, RB | Page Up, Page Down | Jump four tiles |

## Adding games

The home rail shows, in this order:

1. Entries in `~/.config/consoleos/games.json` (the image ships with a Steam entry that appears once Steam is installed):
   ```json
   [
     { "name": "Steam", "exec": "steam -gamepadui", "color": "#1b6aa5" },
     { "name": "My Game", "exec": "/home/console/Games/mygame/run.sh", "icon": "/home/console/Games/mygame/icon.png", "cover": "/home/console/Games/mygame/cover.jpg" }
   ]
   ```
2. Installed apps whose `.desktop` file lists the `Game` category (RetroArch, native Linux games...).
3. `*.AppImage` files (marked executable) in `~/Games`.

Entries whose program isn't installed are hidden. For landscape game artwork, place a file named `cover.jpg`, `cover.png`, `cover.webp`, or `cover.jpeg` beside the game's executable. Hexplay uses it on the carousel and as the selected game's ambient background; if no cover exists, it falls back to the app icon. You can also set an explicit `cover` path in `games.json`.

## Debugging

- **Debug shell:** Ctrl+Alt+F2. The root account has no password on the live ISO. On an installed system created by the graphical installer, boot the live USB for root-level recovery.
- **Log:** `~/.local/state/consoleos/session.log` (as user `console`).
- **Self-healing startup:** the launcher signals when its first frame is on screen. If that doesn't happen within 30 seconds,
  the session retries with software rendering (VMs start in software mode automatically). If that fails too, or the UI keeps
  crashing right after start, it prints the last log lines on screen and opens a shell instead of leaving a black screen. Type `exit` to try again.
- **Force a graphics mode:** put e.g. `export WLR_RENDERER=gles2` or `export WLR_RENDERER=pixman QT_QUICK_BACKEND=software`
  in `/etc/consoleos/session.env` (as root on Ctrl+Alt+F2), then restart the UI.
- A compositor that runs but never shows anything on the virtual screen can't be detected from inside; if the screen is black and the log
  says the UI started, tell me which VM and graphics settings you use.

## Layout

```
launcher/        the UI (main.py, backend.py, gamepad.py, library.py, qml/)
sounds/          UI sounds (tools/make_sounds.py regenerates them)
overlay/         files copied into the image: kiosk user, autologin, session script, installer (consoleos-install),
                 Windows game launcher (consoleos-wine), package lists
build.sh         assembles an archiso profile from the stock "releng" template + overlay, runs mkarchiso
build-docker.sh  same, inside an Arch container
```

Rename the system in `launcher/qml/Theme.qml` (`osName`) and `iso_name` in `build.sh`.

## Limits of this first version

- Run from the ISO without installing, it's a live image: it forgets Wi-Fi passwords and copied games on reboot. Install it to a disk (section 3).
- The installer does not currently support MBR disks or automatically convert them. It requires GPT and contiguous free space; test it in a VM before using it on a machine with important data.
- Proprietary NVIDIA drivers aren't included (open-source drivers are). See the comment in `overlay/packages.txt`.
- Not tested on real hardware or in an actual archiso build from this environment. The UI itself was run and screenshotted headless;
  the installer, Wine launcher and USB mounting were written but never run.

The Barlow font (SIL Open Font License) is bundled in `launcher/fonts`.
