# Design match: details

The reasons and examples behind each step of the `keelcode-design-match` quick card. Read only the part you need.

## Rights: what may be copied

| Source | Do |
| --- | --- |
| The user's own design, Figma file, mockup or site | Match it as closely as possible |
| A client's or employer's design the user works on | Match it |
| A template or UI kit whose licence allows reuse | Match it, and keep the licence notice |
| Another company's website, app or brand | Rebuild the structure (grid, spacing, component types) with the user's own content and branding. Never copy logos, product photos, illustrations, icons sets or text. Tell the user in one line. |

If you can't tell which row applies, ask once.

## Getting exact values

- **Colours from an image:** sample the pixel instead of guessing:
  `python3 -c "from PIL import Image; im=Image.open('design.png').convert('RGB'); print('#%02x%02x%02x' % im.getpixel((X, Y)))"`
  Sample the middle of a flat area, not an edge.
- **Sizes and spacing:** measure in the image (pixel coordinates of edges). With Figma variables or a design-system file, use those names and values.
- **Fonts:** identify the family. If it isn't available to the project, pick the closest available one, and report it as a known difference.
- **Images and icons:** use the originals the user provides. Otherwise use clearly marked placeholders of the same size, and report them.

## Making screenshots comparable

Differences that aren't design differences hide the real ones. Before each screenshot:

- Same viewport width as the design. The height is the full page.
- Same content: the same text, the same number of list items, fixed dates and names instead of live data.
- Fonts loaded and animations finished. `keelcode shot` waits 500 ms; turn off animations and transitions in a test style if needed.
- No hover states, focus rings or blinking carets, unless the design shows them.
- For several breakpoints (mobile, tablet, desktop), compare each width against its own design frame.

## Reading the result

`keelcode design-diff` prints:

- **Match %**: pixels within the colour tolerance (default 24 of 255, which absorbs anti-aliasing and colour-profile noise, not real colour mistakes).
- **Size differs**: always fix this first. A page that is 40 px taller shifts everything below it, and every lower region then shows as different.
- **Regions**: the grid cells with the most differences, as pixel ranges. Open the side-by-side image (design | build | diff) and fix those areas first.
- **RESULT: PASS** only when the match reaches the threshold and the sizes are equal.

Typical causes, in order: wrong page height → wrong spacing (margins, gaps, line-height) → wrong font or size → wrong colour → missing border, radius or shadow → images.

## Realistic targets

- 98–99% is a match a person can't tell apart. Font rendering differs between operating systems, so an exact 100% is rare even for the original code.
- Below 90% after 6 rounds usually means a structural problem: a wrong layout model, a missing section or different content. Report it rather than nudging pixels.
- Use `--threshold` only when the user agrees to a different target. Never loosen `--tolerance` to make a result pass.

## Report

```
Design: <source> (<W>x<H>)
Match: <final %> after <n> rounds (threshold 98%)
Evidence: <side-by-side.png path>
Known differences: <font substitutions, placeholder images, anything left and why>
Rights: <own / client / licensed / layout-only rebuild of a third-party design>
```
