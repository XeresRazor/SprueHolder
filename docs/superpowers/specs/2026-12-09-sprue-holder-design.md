# Sprue holder design

A parametric holder for model kit sprues (runners), written in Swift with Cadova and published as a
web customizer at https://xeresrazor.github.io/SprueHolder/. It replaces a single-material block
holder that fits only a narrow range of sprue thicknesses.

## Goals

- Hold any edge of a sprue upright, over a reasonable range of thicknesses, using soft clamp faces
  and spring pressure.
- Work like reversed tweezers: normally closed, and squeezing the base opens the jaws.
- Print as three parts with no support-heavy assembly: one base and two identical jaws.
- Let a user tune the size, the spring behavior, the jaw grooves and the fits so the printed part
  can be optimized for their printer and materials.

## Parts

Three prints make one holder: the base (a PETG core with a TPU rear skin, one multi-material print)
and two identical jaws (a PLA or PETG backbone with a TPU face). The parts, their materials and
their shapes are described in `2026-12-10-holder-redesign-design.md`, in "Parts".

### Glossary

Every document, diagram and parameter help names the parts the same way. The names, their numbers
and one-line definitions are in `docs/glossary.md`, generated from `HolderPart`. The overview
diagram `docs/diagrams/overview.svg` labels each part with its number. The glossary lists the parts
in five groups: Base (PETG core), Rear skin (TPU), Spring, Jaw (backbone plus TPU face) and Motion.

A spring's run is one straight piece of the serpentine. It is not the squeeze travel, which the
`Opening travel` parameter sets.

### Base

The base is one print containing both halves. One E has its spine at the bottom and its arms
pointing up. The other E has its spine at the top and its arms pointing down. The arms interleave.
The only connections between the halves are the serpentine springs. Between the arms there is a
sliding clearance, so the halves move freely along the squeeze axis (Y) and are guided by the arms.
Squeezing the halves together opens the clamp gap between the two jaws, and releasing the halves
lets the springs close it.

The arms, the end arms, the tab slots, the pads and the rear skin are described in
`2026-12-10-holder-redesign-design.md`, in "Base".

The springs are serpentines: straight runs along X joined by round U-turns, like a folded
printed compression spring. Each working arm tip has one spring running along Y between the tip and the
spine of the opposite half, centered on its arm, with its runs spanning the arm width less a
margin on each side. The wall has a constant thickness along its path, so a one-line spring is one
straight printed line, and the wall thickness maps directly to line counts. Compressing the base
closes the gaps between the runs and bends each run a little. Each run is a beam held at
both ends by the turns, displaced by `delta = (opening travel + preload) / (folds - 1)` per gap, with a peak
strain of about `3 * t * delta / span^2` (`SpringDesign.estimatedStrain`). The span lies between the
run width `W` and the straight run between the turn centers, `W - 2t - gap`, so at the defaults
(working arms 8.75 mm wide, runs spanning 7.75 mm, a 20 mm spring with 6 folds and a 10 mm squeeze)
the strain is between 8.4 and 53.2 percent. The upper value comes from the straight run between the
turn centers, only about 3.1 mm of the 7.75 mm span, and lies far above what PETG takes without
yielding, so the estimate is only a bound. The spring grid decides the real limit.

The gaps close as the base is squeezed, so the folds must not touch before the full squeeze: a 0.2 mm
gap remains at the full squeeze, `folds * t + (opening travel + preload) + (folds - 1) * 0.2 <= length`. The
fold count is lowered to fit, and the spring length raised when even two folds do not fit. Each
U-turn must also be flush with the run ends, `gap / 2 + t <= W / 2` with `W = arm width - 2 *
margin`, or the turns would overshoot into the neighbouring arm. `validated()` applies these steps
in order and stops at the first that satisfies the rule: raise the folds (up to the no-bottoming
maximum and 16), lower the spring length to the largest value that satisfies both rules, lower the
spring margin toward 0.2 mm, lower the beam thickness toward 0.6 mm (leaving at least 0.5 mm of
straight run). The depth floor and the layout use the final values.

The base prints flat on the bed. The springs flex in the XY plane, along the layers, which is the
strong direction for the material.

### Guides

The springs allow motion in every direction, so the base halves are constrained by their geometry.

- **Alternating arm guides (X).** The gaps between the arms follow a pattern of guide gaps (the
  guide clearance) and relief gaps (the relief clearance) that is symmetric about the middle of the
  base: the gap beside each end arm is a relief gap, and the gaps after it pair up as guide, guide,
  relief, relief, guide, and so on. Near each end of the base an arm lies between two guide gaps, so
  it is held between two arms of the other half with the guide clearance on both sides. The halves
  cannot rack sideways, while every arm keeps a clearance that prints in place. The exact pattern is
  in `2026-12-10-holder-redesign-design.md`, in "Arms and end arms".
- **Z constraint.** Each pad bridges the other half's arms, and each jaw bar spans both halves, so
  the halves cannot lift apart by more than the Z clearance. The base lying on its bed constrains
  the other direction. Together they hold the halves in the same plane while the springs flex.
- **Stops.** The pads, the stop and the opening travel are described in `2026-12-10-holder-redesign-design.md`, in "Pads
  and spines" and "Stops". The springs are designed to travel further than the opening travel plus
  the preload, so they never reach their own limit.

The jaws, their assembly and preload, and how they are held in their slots are described in
`2026-12-10-holder-redesign-design.md`, in "Jaw", "Retention" and "Assembly and preload".

## Parameters

Every default lives in `SprueHolderInput.defaults` and every range in `SprueHolderLimits`. The
defaults below are starting values to be tuned from the first prints.

### Base

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Width | 47.35 mm | 40 to 160 mm | Overall size along X. Raised so every working arm holds its tab slot with 1.2 mm of arm on each side: the default is the narrowest base for 2 arms per half |
| Depth | 64.35 mm | 30 to 120 mm | Overall size along Y, at rest. Raised to the smallest depth at which every tab slot keeps the slot wall between it and its arm tip (64.35 mm at the defaults, the default), even past the range |
| Height | 8 mm | 4 to 15 mm | Base thickness along Z. The base is a low plate; the jaws stand above it |
| Arms per half | 2 | 2 to 5 | The working arms of each E. The arm width is derived: the working arms, the end arms and their gaps fill the width |
| Spine thickness | 4 mm | 3 to 15 mm | |
| Guide clearance | 0.25 mm | 0.1 to 0.5 mm | The tight gap between two arms, which guides the halves along X |
| Relief clearance | 0.8 mm | 0.4 to 2 mm | The wider gap between two arms. Always at least 0.2 mm larger than the guide clearance |
| Thumbrest height | 4 mm | 3 to 15 mm | The pad crest stands this far above the arm top plus the Z clearance: the crest is at height + Z clearance + thumbrest height (12.4 mm at the defaults). At least the skin thickness plus 1 mm |
| Z clearance | 0.4 mm | 0.15 to 0.6 mm | The gap between the arms and the jaw bar, and between the arms and the underside of the pads and of the guide bridges of the test piece |

The End arm width and Rear radius parameters of this section are in `2026-12-10-holder-redesign-design.md`.

### Springs

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Beam lines | 2 | 1 to 8 | Main control of spring stiffness. The wall of a spring run in printed lines; the thickness is lines times the line width (Printer section, 0.42 mm by default, so 0.84 mm), limited to 3 mm |
| Spring length | 20 mm | 8 to 40 mm | Length of each spring along Y at rest, which is the gap between an arm tip and the opposite spine |
| Folds | 6 | 2 to 16 | The number of straight runs in each serpentine spring. More folds make a softer spring with more travel. Lowered to the largest count with `folds * beam thickness + opening travel + preload + (folds - 1) * 0.2 <= spring length` (at least 2), so the folds do not touch before the full squeeze and a 0.2 mm gap remains; raised to the smallest count at which the turns are flush with the run ends. The gap between runs is `(length - folds * thickness) / (folds - 1)`, 2.99 mm at the defaults |
| Spring edge margin | 0.5 mm | 0.2 to 3 mm | How far the spring runs stop short of the edge of their arm. The runs span the arm width less twice this |
| Opening travel | 8 mm | 2 to 15 mm | Squeeze travel from the installed, preloaded state to fully open. Sets the gap between the front face of each pad and the back of the other half's jaw bar. Opening travel plus preload must stay under 60 percent of the spring length |
| Line width | 0 (automatic) | 0 to 1.2 mm, step 0.01 | The width of one printed line of a spring wall in the spring grid. A nonzero value below 0.2 mm is raised to 0.2 mm. 0 means 1.05 times the nozzle diameter rounded to 0.01 mm (0.42 mm for a 0.4 mm nozzle); set it to the slicer's wall line width if that differs. The Nozzle size parameter sets the automatic value |

### Rear skin, Jaw and Jaw connection

These sections are in `2026-12-10-holder-redesign-design.md`, in "Parameters".

### Assembly preview

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Assembly opening | 50 % | 0 to 100 %, step 5 | How far the assembly preview is squeezed open, from the installed state (0) to the full opening travel (100). The assembly is a preview, not a part to print |

The parameter is read only inside the Assembly model, so it appears only on that tab. The preview
squeezes the base by `preload + opening travel * opening`, with the opening limited to 0 to 1. At 0
the jaw faces just touch, and at 1 the pad front of each half meets the back of the other half's
jaw bar. The overview diagram shows the same default opening (`SprueHolderDesign.defaultPreviewOpening`).

### Colors

One color each for the PETG core, the TPU skin, the jaw backbone and the jaw face. Colors do not
change geometry.

`validated()` moves every value into its range and keeps dependent values consistent: the opening
travel stays within the spring's travel, the relief clearance stays larger than the guide
clearance, and the spring settings are fitted to the arm width as described under Base. The rules
for the slots, the end arms, the skin keys and the grooves are in `2026-12-10-holder-redesign-design.md`.

## Code structure

The library follows the Gridfinity packages' split: `SprueHolderLimits` holds the ranges,
`SprueHolderInput` the defaults and `validated()`, `SprueHolderLayout` the plain numbers behind the
geometry (which the tests check without building any geometry), and `SpringDesign` the serpentine
flexure. The other geometry types are listed in `2026-12-10-holder-redesign-design.md`, in "Code and documents".

The `sprue-holder` executable reads each parameter inside `Project(packageRelative: "Models")`, in
the order the page lists them, and reads a parameter only when the build uses it.

## Page models

The Base, Jaw, Assembly and test model tabs are described in `2026-12-10-holder-redesign-design.md`, in "Page models and
test models". The Assembly tab is a preview, not a part to print.

## Testing

- Input tests: the defaults sit inside the limits, and `validated()` clamps and keeps dependent
  values consistent.
- Geometry tests on the built models:
  - The base is one connected body.
  - The two halves of the base never touch except at the springs. The guide and relief gaps follow
    the pattern described under Guides.
  - The guide bridges of the test piece clear the arms beneath them by the Z clearance.
  - The assembly preview is squeezed by `preload + opening travel * opening`, and values outside 0
    to 1 are clamped.
  - At the full opening travel the springs are not at their own limit.
  - The tests of the slots, the jaws, the pads and the rear skin are listed in
    `2026-12-10-holder-redesign-design.md`.
- Build time: the slowest configuration in range builds within the budget for a browser build, as
  recorded for the Gridfinity customizers.

## Test models

Extra Model tabs on the holder page print in minutes, so the mechanisms can be tuned and reprinted
before the full base is printed. They are tabs in the way the lidded bin has tabs for the bin, the
lid and the assemblies. They share the page's parameters, so values tuned on a test piece are the
values the full holder uses, and a tab can be reprinted on its own. The test plate and the rear
skin piece are described in `2026-12-10-holder-redesign-design.md`.

- **Test: spring.** Two parallel serpentine springs between two blocks, one spring in each of two
  adjacent arm widths, as in the base where all the springs act in parallel. It tests stiffness,
  travel and fatigue.
- **Test: spring grid.** A grid of the two-spring samples, set by two ranges. The spring thickness
  varies along X from a minimum to a maximum number of printed lines (1 to 3 by default), one column
  per line count, and the thickness is the line count times the line width (0.42, 0.84 and
  1.26 mm at a 0.4 mm nozzle). The line width is the `Line width` parameter, or 1.05 times the
  nozzle diameter rounded to 0.01 mm when that is 0 (slicers print lines wider than the nozzle: 0.42
  mm outer and 0.45 mm inner wall on a 0.4 mm nozzle). The thickest spring is at most the arm width minus 1 mm, so a wall
  fits in its arm. The base thickness (the height of the blocks and springs) varies along Y from a
  start to an end in a chosen number of variations (4 to 8 mm in 3 variations by default), evenly
  spaced and rounded to 0.1 mm, so the label shows the printed value; a small range with many
  variations has fewer rows. Each sample carries raised text on its two end blocks, `w2` for the
  spring thickness, the number of printed lines (the thickness is that many lines times the line
  width), and `t6.0` for the base thickness in mm (one decimal). The text is 5.25 mm tall and 0.6 mm high. It
  uses Orbitron, bundled with the package under the SIL Open Font License because the web customizer
  has no system fonts. All six static weights (Regular to Black) are embedded and the weight is a
  page parameter, Bold by default.
- **Test: guides.** Two loose halves with two working arms and an end arm each, and a bridge each,
  running along X over the other half's arm and supported by its own half's two arms. They test the
  guide and relief clearances, the print-in-place gaps, and the bridges trapping the opposite arms
  in Z.

The tabs have the materials as parts: the PETG pieces, and the rear skin where a piece has it.

## Alternatives considered

- **Single multi-material print with the jaws printed in place.** Rejected because the jaws would
  need a gap between them to print, so they could not rest in contact under spring pressure.
- **Two identical halves joined by a slide-together lock.** Rejected once the base became a single
  print. The jaws supply the preload, so no lock between the halves is needed.
- **Pins or a top plate to retain the jaws.** Rejected because they add parts and tolerance work,
  and they do not offer a clean way to clear a broken jaw.
