# Redacting the AuthToken on `screenshot-1.png`

Use **ImageMagick** (`/opt/homebrew/bin/magick`) to replace the hex token on the marketing dashboard screenshot without re-exporting the simulator.

## Target file

- `peblarcontrol.com/screenshot-1.png` (typically **1290×2796**)

## Technique

1. **Sample colors** from the PNG (adjust coordinates if resolution changes):

   ```bash
   magick screenshot-1.png -format "bg %[pixel:p{380,962}]\n" info:
   magick screenshot-1.png -format "text %[pixel:p{520,965}]\n" info:
   ```

   Last used values:
   - Background (card): `srgb(94.7265%,94.7265%,96.4843%)`
   - Token text grey: `srgb(62.8412%,62.8412%,64.9897%)`

2. **Erase** the AuthToken line with a rectangle, then **annotate** the replacement string (keep the same length/style as desired).

3. **Font:** `/System/Library/Fonts/Supplemental/Arial.ttf` — close enough to small iOS caption text for a static shot.

## Parameters that looked correct (last pass)

| Step | Value |
|------|--------|
| Erase | `(100, 931)` → `(724, 997)` |
| Font | Arial **40pt** |
| Position | `+95+993` |
| Example token | `D4E8A12F9036BC` |

## Example command

```bash
SRC=peblarcontrol.com/screenshot-1.png
magick "$SRC" \
  -fill 'srgb(94.7265%,94.7265%,96.4843%)' \
  -draw "rectangle 100,931 724,997" \
  -fill 'srgb(62.8412%,62.8412%,64.9897%)' \
  -font "/System/Library/Fonts/Supplemental/Arial.ttf" \
  -pointsize 40 \
  -annotate +95+993 'AuthToken: YOUR_PLACEHOLDER_HEX' \
  out.png && mv out.png "$SRC"
```

## Notes

- If the screenshot resolution or layout changes, re-measure the AuthToken line (crop strips with `magick … -crop WxH+X+Y`) and adjust rectangle + annotate offsets.
- Re-sample colors after heavy edits so the fill matches the card.
