"""Game discovery.

Sources, in priority order (later duplicates by name are dropped):
  1. ~/.config/consoleos/games.json   - hand-written entries
  2. .desktop launchers whose Categories include "Game"
  3. ~/Games/*.AppImage
Entries whose program isn't installed are hidden.
"""
import colorsys
import configparser
import hashlib
import json
import re
import shlex
import shutil
from pathlib import Path

HOME = Path.home()
CONFIG = HOME / ".config" / "consoleos" / "games.json"
SYSTEM_CONFIG = Path("/etc/consoleos/games.json")   # defaults shipped with the OS
DESKTOP_DIRS = [
    Path("/usr/share/applications"),
    Path("/usr/local/share/applications"),
    HOME / ".local/share/applications",
    HOME / "Games",
]
ICON_DIRS = [Path("/usr/share/pixmaps")] + [
    Path(f"/usr/share/icons/hicolor/{s}/apps")
    for s in ("512x512", "256x256", "192x192", "128x128", "96x96", "64x64", "48x48", "scalable")
]
FIELD_CODES = re.compile(r"%[a-zA-Z%]")


def _color_for(name: str) -> str:
    h = int(hashlib.md5(name.encode()).hexdigest()[:6], 16)
    r, g, b = colorsys.hls_to_rgb((h % 360) / 360.0, 0.46, 0.62)
    return "#%02x%02x%02x" % (int(r * 255), int(g * 255), int(b * 255))


def _find_icon(icon: str) -> str:
    if not icon:
        return ""
    p = Path(icon)
    if p.is_absolute():
        return p.as_uri() if p.exists() else ""
    for d in ICON_DIRS:
        for ext in (".png", ".svg", ".xpm", ""):
            cand = d / (icon + ext)
            if cand.is_file() and cand.suffix != ".xpm":
                return cand.as_uri()
    return ""


def _find_cover(name: str, command: str, explicit: str = "") -> str:
    """Find user-supplied landscape cover art beside a game executable."""
    candidates = []
    if explicit:
        p = Path(explicit).expanduser()
        if p.is_file():
            return p.as_uri()
        if p.is_dir():
            candidates.extend(p / f"cover{ext}" for ext in (".jpg", ".jpeg", ".png", ".webp"))
    try:
        argv = shlex.split(command)
        if argv:
            executable = Path(argv[0]).expanduser()
            if executable.is_file():
                folder = executable.parent
                candidates.extend(folder / f"cover{ext}" for ext in (".jpg", ".jpeg", ".png", ".webp"))
                candidates.extend(folder / f"poster{ext}" for ext in (".jpg", ".jpeg", ".png", ".webp"))
                candidates.extend(folder / f"artwork{ext}" for ext in (".jpg", ".jpeg", ".png", ".webp"))
    except (ValueError, OSError):
        pass
    for candidate in candidates:
        if candidate.is_file():
            return candidate.as_uri()
    return ""


def _entry(name, command, icon="", color="", cover=""):
    return {
        "name": name,
        "exec": command,
        "icon": _find_icon(icon),
        "cover": _find_cover(name, command, cover),
        "color": color or _color_for(name),
        "letter": (name.strip()[:1] or "?").upper(),
        "kind": "game",
        "sub": "Press A to play",
    }


def _installed(command: str) -> bool:
    try:
        argv = shlex.split(command)
    except ValueError:
        return False
    return bool(argv) and shutil.which(argv[0]) is not None


def _from_json():
    out = []
    for path in (CONFIG, SYSTEM_CONFIG):          # your own entries win over the shipped defaults
        try:
            data = json.loads(path.read_text())
        except (OSError, ValueError):
            continue
        for g in data if isinstance(data, list) else []:
            if isinstance(g, dict) and g.get("name") and g.get("exec") and _installed(g["exec"]):
                out.append(_entry(g["name"], g["exec"], g.get("icon", ""), g.get("color", ""), g.get("cover", "")))
    return out


def _from_desktop():
    out = []
    for d in DESKTOP_DIRS:
        if not d.is_dir():
            continue
        for f in sorted(d.glob("*.desktop")):
            cp = configparser.RawConfigParser(strict=False, interpolation=None)
            cp.optionxform = str
            try:
                cp.read(f, encoding="utf-8")
                s = cp["Desktop Entry"]
            except (configparser.Error, KeyError, UnicodeDecodeError):
                continue
            if s.get("NoDisplay", "false").lower() == "true" or s.get("Hidden", "false").lower() == "true":
                continue
            if s.get("Type", "Application") != "Application":
                continue
            if "Game" not in s.get("Categories", "").split(";"):
                continue
            command = FIELD_CODES.sub("", s.get("Exec", "")).strip()
            if command and _installed(command):
                out.append(_entry(s.get("Name", f.stem), command, s.get("Icon", "")))
    return out


def _from_appimages():
    d = HOME / "Games"
    if not d.is_dir():
        return []
    return [_entry(p.stem.replace("-", " ").replace("_", " "), shlex.quote(str(p)))
            for p in sorted(d.glob("*.AppImage")) if p.stat().st_mode & 0o111]


def discover():
    seen, games = set(), []
    for g in _from_json() + _from_desktop() + _from_appimages():
        key = g["name"].lower()
        if key not in seen:
            seen.add(key)
            games.append(g)
    for i, g in enumerate(games):
        g["gid"] = i
    return games


def add_game(name, command):
    """Append (or replace) an entry in games.json. Returns True on success."""
    try:
        data = json.loads(CONFIG.read_text()) if CONFIG.exists() else []
        if not isinstance(data, list):
            data = []
    except (OSError, ValueError):
        data = []
    data = [g for g in data if not (isinstance(g, dict) and g.get("name") == name)]
    data.append({"name": name, "exec": command})
    try:
        CONFIG.parent.mkdir(parents=True, exist_ok=True)
        CONFIG.write_text(json.dumps(data, indent=2))
        return True
    except OSError:
        return False


def remove_game(path):
    """Drop games.json entries that launch something inside `path`."""
    try:
        data = json.loads(CONFIG.read_text())
        data = [g for g in data if not (isinstance(g, dict) and path in str(g.get("exec", "")))]
        CONFIG.write_text(json.dumps(data, indent=2))
    except (OSError, ValueError):
        pass


DEMO = [
    ("Starlight Drifter", "#ff6b4a"), ("Hollow Peaks", "#3fbf9f"), ("Neon Alley Racing", "#b04bff"),
    ("Tidewalker", "#2f8cff"), ("Ember Court", "#ffb02e"), ("Quiet Orbit", "#6f7bff"),
]


def demo_games():
    games = [_entry(n, "sleep 4", color=c) for n, c in DEMO]
    for i, g in enumerate(games):
        g["gid"] = i
    return games
