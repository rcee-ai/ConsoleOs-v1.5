"""Everything the QML UI needs from the system: games, Wi-Fi, Bluetooth, volume, power."""
import json
import os
import platform
import re
import shlex
import shutil
import subprocess
import threading
import time
from pathlib import Path

from PySide6.QtCore import (QCoreApplication, QObject, QProcess, QProcessEnvironment, QTimer,
                            Property, Signal, Slot, QUrl)

import library

SKIP_EXE = re.compile(r"(unins|crash|redist|vcredist|dxsetup|dotnet|setup|installer|helper|updater|launcher_)", re.I)
GAMES_DIR = Path.home() / "Games"
MAC_RE = re.compile(r"^[0-9A-Fa-f]{2}(:[0-9A-Fa-f]{2}){5}$")
SINK = "@DEFAULT_AUDIO_SINK@"

DEMO_WIFI = [
    {"ssid": "Living Room 5G", "signal": 88, "band": "5 GHz", "secure": True, "active": True, "known": True},
    {"ssid": "Neighbour-2.4", "signal": 61, "band": "2.4 GHz", "secure": True, "active": False, "known": False},
    {"ssid": "Cafe Guest", "signal": 40, "band": "2.4 GHz", "secure": False, "active": False, "known": False},
]
DEMO_DRIVES = [{"dev": "/dev/sdb1", "label": "FLASH DRIVE", "size": "64G", "fs": "exfat"}]
DEMO_FOUND = [
    {"name": "Hollow Knight", "path": "/demo/Hollow Knight", "exe": "hollow_knight.exe", "size": "9.1 GB"},
    {"name": "Neva", "path": "/demo/Neva", "exe": "Neva.exe", "size": "3.4 GB"},
    {"name": "Rain World", "path": "/demo/Rain World", "exe": "RainWorld.exe", "size": "6.8 GB"},
]
DEMO_STORAGE = {"total": "256.0 GB", "free": "198.4 GB", "usedPct": 23, "cacheSize": "320 MB", "games": [
    {"name": "Hollow Knight", "path": "/demo/hk", "size": "9.6 GB"},
    {"name": "Neva", "path": "/demo/neva", "size": "3.9 GB"},
    {"name": "Rain World", "path": "/demo/rw", "size": "7.3 GB"}]}
DEMO_BT = [
    {"mac": "AA:BB:CC:00:11:22", "name": "Wireless Controller", "paired": True, "connected": True},
    {"mac": "AA:BB:CC:00:11:33", "name": "Pro Controller", "paired": False, "connected": False},
    {"mac": "AA:BB:CC:00:11:44", "name": "Soundbar", "paired": True, "connected": False},
]


def run(cmd, timeout=20):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return r.returncode, (r.stdout or "") + (r.stderr or "")
    except (OSError, subprocess.SubprocessError) as exc:
        return 1, str(exc)


class Backend(QObject):
    gamesChanged = Signal()
    runningChanged = Signal()
    statusChanged = Signal()
    volumeChanged = Signal()
    controllersChanged = Signal()
    toast = Signal(str)
    wifiScanned = Signal(list)
    wifiResult = Signal(bool, str)
    btScanned = Signal(list)
    btResult = Signal(bool, str)
    usbDrives = Signal(list)
    usbGames = Signal(list)
    importProgress = Signal(int)
    importDone = Signal(bool, str)
    storageScanned = Signal(dict)
    storageResult = Signal(bool, str)
    updateDone = Signal(bool, str)
    installerDisks = Signal(list)
    installerDone = Signal(bool, str)
    installerLog = Signal(str)
    appearanceChanged = Signal()
    systemSettingsChanged = Signal()
    mediaChanged = Signal()
    wallpaperFilesChanged = Signal(list)

    def __init__(self, demo=False, windowed=False, skip_intro=False, parent=None):
        super().__init__(parent)
        self.demo, self.windowed, self.skip_intro = demo, windowed, skip_intro
        self._games = []
        self._media = []
        self._proc = None
        self._running_name = ""
        self._t0 = 0.0
        self._network = "Checking network"
        self._battery, self._charging = -1, False
        self._volume, self._muted = 50, False
        self._controllers = 0
        self._power_profile = "balanced"
        self._brightness = -1
        self._audio_outputs = []
        self._appearance_file = Path.home() / ".config/hexplay/appearance.json"
        self._wallpaper_dir = Path.home() / ".local/share/hexplay/wallpapers"
        self._wallpaper_preset = 0
        self._wallpaper_source = ""
        self._ui_scale = 1.0
        self._load_appearance()
        self.refreshGames()
        self._read_volume()
        self._timer = QTimer(self)
        self._timer.timeout.connect(self._poll_status)
        self._timer.start(8000)
        self._poll_status()
        self.refreshSystemSettings()

    # ---- properties ---------------------------------------------------
    games = Property(list, lambda s: s._games, notify=gamesChanged)
    media = Property(list, lambda s: s._media, notify=mediaChanged)
    running = Property(bool, lambda s: s._proc is not None, notify=runningChanged)
    runningName = Property(str, lambda s: s._running_name, notify=runningChanged)
    network = Property(str, lambda s: s._network, notify=statusChanged)
    battery = Property(int, lambda s: s._battery, notify=statusChanged)
    charging = Property(bool, lambda s: s._charging, notify=statusChanged)
    volume = Property(int, lambda s: s._volume, notify=volumeChanged)
    muted = Property(bool, lambda s: s._muted, notify=volumeChanged)
    controllers = Property(int, lambda s: s._controllers, notify=controllersChanged)
    wallpaperPreset = Property(int, lambda s: s._wallpaper_preset, notify=appearanceChanged)
    wallpaperSource = Property(str, lambda s: s._wallpaper_source, notify=appearanceChanged)
    uiScale = Property(float, lambda s: s._ui_scale, notify=appearanceChanged)
    powerProfile = Property(str, lambda s: s._power_profile, notify=systemSettingsChanged)
    hasBattery = Property(bool, lambda s: s._has_battery())
    brightness = Property(int, lambda s: s._brightness, notify=systemSettingsChanged)
    audioOutputs = Property(list, lambda s: s._audio_outputs, notify=systemSettingsChanged)
    windowedMode = Property(bool, lambda s: s.windowed, constant=True)
    skipIntro = Property(bool, lambda s: s.skip_intro, constant=True)
    liveSession = Property(bool, lambda s: Path("/run/archiso").exists(), constant=True)

    # ---- appearance / personalisation -------------------------------
    def _load_appearance(self):
        try:
            data = json.loads(self._appearance_file.read_text(encoding="utf-8"))
            self._wallpaper_preset = max(0, min(3, int(data.get("wallpaper_preset", 0))))
            self._ui_scale = max(0.80, min(1.20, float(data.get("ui_scale", 1.0))))
            saved = str(data.get("wallpaper_source", ""))
            if saved and Path(saved).is_file():
                self._wallpaper_source = QUrl.fromLocalFile(saved).toString()
        except (OSError, ValueError, TypeError, json.JSONDecodeError):
            pass

    def _save_appearance(self):
        try:
            self._appearance_file.parent.mkdir(parents=True, exist_ok=True)
            payload = {
                "wallpaper_preset": self._wallpaper_preset,
                "wallpaper_source": (QUrl(self._wallpaper_source).toLocalFile()
                                     if self._wallpaper_source else ""),
                "ui_scale": self._ui_scale,
            }
            temp = self._appearance_file.with_suffix(".tmp")
            temp.write_text(json.dumps(payload, indent=2), encoding="utf-8")
            os.replace(temp, self._appearance_file)
        except OSError as exc:
            self.toast.emit(f"Couldn't save appearance settings: {exc}")

    @Slot(int)
    def setWallpaperPreset(self, preset):
        self._wallpaper_preset = max(0, min(3, int(preset)))
        self._wallpaper_source = ""
        self._save_appearance()
        self.appearanceChanged.emit()
        self.toast.emit("Default wallpaper applied")

    @Slot(str)
    def setCustomWallpaper(self, source):
        try:
            path = QUrl(source).toLocalFile() if source.startswith("file:") else source
            src = Path(path).expanduser().resolve(strict=True)
            if not src.is_file() or src.suffix.lower() not in {".png", ".jpg", ".jpeg", ".webp"}:
                raise ValueError("Choose a PNG, JPG or WebP image.")
            if src.stat().st_size > 25 * 1024 * 1024:
                raise ValueError("Wallpaper must be 25 MB or smaller.")
            self._wallpaper_dir.mkdir(parents=True, exist_ok=True)
            dest = self._wallpaper_dir / ("custom" + src.suffix.lower())
            shutil.copy2(src, dest)
            self._wallpaper_source = QUrl.fromLocalFile(str(dest)).toString()
            self._save_appearance()
            self.appearanceChanged.emit()
            self.toast.emit("Custom wallpaper applied")
        except (OSError, ValueError) as exc:
            self.toast.emit(f"Couldn't apply wallpaper: {exc}")

    @Slot()
    def resetWallpaper(self):
        self.setWallpaperPreset(0)

    @Slot(int)
    def setUiScale(self, percent):
        self._ui_scale = max(0.80, min(1.20, int(percent) / 100.0))
        self._save_appearance()
        self.appearanceChanged.emit()
        self.toast.emit(f"Interface scale: {round(self._ui_scale * 100)}%")

    @Slot(int)
    def setControllers(self, n):
        self._controllers = n
        self.controllersChanged.emit()

    # ---- games --------------------------------------------------------
    @Slot()
    def refreshGames(self):
        self._games = library.discover()
        if self.demo and not self._games:
            self._games = library.demo_games()
        self.gamesChanged.emit()

    @Slot(int)
    def launch(self, gid):
        if self._proc is not None or not 0 <= gid < len(self._games):
            return
        game = self._games[gid]
        try:
            argv = shlex.split(game["exec"])
        except ValueError:
            self.toast.emit(f"{game['name']} has a broken launch command")
            return
        proc = QProcess(self)
        env = QProcessEnvironment.systemEnvironment()
        env.remove("SDL_VIDEODRIVER")
        proc.setProcessEnvironment(env)
        proc.setWorkingDirectory(str(Path.home()))
        # Forward game output to our log; an unread pipe can stall chatty games.
        proc.setProcessChannelMode(QProcess.ProcessChannelMode.ForwardedChannels)
        proc.finished.connect(self._on_finished)
        proc.errorOccurred.connect(self._on_error)
        self._proc, self._running_name = proc, game["name"]
        self._t0 = time.monotonic()
        self.runningChanged.emit()
        proc.start(argv[0], argv[1:])

    def _end_game(self, message=""):
        proc, self._proc = self._proc, None
        if proc is not None:
            proc.deleteLater()
        self._running_name = ""
        self.runningChanged.emit()
        if message:
            self.toast.emit(message)

    def _on_finished(self, code, status):
        name = self._running_name
        quick = time.monotonic() - self._t0 < 3
        bad = status == QProcess.ExitStatus.CrashExit or code != 0
        self._end_game(f"{name} closed unexpectedly" if bad and quick else "")

    def _on_error(self, error):
        if error == QProcess.ProcessError.FailedToStart and self._proc is not None:
            self._end_game(f"Couldn't start {self._running_name}")

    # ---- status -------------------------------------------------------
    def _poll_status(self):
        threading.Thread(target=self._refresh_status, daemon=True).start()

    def _refresh_status(self):
        net = "Offline"
        if self.demo:
            net = "Living Room 5G"
        else:
            _, out = run(["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"], 5)
            for line in out.splitlines():
                parts = line.split(":", 2)
                if len(parts) == 3 and parts[1] == "connected":
                    if parts[0] == "wifi":
                        net = parts[2]
                        break
                    if parts[0] == "ethernet":
                        net = "Wired"
        batt, charging = -1, False
        for bat in sorted(Path("/sys/class/power_supply").glob("BAT*")):
            try:
                batt = int((bat / "capacity").read_text())
                charging = (bat / "status").read_text().strip() in ("Charging", "Full")
                break
            except (OSError, ValueError):
                pass
        self._network, self._battery, self._charging = net, batt, charging
        self.statusChanged.emit()

    @Slot(result=list)
    def systemInfo(self):
        cpu = "Unknown"
        mem = ""
        try:
            for line in Path("/proc/cpuinfo").read_text().splitlines():
                if line.startswith("model name"):
                    cpu = line.split(":", 1)[1].strip()
                    break
            for line in Path("/proc/meminfo").read_text().splitlines():
                if line.startswith("MemTotal"):
                    mem = f"{int(line.split()[1]) / 1048576:.1f} GB"
                    break
        except (OSError, ValueError, IndexError):
            pass
        return [
            {"k": "System", "v": "Hexplay"},
            {"k": "Manufacturer", "v": "RCEE Studios"},
            {"k": "Base system", "v": "Arch Linux"},
            {"k": "Kernel", "v": platform.release()},
            {"k": "Processor", "v": cpu},
            {"k": "Memory", "v": mem or "Unknown"},
            {"k": "Games found", "v": str(len(self._games))},
            {"k": "Game folder", "v": str(Path.home() / "Games")},
        ]

    # ---- Wi-Fi --------------------------------------------------------
    @Slot()
    def scanWifi(self):
        if self.demo:
            threading.Timer(0.8, lambda: self.wifiScanned.emit(DEMO_WIFI)).start()
        else:
            threading.Thread(target=self._scan_wifi, daemon=True).start()

    def _scan_wifi(self):
        _, out = run(["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY,FREQ", "dev", "wifi", "list", "--rescan", "yes"], 25)
        _, saved = run(["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"], 8)
        known = {l.rsplit(":", 1)[0].replace("\\:", ":") for l in saved.splitlines() if l.endswith(":802-11-wireless")}
        nets = {}
        for line in out.splitlines():
            parts = [p.replace("\\:", ":") for p in re.split(r"(?<!\\):", line)]
            if len(parts) < 4 or not parts[1]:
                continue
            try:
                sig = int(parts[2])
            except ValueError:
                sig = 0
            try:
                mhz = int(parts[4].split()[0]) if len(parts) > 4 else 0
            except (ValueError, IndexError):
                mhz = 0
            band = "6 GHz" if mhz >= 5925 else "5 GHz" if mhz >= 4900 else "2.4 GHz" if mhz else ""
            net = {"ssid": parts[1], "signal": sig, "secure": parts[3] not in ("", "--"), "band": band,
                   "active": parts[0].strip() == "*", "known": parts[1] in known}
            old = nets.get(parts[1])
            if old is None or net["active"] or (not old["active"] and sig > old["signal"]):
                nets[parts[1]] = net
        self.wifiScanned.emit(sorted(nets.values(), key=lambda n: (not n["active"], -n["signal"])))
        if not nets:
            _, devs = run(["nmcli", "-t", "-f", "TYPE", "device"], 5)
            if "wifi" not in devs:
                self.wifiResult.emit(False, "No Wi-Fi adapter found. Use a network cable or a USB Wi-Fi adapter.")

    @Slot(str, str)
    def connectWifi(self, ssid, password):
        if self.demo:
            threading.Timer(1.0, lambda: self.wifiResult.emit(True, f"Connected to {ssid}")).start()
            return
        threading.Thread(target=self._connect_wifi, args=(ssid, password), daemon=True).start()

    def _connect_wifi(self, ssid, password):
        cmd = ["nmcli", "--wait", "30", "dev", "wifi", "connect", ssid]
        if password:
            cmd += ["password", password]
        rc, out = run(cmd, 45)
        if rc == 0:
            self.wifiResult.emit(True, f"Connected to {ssid}")
        else:
            if password:  # drop the half-made profile so the next try starts clean
                run(["nmcli", "connection", "delete", "id", ssid], 8)
            hint = "Couldn't connect. Check the password and try again." \
                if ("Secrets" in out or "password" in out.lower()) else "Couldn't connect to that network."
            self.wifiResult.emit(False, hint)
        self._refresh_status()

    @Slot(str)
    def forgetWifi(self, ssid):
        if self.demo:
            threading.Timer(0.5, lambda: self.wifiResult.emit(True, f"Forgot {ssid}")).start()
            return
        def work():
            rc, _ = run(["nmcli", "connection", "delete", "id", ssid], 10)
            self.wifiResult.emit(rc == 0, f"Forgot {ssid}" if rc == 0 else "Couldn't forget that network.")
        threading.Thread(target=work, daemon=True).start()

    # ---- Bluetooth ----------------------------------------------------
    @Slot()
    def scanBluetooth(self):
        if self.demo:
            threading.Timer(0.8, lambda: self.btScanned.emit(DEMO_BT)).start()
        else:
            threading.Thread(target=self._bt_scan, daemon=True).start()

    def _bt_scan(self):
        run(["sh", "-c", "{ printf 'power on\\nscan on\\n'; sleep 8; printf 'scan off\\n'; } | bluetoothctl"], 25)
        self._bt_publish()

    def _bt_publish(self):
        _, out = run(["bluetoothctl", "devices"], 8)
        devices = []
        for line in out.splitlines():
            m = re.match(r"Device\s+(\S+)\s+(.+)", line)
            if not m or not MAC_RE.match(m.group(1)):
                continue
            mac, name = m.group(1), m.group(2).strip()
            if name.replace("-", ":").upper() == mac.upper():
                continue  # unnamed beacon
            _, info = run(["bluetoothctl", "info", mac], 5)
            devices.append({"mac": mac, "name": name, "paired": "Paired: yes" in info,
                            "connected": "Connected: yes" in info})
        devices.sort(key=lambda d: (not d["connected"], not d["paired"], d["name"].lower()))
        self.btScanned.emit(devices)

    @Slot(str, bool, bool)
    def toggleBluetooth(self, mac, paired, connected):
        if not MAC_RE.match(mac):
            return
        if self.demo:
            threading.Timer(1.0, lambda: self.btResult.emit(True, "Done")).start()
            return
        threading.Thread(target=self._bt_toggle, args=(mac, paired, connected), daemon=True).start()

    def _bt_toggle(self, mac, paired, connected):
        if connected:
            run(["bluetoothctl", "disconnect", mac], 15)
            self.btResult.emit(True, "Disconnected")
        elif paired:
            _, out = run(["bluetoothctl", "connect", mac], 20)
            ok = "Connection successful" in out
            self.btResult.emit(ok, "Connected" if ok else "Couldn't connect. Wake the device and try again.")
        else:
            script = (f"{{ printf 'power on\\nagent NoInputNoOutput\\ndefault-agent\\npair {mac}\\n'; sleep 12; "
                      f"printf 'trust {mac}\\nconnect {mac}\\n'; sleep 6; }} | bluetoothctl")
            _, out = run(["sh", "-c", script], 45)
            ok = "Connection successful" in out
            self.btResult.emit(ok, "Paired and connected" if ok else
                               "Couldn't pair. Put the device in pairing mode and try again.")
        self._bt_publish()

    # ---- volume -------------------------------------------------------
    def _read_volume(self):
        if self.demo:
            return
        rc, out = run(["wpctl", "get-volume", SINK], 3)
        m = re.search(r"Volume:\s*([0-9.]+)", out)
        if rc == 0 and m:
            self._volume = round(float(m.group(1)) * 100)
            self._muted = "[MUTED]" in out

    @Slot()
    def refreshVolume(self):
        self._read_volume()
        self.volumeChanged.emit()

    @Slot(int)
    def setVolume(self, pct):
        self._volume = max(0, min(100, pct))
        self.volumeChanged.emit()
        if not self.demo:
            threading.Thread(target=run, args=(["wpctl", "set-volume", SINK, f"{self._volume}%"], 3), daemon=True).start()

    @Slot()
    def toggleMute(self):
        self._muted = not self._muted
        self.volumeChanged.emit()
        if not self.demo:
            threading.Thread(target=run, args=(["wpctl", "set-mute", SINK, "toggle"], 3), daemon=True).start()

    # ---- hardware settings --------------------------------------------
    @staticmethod
    def _backlight_device():
        root = Path("/sys/class/backlight")
        try:
            devices = [p.name for p in root.iterdir() if (p / "brightness").exists()]
        except OSError:
            return ""
        if not devices:
            return ""
        devices.sort(key=lambda name: (name.startswith("acpi_video"), name))
        return devices[0]

    @staticmethod
    def _has_battery():
        try:
            return any((p / "capacity").exists()
                       for p in Path("/sys/class/power_supply").glob("BAT*"))
        except OSError:
            return False

    @staticmethod
    def _apply_power_fallback(profile):
        rc, _ = run(["sudo", "-n", "/usr/local/bin/hexplay-power", profile], 8)
        return rc == 0

    @Slot()
    def refreshSystemSettings(self):
        if self.demo:
            self._brightness = 65
            self._audio_outputs = [{"id": "demo", "name": "Default audio output", "active": True}]
            self.systemSettingsChanged.emit()
            return
        threading.Thread(target=self._read_system_settings, daemon=True).start()

    def _read_system_settings(self):
        device = self._backlight_device()
        if device:
            rc, out = run(["brightnessctl", "-d", device, "-m"], 4)
            if rc == 0 and out.strip():
                fields = out.strip().split(",")
                try:
                    self._brightness = round(100 * int(fields[2]) / max(1, int(fields[3])))
                except (ValueError, IndexError):
                    self._brightness = -1
            else:
                self._brightness = -1
        else:
            self._brightness = -1

        preferred = "balanced" if self._has_battery() else "performance"
        rc, out = run(["powerprofilesctl", "get"], 4)
        current = out.strip() if rc == 0 else ""
        if preferred == "performance" and current != "performance":
            rc, _ = run(["powerprofilesctl", "set", "performance"], 8)
            if rc != 0:
                self._apply_power_fallback("performance")
        elif preferred == "balanced" and not current:
            rc, _ = run(["powerprofilesctl", "set", "balanced"], 8)
            if rc != 0:
                self._apply_power_fallback("balanced")
        rc, out = run(["powerprofilesctl", "get"], 4)
        self._power_profile = (out.strip() if rc == 0 and out.strip() in
                               ("power-saver", "balanced", "performance") else preferred)

        rc, out = run(["wpctl", "status", "-n"], 5)
        outputs = []
        in_sinks = False
        for line in out.splitlines():
            if "Sinks:" in line:
                in_sinks = True
                continue
            if in_sinks and ("Sources:" in line or "Filters:" in line):
                break
            if not in_sinks:
                continue
            match = re.match(r"\s*([* ])\s*(\d+)\.\s+(.+?)(?:\s+\[vol:.*\])?$", line)
            if match:
                outputs.append({"id": match.group(2), "name": match.group(3).strip(), "active": match.group(1) == "*"})
        self._audio_outputs = outputs
        self.systemSettingsChanged.emit()

    @Slot(int)
    def setBrightness(self, percent):
        value = max(1, min(100, int(percent)))
        if self.demo:
            self._brightness = value
            self.systemSettingsChanged.emit()
            return
        def apply():
            device = self._backlight_device()
            if not device:
                self.toast.emit("No controllable internal backlight was detected. External monitors may need DDC/CI support.")
                return
            rc, _ = run(["brightnessctl", "-d", device, "set", f"{value}%"], 5)
            if rc == 0:
                self._brightness = value
                self.systemSettingsChanged.emit()
            else:
                self.toast.emit(f"Couldn't change {device} brightness. Check backlight permissions and kernel support.")
        threading.Thread(target=apply, daemon=True).start()

    @Slot(str)
    def setPowerProfile(self, profile):
        if profile not in ("power-saver", "balanced", "performance"):
            return
        if self.demo:
            self._power_profile = profile
            self.systemSettingsChanged.emit()
            return
        if not self._has_battery():
            profile = "performance"
        def apply():
            rc, _ = run(["powerprofilesctl", "set", profile], 8)
            ok = rc == 0 or self._apply_power_fallback(profile)
            if ok:
                self._power_profile = profile
                self.systemSettingsChanged.emit()
                self.toast.emit("Power mode changed")
            else:
                self.toast.emit("This hardware does not expose a supported CPU power control interface.")
        threading.Thread(target=apply, daemon=True).start()

    @Slot(str)
    def setAudioOutput(self, output_id):
        if not str(output_id).isdigit():
            return
        if self.demo:
            self._audio_outputs = [dict(item, active=item["id"] == output_id) for item in self._audio_outputs]
            self.systemSettingsChanged.emit()
            return
        def apply():
            rc, _ = run(["wpctl", "set-default", str(output_id)], 5)
            if rc == 0:
                self._read_system_settings()
                self.toast.emit("Audio output changed")
            else:
                self.toast.emit("Couldn't change the audio output.")
        threading.Thread(target=apply, daemon=True).start()

    # ---- power --------------------------------------------------------
    @Slot(str)
    def power(self, action):
        if action == "ui":
            QCoreApplication.quit()  # session script starts a fresh launcher
        elif self.windowed or self.demo:
            self.toast.emit(f"Test mode: would run '{action}'")
        elif action in ("suspend", "reboot", "poweroff"):
            # systemd-logind handles suspend/resume and restores this session on wake.
            try:
                subprocess.Popen(["systemctl", action], stdin=subprocess.DEVNULL,
                                 stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                                 start_new_session=True)
            except OSError as exc:
                self.toast.emit(f"Power action failed: {exc}")

    # ---- adding games from a USB drive ---------------------------------
    @Slot()
    def listDrives(self):
        if self.demo:
            threading.Timer(0.6, lambda: self.usbDrives.emit(DEMO_DRIVES)).start()
        else:
            threading.Thread(target=self._list_drives, daemon=True).start()

    def _list_drives(self):
        _, out = run(["lsblk", "-J", "-o", "PATH,LABEL,SIZE,FSTYPE,TYPE,HOTPLUG,MOUNTPOINT"], 8)
        drives = []
        try:
            for disk in json.loads(out).get("blockdevices", []):
                if disk.get("hotplug") not in (True, "1", 1):
                    continue
                for node in (disk.get("children") or [disk]):
                    mp = node.get("mountpoint") or ""
                    fs = node.get("fstype") or ""
                    if fs and fs not in ("iso9660", "swap", "crypto_LUKS") and not mp.startswith("/run/archiso"):
                        drives.append({"dev": node["path"], "label": node.get("label") or "Unnamed drive",
                                       "size": node.get("size") or "", "fs": fs})
        except (ValueError, TypeError, AttributeError, KeyError):
            pass
        self.usbDrives.emit(drives)

    @Slot(str)
    def scanDrive(self, dev):
        if self.demo:
            threading.Timer(1.0, lambda: self.usbGames.emit(DEMO_FOUND)).start()
        else:
            threading.Thread(target=self._scan_drive, args=(dev,), daemon=True).start()

    def _mountpoint(self, dev):
        _, out = run(["lsblk", "-no", "MOUNTPOINT", dev], 5)
        return next((l.strip() for l in out.splitlines() if l.strip().startswith("/")), "")

    def _scan_drive(self, dev):
        if not re.fullmatch(r"/dev/[A-Za-z0-9]+", dev):
            self.usbGames.emit([])
            return
        mount = self._mountpoint(dev)
        if not mount:
            run(["udisksctl", "mount", "-b", dev], 40)
            mount = self._mountpoint(dev)
        if not mount:
            self.importDone.emit(False, "Couldn't open that drive.")
            self.usbGames.emit([])
            return
        found = []
        root = Path(mount)

        def walk(d, depth):
            try:
                entries = sorted(d.iterdir())
            except OSError:
                return
            exes = [e for e in entries if e.is_file() and e.suffix.lower() == ".exe" and not SKIP_EXE.search(e.name)]
            if exes and d != root:
                exe = max(exes, key=lambda e: e.stat().st_size)
                size = sum(f.stat().st_size for f in d.rglob("*") if f.is_file())
                found.append({"name": d.name, "path": str(d), "exe": exe.name,
                              "size": f"{size / 1e9:.1f} GB" if size >= 1e8 else f"{size / 1e6:.0f} MB"})
                return  # don't list this game's sub-folders
            if depth < 3:
                for e in entries:
                    if e.is_dir() and not e.name.startswith((".", "$", "System Volume")):
                        walk(e, depth + 1)

        walk(root, 0)
        self.usbGames.emit(found)

    @Slot(str)
    def ejectDrive(self, dev):
        if self.demo or not re.fullmatch(r"/dev/[A-Za-z0-9]+", dev):
            return
        threading.Thread(target=run, args=(["udisksctl", "unmount", "-b", dev], 20), daemon=True).start()

    @Slot(str, str, str)
    def importGame(self, src, exe, name):
        if self.demo:
            def fake():
                for i in range(0, 101, 5):
                    self.importProgress.emit(i)
                    time.sleep(0.15)
                self.importDone.emit(True, f"{name} is ready. Find it on the home screen.")
            threading.Thread(target=fake, daemon=True).start()
            return
        threading.Thread(target=self._import_game, args=(src, exe, name), daemon=True).start()

    def _import_game(self, src, exe, name):
        srcp = Path(src)
        safe = re.sub(r"[^A-Za-z0-9._ -]", "_", name).strip() or "game"
        dest = GAMES_DIR / safe
        try:
            need = sum(f.stat().st_size for f in srcp.rglob("*") if f.is_file())
            GAMES_DIR.mkdir(parents=True, exist_ok=True)
            free = shutil.disk_usage(GAMES_DIR).free
        except OSError as exc:
            self.importDone.emit(False, f"Couldn't read the game folder: {exc}")
            return
        if need > free * 0.98:
            self.importDone.emit(False, f"Not enough space: needs {need / 1e9:.1f} GB, {free / 1e9:.1f} GB free. "
                                        "Is ConsoleOS installed on a disk?")
            return
        self.importProgress.emit(0)
        try:
            proc = subprocess.Popen(["rsync", "-a", "--info=progress2", "--no-inc-recursive",
                                     str(srcp) + "/", str(dest) + "/"],
                                    stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
            buf = b""
            while True:
                chunk = proc.stdout.read(256)
                if not chunk:
                    break
                buf = (buf + chunk)[-512:]
                m = re.findall(rb"(\d+)%", buf)
                if m:
                    self.importProgress.emit(int(m[-1]))
            ok = proc.wait() == 0
        except OSError as exc:
            self.importDone.emit(False, f"Copy failed: {exc}")
            return
        if not ok:
            self.importDone.emit(False, "Copy failed. Check the drive and try again.")
            return
        command = f"consoleos-wine {shlex.quote(str(dest / exe))}"
        if library.add_game(name, command):
            self.refreshGames()
            self.importDone.emit(True, f"{name} is ready. Find it on the home screen.")
        else:
            self.importDone.emit(False, "Copied, but couldn't add it to the game list.")

    # ---- storage ------------------------------------------------------
    @staticmethod
    def _fmt(n):
        return f"{n / 1e9:.1f} GB" if n >= 1e8 else f"{n / 1e6:.0f} MB"

    @staticmethod
    def _tree_size(path):
        total = 0
        for root, _, files in os.walk(path):
            for f in files:
                try:
                    total += os.lstat(os.path.join(root, f)).st_size
                except OSError:
                    pass
        return total

    @staticmethod
    def _prefix_for(folder):
        # Same naming as /usr/local/bin/consoleos-wine
        return Path.home() / ".local/share/consoleos/prefixes" / re.sub(r"[^A-Za-z0-9\n]", "_", folder.name)

    @Slot()
    def scanStorage(self):
        if self.demo:
            threading.Timer(0.5, lambda: self.storageScanned.emit(DEMO_STORAGE)).start()
        else:
            threading.Thread(target=self._scan_storage, daemon=True).start()

    def _scan_storage(self):
        GAMES_DIR.mkdir(parents=True, exist_ok=True)
        usage = shutil.disk_usage(GAMES_DIR)
        games = []
        for d in sorted(p for p in GAMES_DIR.iterdir() if p.is_dir()):
            size = self._tree_size(d) + self._tree_size(self._prefix_for(d))
            games.append({"name": d.name, "path": str(d), "size": self._fmt(size)})
        cache_paths = [Path.home() / ".cache/thumbnails", Path.home() / ".cache/hexplay"]
        cache_bytes = sum(self._tree_size(p) for p in cache_paths if p.is_dir() and not p.is_symlink())
        used = usage.total - usage.free
        self.storageScanned.emit({"total": self._fmt(usage.total), "free": self._fmt(usage.free),
                                  "usedPct": round(100 * used / max(1, usage.total)),
                                  "cacheSize": self._fmt(cache_bytes), "games": games})

    @Slot()
    def cleanStorageCache(self):
        if self.demo:
            self.storageResult.emit(True, "Temporary Hexplay and thumbnail caches cleared (demo).")
            return
        def clean():
            targets = [Path.home() / ".cache/thumbnails", Path.home() / ".cache/hexplay"]
            removed = 0
            for target in targets:
                try:
                    if target.is_dir() and not target.is_symlink():
                        removed += self._tree_size(target)
                        shutil.rmtree(target)
                except OSError as exc:
                    self.storageResult.emit(False, f"Couldn't clean {target.name}: {exc}")
                    return
            self.storageResult.emit(True, f"Cleared {self._fmt(removed)} of regenerable cache.")
        threading.Thread(target=clean, daemon=True).start()

    @Slot(str)
    def deleteGame(self, path):
        if self.demo:
            threading.Timer(0.8, lambda: self.storageResult.emit(True, "Removed (demo)")).start()
            return
        threading.Thread(target=self._delete_game, args=(path,), daemon=True).start()

    def _delete_game(self, path):
        p = Path(path)
        try:
            inside = p.resolve().parent == GAMES_DIR.resolve() and p.is_dir() and not p.is_symlink()
        except OSError:
            inside = False
        if not inside:
            self.storageResult.emit(False, "That folder can't be removed from here.")
            return
        if self._proc is not None:
            self.storageResult.emit(False, "Close the running game first.")
            return
        try:
            shutil.rmtree(p)
            shutil.rmtree(self._prefix_for(p), ignore_errors=True)
        except OSError as exc:
            self.storageResult.emit(False, f"Couldn't remove it: {exc}")
            return
        library.remove_game(str(p))
        self.refreshGames()
        self.storageResult.emit(True, f"Removed {p.name}")


    # ---- media library and connected storage ------------------------
    def _mounted_media_roots(self):
        roots = set()
        try:
            payload = json.loads(run(["lsblk", "-J", "-o", "NAME,RM,TRAN,TYPE,MOUNTPOINT"], 8)[1])
            def visit(nodes):
                for node in nodes or []:
                    mount = node.get("mountpoint")
                    removable = node.get("rm") is True or node.get("tran") == "usb"
                    if removable and node.get("type") == "part" and not mount and node.get("name"):
                        _, mounted = run(["udisksctl", "mount", "-b", "/dev/" + node["name"]], 25)
                        match = re.search(r" at (/.+)$", mounted.strip())
                        if match:
                            mount = match.group(1)
                    if mount and removable:
                        p = Path(mount)
                        if p.is_dir():
                            roots.add(p)
                    visit(node.get("children"))
            visit(payload.get("blockdevices", []))
        except (ValueError, OSError, TypeError):
            pass
        _, volumes = run(["gio", "mount", "-li"], 8)
        # Mount detected Android MTP volumes so the console browser can index their images.
        for uri in re.findall(r"activation_root=((?:mtp|afc)://[^\s]+)", volumes):
            run(["gio", "mount", uri], 12)
        for base in (Path(f"/run/user/{os.getuid()}/gvfs"), Path("/run/media") / os.environ.get("USER", "")):
            if base.is_dir():
                try:
                    roots.update(p for p in base.iterdir() if p.is_dir())
                except OSError:
                    pass
        return sorted(roots, key=str)

    @staticmethod
    def _scan_files(directories, extensions, limit=180):
        found = []
        for base in directories:
            if not base.is_dir():
                continue
            for current, dirs, names in os.walk(base, onerror=lambda _: None):
                depth = len(Path(current).relative_to(base).parts)
                dirs[:] = [d for d in dirs if not d.startswith(".") and d not in {"System Volume Information", "$RECYCLE.BIN", "Windows", "Program Files"}]
                if depth >= 3:
                    dirs[:] = []
                for name in names:
                    p = Path(current) / name
                    if p.suffix.lower() in extensions:
                        try:
                            if p.is_file():
                                found.append(p)
                        except OSError:
                            pass
                    if len(found) >= limit:
                        return found
        return found

    @Slot()
    def scanWallpapers(self):
        threading.Thread(target=self._scan_wallpapers, daemon=True).start()

    def _scan_wallpapers(self):
        roots = [Path.home() / "Pictures"] + self._mounted_media_roots()
        images = self._scan_files(roots, {".png", ".jpg", ".jpeg", ".webp"}, 160)
        self.wallpaperFilesChanged.emit([{"name": p.name, "path": str(p), "source": str(p.parent)} for p in images])

    @Slot()
    def scanMedia(self):
        threading.Thread(target=self._scan_media, daemon=True).start()

    def _scan_media(self):
        roots = [Path.home() / "Videos", Path.home() / "Music"] + self._mounted_media_roots()
        extensions = {".mp4", ".mkv", ".webm", ".mov", ".avi", ".mp3", ".m4a", ".ogg", ".flac", ".wav"}
        found = self._scan_files(roots, extensions, 220)
        self._media = [{"name": p.stem, "path": str(p), "kind": "media",
                        "mediaType": "video" if p.suffix.lower() in {".mp4", ".mkv", ".webm", ".mov", ".avi"} else "audio",
                        "sub": p.parent.name} for p in found]
        self.mediaChanged.emit()

    @Slot(str)
    def openMedia(self, path):
        p = Path(path).expanduser()
        if not p.is_file():
            self.toast.emit("That media file is no longer available.")
            return
        if not shutil.which("mpv"):
            self.toast.emit("Media player is not installed in this build.")
            return
        if not QProcess.startDetached("mpv", ["--fullscreen", "--force-window=yes", str(p)]):
            self.toast.emit("Couldn't start the media player.")

    @Slot()
    def startScreenCast(self):
        if not shutil.which("gnome-network-displays"):
            self.toast.emit("Miracast support is not bundled yet. The receiver and Wi-Fi Direct stack still need integration.")
            return
        if QProcess.startDetached("gnome-network-displays", []):
            self.toast.emit("Miracast discovery opened. TV and Wi-Fi adapter must support Wi-Fi Direct.")
        else:
            self.toast.emit("Couldn't start screen casting.")

    # ---- graphical Hexplay installer ---------------------------------
    @Slot()
    def scanInstallDisks(self):
        if not Path("/run/archiso").exists():
            self.installerDisks.emit([])
            self.installerLog.emit("Hexplay is already installed. The installer is available from the live USB.")
            return
        threading.Thread(target=self._scan_install_disks, daemon=True).start()

    def _scan_install_disks(self):
        try:
            p = subprocess.run(["pkexec", "/usr/local/bin/hexplay-installer", "--list-json"],
                               capture_output=True, text=True, timeout=35)
            if p.returncode != 0:
                self.installerLog.emit((p.stderr or p.stdout or "Administrator permission was not granted.").strip())
                self.installerDisks.emit([])
                return
            payload = json.loads(p.stdout)
            self.installerLog.emit(payload.get("boot_mode", "Boot mode detected"))
            self.installerDisks.emit(payload.get("disks", []))
        except (OSError, subprocess.SubprocessError, ValueError) as exc:
            self.installerLog.emit(f"Could not inspect disks: {exc}")
            self.installerDisks.emit([])

    @Slot(str)
    def installHexplay(self, device):
        if not re.fullmatch(r"/dev/[A-Za-z0-9]+", device) or not Path("/run/archiso").exists():
            self.installerDone.emit(False, "Invalid target or installer is not running from the live USB.")
            return
        threading.Thread(target=self._install_hexplay, args=(device,), daemon=True).start()

    def _install_hexplay(self, device):
        try:
            p = subprocess.Popen(["pkexec", "/usr/local/bin/hexplay-installer", "--install", device],
                                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                                 bufsize=1)
            tail = []
            for line in p.stdout:
                line = line.rstrip()
                tail.append(line)
                tail = tail[-18:]
                self.installerLog.emit(line)
            rc = p.wait()
            if rc == 0:
                self.installerDone.emit(True, "Hexplay installation completed. Shut down, remove the USB, then start the computer.")
            else:
                detail = "\\n".join(tail[-8:])
                self.installerDone.emit(False, "Installation failed. The installer log is saved at /var/log/hexplay-installer.log. " + detail)
        except (OSError, subprocess.SubprocessError) as exc:
            self.installerDone.emit(False, f"Could not start the installer: {exc}")

    # ---- updates ------------------------------------------------------
    @Slot()
    def updateSystem(self):
        if self.demo:
            threading.Timer(1.5, lambda: self.updateDone.emit(True, "Everything is up to date (demo).")).start()
        elif Path("/run/archiso").exists():
            self.updateDone.emit(False, "This is the live image. Install ConsoleOS to a disk to get updates.")
        else:
            threading.Thread(target=self._update, daemon=True).start()

    def _update(self):
        rc, out = run(["sudo", "-n", "/usr/local/bin/consoleos-update"], 3600)
        if rc == 0:
            self.updateDone.emit(True, "Update finished. Restart the console to use it.")
        else:
            self.updateDone.emit(False, "Update failed. Check your internet connection and try again.")
