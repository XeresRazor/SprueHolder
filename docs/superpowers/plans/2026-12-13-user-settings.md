# User-Facing Settings Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show end users only the settings they would change, derive the clamp width from a number of spring sections, widen the jaw height range, and add a multi-material switch, while the development builds keep every setting.

**Architecture:** In `Sources/sprue-holder/main.swift`, each developer-only parameter is declared as an `@Parameter` under the `TEST_MODELS` compile condition (debug builds, or `SPRUE_TEST_MODELS` set, as `make serve` does) and is a constant at its default otherwise. Two parameters are new: `Spring sections` (release builds only, replacing Width and Arms per half) and `Multi-material` (all builds). The width is derived so each arm keeps the default arm width.

**Tech Stack:** Swift 6.3, Cadova (fork), Swift Testing, the headless `cadova-viewer`.

## Global Constraints

- Documentation: no em dashes, no references to earlier drafts or what something replaced; state the current design.
- The default holder is unchanged: with 2 spring sections the effective settings equal today's defaults, the model is identical, and `defaults.validated() == defaults` still holds.
- The springs behave as today: each section keeps the default arm width (8.75 mm at the defaults), so spring width, strain and fits do not change with the section count. Spring settings are never user-visible in release builds.
- Workflow: tests first; `swift build` and `swift build --build-tests` 0 warnings (debug and `-c release`, with and without `SPRUE_TEST_MODELS=1`), `swift test` passes; stage only by file name (never `git add -A`, never `Package.resolved`); do not commit or push; the controller commits; no push until the owner says so.

## Settings visible in release builds

| Section | Visible | Fixed at the default (visible only in dev builds) |
|---|---|---|
| Base frame | `Spring sections` (2 to 4, default 2) | Width, Depth, Height, Arms per half, Spine thickness, Guide clearance, Relief clearance, Thumbrest height, Z clearance, End arm width, Rear radius, Pocket corner radius, Arm tip radius |
| Springs | none | Beam lines, Spring length, Folds, Spring edge margin, Opening travel, Spring root fillet |
| Rear skin | none | Skin thickness, Skin keys, Key depth |
| Jaw | `Jaw height` (8 to 32 mm), `Vertical grooves`, `Horizontal grooves` (0 up), `Groove width`, `Groove depth` | Insert thickness, Preload, Jaw corner radius, Face layer thickness |
| Jaw connection | `Slot clearance` | Tab thickness, Tab width, Tab recess, Slot wall |
| Printer | `Nozzle size`, `Line width` | none |
| Colors | all four | none |
| Output | `Multi-material` (new, on by default) | none |

The sections that end up with no visible parameter (Springs, Rear skin) do not appear. The test tabs follow the existing rule. In dev builds the visible set is every parameter as today, with `Spring sections` replaced by the old Width and Arms per half.

### Task 1: Spring sections and the derived width

**Files:** `SprueHolderInput.swift`, `SprueHolderLimits.swift`, `SprueHolderLayout.swift` (only if it needs the helper), `Sources/sprue-holder/main.swift`, tests, help catalog, README, specs.

- [ ] **Step 1: Tests first.** (a) `SprueHolderInput.width(forSections:)` returns the width at which the working arm width equals the default arm width: 47.35 mm for 2 sections; the arm width at 3 and 4 sections equals the 2-section arm width within 1e-9; the gaps follow the symmetric pattern for the larger counts. (b) `validated()` leaves each of these inputs unchanged for 2, 3 and 4 sections (width, depth minimum, key and skin rules hold; if the depth floor or the pad rules force a change at 3 or 4 sections, report it and use the validated values). (c) The geometry matrix tests (guides, collisions across squeeze, skin start, bounds) pass for 3 and 4 sections. (d) The spring: the strain estimate is identical for 2, 3 and 4 sections.
- [ ] **Step 2: Implement** the helper and limits; in main.swift under `#if TEST_MODELS` keep Width and Arms per half as `@Parameter`s, and `#else` declare `@Parameter("Spring sections", in: 2...4, unit: "sections", section: "Base frame", help: ...)` that sets `input.armsPerHalf` and `input.width = SprueHolderInput.width(forSections:)`; the other developer parameters become constants under `#else`.
- [ ] **Step 3: Help and docs.** Help entry for `Spring sections` (text and a diagram of the top view showing the sections, drawn from the layout, same style and size as the others; generate the SVG before adding the `.copy` line), the README and spec describing the derived width and the table above. Render the base at 2, 3 and 4 sections with the viewer and look. Stage by file name.

### Task 2: Hide the developer settings

**Files:** `Sources/sprue-holder/main.swift`, tests, README, specs.

- [ ] **Step 1: Tests first.** The page tests now know two builds. Scan main.swift for declarations inside and outside `#if TEST_MODELS`: the release set equals the table above (labels and sections), every parameter still has `help:`, no inline description, each label once per build, sections in the intended order, and the sections that would be empty in release do not exist as visible sections. A test that the `#else` constants equal `SprueHolderInput.defaults` for every hidden parameter (so a hidden value cannot drift from the default).
- [ ] **Step 2: Implement.** Each developer-only parameter: `#if TEST_MODELS` the existing `@Parameter ... var x = defaults.x` `#else` `let x = defaults.x` `#endif`. Keep the assignment into `input` unchanged so the rest of main.swift is identical in both builds. Keep section labels and order. Update the model description text so it does not mention hidden settings ("Set the size, the springs, the skin ..."): it names only what a user can set.
- [ ] **Step 3: Limits.** `SprueHolderLimits.jawHeight` becomes 8...32; horizontal grooves can be 0 (check the cap and the pad stop overlap at jaw height 8 and 32; `validated()` and the matrix tests cover the range). Update the Jaw height and Horizontal grooves help texts and diagrams for the new limits.
- [ ] **Step 4:** Build debug, release and release with `SPRUE_TEST_MODELS=1` (0 warnings); list the models each writes; `swift test`. Stage by file name.

### Task 3: Multi-material switch

**Files:** `Sources/sprue-holder/main.swift`, `SprueHolderDesign.swift`, tests, help catalog, README, specs.

- [ ] **Step 1: Tests first.** (a) With the switch on the Base has parts Core and Skin, the Jaw has Backbone and Face, as today. (b) With it off the Base is one part named `Base`, the Jaw one part named `Jaw`, the Assembly two parts `Base` and `Jaws`; the fused geometry has the same volume as the sum of the parts (within 1e-6), the same bounding box, and each is a single connected solid (no internal faces: check the fused mesh is manifold and the vertex count is below the sum). (c) The colors: the fused parts use the core color for the base and the backbone color for the jaw; the face color and skin color are unused (their help says so when multi-material is off). (d) Export check: the exported Base 3MF has one part when off.
- [ ] **Step 2: Implement.** A `Bool` parameter `Multi-material` (label exactly that), section `Output`, default true, `help:`; in the Base, Jaw and Assembly models, when off, return `Union { ... }.inPart(name: ..., color: ...)`. The test tabs and the slot sweep are single material and unaffected. The skin start rule and part bounds tests apply only when on.
- [ ] **Step 3: Help and docs.** Help entry (text only: what turns off, which colors are used), README and spec. Render the Base with the switch on and off. Stage by file name.
