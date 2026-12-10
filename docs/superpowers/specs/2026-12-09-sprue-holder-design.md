# Sprue holder design

A parametric holder for model kit sprues (runners), written in Swift with Cadova and published as a
web customizer at https://xeresrazor.github.io/SprueHolder/. It replaces a single-material block
holder that fits only a narrow range of sprue thicknesses.

## Goals

- Hold any edge of a sprue upright, over a reasonable range of thicknesses, using soft clamp faces
  and spring pressure.
- Work like reversed tweezers: normally closed, and squeezing the base opens the jaws.
- Print as three parts with no support-heavy assembly: one base and two identical jaw inserts.
- Let a user tune the size, the spring behavior, the jaw grooves and the fits so the printed part
  can be optimized for their printer and materials.

## Parts

Three prints make one holder.

| Print | Count | Material | Contents |
|---|---|---|---|
| Base | 1 | PETG | Two interleaved E-shaped halves joined by serpentine springs, and two jaw heads |
| Jaw insert | 2, identical | PLA backbone, TPU face | Flat plate with a grid-grooved face, and a snap plug |

### Glossary

Every document, diagram and parameter help names the parts the same way. The names, their numbers
and one-line definitions are in `docs/glossary.md`, generated from `HolderPart`. The overview
diagram `docs/diagrams/overview.svg` labels each part with its number.

| Group | Parts |
|---|---|
| Base (PETG) | 1 Base, 2 Half A, 3 Half B, 4 Spine, 5 Arm, 6 Guide gap, 7 Relief gap, 8 Pad |
| Spring (one per arm) | 9 Spring, 10 Run, 11 Turn, 12 Fold gap |
| Jaw head (one per half) | 13 Jaw head, 14 Leg, 15 Bridge, 16 Back wall, 17 Ledge, 18 Pocket, 19 Plug slot, 20 Hook room, 21 Exit shaft |
| Jaw insert (PLA with a TPU face) | 22 Jaw insert, 23 Backbone, 24 Face, 25 Groove, 26 Plug, 27 Prong, 28 Hook, 29 Neck, 30 Relief slot |
| Motion | 31 Squeeze axis, 32 Clamp gap, 33 Opening travel |

A spring's run is one straight piece of the serpentine. It is not the squeeze travel, which the
`Opening travel` parameter sets.

### Base

The base is one print containing both halves. One E has its spine at the bottom and its arms
pointing up. The other E has its spine at the top and its arms pointing down. The arms interleave.
The only connections between the halves are the serpentine springs. Between the arms there is a
sliding clearance, so the halves move freely along the squeeze axis (Y) and are guided by the arms.

Each half carries one jaw head: a raised U-shaped bracket whose two ends stand on two adjacent arms of
its own half, so it bridges over the opposing arm between them, with the hook room as clearance
beneath it. Nothing is printed unsupported above the other half: anything suspended over an
opposing arm is a bar along X, perpendicular to the arms, held up by its own half's arms on both
sides. Each head also lies within its own arms in Y: the back wall of the head ends at or before
the arm tip, so no part of it hangs past the tip over the opposing arm. The head of the half that owns the left central slot spans from that slot to the slot after
the right central slot, and the other half's head mirrors it, so the two heads are asymmetric. The
jaw faces are centered on the middle of the two central slots, which lies inside both heads. The
jaw heads sit on opposite sides of the clamping gap, which is at the middle of the base depth. The
head of the bottom half is above the gap and the head of the top half is below it. Squeezing the
halves together moves the first head up and the second down, which opens the gap. Releasing the
halves lets the springs close it.

The springs are serpentines: straight runs along X joined by round U-turns, like a folded
printed compression spring. Each arm tip has one spring running along Y between the tip and the
spine of the opposite half, centered on its arm, with its runs spanning the arm width less a
margin on each side. The wall has a constant thickness along its path, so a one-line spring is one
straight printed line, and the wall thickness maps directly to line counts. Compressing the base
closes the gaps between the runs and bends each run a little. Each run is a beam held at
both ends by the turns, displaced by `delta = (opening travel + preload) / (folds - 1)` per gap, with a peak
strain of about `3 * t * delta / span^2` (`SpringDesign.estimatedStrain`). The span lies between the
run width `W` and the straight run between the turn centers, `W - 2t - gap`, so at the defaults
the strain is between 3.6 and 8.2 percent. The spring grid decides the real limit.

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

### Guides, thumbrests and stops

The springs allow motion in every direction, so the base halves are constrained by their geometry.

- **Alternating arm guides (X).** The gaps between the slots, from left to right, go in pairs: two
  guide gaps, then two relief gaps, then two guide gaps, and so on. At the defaults the gaps are
  guide, guide, relief, relief, guide. A B arm that sits between two guide gaps (the first B arm)
  is held between two A arms with the guide clearance on both sides. The arms next to a pair of
  relief gaps have the relief clearance on that side, and the arm between two relief gaps has
  relief clearance on both sides. The guide pairs are spread along X, so the base cannot rack
  sideways while every arm keeps a clearance that prints in place. The guide gap is the guide
  clearance and the relief gap is the relief clearance.
- **Thumbrest pad.** Each half has a raised thumbrest pad: a solid block on the half's own central
  arm and its spine, from the bed up. Its top stands the Z clearance plus the thumbrest height above
  the arms. The pad stands on its own arm and overhangs nothing. The thumbrest height is at least
  the hook room plus the ledge thickness minus the Z clearance, so the pad top is never below the
  ledge top and the pad always meets the back wall of the opposite head instead of sliding under it.
  The two halves squeeze toward each other from opposite sides.
- **Z constraint.** Each head straddles an arm of the opposite half, so that arm cannot lift past it
  by more than the hook room. The base lying on its bed constrains the other direction. Together
  they hold the halves in the same plane while the springs flex.
- **Maximum opening.** The pad's inner edge faces the back wall of the jaw head on the opposite
  half. After the opening travel, the pad contacts that back wall and stops the squeeze. The opening travel is the
  gap between the two once the jaws are installed and preloaded, and the springs are designed to
  travel further than the opening travel plus the preload so that they never reach their own limit.

### Jaw insert

Each insert prints flat with the clamping face up, as one multi-material part. A PLA plate is the
structural backbone. A TPU layer on top is the contact surface and carries a perpendicular grid of
vertical and horizontal grooves. The insert is turned 90 degrees for installation, so the clamping
face stands vertically and the sprue is held upright between the two faces. The clamp load acts
across the printed layers, which is the strong direction for compression.

The two inserts are the same part. One faces each way because they sit on opposite sides of the gap.

### Assembly and preload

The printed base has its jaw pockets closer together than the two inserts need. The inserts are
thicker than the pocket gap, so seating both of them forces the springs to deflect. That
deflection is the preload.

1. Seat the first jaw insert in its pocket.
2. Squeeze the base to open the pockets and separate the jaw positions.
3. Seat the second jaw insert.
4. Release the base. The springs return it to its resting position with the jaws pressed against
   each other.

## Jaw retention

The jaw insert snaps into the base so that an intact jaw cannot be removed, and a broken jaw can be
cleared and replaced.

- **Plug.** Each insert has a PLA plug with two prongs and a gap between them. Each prong
  has an outward hook with a ramp on the entry side and a flat locking face on the back.
- **Pocket.** The pocket is open at the top, for the insert, and open at the bottom. Its floor is a
  ledge with a through slot sized for the plug.
- **Install.** The insert drops straight down in Z. The ramps squeeze the prongs together as they
  pass through the slot, and the prongs spring out below the ledge. The flat faces then lock under
  the ledge, so pulling up on the jaw cannot release it. A shoulder on the insert stops it from being
  pushed through, so pushing down cannot remove it either.
- **Break point.** The plug has a thin neck just above the ledge. An overloaded jaw breaks at the
  neck, which leaves the hooks intact and keeps the damage out of the base.
- **Replacement.** The jaw body lifts out. The plug stub is held below the ledge by its hooks, which
  only block upward motion. Pushing the stub down from above clears it out the open bottom of the
  pocket and down a vertical shaft cut through the arms under the slot, so it falls out of the
  base. A new insert then drops in.

The plug prongs are PLA, which is brittle. They flex once during installation. The default hook
depth is small for that reason and is tuned from test prints.

## Parameters

Every default lives in `SprueHolderInput.defaults` and every range in `SprueHolderLimits`. The
defaults below are starting values to be tuned from the first prints.

### Base

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Width | 70 mm | 40 to 160 mm | Overall size along X |
| Depth | 57 mm | 30 to 120 mm | Overall size along Y, at rest. At least twice the sum of the spine thickness, the spring length, the insert thickness less half the preload, and the head wall (56.5 mm at the defaults), so each head lies within its own arms. A larger need raises the depth, even past the range |
| Height | 8 mm | 4 to 15 mm | Base thickness along Z. The base is a low plate; the jaws stand above it |
| Arms per half | 3 | 2 to 5 | The E shape. The arm width is derived: the arms and their gaps fill the width |
| Spine thickness | 6 mm | 3 to 15 mm | |
| Guide clearance | 0.25 mm | 0.1 to 0.5 mm | Gap on the bearing side of each arm |
| Relief clearance | 0.8 mm | 0.4 to 2 mm | Gap on the opposite side. Always larger than the guide clearance |
| Thumbrest height | 6 mm | 3 to 15 mm | The pad top stands this far above the Z clearance over the arms. Raised to at least the hook room plus the ledge thickness minus the Z clearance (4.75 mm at the defaults) |
| Z clearance | 0.4 mm | 0.15 to 0.6 mm | The pad's height above the arms, and the gap between the underside of the guide bridges of the test piece and the arms beneath them |

### Springs

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Beam lines | 2 | 1 to 8 | Main control of spring stiffness. The wall of a spring run in printed lines; the thickness is lines times the line width (Printer section, 0.42 mm by default, so 0.84 mm), limited to 3 mm |
| Spring length | 14 mm | 8 to 40 mm | Length of each spring along Y at rest, which is the gap between an arm tip and the opposite spine |
| Folds | 6 | 2 to 16 | The number of straight runs in each serpentine spring. More folds make a softer spring with more travel. Lowered to the largest count with `folds * beam thickness + opening travel + preload + (folds - 1) * 0.2 <= spring length` (at least 2), so the folds do not touch before the full squeeze and a 0.2 mm gap remains; raised to the smallest count at which the turns are flush with the run ends. The gap between runs is `(length - folds * thickness) / (folds - 1)`, 1.79 mm at the defaults |
| Spring edge margin | 0.5 mm | 0.2 to 3 mm | How far the spring runs stop short of the edge of their arm. The runs span the arm width less twice this |
| Opening travel | 6 mm | 2 to 15 mm | Squeeze travel from the installed, preloaded state to fully open. Sets the gap between each thumbrest pad and the back wall of the opposite jaw head. Opening travel plus preload must stay under 60 percent of the spring length |
| Line width | 0 (automatic) | 0 to 1.2 mm, step 0.01 | The width of one printed line of a spring wall in the spring grid. A nonzero value below 0.2 mm is raised to 0.2 mm. 0 means 1.05 times the nozzle diameter rounded to 0.01 mm (0.42 mm for a 0.4 mm nozzle); set it to the slicer's wall line width if that differs. The Nozzle size parameter sets the automatic value |

### Jaws

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Insert thickness | 6 mm | 3 to 15 mm | Backbone plus face layer. The backbone thickness is this value minus the face layer thickness |
| Preload | 1.5 mm | 0.5 to 4 mm | How far the installed jaws push the base halves apart from the printed rest position. The printed pockets are closer together than two inserts need by this amount |
| Face width | 16 mm | 10 to 60 mm | Limited to the room between the two heads' walls: at the defaults 17 mm. A wider base allows a wider face |
| Jaw height | 15 mm | 5 to 30 mm | How far the insert rises above the top of its jaw head |
| Pocket depth | 8 mm | 4 to 20 mm | How deep the insert sits in its head, above the ledge |
| Head wall thickness | 3 mm | 1.5 to 6 mm | Back and side walls of the jaw head |
| Face layer thickness | 1.6 mm | 0.8 to 4 mm | TPU, measured at the groove roots |
| Vertical grooves | 5 | 0 to 20 | |
| Horizontal grooves | 4 | 0 to 20 | |
| Groove width | 1 mm | 0.4 to 3 mm | |
| Groove depth | 0.6 mm | 0.2 to 1.5 mm | Never deeper than the face layer minus one wall |

### Retention

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Neck thickness | 1.2 mm | 0.6 to 3 mm | Sets the load at which a jaw breaks |
| Hook depth | 0.6 mm | 0.3 to 1.2 mm | |
| Prong thickness | 1.2 mm | 0.8 to 2.5 mm | |
| Prong gap | 1.5 mm | 0.8 to 3 mm | The gap that lets the prongs close |
| Ledge thickness | 2 mm | 1 to 4 mm | The pocket floor that the hooks lock under |
| Hook clearance | 0.15 mm | 0 to 0.5 mm | Gap between the hooks' locking faces and the underside of the ledge |
| Prong relief depth | 4 mm | 0 to 8 mm | How far slots beside the prongs reach up into the insert, so the prongs can flex without cracking. The slots also reach 0.5 mm in front of the prongs, so the prongs hang free of the plate and flex from this height. The face layer plus 0.9 mm stays in front of the plug, which leaves 0.4 mm of plate behind the face layer |
| Hook length | 2 mm | 1 to 4 mm | How far the plug reaches below the ledge. The head stands this much plus 1 mm above the arms |
| Plug clearance | 0.2 mm | 0.1 to 0.5 mm | Between the plug and the through slot |
| Pocket clearance | 0.15 mm | 0.05 to 0.4 mm | Between the insert body and the pocket |

### Assembly preview

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Assembly opening | 50 % | 0 to 100 %, step 5 | How far the assembly preview is squeezed open, from the installed state (0) to the full opening travel (100). The assembly is a preview, not a part to print |

The parameter is read only inside the Assembly model, so it appears only on that tab. The preview
squeezes the base by `preload + opening travel * opening`, with the opening limited to 0 to 1. At 0
the jaw faces just touch, and at 1 the pad of each half meets the back wall of the other half's jaw
head. The overview diagram shows the same default opening (`SprueHolderDesign.defaultPreviewOpening`).

### Colors

One color each for the PETG base, the PLA backbone and the TPU face. Colors do not change geometry.

`validated()` moves every value into its range and keeps dependent values consistent. Groove depth
stays within the face layer, the opening travel stays within the spring's travel, and the relief clearance
stays larger than the guide clearance. The depth keeps each head within its own arms, the thumbrest
height keeps the pad top at or above the ledge top, and the plug stays at least the face layer plus
0.9 mm behind the face, so the relief cut in front of the prongs never reaches the face layer.

## Code structure

The library follows the Gridfinity packages' split.

- `SprueHolderLimits`: the ranges.
- `SprueHolderInput`: the defaults and `validated()`.
- `SprueHolderDesign`: the entry point. It builds the base and the jaw insert from a validated input.
- `SprueHolderLayout`: the plain numbers behind the geometry: the gaps, the arm positions, the jaw
  and head positions, and the thumbrest extents. The geometry types read these, and the tests check
  them without building any geometry.
- `BaseDesign`: the two E bodies with their alternating arm guides, the thumbrests, and the jaw
  heads with their pockets and through slots.
- `SpringDesign`: the serpentine flexure.
- `JawInsertDesign`: the PLA backbone, the TPU face with its groove grid, and the plug.

The `sprue-holder` executable reads each parameter inside `Project(packageRelative: "Models")`, in
the order the page lists them, and reads a parameter only when the build uses it.

## Page models

- **Base.** One part, "Base", in the PETG color.
- **Jaw insert.** Two parts, "Backbone" (PLA) and "Face" (TPU), placed in the print orientation: flat
  with the face up. The download is one insert. Print it twice.
- **Assembly.** An optional preview tab that shows both inserts seated in the base, squeezed partly
  open (the Assembly opening parameter, 50 percent by default), for checking fits before printing.
  It is not a part to print.

## Testing

- Input tests: the defaults sit inside the limits, and `validated()` clamps and keeps dependent
  values consistent.
- Geometry tests on the built models:
  - The base is one connected body.
  - The two halves of the base never touch except at the springs. Each arm has the guide clearance
    on its bearing side and the relief clearance on the other, and the bearing sides alternate.
  - Each thumbrest pad stands on its own arm, its top is at or above the ledge top, and it overlaps
    the back wall of the opposite head in Z and in plan.
  - Each head lies within its own arms in Y, for every arm count and a range of widths and opening travels.
  - The prongs hang free of the plate in front of them, and are joined to the body only at the
    relief depth and at the neck.
  - The guide bridges of the test piece clear the arms beneath them by the Z clearance.
  - The assembly preview is squeezed by `preload + opening travel * opening`: at opening 0 the
    inserts just touch, at 1 the pad meets the opposite head's back wall (a larger squeeze overlaps
    it), and values outside 0 to 1 are clamped.
  - At the full opening travel the thumbrest contacts the back of the opposite jaw, and the springs are not
    at their own limit.
  - The inserts are thicker than the pocket gap by the intended preload.
  - The plug passes through the slot with the plug clearance, and its hooks sit below the ledge.
  - A broken plug stub can move down through the slot without touching the base.
- Build time: the slowest configuration in range builds within the budget for a browser build, as
  recorded for the Gridfinity customizers.

## Test models

Five extra Model tabs on the holder page print in minutes, so the mechanisms can be tuned and
reprinted before the full base is printed. They are tabs in the way the lidded bin has tabs for the
bin, the lid and the assemblies. They share the page's parameters, so values tuned on a test piece
are the values the full holder uses, and a tab can be reprinted on its own.

- **Test plate.** Every test piece on one bed, in one print job.
- **Test: snap fit.** A narrow insert and one jaw head on a plate, with the exit shaft. It tests the
  plug, the hooks, the neck, the ledge slot, the face grooves and the two materials.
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
- **Test: guides.** Two loose halves with two arms each and a bridge each, running along X over the other half's arm and supported by its own half's two arms. They test the guide and
  relief clearances, the print-in-place gaps, and the bridges trapping the opposite arms in Z.

The tabs have the materials as parts: the PETG pieces, the PLA backbone of the insert, and its TPU
face.

## Alternatives considered

- **Single multi-material print with the jaws printed in place.** Rejected because the jaws would
  need a gap between them to print, so they could not rest in contact under spring pressure.
- **Two identical halves joined by a slide-together lock.** Rejected once the base became a single
  print. The inserts supply the preload, so no lock between the halves is needed.
- **Pins or a top plate to retain the jaws.** Rejected because they add parts and tolerance work,
  and they do not offer a clean way to clear a broken jaw.
