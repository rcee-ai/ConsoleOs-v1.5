"""Hexplay ID client for the installed console launcher.

Uses Supabase Auth over HTTPS. The public publishable key is safe for a client;
the service-role key is never shipped. Refresh tokens are stored per-user with
owner-only file permissions. Local play remains available without a network.
"""
import json
import os
import re
import threading
import urllib.error
import urllib.request
from pathlib import Path

from PySide6.QtCore import QObject, Property, Signal, Slot

from config import SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY

SUPABASE_KEY = SUPABASE_PUBLISHABLE_KEY


class HexplayIdentity(QObject):
    stateChanged = Signal()
    message = Signal(str)
    _result = Signal(dict)

    def __init__(self, parent=None):
        super().__init__(parent)
        self._signed_in = False
        self._busy = False
        self._email = ""
        self._hexplay_id = ""
        self._display_name = ""
        self._username = ""
        self._message = "Play offline or sign in with your Hexplay ID."
        self._user_id = ""
        self._access_token = ""
        self._refresh_token = ""
        self._session_file = Path.home() / ".local/share/hexplay/identity-session.json"
        self._result.connect(self._apply_result)
        self._restore_session()

    signedIn = Property(bool, lambda s: s._signed_in, notify=stateChanged)
    busy = Property(bool, lambda s: s._busy, notify=stateChanged)
    email = Property(str, lambda s: s._email, notify=stateChanged)
    hexplayId = Property(str, lambda s: s._hexplay_id, notify=stateChanged)
    displayName = Property(str, lambda s: s._display_name, notify=stateChanged)
    username = Property(str, lambda s: s._username, notify=stateChanged)
    statusMessage = Property(str, lambda s: s._message, notify=stateChanged)

    def _set_busy(self, value):
        self._busy = value
        self.stateChanged.emit()

    def _save_session(self):
        self._session_file.parent.mkdir(parents=True, exist_ok=True)
        payload = {"refresh_token": self._refresh_token, "email": self._email}
        temp = self._session_file.with_suffix(".tmp")
        fd = os.open(str(temp), os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "w", encoding="utf-8") as stream:
            json.dump(payload, stream)
        os.replace(temp, self._session_file)
        try:
            os.chmod(self._session_file, 0o600)
        except OSError:
            pass

    def _clear_session(self):
        self._access_token = self._refresh_token = self._user_id = ""
        self._signed_in = False
        try:
            self._session_file.unlink()
        except FileNotFoundError:
            pass
        except OSError:
            pass

    @staticmethod
    def _request(path, payload=None, token=None, method=None):
        url = SUPABASE_URL + path
        data = None if payload is None else json.dumps(payload).encode("utf-8")
        headers = {
            "apikey": SUPABASE_KEY,
            "Accept": "application/json",
            "Content-Type": "application/json",
        }
        if token:
            headers["Authorization"] = "Bearer " + token
        if method:
            headers["Prefer"] = "return=representation"
        req = urllib.request.Request(url, data=data, headers=headers, method=method)
        try:
            with urllib.request.urlopen(req, timeout=18) as response:
                raw = response.read().decode("utf-8")
                return json.loads(raw) if raw else {}
        except urllib.error.HTTPError as exc:
            try:
                detail = json.loads(exc.read().decode("utf-8"))
                reason = detail.get("msg") or detail.get("message") or detail.get("error_description") or detail.get("error") or str(exc)
            except Exception:
                reason = str(exc)
            raise RuntimeError(reason) from None
        except (urllib.error.URLError, TimeoutError, OSError) as exc:
            raise RuntimeError("Can't reach Hexplay services. Check your internet connection.") from exc

    def _restore_session(self):
        try:
            saved = json.loads(self._session_file.read_text(encoding="utf-8"))
            refresh = saved.get("refresh_token", "")
            if refresh:
                self._set_busy(True)
                threading.Thread(target=self._refresh_worker, args=(refresh,), daemon=True).start()
        except (OSError, ValueError, TypeError):
            pass

    def _refresh_worker(self, refresh):
        try:
            data = self._request("/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh})
            self._result.emit({"kind": "session", "data": data})
            self._load_profile(data)
        except Exception as exc:
            self._result.emit({"kind": "error", "message": str(exc)})

    def _load_profile(self, session):
        try:
            user = session.get("user") or {}
            token = session.get("access_token", "")
            uid = user.get("id", "")
            if not token or not uid:
                raise RuntimeError("Authentication returned an incomplete session.")
            rows = self._request(
                "/rest/v1/hexplay_profiles?select=hexplay_id,display_name,username,avatar_url&id=eq." + uid,
                token=token,
            )
            if not rows:
                raise RuntimeError("Your Hexplay profile could not be found.")
            self._result.emit({"kind": "profile", "user": user, "profile": rows[0], "session": session})
        except Exception as exc:
            self._result.emit({"kind": "error", "message": str(exc)})

    def _apply_result(self, result):
        kind = result.get("kind")
        if kind == "session":
            data = result["data"]
            self._access_token = data.get("access_token", "")
            self._refresh_token = data.get("refresh_token", "")
            user = data.get("user") or {}
            self._user_id = user.get("id", "")
            self._email = user.get("email", self._email)
            if self._refresh_token:
                try:
                    self._save_session()
                except OSError:
                    self._message = "Signed in, but this device couldn't save the session securely."
        elif kind == "profile":
            data = result["session"]
            user = result["user"]
            profile = result["profile"]
            self._access_token = data.get("access_token", self._access_token)
            self._refresh_token = data.get("refresh_token", self._refresh_token)
            self._user_id = user.get("id", "")
            self._email = user.get("email", "")
            self._hexplay_id = profile.get("hexplay_id", "")
            self._display_name = profile.get("display_name", "Player")
            self._username = profile.get("username") or ""
            self._signed_in = True
            self._message = "Signed in. Your Hexplay ID is ready."
            try:
                self._save_session()
            except OSError:
                self._message = "Signed in, but session saving failed. You may need to sign in again."
        elif kind == "signup_pending":
            self._message = result.get("message", "Check your email to confirm your account.")
        elif kind == "signed_out":
            self._clear_session()
            self._email = self._hexplay_id = self._display_name = self._username = ""
            self._message = "Signed out. This console is still available offline."
        elif kind == "error":
            if result.get("clear"):
                self._clear_session()
            self._message = result.get("message", "Something went wrong.")
        self._busy = False
        self.stateChanged.emit()

    def _start(self, worker, *args):
        if self._busy:
            return
        self._set_busy(True)
        threading.Thread(target=worker, args=args, daemon=True).start()

    @Slot()
    def resume(self):
        if not self._busy and not self._signed_in:
            self._restore_session()

    @Slot(str, str, str, str)
    def signUp(self, email, password, display_name, username):
        email, display_name, username = email.strip(), display_name.strip(), username.strip().lower()
        if not re.fullmatch(r"[^\\s@]+@[^\\s@]+\\.[^\\s@]+", email):
            self._message = "Enter a valid email address."
            self.stateChanged.emit()
            return
        if len(password) < 8:
            self._message = "Use a password with at least 8 characters."
            self.stateChanged.emit()
            return
        if not display_name or len(display_name) > 32:
            self._message = "Display name must be 1 to 32 characters."
            self.stateChanged.emit()
            return
        if username and not re.fullmatch(r"[a-z0-9_]{3,20}", username):
            self._message = "Username must be 3–20 characters: letters, numbers or underscore."
            self.stateChanged.emit()
            return
        self._start(self._signup_worker, email, password, display_name, username)

    def _signup_worker(self, email, password, display_name, username):
        try:
            data = self._request("/auth/v1/signup", {
                "email": email, "password": password,
                "data": {"display_name": display_name, "username": username},
            })
            session = data.get("session")
            if not session and data.get("access_token"):
                session = data
            if not session:
                self._result.emit({"kind": "signup_pending",
                    "message": "Account created. Check your email to confirm it, then sign in."})
                return
            self._result.emit({"kind": "session", "data": session})
            self._set_profile(session, display_name, username)
        except Exception as exc:
            self._result.emit({"kind": "error", "message": str(exc)})

    def _set_profile(self, session, display_name, username):
        try:
            token = session.get("access_token", "")
            uid = (session.get("user") or {}).get("id", "")
            profile_update = {"display_name": display_name}
            if username:
                profile_update["username"] = username
            self._request(
                "/rest/v1/hexplay_profiles?id=eq." + uid,
                profile_update, token=token, method="PATCH",
            )
            self._load_profile(session)
        except Exception as exc:
            self._result.emit({"kind": "error", "message": str(exc)})

    @Slot(str, str)
    def signIn(self, email, password):
        email = email.strip()
        if not email or not password:
            self._message = "Enter your email and password."
            self.stateChanged.emit()
            return
        self._start(self._signin_worker, email, password)

    def _signin_worker(self, email, password):
        try:
            session = self._request("/auth/v1/token?grant_type=password", {"email": email, "password": password})
            self._load_profile(session)
        except Exception as exc:
            self._result.emit({"kind": "error", "message": str(exc)})

    @Slot()
    def signOut(self):
        if not self._signed_in:
            return
        self._start(self._signout_worker)

    def _signout_worker(self):
        try:
            if self._access_token:
                self._request("/auth/v1/logout", token=self._access_token, method="POST")
        except Exception:
            pass
        self._result.emit({"kind": "signed_out"})

    @Slot(str)
    def recoverPassword(self, email):
        email = email.strip()
        if not email:
            self._message = "Enter your account email first."
            self.stateChanged.emit()
            return
        self._start(self._recover_worker, email)

    def _recover_worker(self, email):
        try:
            self._request("/auth/v1/recover", {"email": email})
            self._result.emit({"kind": "signup_pending", "message": "If that account exists, a password reset email has been sent."})
        except Exception as exc:
            self._result.emit({"kind": "error", "message": str(exc)})
