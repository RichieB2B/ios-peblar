# Add App Store link to peblarcontrol.com — design

Date: 2026-12-14
Status: approved by Richard in conversation ("Make it so")

## Intent

EV Charge-R is approved and live on the App Store
(https://apps.apple.com/app/ev-charge-r/id6761141634 — free, iOS 17+,
Mount Knowledge B.V.). The landing site at peblarcontrol.com has no App Store
link anywhere. Add one so visitors can install the app.

## Goals

- Prominent "Download on the App Store" CTA in the hero (primary action now
  that the app is live).
- Announce the approval: hero badge becomes "Now on the App Store".
- App Store link in the footer.

## Non-goals

- No changes to `support/` or `privacy/` pages.
- No Open Graph / social meta tags.
- No new binary assets (no Apple badge PNG/SVG file).
- No deploy automation work (deployment method still unknown; out of scope).

## Constraints

- Single static HTML file (`peblarcontrol.com/index.html`), inline CSS/SVG,
  no build step.
- Must match the existing design: orange branding tokens, `.btn`/`.btn-primary`
  styles, dark mode via CSS variables.
- Repo-only change → no build-number bump (AGENTS.md rule applies to app
  targets only).
- App Store URL is country-less (`https://apps.apple.com/app/ev-charge-r/id6761141634`):
  Apple redirects each visitor to their own storefront, so the listing shows in
  the visitor's language (the `/nl` page is titled "EV Lader"). Richard's
  decision, 2026-12-14, after the first commit.

## Approaches considered

1. **Official Apple "Download on the App Store" badge image** — canonical, but
   a black/white rectangle that clashes with the orange branding, needs a new
   asset, and handles dark mode poorly. Rejected.
2. **Styled button matching the site** — `.btn.btn-primary` with an inline
   Apple-logo SVG and "Download on the App Store" text. Consistent with the
   page, dark-mode friendly, no new asset. **Chosen.**

## The change (index.html only)

1. **Hero badge**: text "Native iOS App" → "Now on the App Store"; lightning
   bolt SVG → Apple logo SVG (same `--orange` color).
2. **Hero actions**: new primary button "Download on the App Store" (Apple logo
   SVG, href = App Store URL) first; "Explore Features" demoted to
   `.btn-secondary` (no icon change needed — it keeps its chevron); "View
   Source" unchanged.
3. **Hero note**: "Requires iOS 17 · Works on your local Wi-Fi network" →
   "Free — Requires iOS 17 · Works on your local Wi-Fi network".
4. **Footer**: add "App Store" link (same URL) to the link row, before GitHub.

## Left to the builder

- Exact Apple-logo SVG path (inline, ~24px viewBox).
- Verification: render the page locally and eyeball light/dark + mobile widths.