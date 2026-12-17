#!/usr/bin/env python3
"""ConsoleOS launcher.

  python3 main.py                  full screen, the way the ISO runs it
  python3 main.py --windowed --demo   try the UI on a desktop with sample games
"""
import argparse
import os
import signal
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

from PySide6.QtCore import QCoreApplication, QEvent, QObject, QTimer, Qt, QUrl, Slot
from PySide6.QtGui import QGuiApplication, QKeyEvent, QFontDatabase
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickWindow  # noqa: F401  (makes rootObjects() return QQuickWindow)

from backend import Backend
from gamepad import Gamepad

KEYS = {
    "up": Qt.Key_Up, "down": Qt.Key_Down, "left": Qt.Key_Left, "right": Qt.Key_Right,
    "a": Qt.Key_Return, "b": Qt.Key_Escape, "x": Qt.Key_X, "y": Qt.Key_Y,
    "start": Qt.Key_Menu, "select": Qt.Key_Tab, "lb": Qt.Key_PageUp, "rb": Qt.Key_PageDown,
}


class KeyInjector(QObject):
    """Turns controller actions into key presses on the main window."""

    def __init__(self, engine):
        super().__init__()
        self.engine = engine

    @Slot(str)
    def inject(self, name):
        roots = self.engine.rootObjects()
        key = KEYS.get(name)
        if not roots or key is None:
            return
        for kind in (QEvent.KeyPress, QEvent.KeyRelease):
            QCoreApplication.sendEvent(roots[-1], QKeyEvent(kind, key, Qt.NoModifier))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--windowed", action="store_true", help="run in a window (never powers the machine off)")
    ap.add_argument("--demo", action="store_true", help="sample games, fake Wi-Fi and Bluetooth")
    ap.add_argument("--no-intro", action="store_true", help="skip the startup animation")
    args = ap.parse_args()

    # Keep the current text rasterizer unchanged during the font substitution test.
    QQuickWindow.setTextRenderType(QQuickWindow.TextRenderType.NativeTextRendering)

    app = QGuiApplication(sys.argv)
    app.setApplicationName("ConsoleOS")
    signal.signal(signal.SIGINT, signal.SIG_DFL)

    families = set(QFontDatabase.families())
    print(f"[font-diagnostic] Qt={QCoreApplication.qVersion()} "
          f"Noto Sans={'available' if 'Noto Sans' in families else 'MISSING'} "
          f"Liberation Sans={'available' if 'Liberation Sans' in families else 'MISSING'} "
          f"DejaVu Sans={'available' if 'DejaVu Sans' in families else 'MISSING'}",
          flush=True)

    engine = QQmlApplicationEngine()
    engine.load(QUrl.fromLocalFile(str(HERE / "qml" / "Splash.qml")))
    if not engine.rootObjects():
        sys.exit(1)
    splash = engine.rootObjects()[0]
    splash.setProperty("progress", 12)
    splash.setProperty("status", "Starting Hexplay")

    backend = Backend(demo=args.demo, windowed=args.windowed, skip_intro=args.no_intro)
    splash.setProperty("progress", 48)
    splash.setProperty("status", "Starting system services")

    engine.rootContext().setContextProperty("backend", backend)
    engine.load(QUrl.fromLocalFile(str(HERE / "qml" / "Main.qml")))
    roots = engine.rootObjects()
    if len(roots) < 2:
        sys.exit(1)
    main_window = roots[-1]
    main_window.setVisible(False)
    splash.setProperty("progress", 82)
    splash.setProperty("status", "Preparing interface")

    # Switch only after the main window has been created. The short final hold
    # lets the progress bar finish without pretending to report kernel boot progress.
    def reveal_main_window():
        splash.setProperty("progress", 100)
        splash.setProperty("status", "Ready")
        QTimer.singleShot(320, lambda: (splash.close(), main_window.setVisible(True)))

    QTimer.singleShot(280, reveal_main_window)

    # Tell the session script the UI is really on screen (it falls back to software rendering otherwise).
    ready = os.environ.get("CONSOLEOS_READY_FILE")
    if ready:
        state = {"done": False}

        def mark_ready():
            if not state["done"]:
                state["done"] = True
                try:
                    Path(ready).write_text("ok")
                except OSError:
                    pass

        main_window.frameSwapped.connect(mark_ready)

    pad = Gamepad()
    injector = KeyInjector(engine)
    pad.action.connect(injector.inject, Qt.QueuedConnection)
    pad.countChanged.connect(backend.setControllers, Qt.QueuedConnection)
    backend.runningChanged.connect(lambda: setattr(pad, "paused", backend.running))
    pad.start()

    code = app.exec()
    pad.stop()
    sys.exit(code)


if __name__ == "__main__":
    main()
