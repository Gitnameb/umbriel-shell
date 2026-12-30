#!/usr/bin/env python3
"""Reads and writes Google Calendar for the shell, with a key of the user's own. Prints a JSON object.

Usage: google-calendar.py status        {"hasKey", "isLinked"}
       google-calendar.py key FILE      keeps the key downloaded from Google
       google-calendar.py link          {"url"} to open in the browser, and then waits for the permission. Without a key yet, it takes the
                                        newest one in the downloads folder
       google-calendar.py sync          brings the events to events.json
       google-calendar.py read CALENDAR EVENT           {"event"} with all that can be changed, as details() leaves it
       google-calendar.py add           creates the event that comes as JSON in the standard input, as add() explains
       google-calendar.py edit          changes one, in the same way
       google-calendar.py remove CALENDAR EVENT [SCOPE]
       google-calendar.py unlink        gives the permission back and forgets the events; "forget-key" also the key

Of what repeats, the scope is "one" (that day), "following" (that day and those after it) or "all".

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
from calendar import monthrange
from datetime import date, datetime, time as clock, timedelta, timezone
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from zoneinfo import ZoneInfo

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
COLORS = {"11": "#d50000", "4": "#e67c73", "6": "#f4511e", "5": "#f6bf26", "2": "#33b679", "10": "#0b8043", "7": "#039be5", "9": "#3f51b5",
          "1": "#7986cb", "3": "#8e24aa", "8": "#616161"}
WEEK = ("MO", "TU", "WE", "TH", "FR", "SA", "SU")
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


def is_own_birthday(event):
    """Those that come from a contact, or from the account itself, are changed there."""
    about = event.get("birthdayProperties", {})
    return event.get("eventType") == "birthday" and about.get("type", "birthday") == "birthday" and not about.get("contact")


def plain(text):
    """A description can have format (HTML); without any, it is left alone."""
    if not re.search(r"<\w[^>]*>|&\w+;|&#\d+;", text):
        return text
    text = re.sub(r"(?i)<br\s*/?>|</(p|div|li|ul|ol|h\d)>", "\n", re.sub(r"(?i)<li[^>]*>", "- ", text))
    return html.unescape(re.sub(r"<[^>]*>", "", text)).replace("\xa0", " ").strip()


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
            "canRemove": calendar.get("accessRole") in ("owner", "writer") and (kind == "default" or is_own_birthday(event)),
            # Those of somebody else are only changed by who organizes them.
            "canEdit": calendar.get("accessRole") in ("owner", "writer") and (kind == "default" or is_own_birthday(event)) and not event.get("locked")
                and event.get("organizer", {}).get("self", True), "repeats": "recurringEventId" in event,
            "about": plain(event.get("description", ""))[:400], "meet": event.get("hangoutLink", ""), "link": event.get("htmlLink", "")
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
                events.append(event)
    events.sort(key=lambda e: (e["start"], e["title"]))
    save(EVENTS, {
        "from": first.strftime("%Y-%m-%d"), "to": last.strftime("%Y-%m-%d"), "synced": int(time.time()), "events": events,
        "colors": [{"id": key, "color": color} for key, color in COLORS.items()],
        "calendars": [{
            "id": c["id"], "name": c.get("summaryOverride") or c.get("summary", ""), "color": c.get("backgroundColor", "#039be5"),
            "reminders": [{"minutes": r["minutes"], "method": r["method"]} for r in c.get("defaultReminders", [])],
            "isMain": c.get("primary", False), "canWrite": c.get("accessRole") in ("owner", "writer"),
            # As it is in the web of Google, until something else is chosen here.
            "isShown": c.get("selected", False) or c.get("primary", False)
        } for c in calendars]
    })


# Changing them.

def address(calendar, event="", action="", **options):
    path = f"{API}/calendars/{urllib.parse.quote(calendar, safe='')}/events"
    path += (f"/{urllib.parse.quote(event, safe='')}" if event else "") + (f"/{action}" if action else "")
    return f"{path}?{urllib.parse.urlencode(options)}" if options else path


def zone_name():
    match = re.search(r"zoneinfo/(.+)$", os.path.realpath("/etc/localtime"))
    return os.environ.get("TZ") or (match[1] if match else "")


def zone(name):
    """That of this computer without a name. Google can have one that is not known here."""
    try:
        return ZoneInfo(name) if name else None
    except (ValueError, OSError, KeyError):
        return None


def wall(when, name=""):
    """What a clock tells there: a datetime without its zone, or a date for a whole day."""
    if "date" in when and when["date"]:
        return date.fromisoformat(when["date"])
    return datetime.fromisoformat(when["dateTime"].replace("Z", "+00:00")).astimezone(zone(name)).replace(tzinfo=None, second=0, microsecond=0)


def is_whole(when):
    return not isinstance(when, datetime)


def as_day(when):
    return when if is_whole(when) else when.date()


def told(when, name):
    """As Google takes it. What is empty takes away what there was before."""
    if is_whole(when):
        return {"date": when.isoformat(), "dateTime": None, "timeZone": None}
    # What repeats needs the name of the zone, for the changes of hour along the year.
    name = name or zone_name()
    return {"dateTime": when.replace(tzinfo=zone(name)).astimezone(zone(name)).isoformat(), "date": None, **({"timeZone": name} if name else {})}


def without_empty(body):
    return {key: without_empty(value) if isinstance(value, dict) else value for key, value in body.items() if value is not None}


def parts_of(line):
    return dict(part.split("=", 1) for part in line.partition(":")[2].upper().split(";") if "=" in part)


def line_of(parts):
    return "RRULE:" + ";".join(f"{key}={value}" for key, value in parts.items())


def ordinal(day):
    """Which one of the month: the second Tuesday is 2. There is not always a fifth, so that is the last one: -1."""
    number = (day.day - 1) // 7 + 1
    return -1 if number == 5 else number


def understand(recurrence, start, name):
    """{ every, interval, days, monthly, until, count } for the form, None without repetitions, or { other } if it is of a kind that the form
    does not have. days are "MO"...; monthly is "day", "nth" or "last"."""
    lines = [line for line in recurrence or [] if line.upper().startswith("RRULE")]
    if not lines:
        return None
    parts = parts_of(lines[0])
    known = {"FREQ", "INTERVAL", "UNTIL", "COUNT", "WKST", "BYDAY", "BYMONTHDAY", "BYMONTH"}
    every, days, day = parts.get("FREQ", ""), parts.get("BYDAY", ""), as_day(start)
    rule = {"every": every, "interval": int(parts.get("INTERVAL", 1)), "days": [], "monthly": "day", "until": "", "count": int(parts.get("COUNT", 0))}
    fits = len(lines) == 1 and set(parts) <= known and every in ("DAILY", "WEEKLY", "MONTHLY", "YEARLY")
    fits = fits and parts.get("BYMONTHDAY", str(day.day)) == str(day.day) and parts.get("BYMONTH", str(day.month)) == str(day.month)
    if every == "WEEKLY":
        rule["days"] = [d for d in WEEK if d in days.split(",")] if days else [WEEK[day.weekday()]]
        fits = fits and (not days or set(days.split(",")) <= set(WEEK))
    elif every == "MONTHLY" and days:
        match = re.fullmatch(r"(-?\d)(\w\w)", days)
        fits = fits and bool(match) and match[2] == WEEK[day.weekday()] and int(match[1]) in (ordinal(day), -1)
        rule["monthly"] = "last" if match and match[1] == "-1" else "nth"
    elif days:
        fits = False
    if "UNTIL" in parts:
        rule["until"] = limit_day(parts["UNTIL"], name)
    return rule if fits else {"other": True}


def limit_day(text, name):
    if len(text) == 8:
        return f"{text[:4]}-{text[4:6]}-{text[6:]}"
    limit = datetime.strptime(text[:15], "%Y%m%dT%H%M%S").replace(tzinfo=timezone.utc)
    return limit.astimezone(zone(name)).date().isoformat()


def fits_day(rule, day):
    if rule["every"] == "WEEKLY" and rule["days"]:
        return WEEK[day.weekday()] in rule["days"]
    return True


def to_first(rule, start, end):
    """The first time is one of its days: starting on a Wednesday something of the Mondays, it is from the next Monday."""
    if rule and "other" not in rule:
        for _ in range(7):
            if fits_day(rule, as_day(start)):
                break
            start, end = start + timedelta(days=1), end + timedelta(days=1)
    return start, end


def explain(rule, start, name):
    """The other way around: the line for Google."""
    parts, day = {"FREQ": rule["every"]}, as_day(start)
    if rule["interval"] > 1:
        parts["INTERVAL"] = rule["interval"]
    if rule["every"] == "WEEKLY":
        parts["BYDAY"] = ",".join(d for d in WEEK if d in rule["days"]) or WEEK[day.weekday()]
    elif rule["every"] == "MONTHLY" and rule["monthly"] != "day":
        parts["BYDAY"] = f"{-1 if rule['monthly'] == 'last' and day.day + 7 > monthrange(day.year, day.month)[1] else ordinal(day)}{WEEK[day.weekday()]}"
    if rule.get("until"):
        parts["UNTIL"] = limit(datetime.combine(date.fromisoformat(rule["until"]), clock(23, 59, 59)) if not is_whole(start) else date.fromisoformat(rule["until"]), name)
    elif rule.get("count"):
        parts["COUNT"] = rule["count"]
    return line_of(parts)


def limit(when, name):
    if is_whole(when):
        return when.strftime("%Y%m%d")
    return when.replace(tzinfo=zone(name or zone_name())).astimezone(timezone.utc).strftime("%Y%m%dT%H%M%SZ")


def fetch(calendar, event, token):
    return request(address(calendar, event), token=token)


def details(calendar, event):
    """Of an event, or of one of the days of what repeats: what the form can change."""
    token = access()
    this = fetch(calendar, event, token)
    whole = fetch(calendar, this["recurringEventId"], token) if "recurringEventId" in this else this
    own = zone_name()
    name = this["start"].get("timeZone", "")
    # Only if it is another one, and known.
    name = name if name != own and zone(name) else ""
    start, end = wall(this["start"], name), wall(this["end"], name)
    reminders, text = this.get("reminders", {}), this.get("description", "")
    first = whole["start"]
    return {
        "id": event, "calendar": calendar, "title": this.get("summary", ""), "place": this.get("location", ""),
        "description": plain(text), "hasFormat": plain(text) != text,
        # The last day of what takes whole days, and not the one after it.
        "start": as_day(start).isoformat(), "end": (max(start, end - timedelta(days=1)) if is_whole(end) else end.date()).isoformat(),
        "time": "" if is_whole(start) else start.strftime("%H:%M"), "endTime": "" if is_whole(end) else end.strftime("%H:%M"),
        "zone": name, "color": this.get("colorId", ""), "isBusy": this.get("transparency") != "transparent",
        "privacy": {"public": "public", "private": "private", "confidential": "private"}.get(this.get("visibility"), "default"),
        "reminders": None if reminders.get("useDefault") else [{"minutes": r["minutes"], "method": r["method"]} for r in reminders.get("overrides", [])],
        "hasMeet": "conferenceData" in this or "hangoutLink" in this, "isBirthday": this.get("eventType") == "birthday",
        "rule": understand(whole.get("recurrence"), wall(first, name), name), "isSeries": whole is not this,
        # Then those that follow are all of them.
        "isFirst": whole is this or wall(this.get("originalStartTime", this["start"]), name) == wall(first, name)
    }


def body_of(changes):
    """What Google calls each thing. Not the times nor the repetitions."""
    body = {}
    for key, name in (("title", "summary"), ("place", "location")):
        if key in changes:
            body[name] = changes[key]
    if "description" in changes:
        text = changes["description"]
        # For Google it can have format, and this would be taken as such.
        body["description"] = html.escape(text, quote=False).replace("\n", "<br>") if re.search(r"[<&]", text) else text
    if "color" in changes:
        body["colorId"] = changes["color"] or None
    if "isBusy" in changes:
        body["transparency"] = "opaque" if changes["isBusy"] else "transparent"
    if "privacy" in changes:
        body["visibility"] = changes["privacy"]
    if "reminders" in changes:
        own = changes["reminders"]
        body["reminders"] = {"useDefault": True, "overrides": None} if own is None else {"useDefault": False, "overrides": own}
    if "hasMeet" in changes:
        body["conferenceData"] = new_meet() if changes["hasMeet"] else None
    return body


def new_meet():
    return {"createRequest": {"requestId": secrets.token_hex(12), "conferenceSolutionKey": {"type": "hangoutsMeet"}}}


def options_of(body):
    return {"conferenceDataVersion": 1} if "conferenceData" in body else {}


def moments(times):
    """{ start, end, time, endTime, zone }: days, and hours unless it takes them whole; the last day counts."""
    first, last = date.fromisoformat(times["start"]), date.fromisoformat(times["end"])
    if not times["time"]:
        return first, max(first, last) + timedelta(days=1)
    start = datetime.combine(first, clock.fromisoformat(times["time"]))
    end = datetime.combine(last, clock.fromisoformat(times["endTime"]))
    return start, max(start, end)


def insert(calendar, body, token):
    body = without_empty(body)
    return request(address(calendar, **options_of(body)), body, token, as_json=True)


def patch(calendar, event, body, token):
    if body:
        request(address(calendar, event, **options_of(body)), body, token, "PATCH", as_json=True)


def add(event):
    """{ calendar, changes }: title, place, description, color, isBusy, privacy, reminders (null for those of the calendar), hasMeet, the times
    as in moments(), rule as in understand(), and isBirthday."""
    changes = event["changes"]
    body = {"reminders": {"useDefault": True}, **body_of(changes)}
    times, rule = changes["times"], changes.get("rule")
    start, end = moments(times)
    if changes.get("isBirthday"):
        # All that Google lets one have.
        body = {key: value for key, value in body.items() if key in ("summary", "colorId", "reminders")}
        leap = ";BYMONTH=2;BYMONTHDAY=-1" if (start.month, start.day) == (2, 29) else ""
        body.update(eventType="birthday", transparency="transparent", visibility="private", recurrence=[f"RRULE:FREQ=YEARLY{leap}"])
    elif rule:
        start, end = to_first(rule, start, end)
        body["recurrence"] = [explain(rule, start, times["zone"])]
    body["start"], body["end"] = told(start, times["zone"]), told(end, times["zone"])
    insert(event["calendar"], body, access())


def edit(event):
    """{ calendar, id, scope, changes }, only with what changes, as in add(); calendar in the changes takes it to another one. What is not there,
    such as the guests, stays as it was. The times always come along with the rule."""
    calendar, changes, token = event["calendar"], dict(event["changes"]), access()
    target = changes.pop("calendar", calendar)
    this = fetch(calendar, event["id"], token)
    if "recurringEventId" in this and event["scope"] == "one":
        body = body_of(changes)
        if "times" in changes:
            start, end = moments(changes["times"])
            body["start"], body["end"] = told(start, changes["times"]["zone"]), told(end, changes["times"]["zone"])
        patch(calendar, event["id"], body, token)
        return
    if "recurringEventId" not in this:
        body = body_of(changes)
        if "times" in changes:
            times, rule = changes["times"], changes.get("rule")
            start, end = moments(times)
            if rule and "other" not in rule:
                start, end = to_first(rule, start, end)
                body["recurrence"] = [explain(rule, start, times["zone"])]
            body["start"], body["end"] = told(start, times["zone"]), told(end, times["zone"])
        patch(calendar, event["id"], body, token)
        carry(calendar, event["id"], target, token)
        return
    series = fetch(calendar, this["recurringEventId"], token)
    if event["scope"] == "following" and not is_first(this, series):
        split(calendar, target, this, series, changes, token)
        return
    body = body_of(changes)
    if "times" in changes:
        body.update(moved(this, series, changes, series["start"], None))
    patch(calendar, series["id"], body, token)
    carry(calendar, series["id"], target, token)


def carry(calendar, event, target, token):
    if target != calendar:
        request(address(calendar, event, "move", destination=target), {}, token, "POST", as_json=True)


def is_first(this, series):
    original = this.get("originalStartTime", this["start"])
    return wall(original) == wall(series["start"])


def moved(this, series, changes, base, count):
    """The start, the end and the repetitions of what repeats, when one of its days is changed: the same number of days and at the same hour.
    base is where it starts now; count, how many times are left, if they are counted."""
    times = changes["times"]
    name = times["zone"]
    new_start, new_end = moments(times)
    old = as_day(wall(this["start"], name))
    shift = as_day(new_start) - old
    first = as_day(wall(base, name))
    if "rule" in changes and changes["rule"] is None:
        # No more repetitions: the one that stays is the one in the form.
        return {"start": told(new_start, name), "end": told(new_end, name), "recurrence": None}
    start = first + shift
    start = start if is_whole(new_start) else datetime.combine(start, new_start.time())
    end = start + (new_end - new_start)
    before = understand(series.get("recurrence"), wall(series["start"], name), name)
    rule = dict(changes.get("rule", before))
    lines = list(series.get("recurrence", []))
    if "other" not in rule:
        if "rule" not in changes and rule["every"] == "WEEKLY":
            rule["days"] = [WEEK[(WEEK.index(d) + shift.days) % 7] for d in rule["days"]]
        if count is not None and rule["count"] and rule["count"] == (before or {}).get("count"):
            rule["count"] = count
        start, end = to_first(rule, start, end)
        if rule["every"] == "MONTHLY" and rule["monthly"] != "day":
            day = as_day(new_start)
            if day.day + 7 <= monthrange(day.year, day.month)[1]:
                rule["monthly"] = "nth"
            start, end = to_same_weekday(rule, day, start, end)
        line = explain(rule, start, name)
        lines = [line, *(other for other in lines if not other.upper().startswith("RRULE"))]
    elif count is not None:
        lines = [trimmed(other, count=count) for other in lines]
    return {"start": told(start, name), "end": told(end, name), "recurrence": lines}


def to_same_weekday(rule, model, start, end):
    """The second Tuesday of another month is not on the same day."""
    wanted = -1 if rule["monthly"] == "last" else ordinal(model)
    first = as_day(start).replace(day=1)
    days = [first + timedelta(days=n) for n in range(monthrange(first.year, first.month)[1])]
    days = [d for d in days if d.weekday() == model.weekday()]
    shift = days[-1 if wanted == -1 else wanted - 1] - as_day(start)
    return start + shift, end + shift


def trimmed(line, until=None, count=None):
    if not line.upper().startswith("RRULE"):
        return line
    parts = parts_of(line)
    if until is not None:
        parts.pop("COUNT", None)
        parts["UNTIL"] = until
    elif "COUNT" in parts:
        parts["COUNT"] = count
    return line_of(parts)


def cut(this, series):
    """The repetitions of before one of its days."""
    original = this.get("originalStartTime", this["start"])
    if original.get("date"):
        until = limit(wall(original) - timedelta(days=1), "")
    else:
        start = datetime.fromisoformat(original["dateTime"].replace("Z", "+00:00"))
        until = (start - timedelta(seconds=1)).astimezone(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    return [trimmed(line, until=until) for line in series["recurrence"]]


def split(calendar, target, this, series, changes, token):
    """Google has no way to change a day and those after it: what repeats ends before that day, and another one starts there."""
    original = this.get("originalStartTime", this["start"])
    left = None
    if any("COUNT" in parts_of(line) for line in series["recurrence"] if line.upper().startswith("RRULE")):
        before = 0
        path = f"calendars/{urllib.parse.quote(calendar, safe='')}/events/{urllib.parse.quote(series['id'], safe='')}/instances"
        # Those that were deleted or moved count too.
        for other in pages(path, token, showDeleted="true", maxResults=2500):
            when = other.get("originalStartTime", other.get("start"))
            before += bool(when) and wall(when) < wall(original)
        total = next(int(parts_of(line)["COUNT"]) for line in series["recurrence"] if "COUNT" in parts_of(line))
        left = max(1, total - before)
    kept = ("summary", "location", "description", "colorId", "transparency", "visibility", "reminders", "attendees", "guestsCanModify",
            "guestsCanInviteOthers", "guestsCanSeeOtherGuests", "extendedProperties", "source")
    body = {key: series[key] for key in kept if key in series}
    # Not the same meeting, as Google asks.
    if "conferenceData" in series:
        body["conferenceData"] = new_meet()
    body.update(body_of(changes))
    if "times" not in changes:
        # As they were, on the day that it had before being moved, if it was.
        name = series["start"].get("timeZone", "")
        length = wall(series["end"], name) - wall(series["start"], name)
        start = wall(original, name)
        end = start + length
        changes = {"times": {
            "start": as_day(start).isoformat(), "end": (end - timedelta(days=1) if is_whole(end) else end.date()).isoformat(),
            "time": "" if is_whole(start) else start.strftime("%H:%M"), "endTime": "" if is_whole(end) else end.strftime("%H:%M"), "zone": name
        }}
        this = {**this, "start": original}
    body.update(moved(this, series, changes, original, left))
    new = insert(target, body, token)
    try:
        patch(calendar, series["id"], {"recurrence": cut(this, series)}, token)
    except Problem:
        # Better as it was than twice.
        try:
            request(address(target, new["id"]), token=token, method="DELETE")
        except (Problem, KeyError):
            pass
        raise


def remove(calendar, event, scope="one"):
    token = access()
    if scope != "one":
        this = fetch(calendar, event, token)
        if "recurringEventId" in this:
            series = fetch(calendar, this["recurringEventId"], token)
            if scope == "following" and not is_first(this, series):
                patch(calendar, series["id"], {"recurrence": cut(this, series)}, token)
                return
            event = series["id"]
    request(address(calendar, event), token=token, method="DELETE")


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
    elif command == "read":
        return {"event": details(*rest)}
    elif command in ("unlink", "forget-key"):
        unlink()
        if command == "forget-key":
            KEY.unlink(missing_ok=True)
    elif command != "status":
        sys.exit(__doc__)
    return {}


if __name__ == "__main__":
    result = {}
    try:
        result = main(*(sys.argv[1:] or ["help"]))
    except Problem as problem:
        result["error"] = str(problem)
    result.update(hasKey=KEY.exists(), isLinked=TOKEN.exists())
    print(json.dumps(result), flush=True)
