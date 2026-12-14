# Add App Store link to peblarcontrol.com — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the live App Store link to the peblarcontrol.com landing page: hero badge announcement, primary "Download on the App Store" CTA, "Free" note, and a footer link.

**Architecture:** One static HTML page edited in place (no build step). A new bash regression script pins the page's copy and structure so future edits can't silently drop the links.

**Tech Stack:** HTML + inline CSS/SVG (existing design tokens); bash + grep check script; python3 `html.parser` for tag balance.

**Spec:** `Docs/superpowers/specs/2026-12-14-app-store-link-design.md`

## Global Constraints

- Touch only `peblarcontrol.com/index.html`, the new `scripts/check-website.sh`, and `Docs/superpowers/` docs.
- App Store URL, exactly: `https://apps.apple.com/nl/app/ev-charge-r/id6761141634`
- No new binary assets. New icons are inline SVG with `fill="currentColor"` (dark-mode safe, inherits text color).
- No build-number bump — repo-only change (AGENTS.md rule applies to app targets).
- Commit style: imperative subject, no prefix (e.g. `Add App Store link to peblarcontrol.com landing page`).
- System `tidy` is HTML4-era (rejects `<nav>`/`<section>`/`<svg>`) — do not use it as a gate.

## Review Focus

- The "Explore Features" chevron carries `style="stroke:white"` (white-on-orange). Once demoted to `.btn-secondary` (light ink on light background) white would be invisible → must drop the inline style so `.icon`'s `stroke: currentColor` applies. Pinned by check "no stroke:white icons remain".
- Both new Apple-logo SVGs must use `fill="currentColor"`, never a hard-coded fill, so they follow button/badge color in dark mode. Pinned by check "apple icons inherit color".
- Exactly one primary button in the hero, and it must be the App Store anchor. Pinned by combined href+class grep.
- Hero note keeps the existing `·` separator style and gains the `Free —` prefix. Pinned by exact-string check.
- Footer keeps its `·` separator chain with the new link inserted before GitHub. Pinned by exact-line check.
- HTML tag balance must not regress. Pinned by the python balance check inside the script.

---

### Task 1: Website check script + App Store links in index.html

**Files:**
- Create: `scripts/check-website.sh` (executable)
- Modify: `peblarcontrol.com/index.html` — hero badge (~line 421), hero actions (~line 429), hero note (~line 441), footer links (~line 848)

**Interfaces:**
- Consumes: nothing (first task).
- Produces: `scripts/check-website.sh` — exit 0 when all checks pass; the regression gate for all future peblarcontrol.com edits.

- [ ] **Step 1: Write the failing test** — create `scripts/check-website.sh`, `chmod +x`:

```bash
#!/usr/bin/env bash
# Regression checks for the peblarcontrol.com landing page.
# Run from anywhere:  scripts/check-website.sh    (exit 0 = all pass)
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PAGE="$ROOT/peblarcontrol.com/index.html"
URL="https://apps.apple.com/nl/app/ev-charge-r/id6761141634"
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
```

- [ ] **Step 2: Run the check and watch it fail**

Run: `scripts/check-website.sh`
Expected: 10 content `FAIL` lines (the page has no App Store URL yet; `Native iOS App` and `style="stroke:white"` still present), `ok tags balanced` (baseline structure is sound), exit 1.

- [ ] **Step 3: Hero badge** — in `peblarcontrol.com/index.html`, replace:

```html
    <div class="hero-badge">
      <!-- lightning bolt -->
      <svg viewBox="0 0 24 24" class="icon"><polyline points="13 2 3 14 12 14 11 22 21 10 12 10 13 2"/></svg>
      Native iOS App
    </div>
```

with:

```html
    <div class="hero-badge">
      <!-- apple logo -->
      <svg viewBox="0 0 24 24" fill="currentColor"><path d="M12.152 6.896c-.948 0-2.415-1.078-3.96-1.04-2.04.027-3.91 1.183-4.961 3.014-2.117 3.675-.546 9.103 1.519 12.09 1.013 1.454 2.208 3.09 3.792 3.039 1.52-.065 2.09-.987 3.935-.987 1.831 0 2.35.987 3.96.948 1.637-.026 2.676-1.48 3.676-2.948 1.156-1.688 1.636-3.325 1.662-3.415-.039-.013-3.182-1.221-3.22-4.857-.026-3.04 2.48-4.494 2.597-4.559-1.429-2.09-3.623-2.324-4.39-2.376-2-.156-3.675 1.09-4.61 1.09zM15.53 3.83c.843-1.012 1.4-2.427 1.245-3.83-1.207.052-2.662.805-3.532 1.818-.78.896-1.454 2.338-1.273 3.714 1.338.104 2.715-.688 3.559-1.701z"/></svg>
      Now on the App Store
    </div>
```

- [ ] **Step 4: Hero actions** — replace the whole `.hero-actions` div (`<a href="#features" class="btn btn-primary">` … through the View Source anchor's `</a>`) with:

```html
    <div class="hero-actions">
      <a href="https://apps.apple.com/nl/app/ev-charge-r/id6761141634" class="btn btn-primary">
        <!-- apple logo -->
        <svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor"><path d="M12.152 6.896c-.948 0-2.415-1.078-3.96-1.04-2.04.027-3.91 1.183-4.961 3.014-2.117 3.675-.546 9.103 1.519 12.09 1.013 1.454 2.208 3.09 3.792 3.039 1.52-.065 2.09-.987 3.935-.987 1.831 0 2.35.987 3.96.948 1.637-.026 2.676-1.48 3.676-2.948 1.156-1.688 1.636-3.325 1.662-3.415-.039-.013-3.182-1.221-3.22-4.857-.026-3.04 2.48-4.494 2.597-4.559-1.429-2.09-3.623-2.324-4.39-2.376-2-.156-3.675 1.09-4.61 1.09zM15.53 3.83c.843-1.012 1.4-2.427 1.245-3.83-1.207.052-2.662.805-3.532 1.818-.78.896-1.454 2.338-1.273 3.714 1.338.104 2.715-.688 3.559-1.701z"/></svg>
        Download on the App Store
      </a>
      <a href="#features" class="btn btn-secondary">
        <!-- chevron down -->
        <svg width="16" height="16" viewBox="0 0 24 24" class="icon"><path d="M6 9l6 6 6-6"/></svg>
        Explore Features
      </a>
      <a href="https://github.com/RichieB2B/ios-peblar" class="btn btn-secondary">
        <!-- code -->
        <svg width="16" height="16" viewBox="0 0 24 24" class="icon"><polyline points="16 18 22 12 16 6"/><polyline points="8 6 2 12 8 18"/></svg>
        View Source
      </a>
    </div>
```

Note: the chevron loses `style="stroke:white"` — `.icon` already sets `stroke: currentColor`, which is correct on the secondary background.

- [ ] **Step 5: Hero note** — replace:

```html
    <p class="hero-note">Requires iOS 17 · Works on your local Wi-Fi network</p>
```

with:

```html
    <p class="hero-note">Free — Requires iOS 17 · Works on your local Wi-Fi network</p>
```

- [ ] **Step 6: Footer** — in the footer link paragraph, insert the App Store link between Support and GitHub:

```html
      <a href="support/">Support</a> ·
      <a href="https://apps.apple.com/nl/app/ev-charge-r/id6761141634">App Store</a> ·
      <a href="https://github.com/RichieB2B/ios-peblar">GitHub</a> ·
```

- [ ] **Step 7: Run the check — all green**

Run: `scripts/check-website.sh`
Expected: 11 `ok` lines, exit 0.

- [ ] **Step 8: Visual check**

Run: `python3 -m http.server 8080 -d peblarcontrol.com` (background), open http://localhost:8080
Verify: badge reads "Now on the App Store" with an orange Apple logo; three hero buttons render (App Store orange/primary first); the Explore Features chevron is visible (not white-on-white); note starts with "Free —"; footer has the App Store link. Check dark mode (OS appearance) and a narrow (~390px) viewport — buttons wrap via existing `flex-wrap`. Stop the server afterwards.

- [ ] **Step 9: Commit** — two commits, matching repo convention (docs first):

```bash
git add Docs/superpowers/specs/2026-12-14-app-store-link-design.md \
        Docs/superpowers/plans/2026-12-14-app-store-link.md
git commit -m "Add App Store link design and implementation plan"

git add peblarcontrol.com/index.html scripts/check-website.sh
git commit -m "Add App Store link to peblarcontrol.com landing page"
```