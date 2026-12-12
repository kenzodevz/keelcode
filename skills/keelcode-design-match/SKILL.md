---
name: keelcode-design-match
description: Rebuild a design pixel-close and prove it with screenshot comparison. Use to build, copy or match a mockup, screenshot or Figma frame.
---

# Design match

## Quick card

1. **Rights check.** Is the design the user's own, their client's or team's, or under a licence that allows copying? If it is another company's live site or brand, don't clone it: rebuild the *layout* with the user's own text, images, colours and logo, and say so in one line.
2. **Get the reference image** into a scratch folder (`mktemp -d`):
   - an image the user gave → copy it
   - a Figma frame → export it at 1x with your Figma tool if you have one, and read its variables (colours, fonts, spacing)
   - the user's own live page → `bash .agents/scripts/keelcode shot <url> design.png --width <W>`
   Note its width W. That is the viewport for every screenshot.
3. **Read the exact values:** colours (sample pixels: references/guide.md), fonts, sizes, spacing, radius, shadows. Reuse the project's components and design tokens where they match.
4. **Build** in the project's stack and conventions. Behaviour (clicks, forms, data) still follows `keelcode-tdd`.
5. **Screenshot the build** at the same width: `bash .agents/scripts/keelcode shot <build url> build.png --width <W>`
6. **Compare:** `bash .agents/scripts/keelcode design-diff design.png build.png --out <scratch>/diff`
7. **Fix the listed regions, worst first,** then repeat steps 5–6. Size wrong? Fix the size first.
8. **Stop** at `RESULT: PASS` (98% by default), or after 6 rounds. Report the real match %, the side-by-side image path, and what is still different and why.

Never claim 100% without the number, never copy third-party logos, photos or text, and never commit the scratch images.

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
