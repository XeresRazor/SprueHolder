# Skin Start Height Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Start the TPU rear skin at half the base height above the bed, so the base exports as one object with two parts: slicers (PrusaSlicer, Bambu Studio, OrcaSlicer) treat 3MF objects whose lowest points differ as parts of one object, and the core and skin both reached the bed.

**Architecture:** The skin ribbon is cut at `skinStartZ = height / 2`. Below that height the core carries the full rear outline (the curve and the rounded corners), so the skin's bottom face rests on PETG. Keys are spread over the shorter skin only. The overview, the help diagrams, the test pieces and the documents follow.

**Tech Stack:** Swift 6.3, Cadova (fork), Swift Testing, the headless `cadova-viewer`.

**Spec:** `docs/superpowers/specs/2026-12-10-holder-redesign-design.md` (Rear skin, Pads and spines); Task 1 updates it.

## Global Constraints

- Documentation: no em dashes, no references to earlier drafts or what something replaced; state the current design.
- The base still prints flat with no supports: the skin's bottom face rests on core material over its whole width. The rear curve is vertical where it meets the bed, so the PETG below the skin follows the same curve.
- The lowest point of the skin differs from the lowest point of the core in every model that has both (Base, the Assembly, the rear skin test piece): the skin's lowest z is `height / 2` (4 mm at the default 8 mm). A test asserts this for the exported parts.
- The skin never changes the outer surface: the outline of core plus skin is the same as before.
- Workflow: tests first; `swift build` and `swift build --build-tests` 0 warnings, `swift test` passes; stage only by file name (never `git add -A`, never `Package.resolved`); do not commit or push; the controller commits; no push until the owner says so.

### Task 1: Start the skin at half the base height

**Files:** `RearProfile.swift`, `RearSkinDesign.swift`, `BaseDesign.swift`, `SprueHolderLayout.swift`, `SprueHolderInput.swift` (validation), `TestPieceDesign.swift`, `Diagrams/OverviewDiagram.swift`, `Diagrams/BaseFrameDiagrams.swift` and `Diagrams/SkinDiagrams.swift` (the diagrams that show the skin), `Diagrams/HelpCatalog.swift` (texts of Skin thickness, Skin keys, Key depth, Thumbrest height if they describe the skin reaching the bed), the generated SVGs, glossary text if needed, tests, README, the redesign spec.

- [ ] **Step 1: Tests first.** (a) `skinStartZ == input.height / 2`; the skin's lowest vertex z equals it (exported part bounds), the core's lowest is 0; for heights 4 to 15. (b) Core plus skin fill the same outline as before the change (volume of the union equals the union of the previous design within 1e-6, computed from the profile areas: the old skin ribbon area equals the new ribbon area plus the PETG footing area). (c) No overlap and no gap between core and skin (the existing tests extended over the matrix). (d) The skin's bottom face lies entirely over core: sampling points on the bottom face, the point 0.01 mm below is inside the core. (e) Keys: every key slot and key lies in the skin region (z at least skinStartZ plus the key wall) and the existing 1 mm of PETG around slots still holds; the key count is as before when the shorter curve still has room, else fewer, never below 1; the validated `skinKeys` upper bound follows the shorter curve (test over skinKeys 2 to 12 and heights 4 to 15). (f) Rear corner wrap still all TPU above the start height and PETG below it. (g) The rear skin test piece and the Assembly carry the same property (skin lowest z differs from the core's). (h) The matrix and relief tests (PadMatrixTests) still pass.
- [ ] **Step 2: Implement.** Add `skinStartZ` to the layout (single source), cut the skin ribbon at that height (the cut face is horizontal), and make the core outline under the skin extend over the skin region below it: the core's rear boundary below `skinStartZ` is the outer curve itself. Place the keys along the part of the curve at or above `skinStartZ`. Keep `RearProfile` pure numbers where possible and test them directly.
- [ ] **Step 3: Diagrams and docs.** Redraw the overview section (View 2, the skin and keys) and the help diagrams that draw the skin (Skin thickness, Skin keys, Key depth, Thumbrest height if affected) so the skin stops at the start height with the PETG below it. Regenerate the SVGs, glossary and overview (`swift run sprue-holder-diagrams`), check the drift tests, render each changed SVG with AppKit NSImage (`/tmp/sprue-render/render <in.svg> <out.png> [scale]`) and look at it. Update help texts, README and the spec (Rear skin: the skin covers the rear curve from the crest down to half the base height; below it the rear is PETG; why: the export groups core and skin as one object).
- [ ] **Step 4: Render and look** at the base (iso, back, section x=35 and through a key) with `/Applications/Cadova Viewer.app/Contents/Helpers/cadova-viewer`, the rear skin piece and the Assembly. Also export the Base 3MF and read the part bounds to confirm skin min z = height / 2. Stage by file name.
