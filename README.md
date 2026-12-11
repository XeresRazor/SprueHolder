# SprueHolder

A parametric model kit sprue holder, written in Swift with [Cadova](https://github.com/tomasf/Cadova).
It is published as a web customizer at https://xeresrazor.github.io/SprueHolder/ and listed on
https://xeresrazor.github.io/.

The holder works like reversed tweezers: it is normally closed, and squeezing the base opens the
jaws. It holds a sprue upright by any edge, over a range of thicknesses, using soft clamp faces and
spring pressure.

## Prints

| Print | Count | Material |
|---|---|---|
| Base | 1 | PETG core with a TPU rear skin |
| Jaw | 2, identical | PLA backbone with a TPU face |
| Test plate and test tabs | as needed | PETG, with PLA and TPU for the jaw pieces and TPU for the rear skin |

The base prints flat in one piece: two interleaved E shaped halves joined by serpentine springs,
with an end arm on each outer side and a thumb pad over each spine. A TPU skin covers the rear curve
of each pad, locked to the core by dovetail keys. The jaw is a full-width bar that prints on its
back with the grooved face up; the same jaw fits both halves. Each jaw has one tab per working arm
of its half, and the tabs press into slots in the arms, where friction ribs or a detent hold them. To
assemble, press the first jaw into its slots, squeeze the base to open the other half, press in the
second jaw, and release. The test tabs (see Test models) are small prints to try the fits before
printing the full base.

## Layout

- `SprueHolderModels`, the library:
  - `SprueHolderLimits` and `SprueHolderInput`: every parameter, its range and its default, and
    `validated()`.
  - `SprueHolderLayout`: every coordinate as a plain number.
  - `RearProfile`: the rear curve of the pads, the core outline and the skin with its keys.
  - `SpringDesign`, `BaseDesign`, `RearSkinDesign`, `JawDesign`: the geometry.
  - `SprueHolderDesign`: the base, the jaw, and the jaws seated in the base.
  - `TestPieceDesign`: the test pieces and the test plate.
  - `HolderPart`, `Glossary`, `OverviewDiagram`: the parts glossary and the overview diagram.
- `sprue-holder`, the executable: the customizer page's project. Built natively
  (`swift run sprue-holder`), every parameter has its default value and the 3MF files are written
  to `Models/`. The page has the base, the jaw, the assembly preview (with an Assembly opening slider that squeezes it open) and the test tabs. The spring grid settings and the Assembly opening slider appear only on their own tabs.

- `sprue-holder-diagrams`, the executable that writes `docs/glossary.md` and
  `docs/diagrams/overview.svg` (see Diagrams and glossary).

The design is described in `docs/superpowers/specs/2026-12-09-sprue-holder-design.md`.

## Test models

The page has six extra tabs that print in minutes, each testing one mechanism with the page's
parameters. Print the test plate first, adjust the parameters, and print it again until the pieces
work. Each piece also has its own tab, so you can reprint just that one. Then print the full
holder with the same values.

| Tab | Tests | What to check |
|---|---|---|
| Test: jaw fit | The jaw to base connection, in both retention modes | Two sets side by side, friction on the left and detent on the right: an arm section with its tab slot and a short jaw piece with one tab. Press each tab into its slot: it seats fully and holds. The TPU face bonds to the PLA, and the grooves are clean. Choose the Retention mode that holds better. |
| Test: rear skin | The rear skin and its keys | A slice of a pad with the rear curve: the TPU skin bonds to the PETG core, the keys fill their slots, and the skin cannot be peeled off. |
| Test: spring | Two parallel serpentine springs between two blocks | Squeeze it by the opening travel plus the preload and release: it returns fully and does not crack. The full base has one spring per arm, all in parallel, so with three arms per half (six springs) it is three times stiffer than this piece. |
| Test: guides | The arm clearances of the guide pieces, which hold the two halves together with bridges over the opposing arms | The two halves are free, slide along the squeeze axis, rock only by the guide clearance sideways, and cannot be lifted off. |
| Test: spring grid | Spring thickness and base thickness | A grid of two-spring samples. Each is labelled `w` for the spring thickness as a number of printed lines and `t` for its height in mm. The spring thickness axis (X) runs from a minimum to a maximum number of printed lines, one column per line count, and each column's wall is the line count times the line width (0.42, 0.84 and 1.26 mm at a 0.4 mm nozzle; the line width is 1.05 times the nozzle diameter unless you set the Line width parameter to your slicer's wall line width). The labels read `w1`, `w2` and `w3` for the number of lines of the spring wall (the thickness is that many lines times the line width, for example `w2` is 0.84 mm) and `t4.0`, `t6.0` and `t8.0` for the height. The base thickness axis (Y) runs from a start to an end in the chosen number of variations, rounded to 0.1 mm. Squeeze each one and pick the thinnest that returns fully and does not crack. |
| Test plate | All of the above | One print job. |

The labels on the spring grid use Orbitron (designed by Matt McInerney), licensed under the SIL Open Font License 1.1 (`Sources/Resources/Orbitron/OFL.txt`; a copy ships in the resource bundle as `Orbitron-OFL.txt` beside the fonts). The label weight (Regular to Black) is a page parameter.

The arm sections, the rear skin core, the spring and the guide halves print in PETG, the jaw pieces
in PLA with a TPU face, and the rear skin in TPU.

## Diagrams and glossary

Every part of the holder has one name, listed with a number in [docs/glossary.md](docs/glossary.md).
[docs/diagrams/overview.svg](docs/diagrams/overview.svg) is a sheet that labels all of the parts
with the same numbers. It has five views: the top view of the base with both jaws seated, partly
squeezed open (the arms of both halves, the end arms, the tab slots under the jaw bars, the pads
and the springs); a section along Y through a working arm of half A (the rear curves with their
skins and keys, both jaw bars, the tab through its slot, the clamp gap, the opening travel and the
stop face of the pad); the jaw seen from its face side; a skin key beside its key slot; and a tab
in its slot with its retention features. The sheet is drawn from `SprueHolderLayout`,
`RearProfile`, `JawDesign` and the default input at 8 px per mm, with the details larger, so it
follows the model.

Both files are generated by the `sprue-holder-diagrams` executable and are checked by the tests, so
regenerate and commit them when the model or the glossary changes:

```
swift run sprue-holder-diagrams
```

The glossary lives in `Sources/SprueHolderModels/Diagrams/Glossary.swift` (`HolderPart`), and the
drawing code in `SVG.swift` and `OverviewDiagram.swift` beside it. The diagram code reads
numbers from `SprueHolderLayout`, `RearProfile`, `SpringDesign` and `JawDesign` and writes plain SVG
text; it builds no geometry.

## Parameter help

A parameter can show a `?` button next to its label that opens a popover with a short text and, for
most parameters, a diagram. Every parameter on the page has help. The Base frame, Springs, Rear
skin, Jaw and Jaw connection parameters have text and a diagram, and the Printer, Colors, Test spring
grid and Assembly preview parameters have text only, because a drawing would add nothing. The
Retention diagram shows both modes side by side, a crush rib and a detent bump in its dimple, and
the Retention depth diagram marks the depth in both. Everything lives in
`Sources/SprueHolderModels/Diagrams/`:

- `HelpCatalog.swift` has one entry per parameter: the label, the section, the text and, unless the
  entry is text only, the diagram id, the caption and the alt text of the diagram.
  `HelpCatalog.help(for:)` builds the `ParameterHelp` of the Cadova fork from it, with no image for a
  text-only entry.
- `ParameterDiagrams.swift` draws the diagram of each id as a 560 by 360 px SVG from the layout and
  the default input. It holds the frame, the shared helpers and the Springs diagrams;
  `BaseFrameDiagrams.swift`, `SkinDiagrams.swift`, `JawDiagrams.swift`, `GrooveDiagrams.swift` and
  `ConnectionDiagrams.swift` hold the diagrams of the other sections.
  Text is at least 19 px, because the page scales the image to about 360 px wide.

To add help for a parameter:

1. Add its entry to `HelpCatalog.entries` and draw its diagram in `ParameterDiagrams`. For a text-only
   entry leave out the diagram, caption and alt text, and skip steps 2 and 3.
2. Generate the images:

   ```
   swift run sprue-holder-diagrams
   ```

3. Add `.copy("help-<id>.svg")` to the resources of the `SprueHolderResources` target (`Sources/Resources`) in `Package.swift`.
   The file must be flat in the target root, because the web build finds resources by name. Add the
   line after the file exists: SwiftPM does not build with a missing resource.
4. Pass `help: HelpCatalog.help(for: "<label>")` on the parameter in `Sources/sprue-holder/main.swift`,
   and commit the images with the code.

The first argument of the executable is the docs directory (default `docs`) and the optional second
one is the resource directory (default `Sources/Resources`). The tests check that the
committed files match what the code generates, that each file is declared in `Package.swift`, and that
the page passes the help for exactly the catalog labels.

## Development

```
swift build
swift test
swift run sprue-holder
```

### The customizer page and the Cadova fork

The page groups its parameters into collapsible sections (Base frame, Springs, Rear skin, Jaw, Jaw
connection, Printer, Colors, Assembly preview and Test spring grid) and has a search
box above them. Each parameter says which section it belongs to with `section:` in
`Sources/sprue-holder/main.swift`; a test checks that every parameter is placed.

Sections, and the help popover that later tasks add to each parameter, are not in a Cadova release
yet. Until they are, the project builds Cadova from the fork's branch `help-and-sections`
(`https://github.com/XeresRazor/Cadova.git`, set in `Package.swift`), from source. The first build
is slow. To pick up new commits on that branch, run `swift package update cadova` (or
`swift package resolve`), then commit the changed `Package.resolved`.

The default depth is 57 mm. `validated()` raises a smaller depth to the smallest depth at which
every tab slot keeps the slot wall between it and its arm tip (56.65 mm at the defaults), and raises
the width so that every working arm holds its tab slot with 1.2 mm of arm on each side, which four
and five arms per half need.

The default values are starting points. Tune the spring beam lines (the wall of a spring run in printed lines; the thickness is the lines times the line width, limited to 3 mm), the number of folds, the preload, the clearances,
the slot clearance and the retention depth from test prints.
