#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PYTHONDONTWRITEBYTECODE=1

python3 - <<'PY'
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit

class Page(HTMLParser):
    def __init__(self, path):
        super().__init__()
        self.tags = set()
        self.path = path

    def handle_starttag(self, tag, attrs):
        self.tags.add(tag)
        for key, value in attrs:
            if key not in {"href", "src"} or not value:
                continue
            url = urlsplit(value)
            if url.scheme or url.netloc or not url.path:
                continue
            target = Path(unquote(url.path).lstrip("/")).resolve()
            if target.is_dir():
                target /= "index.html"
            if not target.is_relative_to(Path.cwd()) or not target.is_file():
                raise SystemExit(f"{self.path}: broken local link {value!r}")

for name in ("index.html", "privacy.html"):
    page = Page(name)
    page.feed(Path(name).read_text(encoding="utf-8"))
    page.close()
    missing = {"html", "title", "body"} - page.tags
    if missing:
        raise SystemExit(f"{name}: missing elements {sorted(missing)}")
PY
