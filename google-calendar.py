#!/usr/bin/env python3
"""Reads and writes Google Calendar for the shell, with a key of the user's own. Prints a JSON object.

Usage: google-calendar.py status        {"hasKey", "isLinked"}
       google-calendar.py key FILE      keeps the key downloaded from Google
       google-calendar.py link          {"url"} to open in the browser, and then waits for the permission. Without a key yet, it takes the
                                        newest one in the downloads folder
       google-calendar.py sync          brings the events to events.json
       google-calendar.py add           creates the event that comes as JSON in the standard input
       google-calendar.py edit          changes one, in the same way
       google-calendar.py remove CALENDAR EVENT
       google-calendar.py unlink        gives the permission back and forgets the events; "forget-key" also the key

When something fails it prints {"error": NAME}: noKey, wrongKey, denied, missingPermission, timeout, offline, unlinked, apiDisabled or
failed. The key, the permission and the events are only for this user, in ~/.local/share/umbriel-edit/calendar.
"""
import base64
import hashlib
import html
import json
import os
import re
import secrets
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import date, datetime, timedelta
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

HOME = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
FOLDER = Path(os.environ.get("GOOGLE_CALENDAR_DIR") or HOME / "umbriel-edit/calendar")
KEY, TOKEN, EVENTS = FOLDER / "key.json", FOLDER / "permission.json", FOLDER / "events.json"
# Another server, to try it without an account.
TEST = os.environ.get("GOOGLE_CALENDAR_HOST")
AUTH = f"{TEST}/auth" if TEST else "https://accounts.google.com/o/oauth2/v2/auth"
TOKENS = f"{TEST}/token" if TEST else "https://oauth2.googleapis.com/token"
REVOKE = f"{TEST}/revoke" if TEST else "https://oauth2.googleapis.com/revoke"
API = f"{TEST}/calendar/v3" if TEST else "https://www.googleapis.com/calendar/v3"
SCOPES = ("https://www.googleapis.com/auth/calendar.events", "https://www.googleapis.com/auth/calendar.calendarlist.readonly")
# The colors that an event can have instead of the one of its calendar, as Google shows them.
COLORS = {"1": "#7986cb", "2": "#33b679", "3": "#8e24aa", "4": "#e67c73", "5": "#f6bf26", "6": "#f4511e", "7": "#039be5", "8": "#616161",
          "9": "#3f51b5", "10": "#0b8043", "11": "#d50000"}
# How long the browser is waited for.
PATIENCE = 600


class Problem(Exception):
    pass


def save(path, data):
    """Only for this user from the very first moment, and never half written."""
    FOLDER.mkdir(parents=True, exist_ok=True, mode=0o700)
    FOLDER.chmod(0o700)
    new = path.with_suffix(".new")
    new.unlink(missing_ok=True)
    with os.fdopen(os.open(new, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w") as file:
        json.dump(data, file, ensure_ascii=False)
    new.replace(path)


def load(path, problem):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError):
        raise Problem(problem) from None


def request(url, data=None, token=None, method=None, as_json=False):
    headers = {"Accept": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    body = None
    if data is not None:
        body = (json.dumps(data) if as_json else urllib.parse.urlencode(data)).encode()
        headers["Content-Type"] = "application/json" if as_json else "application/x-www-form-urlencoded"
    try:
        with urllib.request.urlopen(urllib.request.Request(url, body, headers, method=method), timeout=20) as answer:
            text = answer.read()
            return json.loads(text) if text else {}
    except urllib.error.HTTPError as error:
        text = error.read().decode(errors="replace")
        if "invalid_grant" in text:
            raise Problem("unlinked") from None
        if "invalid_client" in text or "deleted_client" in text:
            raise Problem("wrongKey") from None
        if "accessNotConfigured" in text or "SERVICE_DISABLED" in text:
            raise Problem("apiDisabled") from None
        if "ACCESS_TOKEN_SCOPE_INSUFFICIENT" in text or "insufficientPermissions" in text:
            raise Problem("missingPermission") from None
        # Without the address, which could have something private.
        print(f"google-calendar.py: {error.code} {error.reason}", file=sys.stderr)
        raise Problem("offline" if error.code >= 500 or error.code == 429 else "failed") from None
    except (OSError, ValueError):
        raise Problem("offline") from None


# The key.

def downloads():
    try:
        folder = subprocess.run(["xdg-user-dir", "DOWNLOAD"], capture_output=True, text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        folder = ""
    return Path(folder or Path.home() / "Downloads")


def take_key(name=None):
    found = [Path(name)] if name else sorted(downloads().glob("client_secret*.json"), key=lambda p: p.stat().st_mtime, reverse=True)
    if not found:
        raise Problem("noKey")
    key = load(found[0], "wrongKey").get("installed")
    # The other kinds of key, such as "web", do not let a program of the computer in.
    if not key or not key.get("client_id") or not key.get("client_secret"):
        raise Problem("wrongKey")
    save(KEY, {"client_id": key["client_id"], "client_secret": key["client_secret"]})
    # It is not left around in the downloads.
    if not name:
        found[0].unlink()


# The permission.

def link():
    if not KEY.exists():
        take_key()
    key = load(KEY, "noKey")
    verifier = secrets.token_urlsafe(64)
    state = secrets.token_urlsafe(24)
    answers = []

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            query = dict(urllib.parse.parse_qsl(urllib.parse.urlsplit(self.path).query))
            is_answer = secrets.compare_digest(query.get("state", "").encode(), state.encode()) and ("code" in query or "error" in query)
            if is_answer:
                answers.append(query)
            is_spanish = os.environ.get("LANG", "").startswith("es")
            text = ("Listo. Ya puedes cerrar esta página." if is_spanish else "Done. You can close this page.") if is_answer else "…"
            page = f"<!doctype html><meta charset=utf-8><title>Calendar</title><body style='font:20px sans-serif;text-align:center;padding:20vh 1em'>{html.escape(text)}"
            self.send_response(200 if is_answer else 404)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            self.wfile.write(page.encode())

        def log_message(self, *_):
            pass

    with HTTPServer(("127.0.0.1", 0), Handler) as server:
        address = f"http://127.0.0.1:{server.server_port}"
        challenge = base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).decode().rstrip("=")
        print(json.dumps({"url": f"{AUTH}?" + urllib.parse.urlencode({
            "client_id": key["client_id"], "redirect_uri": address, "response_type": "code", "scope": " ".join(SCOPES), "state": state,
            "code_challenge": challenge, "code_challenge_method": "S256", "access_type": "offline", "prompt": "consent"
        })}), flush=True)
        end = time.monotonic() + PATIENCE
        while not answers:
            server.timeout = end - time.monotonic()
            if server.timeout <= 0:
                raise Problem("timeout")
            server.handle_request()
    if "code" not in answers[0]:
        raise Problem("denied")
    token = request(TOKENS, {**key, "code": answers[0]["code"], "code_verifier": verifier, "grant_type": "authorization_code", "redirect_uri": address})
    # The page of Google lets the user leave some of them out.
    if not set(SCOPES) <= set(token.get("scope", "").split()) or "refresh_token" not in token:
        raise Problem("missingPermission")
    keep(token)


def keep(token, refresh=None):
    save(TOKEN, {"refresh": token.get("refresh_token", refresh), "access": token["access_token"], "until": time.time() + token.get("expires_in", 3600) - 60})


def access():
    token = load(TOKEN, "unlinked")
    if token["until"] < time.time():
        try:
            new = request(TOKENS, {**load(KEY, "noKey"), "refresh_token": token["refresh"], "grant_type": "refresh_token"})
        except Problem as problem:
            if str(problem) == "unlinked":
                # Taken back from the account, or too old.
                TOKEN.unlink(missing_ok=True)
            raise
        keep(new, token["refresh"])
        return new["access_token"]
    return token["access"]


# The events.

def pages(path, token, **options):
    page = None
    while True:
        answer = request(f"{API}/{path}?" + urllib.parse.urlencode({**options, **({"pageToken": page} if page else {})}), token=token)
        yield from answer.get("items", [])
        page = answer.get("nextPageToken")
        if not page:
            return


def moment(when):
    """As the shell takes it: "2026-12-28", or "2026-12-28T16:00" in the time of this computer."""
    if "date" in when:
        return when["date"]
    return datetime.fromisoformat(when["dateTime"].replace("Z", "+00:00")).astimezone().strftime("%Y-%m-%dT%H:%M")


def popups(event, calendar):
    """Minutes before it starts. Google does not tell the usual ones of the events of a whole day: they are on the day, at nine."""
    reminders = event.get("reminders", {})
    if not reminders.get("useDefault"):
        return [r["minutes"] for r in reminders.get("overrides", []) if r["method"] == "popup"]
    usual = [r["minutes"] for r in calendar.get("defaultReminders", []) if r["method"] == "popup"]
    return usual if "dateTime" in event["start"] else [-540] if usual else []


def read_events(calendar, token, start, end):
    path = f"calendars/{urllib.parse.quote(calendar['id'], safe='')}/events"
    for event in pages(path, token, singleEvents="true", maxResults=2500, timeMin=start, timeMax=end):
        if event.get("status") == "cancelled" or "start" not in event or event.get("eventType") == "workingLocation":
            continue
        if any(a.get("self") and a.get("responseStatus") == "declined" for a in event.get("attendees", [])):
            continue
        kind = event.get("eventType", "default")
        yield {
            "id": event["id"], "calendar": calendar["id"], "title": event.get("summary", ""), "place": event.get("location", ""),
            "start": moment(event["start"]), "end": moment(event.get("end", event["start"])), "color": COLORS.get(event.get("colorId"), ""),
            "isBirthday": kind == "birthday" or "#contacts@" in calendar["id"], "reminders": popups(event, calendar),
            "canRemove": calendar.get("accessRole") in ("owner", "writer") and kind == "default" and "recurringEventId" not in event,
            # Those of somebody else are only changed by who organizes them.
            "canEdit": calendar.get("accessRole") in ("owner", "writer") and kind == "default" and not event.get("locked")
                and event.get("organizer", {}).get("self", True), "repeats": "recurringEventId" in event,
            "link": event.get("htmlLink", "")
        }


def sync():
    token = access()
    today = date.today()
    first = datetime(today.year - (today.month <= 3), (today.month - 4) % 12 + 1, 1).astimezone()
    last = first + timedelta(days=500)
    calendars = [c for c in pages("users/me/calendarList", token, maxResults=250) if not c.get("deleted") and c.get("accessRole") != "freeBusyReader"]
    events, seen = [], set()
    for calendar in calendars:
        try:
            found = list(read_events(calendar, token, first.isoformat(), last.isoformat()))
        except Problem as problem:
            # One that fails, such as a subscription that no longer exists, does not leave the others out.
            if str(problem) != "failed":
                raise
            continue
        for event in found:
            # Google has the birthdays of the contacts both in a calendar of their own and in the main one.
            mark = (event["title"], event["start"]) if event["isBirthday"] else (calendar["id"], event["id"])
            if mark not in seen:
                seen.add(mark)
                del event["isBirthday"]
                events.append(event)
    events.sort(key=lambda e: (e["start"], e["title"]))
    save(EVENTS, {
        "from": first.strftime("%Y-%m-%d"), "to": last.strftime("%Y-%m-%d"), "synced": int(time.time()), "events": events,
        "calendars": [{
            "id": c["id"], "name": c.get("summaryOverride") or c.get("summary", ""), "color": c.get("backgroundColor", "#039be5"),
            "isMain": c.get("primary", False), "canWrite": c.get("accessRole") in ("owner", "writer"),
            # As it is in the web of Google, until something else is chosen here.
            "isShown": c.get("selected", False) or c.get("primary", False)
        } for c in calendars]
    })


def times(event):
    """{ date, time, endTime, days }: without a time it takes the whole day, and days are those that it goes on for after the first one.
    What is empty takes away what there was before."""
    day = date.fromisoformat(event["date"])
    days = timedelta(days=event.get("days", 0))
    if event.get("time"):
        start = datetime.fromisoformat(f"{event['date']}T{event['time']}")
        end = (datetime.fromisoformat(f"{event['date']}T{event['endTime']}") if event.get("endTime") else start + timedelta(hours=1)) + days
        if end <= start:
            end += timedelta(days=1)
        zone = zone_name()
        # What repeats needs the name of the zone, for the changes of hour along the year.
        return ({"dateTime": m.astimezone().isoformat(), "date": None, **({"timeZone": zone} if zone else {})} for m in (start, end))
    return ({"date": d.isoformat(), "dateTime": None, "timeZone": None} for d in (day, day + days + timedelta(days=1)))


def address(calendar, event=""):
    return f"{API}/calendars/{urllib.parse.quote(calendar, safe='')}/events" + (f"/{urllib.parse.quote(event, safe='')}" if event else "")


def add(event):
    """{ calendar, title, repeat } and those of times(); repeat is "", "WEEKLY"..."""
    body = {"summary": event["title"], "reminders": {"useDefault": True}}
    body["start"], body["end"] = ({key: value for key, value in when.items() if value} for when in times(event))
    if event.get("repeat"):
        body["recurrence"] = [f"RRULE:FREQ={event['repeat']}"]
    request(address(event["calendar"]), body, access(), as_json=True)


def edit(event):
    """{ calendar, id, title } and those of times(). What is not here, such as the place or the guests, stays as it was."""
    body = {"summary": event["title"]}
    body["start"], body["end"] = times(event)
    request(address(event["calendar"], event["id"]), body, access(), "PATCH", as_json=True)


def zone_name():
    match = re.search(r"zoneinfo/(.+)$", os.path.realpath("/etc/localtime"))
    return os.environ.get("TZ") or (match[1] if match else "")


def remove(calendar, event):
    request(address(calendar, event), token=access(), method="DELETE")


def sync_after():
    """The change is already made: failing to read it back is not a failure of the change."""
    try:
        sync()
    except Problem:
        pass


def unlink():
    try:
        request(REVOKE, {"token": load(TOKEN, "unlinked")["refresh"]})
    except Problem:
        # It can always be taken back from the account; here it is forgotten anyway.
        pass
    TOKEN.unlink(missing_ok=True)
    EVENTS.unlink(missing_ok=True)


def main(command, *rest):
    if command == "key":
        take_key(*rest)
    elif command == "link":
        link()
        sync()
    elif command == "sync":
        sync()
    elif command in ("add", "edit"):
        (add if command == "add" else edit)(json.loads(sys.stdin.readline()))
        sync_after()
    elif command == "remove":
        remove(*rest)
        sync_after()
    elif command in ("unlink", "forget-key"):
        unlink()
        if command == "forget-key":
            KEY.unlink(missing_ok=True)
    elif command != "status":
        sys.exit(__doc__)


if __name__ == "__main__":
    result = {}
    try:
        main(*(sys.argv[1:] or ["help"]))
    except Problem as problem:
        result["error"] = str(problem)
    result.update(hasKey=KEY.exists(), isLinked=TOKEN.exists())
    print(json.dumps(result), flush=True)
