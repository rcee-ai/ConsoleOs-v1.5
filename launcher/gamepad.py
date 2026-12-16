"""Controller input. Reads gamepads through SDL (pygame) in a background thread and
emits menu actions: up/down/left/right, a, b, x, y, start, select, lb, rb.
main.py turns those into key presses, so the UI works the same with a keyboard."""
import os
import threading
import time

from PySide6.QtCore import QObject, Signal

STICK_THRESHOLD = 16000
FIRST_REPEAT = 0.40
REPEAT = 0.11


class Gamepad(QObject):
    action = Signal(str)
    countChanged = Signal(int)

    def __init__(self, parent=None):
        super().__init__(parent)
        self.paused = False
        self._stop = False
        self._thread = threading.Thread(target=self._run, daemon=True)

    def start(self):
        self._thread.start()

    def stop(self):
        self._stop = True

    def _emit(self, name):
        if not self.paused:
            self.action.emit(name)

    def _run(self):
        # SDL needs a video driver to deliver events; "dummy" avoids touching the real display.
        os.environ["SDL_VIDEODRIVER"] = "dummy"
        os.environ["SDL_JOYSTICK_ALLOW_BACKGROUND_EVENTS"] = "1"
        try:
            import pygame
            from pygame._sdl2 import controller
            pygame.display.init()
            controller.init()
        except Exception as exc:  # no SDL / no pygame: keyboard-only mode
            print("gamepad disabled:", exc, flush=True)
            return
        finally:
            os.environ.pop("SDL_VIDEODRIVER", None)  # don't leak into launched games

        buttons = {
            pygame.CONTROLLER_BUTTON_A: "a", pygame.CONTROLLER_BUTTON_B: "b",
            pygame.CONTROLLER_BUTTON_X: "x", pygame.CONTROLLER_BUTTON_Y: "y",
            pygame.CONTROLLER_BUTTON_START: "start", pygame.CONTROLLER_BUTTON_BACK: "select",
            pygame.CONTROLLER_BUTTON_LEFTSHOULDER: "lb", pygame.CONTROLLER_BUTTON_RIGHTSHOULDER: "rb",
        }
        dpad = {
            pygame.CONTROLLER_BUTTON_DPAD_UP: "up", pygame.CONTROLLER_BUTTON_DPAD_DOWN: "down",
            pygame.CONTROLLER_BUTTON_DPAD_LEFT: "left", pygame.CONTROLLER_BUTTON_DPAD_RIGHT: "right",
        }
        pads = {}
        held_dpad = []
        ax = ay = 0
        last_dir, next_fire = None, 0.0

        while not self._stop:
            for e in pygame.event.get():
                if e.type == pygame.CONTROLLERDEVICEADDED:
                    try:
                        pad = controller.Controller(e.device_index)
                        pads[pad.id] = pad
                        self.countChanged.emit(len(pads))
                    except Exception as exc:
                        print("controller open failed:", exc, flush=True)
                elif e.type == pygame.CONTROLLERDEVICEREMOVED:
                    pads.pop(e.instance_id, None)
                    held_dpad.clear()
                    ax = ay = 0
                    self.countChanged.emit(len(pads))
                elif e.type == pygame.CONTROLLERBUTTONDOWN:
                    if e.button in dpad:
                        d = dpad[e.button]
                        if d in held_dpad:
                            held_dpad.remove(d)
                        held_dpad.append(d)
                    elif e.button in buttons:
                        self._emit(buttons[e.button])
                elif e.type == pygame.CONTROLLERBUTTONUP:
                    if e.button in dpad and dpad[e.button] in held_dpad:
                        held_dpad.remove(dpad[e.button])
                elif e.type == pygame.CONTROLLERAXISMOTION:
                    if e.axis == pygame.CONTROLLER_AXIS_LEFTX:
                        ax = e.value
                    elif e.axis == pygame.CONTROLLER_AXIS_LEFTY:
                        ay = e.value

            # Direction with auto-repeat: d-pad wins over the stick.
            direction = held_dpad[-1] if held_dpad else None
            if direction is None and max(abs(ax), abs(ay)) > STICK_THRESHOLD:
                if abs(ax) >= abs(ay):
                    direction = "right" if ax > 0 else "left"
                else:
                    direction = "down" if ay > 0 else "up"
            now = time.monotonic()
            if direction != last_dir:
                last_dir = direction
                if direction:
                    self._emit(direction)
                    next_fire = now + FIRST_REPEAT
            elif direction and now >= next_fire:
                self._emit(direction)
                next_fire = now + REPEAT
            time.sleep(0.008)
