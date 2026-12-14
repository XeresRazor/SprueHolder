# Jaw Pad Styles Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the raised pads on the jaw face three styles (square, rounded, circular), a choice of square or diamond arrangement for circular pads, and a slope setting that tapers each pad from its base to a smaller top. Work on the `jaw-pad-styles` branch, for a separate pull request.

**Architecture:** `JawDesign.face()` builds the grooved face today: a TPU layer with a grid of vertical and horizontal grooves cut into it, so the raised pads are the blocks between the grooves. The new styles build the face as a base layer plus raised pads whose height is the groove depth. The three styles share one pad builder that takes a base outline (rectangle, capsule or circle) and the slope, and insets the top by `depth * tan(slope)`. The circular style ignores the groove counts and places circular pads on a grid.

**Reference:** the README and `docs/superpowers/specs/2026-12-10-holder-redesign-design.md` describe the design as built; Task 4 below sets the sizing of every style.

**Tech Stack:** Swift 6.3, Cadova (fork), Swift Testing, the headless `cadova-viewer`.

## Global Constraints

- Documentation: no em dashes, no references to earlier drafts or what something replaced; state the current design.
- The default holder is unchanged: `Pad style` Square, `Pad slope` 0 degrees reproduce today's face exactly (the test compares volume, bounds and vertex counts of the face at the defaults with the previous implementation's numbers recorded before the change).
- The jaw prints on its back with the face up and no supports: a sloped pad narrows upward, so nothing overhangs; pad walls are vertical at 0 degrees.
- Pad height is the `Groove depth`; the spacing between pads is the `Groove width` (grooves for Square and Rounded, the gap between circles for Circular).
- Release page settings (visible to users): `Pad style`, `Pad slope`, and for Circular `Pad diameter` and `Pad arrangement`. The vertical and horizontal groove counts apply to Square and Rounded only: parameters read only under one style appear only for that style (the page already supports conditionally read parameters; see how the dynamic-parameter test in the fork's Playwright tests uses them), so Circular shows `Pad diameter` and `Pad arrangement` and hides the two counts; Square and Rounded show the counts and hide the other two. Groove width and Groove depth stay visible for all styles. The development page shows everything as today.
- Workflow: tests first; `swift build` and `swift build --build-tests` 0 warnings (debug, `-c release`, `SPRUE_TEST_MODELS=1 -c release`), `swift test` passes; stage only by file name (never `git add -A`, never `Package.resolved`); do not commit or push; the controller commits to the branch `jaw-pad-styles`; nothing is pushed until the owner says so.

## Pad rules

- **Square** (today): the pads are the rectangles between the grooves.
- **Rounded:** each pad's corners are rounded with a radius equal to half the pad's smallest dimension, so each pad is a capsule (a circle when the pad is square).
- **Circular:** raised circles of `Pad diameter`, spaced apart by `Groove width`, evenly distributed over the face: the count along each axis is the most that fit, and the pattern is centered so the margins are equal. **Square arrangement:** the circles sit on a square grid with pitch `diameter + spacing`. **Diamond arrangement:** the same grid turned 45 degrees relative to the face: nearest neighbours are `diameter + spacing` apart along the diagonals, rows alternate with an offset of half the horizontal pitch, and the pads stay inside the face with at least `spacing / 2` to the edge.
- **Slope** (0, 15, 30 or 45 degrees, applied to all three styles): the wall of each pad leans inward from the base to the top by that angle from vertical; the top outline is the base outline inset by `groove depth * tan(slope)`. A slope that would shrink the smallest pad dimension below 0.4 mm at the top is lowered to the largest allowed of the four choices by `validated()`, and the help text says so.
- Pad diameter limits: 2 to 12 mm, default 5 mm; it is also limited so at least one pad fits the face.

### Task 1: Pad style (square, rounded) and slope

**Files:** `SprueHolderInput.swift`, `SprueHolderLimits.swift`, `JawDesign.swift`, `Sources/sprue-holder/main.swift`, tests, help catalog and diagrams, README, specs.

- [ ] **Step 1: Tests first.** (a) Record the current face's volume, bounds and vertex count at the defaults as expected values (write them into the test before changing code) and assert the new implementation matches them for `Pad style` Square and `Pad slope` 0. (b) Rounded: every pad is a capsule: the volume of each pad equals `w*h - (4 - pi) * r^2` with `r = min(w, h) / 2`; a square pad becomes a circle. (c) Slope: the top outline of each pad is inset by `depth * tan(slope)` (check probe points on the wall at mid height and the top face area), for 15, 30, 45 in both styles; volume is below the vertical-wall volume by the frustum formula; nothing overhangs (the pad cross-section never grows with height). (d) `validated()` lowers a slope that would shrink a pad below 0.4 mm at the top (small pads, deep grooves) and leaves valid inputs unchanged; idempotent. (e) The jaw's other properties (tabs, bounds, print orientation) are unchanged.
- [ ] **Step 2: Implement** the `PadStyle` and `PadSlope` choice types (conform to the page's choice protocol like `NozzleSize` and `FontWeight`), the input fields `padStyle = .square`, `padSlope = .degrees0`, the shared pad builder in `JawDesign`, and the page parameters `Pad style` and `Pad slope` (section `Jaw`, after the groove parameters, with `help:`). Rounded and Square keep the groove counts.
- [ ] **Step 3: Help and docs.** Text and a diagram for each new parameter (plan view of a few pads for the style, a side section of a pad for the slope; same style and size as the other help diagrams; generate SVGs before adding `.copy` lines), README, spec. Render the jaw at each style and slope with the viewer and look. Stage by file name.

### Task 2: Circular pads

**Files:** as Task 1, plus a new `PadLayout.swift` for the pure placement maths.

- [ ] **Step 1: Tests first.** (a) `PadLayout.circles(faceWidth:faceHeight:diameter:spacing:arrangement:)` returns centers: the count per axis is the maximum that fits, the pattern is centered (equal margins within 1e-9), all circles are inside the face with the margin, no two circles are closer than `spacing` edge to edge; for the diamond arrangement nearest neighbours are `diameter + spacing` apart and alternate rows are offset by half the horizontal pitch; the diamond has the same density rule as stated; edge cases (one pad fits, none fits is prevented by validated, very large faces). (b) The face geometry: the number of pad solids equals the count, each is a circle (frustum with slope) with the right diameter and height equal to the groove depth, the base layer thickness is `face layer - groove depth`, the face outline and bounds are unchanged, nothing overlaps, the jaw prints flat. (c) `validated()` rules for `padDiameter` (2 to 12, at least one fits; slope rule on the diameter) and the page: `Pad diameter` and `Pad arrangement` exist only for Circular, the groove counts only for Square and Rounded, in both builds; the hidden defaults for developer settings are unaffected.
- [ ] **Step 2: Implement** `PadLayout`, the Circular style, the arrangement choice (`Square`, `Diamond`), and the conditional parameters in `main.swift` (read `Pad diameter` and `Pad arrangement` only when the style is circular, and the counts only otherwise). Use the existing `Groove width` as the spacing and `Groove depth` as the pad height.
- [ ] **Step 3: Help and docs.** Entries and diagrams for `Pad diameter` and `Pad arrangement` (plan view of both arrangements), the `Pad style` text mentions that Circular hides the groove counts, the Vertical grooves and Horizontal grooves texts say they apply to Square and Rounded, glossary part (`Pad`: check the glossary; the existing `Pad` part is the thumb pad on the base: name the jaw pads `Jaw pad` and add a glossary part if the overview needs it, otherwise keep texts only), README, spec. Render the jaw at every style/arrangement/slope and look. Stage by file name.

### Task 3: Review and release notes

- [ ] Whole-branch review against this plan and the Global Constraints (one fix round), then a PR description (what, why, how to test, screenshots list) written to `docs/superpowers/` is not needed: the description goes in the PR itself; the controller drafts it in the final message.

### Task 4: One sizing for every style

- Every style has `Pad rows` (1 to 6, default 2) and a pad size: `Pad width` and `Pad height` (2 to 20 mm, defaults 5.8 and 4.55) for Square and Rounded, `Pad diameter` and `Pad arrangement` for Circular. The columns are as many as fit across the jaw width, centered.
- The jaw height is derived in `validated()` from the rows, the pad size, the groove width and the Z clearance: 12 mm at the defaults (15.4 mm Circular square grid, 13.21 mm diamond), at least 8 mm with the rows centered, and rows lowered so it stays at most 32 mm. Jaw height, Vertical grooves and Horizontal grooves are not settings.
- The face has at most 120 pads: the rows are lowered while the count is more.
- A pad cut by a rounded top corner whose top, inset by the slope, cannot hold a 0.4 mm circle is left out of the face.
