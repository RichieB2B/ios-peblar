#!/usr/bin/env bash
# Regression checks for the peblarcontrol.com landing page.
# Run from anywhere:  scripts/check-website.sh    (exit 0 = all pass)
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PAGE="$ROOT/peblarcontrol.com/index.html"
URL="https://apps.apple.com/app/ev-charge-r/id6761141634"
fail=0

check() { # check <description> <expected> <actual>
  if [ "$2" -eq "$3" ]; then
    echo "ok    $1"
  else
    echo "FAIL  $1 — expected $2, got $3"
    fail=1
  fi
}

cnt() { grep -c -F -e "$1" "$PAGE"; }

check "App Store URL appears in hero + footer"   2 "$(cnt "$URL")"
check "hero badge says 'Now on the App Store'"   1 "$(cnt 'Now on the App Store')"
check "old 'Native iOS App' badge is gone"       0 "$(cnt 'Native iOS App')"
check "App Store CTA is the hero primary button" 1 "$(cnt "href=\"$URL\" class=\"btn btn-primary\"")"
check "'Download on the App Store' CTA exists"   1 "$(cnt 'Download on the App Store')"
check "hero note starts with 'Free —'"           1 "$(cnt 'Free — Requires iOS 17')"
check "Explore Features demoted to secondary"    1 "$(cnt 'href="#features" class="btn btn-secondary"')"
check "no stroke:white icons remain"             0 "$(cnt 'style="stroke:white"')"
check "apple icons inherit color"                2 "$(cnt 'fill="currentColor"')"
check "footer links to App Store"                1 "$(cnt "href=\"$URL\">App Store</a>")"

# Favicon on every page (was a 404 before).
for p in index.html support/index.html privacy/index.html; do
  if grep -q -E 'rel="icon".*AppIcon\.png' "$ROOT/peblarcontrol.com/$p"; then
    echo "ok    favicon on $p"
  else
    echo "FAIL  favicon on $p"
    fail=1
  fi
done

# Primary-button contrast: white-ish text on --orange-btn / --orange-btn-dk must
# reach WCAG AA (4.5:1). The old --orange (#F3920B) measured 2.35:1.
if python3 - "$PAGE" <<'PY'
import re, sys

css = open(sys.argv[1], encoding="utf-8").read()

def lum(h):
    h = h.lstrip("#")
    ch = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255
        ch.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return 0.2126 * ch[0] + 0.7152 * ch[1] + 0.0722 * ch[2]

def ratio(a, b):
    la, lb = lum(a), lum(b)
    if la < lb:
        la, lb = lb, la
    return (la + 0.05) / (lb + 0.05)

def token(name):
    m = re.search(re.escape(name) + r":\s*(#[0-9A-Fa-f]{6})", css)
    return m.group(1) if m else None

def to_hex(word):
    word = word.strip()
    return "#FFFFFF" if word.lower() in ("white", "#fff") else word

bad = []
fg_m = re.search(r"\.btn-primary\s*\{[^}]*?color:\s*([^;]+);", css)
fg = to_hex(fg_m.group(1)) if fg_m else None
bg = token("--orange-btn")
hover = token("--orange-btn-dk")
if fg is None or bg is None:
    bad.append("missing .btn-primary color or --orange-btn token")
else:
    for name, b in (("--orange-btn", bg), ("--orange-btn-dk", hover)):
        if b is None:
            bad.append(f"missing {name} token")
        elif ratio(fg, b) < 4.5:
            bad.append(f"{name} vs text {ratio(fg, b):.2f}:1 < 4.5:1")
if bad:
    print("; ".join(bad))
sys.exit(1 if bad else 0)
PY
then
  echo "ok    primary button contrast >= 4.5:1"
else
  echo "FAIL  primary button contrast >= 4.5:1"
  fail=1
fi

# Tag-balance sanity (system tidy is HTML4-era and useless here).
if python3 - "$PAGE" <<'PY'
import sys
from html.parser import HTMLParser

VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input",
        "link", "meta", "param", "source", "track", "wbr"}

class Bal(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.stack, self.errors = [], []

    def handle_starttag(self, tag, attrs):
        if tag not in VOID:
            self.stack.append((tag, self.getpos()))

    def handle_endtag(self, tag):
        if tag in VOID:
            return
        if self.stack and self.stack[-1][0] == tag:
            self.stack.pop()
        else:
            self.errors.append(f"unexpected </{tag}> at {self.getpos()}")

p = Bal()
p.feed(open(sys.argv[1], encoding="utf-8").read())
p.close()
for tag, pos in p.stack:
    p.errors.append(f"unclosed <{tag}> opened at {pos}")
for e in p.errors:
    print(e)
sys.exit(1 if p.errors else 0)
PY
then
  echo "ok    tags balanced"
else
  echo "FAIL  tags balanced"
  fail=1
fi

exit $fail