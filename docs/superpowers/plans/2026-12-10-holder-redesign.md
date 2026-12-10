# Holder Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild the sprue holder as the redesign describes: slotted arms with no jaw heads, end arms, a full-width pad whose rear curve runs over the spine in a TPU skin locked by modeled dovetail keys, and full-width hookless jaws held by friction or a detent.

**Architecture:** New geometry types are built next to the old ones with temporary `Redesign` names, each task keeping the build and the tests green. A switch task moves the page and the assembly onto them, deletes the old types, parameters and tests, and renames the new types to their final names. Then the glossary, the overview diagram and the help are redone for the new parts.

**Tech Stack:** Swift 6.3, Cadova (fork `XeresRazor/Cadova`, branch `help-and-sections`), Swift Testing, C++ interop on every Cadova-importing target, the headless `cadova-viewer` for looking at renders.

**Spec:** `docs/superpowers/specs/2026-12-10-holder-redesign-design.md`. Task 1 patches the spec with the rulings below; read the patched spec.

## Global Constraints

- The base prints flat on the bed in PETG and TPU with no supports. Nothing may hang over an opposing arm unless it is a bar along X (a bridge) held by its own half's arms and spine on both ends. The rear curve is vertical where it meets the bed.
- Springs, guide and relief gaps, line-width rules, the customizer sections and the help system keep working as they are. The default spring values are unchanged.
- The jaws have no hook. Tabs end flush with or above the arm bottom, never below.
- Documentation rules (`~/.claude/CLAUDE.md`): no em dashes, and no references to earlier drafts or revisions. State the current design.
- `swift build` has 0 warnings and `swift test` passes after every task. Names stay as the spec writes them (`Retention`, `Tab thickness`, `Rear radius`, and so on).
- Workflow: subagents work tests first, stage only by file name (never `git add -A`, never `Package.resolved`), do not commit and do not push. The controller commits. Nothing is pushed until the owner says so.
- The sandbox cannot reach github.com: the owner runs `make update` and `make serve` when a package pull or a customizer build is needed.

## Rulings that patch the spec (applied in Task 1)

1. **Pad length is derived, not a parameter.** The pad's front face sits `openingTravel + preload` short of the back of the other half's jaw bar, so the stop works. At the defaults this is 15.75 mm. The `Thumb pad length` parameter is removed from the spec.
2. **Tab width default 6 mm.** The slot leaves at least 1.2 mm of arm on each side in X (arm width 9.34 mm at the defaults, with end arms of 5 mm). `Slot wall` is the arm material between the slot and the arm tip along Y (3 mm).
3. **Retention features sit on the two X edges of the tab**, not on its faces, because a jaw prints lying on its back and features on the back face would lift the plate off the bed. Friction: a crush rib on each X edge. Detent: a bump on each X edge and a dimple in each slot side wall. Both depths are `Retention depth`.
4. **Slot order.** The arms left to right are: half B's end arm, then A, B, A, B, ... alternating over the working arms, then half A's end arm. With 3 arms per half that is 8 arms. The gap pattern is symmetric under a 180 degree turn about the holder's center, so one jaw fits both halves: for gap k of the 2N + 1 gaps, with m = min(k, 2N - k), the gap is the relief clearance when m == 0, otherwise guide when ((m - 1) / 2) % 2 == 0, else relief. With 3 arms per half that is relief, guide, guide, relief, guide, guide, relief. Each half keeps an arm between two guide gaps.

## File Structure

| File | Role |
|---|---|
| `Sources/SprueHolderModels/SprueHolderInput.swift`, `SprueHolderLimits.swift` | New parameters beside the old ones, removed at the switch |
| `Sources/SprueHolderModels/RedesignLayout.swift` | Every coordinate of the new holder as numbers |
| `Sources/SprueHolderModels/RearProfile.swift` | The rear curve, the core outline and the skin ribbon with keys, in the YZ plane |
| `Sources/SprueHolderModels/RedesignFrame.swift` | Arms, end arms, slots, pad core, springs |
| `Sources/SprueHolderModels/RearSkinDesign.swift` | The TPU skin with its keys |
| `Sources/SprueHolderModels/RedesignJaw.swift` | The full-width jaw: backbone with tabs, face with grooves, retention features |
| `Sources/SprueHolderModels/RedesignAssembly.swift` | Jaws seated, squeeze, stops, description |
| `Sources/SprueHolderModels/TestPieceDesign.swift` | Jaw fit and rear skin test pieces, plate |
| `Tests/SprueHolderModelsTests/Redesign*Tests.swift` | Tests for the above |

At the switch the `Redesign` prefix is dropped (`RedesignLayout` becomes `SprueHolderLayout`, `RedesignFrame` becomes `BaseDesign`, `RedesignJaw` becomes `JawDesign`, `RedesignAssembly` is folded into `SprueHolderDesign`).

---

### Task 1: Spec patch and new parameters

**Files:**
- Modify: `docs/superpowers/specs/2026-12-10-holder-redesign-design.md`, `Sources/SprueHolderModels/SprueHolderInput.swift`, `SprueHolderLimits.swift`
- Test: `Tests/SprueHolderModelsTests/RedesignInputTests.swift`

**Interfaces:**
- Produces: `enum Retention: String, Sendable, CaseIterable { case friction, detent }` and these `SprueHolderInput` fields with defaults: `endArmWidth = 5.0`, `rearRadius = 4.0`, `skinThickness = 1.2`, `skinKeys = 5`, `keyDepth = 1.2`, `jawCornerRadius = 3.0`, `retention = Retention.friction`, `retentionDepth = 0.15`, `tabThickness = 4.4`, `tabWidth = 6.0`, `tabRecess = 0.4`, `slotClearance = 0.15`, `slotWall = 3.0`, `skinColor`. Limits in `SprueHolderLimits` with the ranges of the spec (`endArmWidth 2...12`, `rearRadius 0...12`, `skinThickness 0.8...3`, `skinKeys 2...12`, `keyDepth 0.6...3`, `jawCornerRadius 0...10`, `retentionDepth 0.05...0.5`, `tabThickness 2...12`, `tabWidth 4...20`, `tabRecess 0...2`, `slotClearance 0.05...0.4`, `slotWall 1.5...6`). `validated()` clamps them and applies these rules: `tabThickness <= insertThickness - faceLayer`, `keyDepth < skinThickness * 2` and at most 2 mm less than the pad core at its thinnest (check in Task 3 when the profile exists; here only the first two), `endArmWidth` and `rearRadius` clamp only for now.

- [ ] **Step 1: Patch the spec** with the four rulings above (Thumb pad length removed and the derived pad front described in "Pads and spines" and "Stops"; tab width default 6 and the side wall; retention features on the tab edges in "Jaw" and "Retention"; slot order and the gap pattern in "Arms and end arms"). Keep the style rules (no em dashes, no history references).
- [ ] **Step 2: Write failing tests** in `RedesignInputTests.swift`: each default equals the value above; every new limit range contains its default; `validated()` moves out-of-range values into range; a `tabThickness` of 9 with the default insert thickness and face layer is lowered to `insertThickness - faceLayer` (4.4); `Retention.allCases` is `[friction, detent]`.
- [ ] **Step 3: Run** `swift test --filter RedesignInputTests`; expect a compile failure.
- [ ] **Step 4: Implement** the fields, limits and validation. Do not touch the old fields.
- [ ] **Step 5: Run** the whole suite; expect all pass. Stage by file name.

### Task 2: The layout of the new holder

**Files:**
- Create: `Sources/SprueHolderModels/RedesignLayout.swift`
- Test: `Tests/SprueHolderModelsTests/RedesignLayoutTests.swift`

**Interfaces:**
- Consumes: `Interval`, `Half`, `SprueHolderInput`.
- Produces `public struct RedesignLayout: Sendable` with `init(_ input: SprueHolderInput)` and:
  - `slotCount = 2 * armsPerHalf + 2`; `owner(of slot: Int) -> Half` (slot 0 is `.b`, odd slots `.a`, even slots `.b`, the last slot `.a`); `isEndArm(_ slot: Int) -> Bool` (first and last); `workingSlots(of: Half) -> [Int]`; `endSlot(of: Half) -> Int` (`.b` is 0, `.a` is the last).
  - `gaps: [Double]` by ruling 4; `armWidth = (width - sum(gaps) - 2 * endArmWidth) / (2 * armsPerHalf)`; `slots: [Interval]` (end arms `endArmWidth` wide).
  - Y: `spineY(of:)`, `armLength = depth - 2 * spineThickness - springLength`, `armY(of:)` (unchanged formulas), `springY(of:)` for the springs of a half (end arms have none), `centerY = depth / 2`.
  - Jaws: `backboneThickness = insertThickness - faceLayer`; `backY(of:)`: `.a` is `centerY + insertThickness - preload / 2`, `.b` is `centerY - insertThickness + preload / 2`; `faceY(of:)`: `.a` is `backY(.a) - insertThickness`, `.b` is `backY(.b) + insertThickness` (the jaw face contact planes, overlapping by the preload at rest); `backboneY(of:) -> Interval` (the backbone's Y range, from the back plane toward the face by `backboneThickness`, order by Y); `tabY(of:) -> Interval` (flush with the back plane, `tabThickness` toward the face); `slotY(of:) -> Interval` (`tabY` expanded by `slotClearance / 2`); `slotX(slot:) -> Interval` (`tabWidth + slotClearance` centered in the arm); `minimumDepth` (the depth at which `slotY(of: .b).lower >= tipY(.b) + slotWall` and `slotY(of: .a).upper <= tipY(.a) - slotWall`, where the tip of a half's working arm is the end of `armY`).
  - Z: `jawBottomZ = height + zClearance`, `jawTopZ = height + jawHeight`, `tabBottomZ = tabRecess`, `crestZ = height + zClearance + thumbrestHeight`.
  - Stop: `padFront(of:)`: `.a` is `backY(.b) - (openingTravel + preload)`, `.b` is `depth - padFront(.a)`; `padY(of:)`.
  - `isFeasible`: arm width at least `tabWidth + slotClearance + 2.4`, `armLength >= 4`, the spring fits (`SpringDesign.fits` as today), `depth >= minimumDepth`, `padFront(.a) >= spineThickness + 1`, `crestZ - height >= zClearance + 3`, `endArmWidth <= armWidth`.

- [ ] **Step 1: Write failing tests** with the defaults: `slotCount == 8`, owners `[b, a, b, a, b, a, b, a]`, gaps `[0.8, 0.25, 0.25, 0.8, 0.25, 0.25, 0.8]`, `armWidth` within 1e-9 of `(70 - 3.4 - 10) / 6`, slots tile the width (first starts at 0, last ends at 70, gaps equal the differences), `backY(.a) = 28.5 + 6 - 0.75`, `faceY(.a) = 28.5 - 0.75` and `faceY(.b) = 28.5 + 0.75`, `padFront(.a) == 15.75`, `jawBottomZ == 8.4`, `tabBottomZ == 0.4`, `defaults` are feasible, depth 40 is infeasible, and `minimumDepth <= 57`.
- [ ] **Step 2: Run, see them fail. Step 3: Implement. Step 4: Run the suite; all pass.** Stage by file name.

### Task 3: The rear profile

**Files:**
- Create: `Sources/SprueHolderModels/RearProfile.swift`
- Test: `Tests/SprueHolderModelsTests/RearProfileTests.swift`

**Interfaces:**
- Consumes: `RedesignLayout` (`padFront(of: .a)`, `crestZ`), `SprueHolderInput` (`skinThickness`, `keyDepth`, `skinKeys`).
- Produces `struct RearProfile: Sendable` for half A's pad (half B's is the same profile turned 180 degrees about Z), with `init(_ layout: RedesignLayout)` and, in (y, z) points:
  - `curve(samples: Int = 32) -> [Point]`: one cubic Bezier from the front crest `(padFront, crestZ)` (horizontal tangent) to the bed at the back `(0, 0)` (vertical tangent), with control points `(padFront - 0.6 * padFront, crestZ)` and `(0, 0.6 * crestZ)`. It must be monotone: `z` never rises as `y` falls.
  - `coreOutline` (closed polygon): the bed from `(0, 0)` to `(padFront, 0)`, the front face up to the crest, then the curve inward-offset by the skin thickness back to the bed (`curve(i) - skinThickness * normal(i)`).
  - `skinRibbon`: the closed ribbon between the curve and the inward-offset curve, plus the dovetail teeth: `skinKeys` teeth placed at equal arc lengths along the curve (not at its two ends), each a trapezoid reaching `keyDepth` inward along the normal, `1.4 * keyDepth` wide at its inner end and `keyDepth` wide where it joins the ribbon (so it cannot pull out along the normal).
  - `keyEndWall = 2.0`: the keys run along X from `keyEndWall` to `width - keyEndWall`; the ribbon without teeth runs the full width. (Used by Task 4 and 5.)

- [ ] **Step 1: Write failing tests:** the first curve point is `(padFront, crestZ)` and the last is `(0, 0)`; `z` is non-increasing as `y` decreases; the last segment is vertical to within 5 degrees (the curve meets the bed with a vertical tangent, so no overhang); the offset curve stays at distance `skinThickness` from the curve (within 1e-6 at the samples); the ribbon and the core outline have positive area and together equal the area under the curve (within 0.1 percent); each tooth is wider at its inner end than at its neck; `validated()` cannot leave `keyDepth` larger than the core's thinnest thickness (add the rule to `validated()`: `keyDepth <= crestZ * 0.4`).
- [ ] **Step 2 to 4:** red, implement with `Polygon`-style 2D points in the YZ plane (return plain `[Point]` arrays; a helper turns them into extruded geometry in Task 4 and 5), green, stage by file name.

### Task 4: The frame

**Files:**
- Create: `Sources/SprueHolderModels/RedesignFrame.swift`
- Test: `Tests/SprueHolderModelsTests/RedesignFrameTests.swift`

**Interfaces:**
- Consumes: `RedesignLayout`, `RearProfile`, `SpringDesign` (unchanged), the `box(_:_:_:)` helper.
- Produces `public struct RedesignFrame: Sendable` with `init(_ input: SprueHolderInput)` (validates) and `init(layout: RedesignLayout)` (no validation, for the test pieces), and:
  - `body(of half: Half) -> any Geometry3D`: the spine, the working arms and the end arm of the half (full `height`), each working arm with a tab slot cut through its full height (`layout.slotX`, `layout.slotY(of:)`), plus the pad core (the `coreOutline` extruded across the width, over the spine and arm roots, with key slots cut along X from `keyEndWall` to `width - keyEndWall`). The end arm's tip is rounded in plan with `rearRadius` (limited to half the end arm width).
  - The rear corners of the spine in plan are rounded with `rearRadius`.
  - `springs(squeezed:)` and `geometry(squeezed:)`: the springs under every working arm (none under end arms), `geometry` is both bodies plus springs, as `BaseDesign` does today. The pad core bridges over the other half's arm tips and springs with `zClearance` beneath it: the pad core is cut away below `jawBottomZ` wherever the other half's arm lanes pass under it (`height + zClearance`).
- Rules the tests check (volume and bounding boxes, not rendering): every slot is a through hole in its arm (slot volume equals `slotWidth * slotLength * height`); end arms have no slot; the bodies of the two halves do not intersect (volume of the intersection is 0) at any squeeze from 0 to `preload + openingTravel`; at no squeeze does the frame stand below z = 0; the end arm covers the side of the neighbor's spring (the end arm's Y range contains the spring Y range of the nearest working arm of the other half); the thinnest guide gap equals `guideClearance`; every box above an opposing arm is a bridge: for each X sample above an opposing arm lane, the half's own material is present on both sides along X within one arm lane plus gaps (use the lane layout from `RedesignLayout`).

- [ ] **Step 1: Write the tests listed. Step 2: red. Step 3: implement. Step 4: green, then render with `cadova-viewer` (iso and top; the path is in the memory note) and look: slots, end arms, rounded rear corners, the pad bridge.** Stage by file name.

### Task 5: The rear skin

**Files:**
- Create: `Sources/SprueHolderModels/RearSkinDesign.swift`
- Test: `Tests/SprueHolderModelsTests/RearSkinTests.swift`

**Interfaces:**
- Consumes: `RearProfile`, `RedesignFrame`.
- Produces `public struct RearSkinDesign: Sendable` with `init(_ input: SprueHolderInput)`, `geometry(of half: Half, squeezed: Double = 0) -> any Geometry3D` (the skin ribbon extruded the full width, plus the keys from `keyEndWall` to `width - keyEndWall`; half B is half A's turned 180 degrees about Z and moved with its half), and `all(squeezed:)`.

- [ ] **Step 1: Tests:** the skin does not intersect the frame (volume of the intersection of `skin` and `frame.body` is below 1e-6); skin plus frame body have no gap along the skin's inner face: the volume of `Union(frame.body(of: .a), skin(.a))` equals the sum of the two volumes within 0.1 percent and its outer surface contains the full curve (check with sample points inside/outside via a thin probe box); each key sits inside its key slot and each key is wider at its inner end (so a pull along the normal would hit the core); a key never reaches the X ends (it stops `keyEndWall` short); the skin's thickness measured with probes along the normal at three samples equals `skinThickness` within 0.05.
- [ ] **Step 2 to 4:** red, implement, green, render and look at a section through the pad at `x = width / 2` (`--section x=35`). Stage by file name.

### Task 6: The jaw

**Files:**
- Create: `Sources/SprueHolderModels/RedesignJaw.swift`
- Test: `Tests/SprueHolderModelsTests/RedesignJawTests.swift`

**Interfaces:**
- Consumes: `RedesignLayout`, the existing groove helpers in `JawInsertDesign` (reuse the face and groove code where it fits; read `JawInsertDesign.face()` first).
- Produces `public struct RedesignJaw: Sendable` with `init(_ input: SprueHolderInput)`, `backbone() -> any Geometry3D`, `face() -> any Geometry3D`, `printOrientation(_:)`, in jaw-local coordinates: X along the width from 0 to `width`, Y from the face plane (y = 0) toward the back (negative Y), Z from the tab bottom up. The backbone is the bar (`backboneThickness` thick, from `jawBottomZ - tabBottomZ`... measured from the tab end: bar from `jawBottomZ - tabBottomZ` up to `jawTopZ - tabBottomZ`) with the top corners rounded by `jawCornerRadius` (seen from the front), and one tab per working arm of the half (`tabThickness` thick, `tabWidth` wide, centered on the arm's X center, from z = 0 to the bar bottom). The face is a TPU layer `faceLayer` thick on the clamping side over the full width and the full bar height, with `verticalGrooves` vertical and `horizontalGrooves` horizontal grooves of `grooveWidth` and `grooveDepth`, spread evenly over the full width and over the bar height.
- `printOrientation` lies the jaw on its back with the face up.

- [ ] **Step 1: Tests:** the bar spans exactly `width` in X; the tab count equals `armsPerHalf`; each tab's X range lies inside its arm's X range with at least 1.2 mm on each side; the tab end is at z = 0 (the recess is applied by placement: the jaw bottom of the tab is `tabBottomZ` above the arm bottom, checked in Task 8); the top corners are rounded (the bounding corner point of the bar is not inside the solid; a point `radius / 2` inside the corner is); groove depth never exceeds the face layer minus one wall; `printOrientation` puts the minimum Z at 0 and the face up; a jaw is a single connected solid backbone plus a single face solid (volume checks as `JawInsertDesign` tests do).
- [ ] **Step 2 to 4:** red, implement, green, render the jaw in print orientation and look. Stage by file name.

### Task 7: Retention features

**Files:**
- Modify: `RedesignJaw.swift`, `RedesignFrame.swift`
- Test: `Tests/SprueHolderModelsTests/RedesignRetentionTests.swift`

**Interfaces:**
- Produces: for `retention == .friction`, a crush rib `retentionDepth` high and 0.8 mm wide (in Z, `rib` runs the tab's lower two thirds) on each X edge of each tab; for `.detent`, a half-round bump of radius `retentionDepth * 2` on each X edge near the tab end and a matching dimple (radius `retentionDepth * 2 + 0.05`) in each side wall of the slot at the matching height. `RedesignFrame.body` cuts the dimples only in detent mode; friction mode has smooth slots.

- [ ] **Step 1: Tests:** friction: tab X width plus both ribs exceeds the slot width by `2 * retentionDepth - slotClearance`; the ribs are inside the tab's Y range (so the printed plate stays flat) and never reach the back face; detent: bump and dimple centers match along Z and X within 1e-9 when the jaw is seated; the dimple is inside the arm (at least 0.6 mm of arm remains beyond it); in detent mode the slot width plus the dimple depth exceeds the tab width plus bump height by at least 0.05; switching `retention` changes both parts and nothing else (volume differs only in the features).
- [ ] **Step 2 to 4:** red, implement, green, render a section through a tab and slot (`--section y=...`) and look at both modes. Stage by file name.

### Task 8: The assembly and the stops

**Files:**
- Create: `Sources/SprueHolderModels/RedesignAssembly.swift`
- Test: `Tests/SprueHolderModelsTests/RedesignAssemblyTests.swift`

**Interfaces:**
- Produces `public struct RedesignAssembly: Sendable` with `init(_ input: SprueHolderInput)`; `static let defaultPreviewOpening = 0.5`; `assemblySqueeze(opening:)` (preload plus opening travel times the opening, limited to 0 to 1); `placed(jaw:in:squeezed:)` (jaw A faces -Y at `faceY(.a)`, jaw B is jaw A turned 180 degrees about Z; the tab end sits `tabRecess` above the arm bottom; both move with their half by `squeezed / 2`); `assembly(opening:) -> (core: ..., skin: ..., backbones: ..., faces: ...)`; `description` (the text the page shows: base size, jaw top, opening, spring wall, as `SprueHolderDesign.description` today).

- [ ] **Step 1: Tests:** at opening 0 the two faces just touch (the face planes coincide within 1e-6); at opening 1 the front face of each pad meets the back of the other half's jaw bar (gap 0 within 1e-6); at no opening does a jaw intersect the frame body of either half except through its own tabs in their slots (volume of the intersection of jaw backbone and frame body is 0 at every opening in 0, 0.5, 1); the jaw bar's underside clears the other half's arms by `zClearance`; every tab end is at or above `tabRecess` and never below z = 0; the crest overlaps the jaw bar in Z by at least 3 mm; the description contains the sizes and the spring wall line.
- [ ] **Step 2 to 4:** red, implement, green, render the assembly at openings 0, 0.5 and 1 (iso and top) and look. Stage by file name.

### Task 9: Test pieces

**Files:**
- Modify: `TestPieceDesign.swift`
- Test: `Tests/SprueHolderModelsTests/RedesignTestPieceTests.swift`

**Interfaces:**
- Produces (beside the old pieces, which the switch removes): `jawFit() -> (arm..., jaw...)` with both retention modes side by side (two short pieces: one arm section with a tab slot and a 20 mm jaw bar with one tab, one set per mode, the friction set and the detent set); `rearSkinPiece() -> (core, skin)`: a 24 mm wide slice of the pad and spine with the rear curve, the skin and three keys; `TestPiece` cases `.jawFit` and `.rearSkin` added to the enum; `plate(...)` and `coloredPlate(...)` lay them out like the existing ones.

- [ ] **Step 1: Tests:** each piece fits in the print volume (at most 80 by 80 mm each); print time sanity (each under 25 minutes: use the same estimator the existing build-time test uses); the two jaw fit sets differ only in the retention features; the rear skin piece has the same profile as the holder (same `RearProfile` samples) and its skin does not intersect its core; the plate has no overlapping pieces (bounding boxes disjoint) with the new pieces included.
- [ ] **Step 2 to 4:** red, implement, green, render the plate and look. Stage by file name.

### Task 10: The switch

**Files:**
- Modify: `SprueHolderDesign.swift`, `Sources/sprue-holder/main.swift`, `SprueHolderInput.swift`, `SprueHolderLimits.swift`, `SprueHolderLayout.swift` (deleted), `BaseDesign.swift` (replaced), `JawInsertDesign.swift` (deleted), `TestPieceDesign.swift` (old snap pieces removed), the tests of the removed parts (deleted or rewritten)
- Test: the existing suites, adapted

**Steps:**
- [ ] **Step 1:** Delete `SprueHolderLayout.swift`, `JawInsertDesign.swift` and the old `BaseDesign.swift`; rename `RedesignLayout` to `SprueHolderLayout`, `RedesignFrame` to `BaseDesign`, `RedesignJaw` to `JawDesign`; fold `RedesignAssembly` into `SprueHolderDesign` (keep its public names: `assembly(opening:)`, `defaultPreviewOpening`, `description`, `base(squeezed:)`); move the files with `git mv` where they keep a name. Remove the old input fields and limits (`faceWidth`, `pocketDepth`, `headWall`, `neckThickness`, `hookDepth`, `prongThickness`, `prongGap`, `ledgeThickness`, `hookLength`, `hookClearance`, `reliefDepth`, `plugClearance`, `pocketClearance`) and their validation rules, and the old snap-fit test pieces. Remove the tests of removed parts and keep the tests of kept behavior (springs, guides, line width, the size matrix and build-time tests, adapted to the new parts).
- [ ] **Step 2: Page.** In `main.swift` use the sections: Base frame (Width, Depth, Height, Arms per half, Spine thickness, Guide clearance, Relief clearance, Thumbrest height, Z clearance, End arm width, Rear radius), Springs (unchanged five), Rear skin (Skin thickness, Skin keys, Key depth), Jaw (Insert thickness, Preload, Jaw height, Jaw corner radius, Face layer thickness, Vertical grooves, Horizontal grooves, Groove width, Groove depth), Jaw connection (Retention picker, Retention depth, Tab thickness, Tab width, Tab recess, Slot clearance, Slot wall), Printer, Colors (Core color, Skin color, Backbone color, Face color), Test spring grid, Assembly preview. Models: Base (core and skin as two parts), Jaw (one jaw in print orientation, print twice), Assembly, Test plate, Test: jaw fit, Test: rear skin, Test: spring, Test: guides, Test: spring grid. Parameters keep `help: HelpCatalog.help(for: "<label>")`; entries for new labels do not exist yet, so `help(for:)` returns nil until Task 12 (the page test that needs help on every parameter is relaxed for new labels until then and restored in Task 12).
- [ ] **Step 3:** `swift build` has 0 warnings and `swift test` passes; run `swift run sprue-holder` and render the base, the jaw and the assembly with the viewer (iso, top, a section through a tab) and look. Update README text that names the removed parts. Stage by file name.

### Task 11: Glossary and overview diagram

**Files:**
- Modify: `Diagrams/Glossary.swift`, `Diagrams/OverviewDiagram.swift`, `docs/glossary.md`, `docs/diagrams/overview.svg` (generated)
- Test: glossary and overview tests

**Interfaces:**
- Produces: `HolderPart` without the jaw head and plug parts, with End arm, Tab slot, Crest, Rear curve, Rear skin, Skin key, Key slot, Jaw bar, Tab, Retention feature (the spec's table). Numbering stays contiguous. The overview diagram redrawn from the new layout: the top view with the end arms, slots, pad, and a side view with the rear curve, the skin and the jaw bar and tab.

- [ ] **Step 1: Tests:** the glossary has no removed term; every part has a summary without an em dash; numbers are contiguous; every callout anchor lies on its part (reuse the existing anchor test); callouts do not cross (reuse the pair test, extended to all top-view leaders); the generated files equal what the code writes.
- [ ] **Step 2 to 4:** red, implement, regenerate with `swift run sprue-holder-diagrams`, render the overview with AppKit `NSImage` to PNG, look at it and fix overlaps, green. Stage by file name.

### Task 12: Help for the changed and removed parameters

**Files:**
- Modify: `Diagrams/HelpCatalog.swift`, `Diagrams/ParameterDiagrams.swift` and the diagram files, `Sources/Resources/`, `Package.swift`, the help tests
- Test: `HelpCatalogTests`, `HelpDiagramTests`

**Steps:**
- [ ] Remove the entries, diagrams, SVG resources and `Package.swift` lines of the removed parameters (Face width, Pocket depth, Head wall thickness and the ten Snap fit parameters). Redraw the diagrams of kept parameters that showed removed parts (Insert thickness, Preload, Jaw height, Thumbrest height, Opening travel, Z clearance, the four groove parameters, Face layer thickness) and update their texts. Restore the page test that requires help on every page parameter, now including the new parameters, which Task 13 fills. Look at every changed SVG after rendering. Stage by file name.

### Task 13: Help for the new parameters

**Files:** `Diagrams/HelpCatalog.swift`, new diagram file(s), `Sources/Resources/help-*.svg`, `Package.swift`, tests

**Steps:**
- [ ] Add a text, a caption, an alt text and a diagram (generate the SVGs first, then add the `.copy` lines to `Package.swift`) for End arm width, Rear radius, Skin thickness, Skin keys, Key depth, Jaw corner radius, Retention, Retention depth, Tab thickness, Tab width, Tab recess, Slot clearance, Slot wall, Skin color (text only for the colors and for Retention if a drawing adds nothing). Defaults in the texts equal `SprueHolderInput.defaults` and the tests check every number a text states. Render each SVG with AppKit `NSImage`, look at each, fix overlaps and leader crossings. Stage by file name.

### Task 14: Documentation, checks and the final review

**Files:** `README.md`, `docs/superpowers/specs/2026-12-09-sprue-holder-design.md`, the ledger

**Steps:**
- [ ] Update the README to describe the new holder (parts, parameters, test models, the jaw fit and rear skin tests, how to compare friction and detent). In the 2026-12-09 spec, replace the jaw head, jaw insert, retention and stop sections with a pointer to the redesign spec and delete the descriptions they carried, so the two documents do not disagree.
- [ ] Run the whole suite, `swift run sprue-holder`, render every model with the viewer and look (base, jaw, assembly at three openings, plate, each test piece). Check the size matrix (the unit tests that build extremes) still pass and that no model prints below z = 0 or hangs over an opposing arm.
- [ ] Dispatch the whole-branch review on the most capable model with the spec and this plan. One fix dispatch for its findings, one scoped re-review. Ask the owner to run `make update` if the fork changed and `make serve` to look at the page. Do not push until the owner says so.
