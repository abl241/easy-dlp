"""Turn pasted browser cookies into a Netscape cookies.txt for yt-dlp.

Accepts the two formats cookie-export extensions produce:

* Netscape / cookies.txt text (tab-separated; tabs that were turned into
  spaces by copy/paste are tolerated), and
* JSON arrays as exported by e.g. Cookie-Editor / EditThisCookie.
"""

from __future__ import annotations

import json
import os
from dataclasses import dataclass
from pathlib import Path

NETSCAPE_HEADER = "# Netscape HTTP Cookie File"
_HTTPONLY_PREFIX = "#HttpOnly_"


class CookieParseError(ValueError):
    """Raised when pasted text contains no usable cookies."""


@dataclass(frozen=True)
class Cookie:
    domain: str
    include_subdomains: bool
    path: str
    secure: bool
    expires: int
    name: str
    value: str
    http_only: bool = False

    def to_line(self) -> str:
        domain = (_HTTPONLY_PREFIX + self.domain) if self.http_only else self.domain
        return "\t".join((
            domain,
            "TRUE" if self.include_subdomains else "FALSE",
            self.path or "/",
            "TRUE" if self.secure else "FALSE",
            str(max(0, self.expires)),
            self.name,
            self.value,
        ))


def _flag(text: str) -> bool:
    return text.strip().upper() == "TRUE"


def _parse_netscape(text: str) -> list[Cookie]:
    cookies: list[Cookie] = []
    for raw in text.splitlines():
        line = raw.strip("\r\n").strip()
        if not line:
            continue
        http_only = line.startswith(_HTTPONLY_PREFIX)
        if http_only:
            line = line[len(_HTTPONLY_PREFIX):]
        elif line.startswith("#"):
            continue
        fields = line.split("\t") if "\t" in line else line.split(None, 6)
        if len(fields) == 6:  # empty value
            fields.append("")
        if len(fields) != 7:
            continue
        domain, sub, path, secure, expires, name, value = (f.strip() for f in fields)
        if not domain or not name or "." not in domain:
            continue
        try:
            exp = int(float(expires))
        except ValueError:
            continue
        cookies.append(Cookie(domain, _flag(sub), path, _flag(secure), exp, name, value, http_only))
    return cookies


def _parse_json(text: str) -> list[Cookie]:
    data = json.loads(text)
    if isinstance(data, dict):
        data = data.get("cookies", [])
    if not isinstance(data, list):
        return []
    cookies: list[Cookie] = []
    for item in data:
        if not isinstance(item, dict):
            continue
        domain = str(item.get("domain") or "").strip()
        name = str(item.get("name") or "").strip()
        if not domain or not name:
            continue
        host_only = bool(item.get("hostOnly", not domain.startswith(".")))
        if not host_only and not domain.startswith("."):
            domain = "." + domain
        expires = item.get("expirationDate", item.get("expires", 0)) or 0
        try:
            exp = int(float(expires))
        except (TypeError, ValueError):
            exp = 0
        cookies.append(Cookie(
            domain=domain,
            include_subdomains=not host_only,
            path=str(item.get("path") or "/"),
            secure=bool(item.get("secure", False)),
            expires=exp,
            name=name,
            value=str(item.get("value") or ""),
            http_only=bool(item.get("httpOnly", False)),
        ))
    return cookies


def parse_cookies(text: str) -> list[Cookie]:
    """Parse pasted Netscape or JSON cookies. Raises CookieParseError if none."""
    stripped = text.strip()
    if not stripped:
        raise CookieParseError("Paste your exported cookies first.")
    cookies: list[Cookie] = []
    if stripped[0] in "[{":
        try:
            cookies = _parse_json(stripped)
        except json.JSONDecodeError:
            cookies = []
    if not cookies:
        cookies = _parse_netscape(stripped)
    if not cookies:
        raise CookieParseError(
            "No cookies found. Export them in Netscape (cookies.txt) or JSON "
            "format and paste the whole export."
        )
    return cookies


def has_youtube_cookies(cookies: list[Cookie]) -> bool:
    return any(c.domain.lstrip(".").endswith(("youtube.com", "google.com")) for c in cookies)


def write_cookies_file(cookies: list[Cookie], path: Path) -> Path:
    """Write cookies in Netscape format, readable only by the current user."""
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    body = "\n".join([NETSCAPE_HEADER, "# Created by easy-dlp from pasted cookies.", ""]
                     + [c.to_line() for c in cookies]) + "\n"
    tmp = path.with_name(path.name + ".tmp")
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(body)
    os.replace(tmp, path)
    try:
        os.chmod(path, 0o600)
    except OSError:
        pass
    return path
