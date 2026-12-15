# Sprue holder: base, jaws and rear skin

The shape of the sprue holder, with swappable full-width jaws, a softer rear surface and
rounded outlines. This document describes the holder's base, jaws, retention, thumb pads and stops.
`2026-12-09-sprue-holder-design.md` describes the springs, the arm guides, the line-width rules, the
customizer sections and the help system, which this design uses as they are.

## Goals

- Make jaws easy to swap: to replace a broken jaw, or to try a variant jaw design. No hook, no
  permanent snap.
- Keep the base simple: plain interleaved arms with a slot in each working arm, and nothing raised
  above the arms but the two pads.
- Give each jaw the full width of the holder, so it grips along the whole width and is one simple
  bar.
- Make the rear of the holder, the thumb pads and the backs of the spines, one comfortable curved
  surface in a soft material.
- Round the outline of the holder in plan and in the jaws.
- Keep the rules that make it printable: the base prints flat with no supports, and nothing hangs over
  an opposing arm unless it is a bar along X held by its own half's arms on both ends.

## Parts

Three kinds of print make one holder.

| Print | Count | Material | Contents |
|---|---|---|---|
| Base core | 1 | PETG | Two interleaved E-shaped halves joined by serpentine springs, end arms, slots, pad and spine cores |
| Rear skin | 1, in the base print | TPU | The soft surface over each pad and around the back of each spine, from the crest down to half the base height, locked to the core by keys |
| Jaw | 2, identical | Backbone PLA, PETG or similar; face TPU | A full-width bar with a face of raised pads and one tab per slotted arm |

The base is one multi-material print: the core and the skin are two parts of the same 3MF, laid out
for a multi-material printer. The core is PETG for the springs. The skin and the jaw faces are TPU.
The skin starts at half the base height, so its lowest point lies above the core's: PrusaSlicer,
Bambu Studio and OrcaSlicer group 3MF objects whose lowest points differ as the parts of one object,
so the core and the skin load as one object with two parts rather than as two objects.

The Multi-material setting (the Output section, on by default) gives these parts. With it off, the
page fuses each piece into one solid for a single filament, with the same geometry: the core and
the skin are one part named Base in the core color, and the backbone and the face one part named Jaw
in the backbone color. The slot sweep follows the switch: on, it has the part Slot plate (the plate with its holes) in the core color and the part Slot labels (the raised label text) in the backbone color; off, the plate and the labels are one part, Slot plate, in the core color. The fused part is a Cadova union of the touching solids, so it is one
connected manifold solid with no faces left inside it, and its volume and bounds are those of the
parts.

### Glossary

The glossary (`docs/glossary.md`, generated from `HolderPart`) names every part with a number:

| Group | Parts |
|---|---|
| Base (PETG core) | Base, Half A, Half B, Spine, Arm, End arm, Tab slot, Guide gap, Relief gap, Pad, Crest, Rear curve |
| Rear skin (TPU) | Rear skin, Skin key, Key slot |
| Spring | Spring, Run, Turn, Fold gap |
| Jaw (backbone plus TPU face) | Jaw, Jaw bar, Backbone, Face, Groove, Tab |
| Motion | Squeeze axis, Clamp gap, Opening travel |

The overview diagram and the parameter diagrams label the parts with these names and numbers.

## Base

### Arms and end arms

Each half is an E: a spine along X and `Arms per half` working arms pointing at the other half. The arms of the two halves interleave. Left to right the arms are: half B's end arm, then A, B, A, B,
and so on over the working arms, then half A's end arm. With 2 arms per half that is 6 arms. Each half also has one end arm, narrower than a working arm, on the outer side of the
outermost working arm of the other half: half A's end arm is at the right edge and half B's at the
left edge. An end arm is solid and as long as a working arm, unless the end relief has to start
further forward (see Pads and spines): then the end arm stops short so that at the full squeeze its
tip stays clear of the relief. It carries no slot and no spring. It covers the side of the outermost spring of the other half, so no spring is visible from the
side. The front end (the tip) of an end arm is rounded in plan with the `Rear radius`.

In plan the core has no sharp corner where the printer would have to turn abruptly:

- **Arm roots.** Where an arm meets its own spine, the inside corner is filled with a quarter round
  of the `Pocket corner radius`, through the height of the arms, tangent to the side of the arm and
  to the spine face. Every working arm has one on both sides and each end arm on its inner side,
  wherever a lane of the other half's working arm and spring runs beside the arm. Seen from the other
  half, it is the inside corner of the pocket its spring stands in. The side of the outer working
  arm that faces the other half's end arm has none: behind the end relief the pad fills that lane
  at the spine. The fillet reaches across the gap toward the other half's spring and stays 0.1 mm
  clear of it (see Base frame below); the default 0.65 mm is the largest the defaults allow.
- **Arm tips.** Both corners of the tip of every working arm are rounded with the `Arm tip radius`
  (0.5 mm), through the height of the arm. The radius is at most the `Spring edge margin`, so the
  first run of the spring stands on the flat part of the tip over its whole width and never over a
  removed corner. The end arm tips keep the `Rear radius`.
- **Spring roots.** See Springs and guides.

Fillets only add material in inside corners, never beyond the outline of an arm, and only remove
material at outside corners, so the base still prints flat with no supports. With all three radii
at 0 the core is the one with square corners.

The end arms are connected to their own spine only. They count as arms of the gap pattern. The gap
pattern is symmetric: counted from the nearer end, the outer gap beside an end arm is the relief
clearance, and the gaps after it pair up as guide, guide, relief, relief, guide, and so on. With 2 arms
per half the gaps are relief, guide, guide, guide, relief; with 3 they are relief, guide, guide,
relief, guide, guide, relief. Turned 180 degrees about the
center of the holder, the layout is the same with the halves swapped, so one jaw fits both halves. At
each end, the second working arm lies between two guide gaps, so each half has an arm held between
two arms of the other half, which keeps the halves in line along X.

### Tab slots

Each working arm has one tab slot: a rectangular hole through the full height of the arm, at the jaw
position along Y. The slot is `Tab thickness + Slot clearance` long in Y and `Tab width + Slot
clearance` wide in X. It is centered in the arm in X, and the arm leaves at least 1.2 mm on each side
of it in X (the arm is 8.75 mm wide at the defaults, with the 6 mm tab width, so the arm leaves exactly 1.2 mm on each side). The `Slot wall` is the
arm material between the slot and the arm tip along Y (3 mm), and the slot is at least that far from
the spring end, so the arm around it stays strong. The tabs of one jaw all pass through the
slots of one half.

The two halves' slots sit on opposite sides of the clamp gap, so each half's jaw faces the other. At
rest the faces overlap by the `Preload`: the slots are positioned so that, with both jaws installed,
the base is held open by the preload. Installing the second jaw needs the base squeezed open, as in
the assembly steps below.

### Springs and guides

The serpentine springs, the guide and relief gaps, the Z clearance and the alternating-arm rule are
described in the springs and guides sections of `2026-12-09-sprue-holder-design.md`. The springs are
the only link between the halves.

The first run of a spring lies along its arm tip and the last run along the opposite spine. Each of
these end runs meets its face at its two ends, and the `Spring root fillet` (0.5 mm) blends both
into the face, through the height of the spring (`SpringDesign.rootFillets`):

- At the free end of the run, a fillet fills the inside corner between the end of the run and the
  face. On a spine it is a quarter round tangent to both. On an arm tip whose corner is rounded
  closer to the run than the fillet radius (at the defaults the arm tip radius equals the margin, so
  the rounding starts right at the run's end), the fillet circle touches the end of the run and the
  rounded corner instead, so the side of the arm, the rounded corner and the fillet make one smooth
  curve that stays within the arm. Beside a square tip corner the fillet is at most the spring edge
  margin.
- Where the run turns away from the face, a fillet fills the narrow wedge between the outer curve
  of the turn and the face, tangent to both. Its radius is the spring root fillet, at most a quarter
  of the outer radius of the turn (0.58 mm at the defaults, so the 0.5 mm fillet fits), so it ends on
  the face within the width of the spring.

Each fillet reaches `SpringDesign.fuse` into the face and into the beam, as the runs do, so the
spring and the base are one solid. On a spine the fillet at the free end of the run and the root
fillet of the neighbouring arm can meet in the gap between them: at the defaults, beside a guide gap,
the 0.75 mm between the spring and the arm becomes one rounded channel.

### Pads and spines

The pad of each half is a full-width solid on the half's spine and arm roots. Its length is not a
parameter: the front face of the pad sits `Opening travel + Preload` short of the back of the other
half's jaw bar, so the stop works (the pad is 20.18 mm long at the defaults). Its profile along Y, seen
from the side, is a rounded ramp: a crest near the arms and a smooth descent over the spine to the
back edge. The pad grows by half of any change of the depth. The crest stands the Z clearance plus the `Thumbrest height` above the arm top, so it
is at `Height + Z clearance + Thumbrest height` (12.4 mm at the defaults). The pad bridges over the arm
tips and springs of the other half, which reach into the pad zone, with the Z clearance beneath it.
A pad is a bar along X held by its own half's arms and spine on both ends of each bridge, so it needs
no support.

The rear curve is one smooth curve in the YZ plane: from the crest, down the ramp, over the back of
the spine, and down to the bed. At the bed the curve is vertical, so the back of the spine has no
overhang. In plan, the rear corners of the base are rounded with the `Rear radius`, and so are the
tips of the end arms (with at most half the end arm width). The rear curve and the plan radius
together give the whole back of the holder a rounded shape. The rounding of a rear corner cuts
through everything of the half that lies in the corner (spine, pad, end arm and skin), with the full
radius even where it is larger than the spine thickness.

The core under the skin follows the same curve, offset inward by the `Skin thickness`. Below the
start of the skin, at half the base height (`SprueHolderLayout.skinStartZ`), the core follows the
rear curve itself down to the bed (`RearProfile.coreSurface`), so the outline of core and skin
together is the rear curve from the crest to the bed.

The core keeps at least 1 mm (`SprueHolderInput.keyWall`) over the lanes cut under the pad for the
other half's working arms and springs, which run from the spine to the pad front up to the jaw bar
bottom. The curve runs from the pad front to the bed when that holds. On a long pad or a low crest
it would dip toward the lanes, so the curve runs from the longest front that keeps the 1 mm, and the
crest stays flat from there to the pad front (`RearProfile.curveFront`). The thumbrest height is at
least the skin thickness plus 1 mm, so a flat crest always keeps the core.

The other half's end arm slides under the pad at the outer side of the base, which is open, so the
pad there has a relief instead of a bridge: a recess up to the jaw bar bottom at its back wall, with
a roof rising at 45 degrees toward the front, which prints without support. The relief starts where
the end arm tip is at the full squeeze, less 0.5 mm. Its roof keeps at least 1 mm of core under the
skin; where it would not, the relief starts further forward (`RearProfile.reliefStart`) and the end
arms are shorter to match (`SprueHolderLayout.endArmY(of:)`). At the defaults both apply: the
rear curve starts 6.3 mm from the back with the crest flat in front of it, the relief starts 1.3 mm
behind the pad front, and the end arms are 2.4 mm shorter than the working arms.

### Rear skin

The rear skin is a TPU layer of constant thickness over the pad and the back of the spine, along the
rear curve from the crest down to half the base height and across the full width. Its bottom face is
horizontal at that height and rests on the core over its whole width: below it the rear is PETG,
following the same curve, which is vertical where it meets the bed, so the base still prints flat with
no supports. The skin starts there so that its lowest point differs from the core's and the slicers
group the two parts as one object (see Parts). It is locked to the core by modeled keys, not by slicer
overlap or adhesion. The core has dovetail-shaped key slots cut into its rear surface, running along X.
The skin has matching dovetail keys. The keys are a physical connection: the skin cannot pull away
from the core without breaking a key. The key slots and keys fill each other with no air gap, so both
materials are supported in every layer, and the skin and the core only touch at their surfaces. The
parameters are the key count along the curve and the key depth.

Every key slot keeps at least 1 mm of core around it: to the lane cut under the pad for the other
half's working arms, to the relief over the other half's end arm, to the start of the skin, to the
pad front and to the neighbor slots, so every key lies on the skin at least 1 mm above half the base
height. The keys therefore sit only on the parts of the curve where a slot keeps that wall
(`RearProfile.keyRanges`), which can leave out the stretch over the inner corner of the lane; they
take equal steps over those parts, the first and the last at their ends. At the defaults about 3 mm
of the 11 mm of curve the 1.7 mm skin covers takes keys, which holds 2 keys 0.6 mm deep; 1.7 mm is
the thickest skin on the default pad that keeps 2 keys at the 0.6 mm least key depth of the page.
Along X the
keys stop 2 mm short of each side and 1 mm past the rounded rear corners (`SprueHolderLayout.keyX`,
5 mm from each side at the defaults).

Above the start of the skin the skin wraps each rounded rear corner. The core is rounded a skin
thickness inside the outer corner there, about the same center, and the skin fills the band between,
so the rounded corner faces are TPU. The band meets the core at the arc, rests on the core at the
start height and ends at the side face of the base where the corner ends. Below the start the core is
rounded with the rear radius itself, so the corner faces are PETG. The corner cutters reach 1 mm past
the side, the back, the bed and the crest (`BaseDesign.cornerOvershoot`), so none of their faces lies
in a face of the half and the cut leaves no face without volume behind: at every arm count the core
ends a skin thickness short of the back above the start of the skin.

The skin and the core are separate parts of the 3MF so the slicer can assign a filament to each.

## Jaw

A jaw prints lying on its back, with the clamping face up. It is a multi-material part with a stiff
backbone and a TPU face. The backbone can be printed in PLA, PETG or a similar plastic, because the
geometry does not depend on the material.

- **Jaw bar.** The bar spans the full width of the holder. Installed, it stands upright and bridges
  over the arms of both halves. Its lower edge floats the Z clearance above the arms of the other
  half, so it never rubs them. Its height above the arm top is the jaw height, which follows the
  pads (below).
- **Face.** The TPU face covers the clamping side of the bar over its full width. It has raised
  pads on a base layer of the face layer less the `Pad height`, in `Pad rows` for every style, the
  groove width apart. The rows are counted from the top, the row farthest from the tabs: row i
  stands `max(floor, Pad height - i * Pad height step)` above the base layer, with
  `floor = min(Pad height, 0.4 mm)` (`JawDesign.rowHeight(_:)`), so the top row reaches the face
  plane and each lower row stops a step shorter of it, never lower than 0.4 mm unless the top row
  is. At the defaults (a step of 0.2 mm) 2 rows are 1 and 0.8 mm high and 3 rows 1, 0.8 and 0.6 mm.
  The clamping pressure is highest at the bottom of the jaws and tips their tops outward; the
  shorter pads at the bottom counter it. The circular rows, the staggered rows of the diamond
  included, step the same way. For `Pad style` Square and Rounded the pad cells are the `Pad
  columns` across the face and the `Pad length` up it: the columns fill the width from end to end
  with the groove width between them, so each cell is `w = (W - (n - 1) g) / n` wide for `n`
  columns (`SprueHolderInput.padWidth`), the first starting at the left edge and the last ending at
  the right edge, and the rows are stacked with no margin above or below, so the grooves are the
  gaps between neighbour cells. With Square a pad is its cell; with Rounded it is the capsule in its
  cell, with round ends of half the cell's smallest dimension, so a square cell gives a circle.
  With Circular the pads are circles of the `Pad diameter` placed by `PadLayout` with the groove
  width as the spacing. The pitch is the diameter plus the groove width; across the face as many
  fit as leave at least half the groove width to the edges, and the pattern is centered, so
  opposite margins are equal. `Pad arrangement` Square is a square grid with that pitch; Diamond is
  the same grid turned 45 degrees, the checkerboard of a square lattice with a step of the pitch
  divided by the square root of 2, so the nearest neighbours lie on the diagonals a pitch apart and
  every other row is offset by half the row pitch. The jaw height follows the pads: the face height
  the rows need (`SprueHolderInput.padFaceHeight(forRows:)`: the rows of the pad length and the
  grooves between them for Square and Rounded, `PadLayout.minimumFaceHeight(forRows:...)` for
  Circular) plus the Z clearance, raised to the next 0.01 mm. At least 8 mm, with the rows centered
  on the taller bar; rows that would make it taller than 32 mm are lowered to the most that fit.
  The defaults give 12 mm for Square and Rounded, 15.4 mm for Circular on the square grid and
  13.21 mm on the diamond. The face has at most 120 pads: the rows are lowered while the count is
  more (`SprueHolderLimits.maximumPads`). The pads under the rounded top corners are cut to the bar
  outline, and a cut pad whose top, inset by the slope at the height of its row, would not hold a
  0.4 mm circle is left out (`JawDesign.keptPads`, `topHoldsMinimumDisk`). `Pad slope` leans
  every pad wall inward from vertical by 0, 15, 30 or 45 degrees: the top outline is the base
  outline inset by the row's height times `tan(slope)`, and each pad is the exact frustum between
  the two outlines (`JawDesign.pad(base:height:)`, the convex hull of the two). The jaw prints face
  up, so a sloped pad narrows upward and never overhangs. Square pads with vertical walls, all of
  one height (no step, or one row), are the blocks left between the grooves and the margins, and
  that face is built by cutting the grooves and the margins into the layer.
- **Tabs.** One tab per working arm of the half that carries the jaw, extending down from the lower
  edge of the bar in the plane of the bar. Each tab passes through its tab slot. It is as long as the
  arm height plus the Z clearance, less the `Tab recess`, so the tab end is flush with or above the
  arm bottom, and never below. It cannot catch on a table. A tab is as thick as the backbone by
  default, and its back face is flush with the back face of the backbone, so the tabs lie on the bed
  when the jaw prints on its back. The
  face sits on the clamping side of the bar, above the arm, and has no tab.
- **Top corners.** Seen from the front, the two top corners of the bar are rounded with the
  `Jaw corner radius`.
- **Code.** The Jaw code setting, on by default, engraves a short code into the back face of the
  backbone; with it off the back face is plain. The code tells jaws of different
  settings apart and pairs the two jaws of one configuration. It is built from the validated
  settings as four fields in a fixed order with nothing between them, `<style><grid>H<height>S<slope>`
  (`JawCode.text(for:)`): the style (`S` Square, `R` Rounded, `C` Circular on the square grid, `D`
  Circular on the diamond); the grid, the pad columns and rows for Square and Rounded (`6x2`) or
  the pad diameter in mm and the rows for Circular (`4.5x3`, the diameter whole or with one
  decimal); `H` and the pad height of the top row in tenths of a mm, rounded half up (`H10` for
  1 mm); and `S` and the pad slope in degrees. The default jaw is `S6x2H10S0`; Rounded with 8
  columns, 3 rows, 1.2 mm and 15 degrees is `R8x3H12S15`; Circular on the diamond with 4.5 mm, 3
  rows, 1.2 mm and 45 degrees is `D4.5x3H12S45`. The style comes first and the slope last, so a
  Square code, which has `S` twice, reads back by position (`JawCode.fields(from:)`). The slot
  clearance and the pad height step are not in the code. The text is Orbitron Bold with letters
  3 mm high, centered across the bar and up it above the tabs, cut `min(0.6 mm, backbone thickness
  - 1 mm)` deep into the back face, so it lies on the bed when the jaw prints and reads left to
  right seen from behind the upright jaw. It keeps 2 mm from every edge of the back face and from
  the rounded top corners: a code too wide at 3 mm is made smaller, down to 2 mm, and one that
  does not fit at 2 mm is left out (`JawCode.layout`). The TPU face has no code, and the plain test
  jaw of the slot sweep has none.
- **Removal.** A tab pushed from underneath, through the end of its slot, moves the jaw up and out.
  The tab has no hook, so it can be lifted straight out of the slot.

The two jaws are the same part. One faces each way because they sit on opposite sides of the gap.

### Retention

The jaw is held in the slots by a plain clearance fit and by the squeeze pressure.

- **Plain tabs.** Each tab is a rectangular block, the `Tab width` by the `Tab thickness`, from the
  tab end up to the bar, with nothing on its faces or edges. The slot walls are smooth.
- **Clearance fit.** Each slot is the tab plus the `Slot clearance` in X and in Y (0.35 mm by
  default), so a seated tab has half the clearance free on each side and the jaw slides in and out
  by hand. The jaws must be removable, so the fit is never a press fit.
- **Squeeze pressure.** The squeeze acts along Y, across the tabs, while the tabs pass through the
  slots along Z. The clamping force and the preload press each tab against its slot wall, so even a
  loose jaw stays seated while the holder is in use.
- **Print.** A jaw prints lying on its back with the face up, and the back of the bar and of every
  tab rests on the bed.

The jaw lifts out by hand, or with a push on a tab from underneath, and no hook has to be cut or
broken.

## Assembly and preload

1. Seat the first jaw in its slots.
2. Squeeze the base to open the clamp gap.
3. Seat the second jaw.
4. Release the base. The springs return it to rest, and the jaw faces press on each other with the
   preload.

## Stops

The squeeze stops when the front face of a pad meets the back of the jaw bar on the other half. The
front face is derived: it sits `Opening travel + Preload` short of the back of that bar, with the jaws
installed and preloaded. The
bar's height above the arm top and the pad crest height overlap, so the stop works at every opening.
The opening travel is the gap between that front face and the back of the bar when the jaws are
installed and preloaded. The springs are designed to travel further than the opening travel plus the
preload, so they never reach their own limit.

The pad crest stands at least the Z clearance plus 3 mm above the arm top, so it always overlaps the
bar.

## Parameters

Every default lives in `SprueHolderInput.defaults` and every range in `SprueHolderLimits`. The
defaults below are starting values, to be tuned from the first prints.

A development build (`TEST_MODELS`) shows every parameter below. The deployed page, a release
build, shows only the settings a user changes: Spring sections in the Base frame section; Pad
style, Pad slope, Pad rows, the pad settings of the chosen style, Groove width and Pad height in the Jaw section;
Slot clearance in the Jaw connection section; the Printer, Colors and Output sections; Assembly opening on
the Assembly tab and the three slot sweep settings on the Test: slot sweep tab. Every other parameter
is a constant at its default in `SprueHolderInput.defaults` there, so the Springs and Rear skin
sections do not appear on the deployed page. In both builds the Jaw section shows Pad columns and Pad
length only for Pad style Square and Rounded, and Pad diameter and Pad arrangement only for
Circular: the page lists a project-level parameter only while the project reads it, and
`main.swift` reads these four inside an `if` on the style, after Pad rows. The page lists the
parameters in the order the project reads them.

### Base frame

Base frame parameters. Width, Height, Spine thickness, Guide clearance and Relief clearance are
described in `2026-12-09-sprue-holder-design.md`.

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Depth | 64.35 mm | 30 to 120 mm | Overall size along Y. Each pad grows by half of a change. Raised when the slots, the arms or the pads need more room (below) |
| Arms per half | 2 | 2 to 5 | Working arms per half; each half also has one end arm. Development builds only |
| Spring sections | 2 | 2 to 4 | Release builds only, in place of Width and Arms per half. Sets the arms per half and derives the width (below) |
| Thumbrest height | 4 mm | 3 to 15 mm | How far the crest stands above the arm top plus the Z clearance: the crest is at height + Z clearance + thumbrest height (12.4 mm at the defaults), so at least the Z clearance plus 3 mm above the arm top. At least the skin thickness plus 1 mm |
| Z clearance | 0.4 mm | 0.15 to 0.6 mm | The gap between the arms and the jaw bar and pad undersides |
| End arm width | 5 mm | 2 to 12 mm | At most the working arm width. Held to the width of a working arm at the requested width (all arms equal) before the width is raised for the tab slots, so a wide end arm never widens the base |
| Rear radius | 4 mm | 0 to 12 mm | Plan radius of the rear corners and of the end arm tips. At most half the end arm width on the tips. The skin wraps the corners above half the base height |
| Pocket corner radius | 0.65 mm | 0 to 1.5 mm | Plan radius of the fillets at the arm roots (see Arms and end arms). At most the spring edge margin plus the guide clearance less 0.1 mm, so it stays 0.1 mm clear of the spring beside the arm, and at most a quarter of the working arm width. The default is the largest the defaults allow |
| Arm tip radius | 0.5 mm | 0 to 2 mm | Plan radius of the two tip corners of every working arm. At most the spring edge margin |

The release page sets the size of the base with Spring sections. A section is one working arm of
each half, so the count is the arms per half, and the width is derived from it with
`SprueHolderInput.width(forSections:)`: the width at which every working arm keeps the working arm
width of the defaults (8.75 mm), that is the working arms, the two end arms and the gaps of the
symmetric pattern at their defaults, rounded to 0.01 mm. 2 sections give 47.35 mm, the default
width, 3 sections 65.9 mm and 4 sections 85 mm. At each count `validated()` keeps the width, the
depth (64.35 mm), the skin and the keys, so the springs, their strain and their fits are the same as
at the defaults. Development builds (`TEST_MODELS`) set Width and Arms per half directly instead.

Depth is raised when the rest of the settings need more room: the slots lie within their arms, the
spring length and spine thickness are kept, and the pad stays within the spine and the arm roots.

### Springs

Beam lines, Spring length, Folds, Spring edge margin and Opening travel are as in `2026-12-09-sprue-holder-design.md`. Opening travel is the
gap between the front face of a pad and the back of the other half's jaw bar.

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Spring root fillet | 0.5 mm | 0 to 1.5 mm | Plan radius of the fillets where the end runs meet the arm tip and the spine (see Springs and guides). At most the beam thickness, so it ends on the end of the run, and at most the spring edge margin plus the guide clearance less 0.1 mm, so it stays 0.1 mm clear of the neighbouring arm. Under a turn at most a quarter of the outer radius of the turn |

### Rear skin

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Skin thickness | 1.7 mm | 0.8 to 3 mm | TPU, measured along the surface normal. The skin covers the rear curve down to half the base height. Raises the thumbrest height to at least the skin thickness plus 1 mm. Lowered in 0.1 mm steps until the core under it runs without a loop and keeps 1 mm over the lanes (`RearProfile.skinFits`), so at most 2.2 mm on the default pad; when even 0.8 mm does not fit, the thumbrest is raised in 0.5 mm steps |
| Skin keys | 2 | 2 to 12 | Dovetail keys spread along the skin where each slot keeps 1 mm of core around it, at least 1 mm above the start of the skin. Lowered to the most that fit (2 at the defaults); fewer than 2 only when two keys do not fit even at the shallowest depth |
| Key depth | 0.6 mm | 0.6 to 3 mm | How far a key reaches into the core. Below twice the skin thickness and at most 40 percent of the crest height. Lowered in 0.05 mm steps, down to 0.3 mm, when two keys do not fit; a deeper key on the default pad is lowered to 0.6 mm |

### Jaw

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Insert thickness | 6 mm | 3 to 15 mm | Backbone plus face layer |
| Preload | 2 mm | 0.5 to 4 mm | How far the installed jaws push the halves apart |
| Jaw corner radius | 3 mm | 0 to 10 mm | Radius of the top corners seen from the front |
| Face layer thickness | 3 mm | 0.8 to 4 mm | TPU. At least one printed line plus 0.2 mm, so the lowest pad height leaves a line under the top row; leaves at least 1.5 mm of backbone |
| Pad style | Square | Square, Rounded, Circular | The outline of each pad: a rectangle as wide as the pad columns make it and of the pad length, the capsule in it with round ends of half its smallest dimension, or a circle of the pad diameter |
| Pad slope | 0° | 0°, 15°, 30°, 45° | How far the pad walls lean inward from vertical, for every style; the top is the base outline inset by the pad's own height (its row's) times the tangent. Lowered to the steepest choice that leaves at least 0.4 mm (`SprueHolderLimits.minimumPadTop`) on top of the smallest pad (the smaller of the derived pad width and the pad length, or the pad diameter for Circular) at the height of the top row, the tallest, never raised |
| Pad rows | 2 | 1 to 6 | Every style. The jaw height follows the rows: 12 mm at the defaults, 8 mm for 1 row and 19.05 mm for 3. Lowered to the most rows that keep the jaw at most 32 mm: 6 rows of the default pads become 4, a jaw of 26.1 mm. Also lowered to keep at most 120 pads: 20 columns keep 6 rows and 24 columns 5, and round 2 mm pads 0.4 mm apart keep 3 rows of 35 at 85 mm. The pad crest overlaps the bar by the smaller of the thumbrest height and the bar height, at least 3 mm over every jaw height |
| Pad columns | 6 | 1 to 24 | Square and Rounded only. The columns fill the face from end to end, so the pad width is `(width - (columns - 1) * groove width) / columns`: 5.81 mm at the defaults. Lowered to the most that keep a pad at least 2 mm wide (`SprueHolderLimits.minimumPadWidth`): 11 at 47.35 mm, 15 at 65.9 mm and 19 at 85 mm with the default 2.5 mm groove. Never raised |
| Pad length | 4.55 mm | 2 to 20 mm | Square and Rounded only. The size of a pad up the face, along the height of the jaw. Sets the jaw height with the rows: 2 rows of 4.55 mm with a 2.5 mm groove and the 0.4 mm Z clearance make 12 mm |
| Pad diameter | 5 mm | 2 to 12 mm | Circular only. At most the width less the groove width, so at least one pad fits across. Two rows of 6 pads at the defaults on the square grid, a jaw of 15.4 mm; a larger diameter makes a taller jaw |
| Pad arrangement | Square | Square, Diamond | Circular only. A square grid, or the same grid turned 45 degrees with the rows closer together: at the defaults a jaw of 13.21 mm, a bar 12.81 mm high with two rows of 4 pads; 3 mm pads give two rows of 6 and 5 |
| Groove width | 2.5 mm | 0.4 to 3 mm | The space between the pads of every style, between the columns and between the rows |
| Pad height | 1 mm | 0.2 to 1.5 mm | The height of the top row of pads above the base layer, the row farthest from the tabs. Leaves at least one printed line of the face layer under the top row (`SprueHolderInput.maximumPadHeight`, used by the page and by `JawDesign`): at most 1.18 mm on a 1.6 mm face layer; the default 3 mm face layer takes the full 1.5 mm |
| Jaw code | On | On, Off | Whether the code of the pad settings is engraved 0.6 mm into the back face of the jaw (`JawCode`). Off leaves the back face plain. A switch, in both builds, after Pad height |
| Pad height step | 0.2 mm | 0 to 0.5 mm, steps of 0.05 mm | Development page only. How much lower each row is than the row above it, down to 0.4 mm (or the top row's height when that is lower); 0 gives every row the pad height |

### Jaw connection

The parameters that join a jaw to its arms.

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Tab thickness | 3 mm | 2 to 12 mm | At most the backbone thickness, the insert thickness less the face layer, which it equals by default |
| Tab width | 6 mm | 4 to 20 mm | The slot leaves at least 1.2 mm of arm on each side in X |
| Tab recess | 0.4 mm | 0 to 2 mm | How far the tab end stays above the arm bottom. 0 is flush |
| Slot clearance | 0.35 mm | 0.05 to 0.6 mm | Between a tab and its slot, in X and in Y. Chosen with the slot sweep |
| Slot wall | 3 mm | 1.5 to 6 mm | Arm material between a slot and the arm tip along Y |

### Printer

Nozzle size and Line width set the line width of the spring walls (see `2026-12-09-sprue-holder-design.md`).

### Colors

One color each for the PETG core, the TPU skin, the jaw backbone and the jaw face. Colors do not
change geometry. With Multi-material off the core color colors the whole base and the backbone color
the whole jaw, and the skin and face colors are unused. The backbone color also colors the labels of the slot sweep plate with Multi-material on.

### Output

| Parameter | Default | Notes |
|---|---|---|
| Multi-material | on | On, the Base has the parts Core and Skin, the Jaw Backbone and Face, and the Assembly Core, Skin, Backbones and Faces. Off, the Base is one part named Base in the core color, the Jaw one part named Jaw in the backbone color, and the Assembly has the parts Base and Jaws. The Test: slot sweep plate has the parts Slot plate (core color) and Slot labels (backbone color) on, and one part Slot plate (core color) off. The other test models do not change. Shown in every build. |

### Assembly preview, test spring grid

The Assembly opening parameter and the spring grid parameters are described in `2026-12-09-sprue-holder-design.md`.

### Test slot sweep

These parameters appear only on the Test: slot sweep tab.

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Slot sweep start | 0.2 mm | 0.05 to 0.6 mm | The clearance of the first hole, at the left |
| Slot sweep step | 0.05 mm | 0.02 to 0.2 mm | The clearance of hole i is the start plus i steps |
| Slot sweep holes | 7 | 1 to 12 | One row of holes, one per clearance: 0.20 to 0.50 mm at the defaults |

`validated()` keeps every value in its range and consistent: the slots stay inside their arms, the
tab width stays inside the slot, the crest stays above the minimum and above the skin thickness plus
1 mm, the core keeps 1 mm over the lanes and the end relief, every key slot keeps 1 mm of
core around it, the end arm stays at most as wide as a working arm, a groove leaves one printed line
of the face layer, at least one pad fits across the face, the jaw height follows the pad rows and stays within 8 to 32 mm, a sloped pad keeps at least 0.4 mm on top, the opening travel and preload stay within the springs' travel, and the plan
fillets stay clear of the springs and of the neighbouring arms.

## Page models and test models

The page has the Base, Jaw, Assembly and Test models. The Base model has two parts, the core and the
skin. The Jaw model is one jaw, printed twice, with two parts, the backbone and the face. The
Assembly shows both jaws seated, the base partly squeezed, with the parts Core, Skin, Backbones and
Faces. With Multi-material off the Base is one part, Base, the Jaw one part, Jaw, and the Assembly
has two, Base and Jaws (see Parts). `SprueHolderDesign` builds these parts (`coloredBase()`,
`coloredJaw()` and `coloredAssembly(opening:)`), and the page models show them.

| Test model | Checks |
|---|---|
| Test: rear skin | A slice of the pad and spine, the rear curve with the skin and its keys, to check the bond and the curve |
| Test: spring | Two parallel springs, as in `2026-12-09-sprue-holder-design.md`, with the spring root fillets of the base at both blocks (the fillet at the free end of a run at most the spring edge margin, so it stays on the block) |
| Test: guides | The arm guides with bridges, on the arm layout of this design |
| Test: spring grid | A grid of springs by line count and height, labelled |
| Test: slot sweep | The slot clearance, with a plate of holes (below) |
| Test: jaw | The fit of the tab, with the one plain test jaw to try in the holes of the slot sweep (below) |
| Test plate | Lays out the quick test pieces: the rear skin, the spring and the guides |

The slot sweep (`SlotSweepDesign`) is its own model, not on the test plate. It is one plate, the base
high, with one row of through holes along X, one per clearance. The page has one `Slot clearance`
for the slot width and length, so each hole adds its clearance to both, like the real slot: the tab
width plus the clearance by the tab thickness plus the clearance, through the full height. Hole i has
the clearance `Slot sweep start` plus i times `Slot sweep step`, left to right. The hole pitch is the
widest hole plus a 3 mm wall, and at least 8 mm so that each label has 7 mm of room with 1 mm between
labels. The plate keeps at least 3 mm of material between a hole and its edge. A band 3 mm deep
behind the row holds one raised Orbitron label per hole, 0.4 mm high, reading along X, with the
clearance in two decimals (`0.35`) in the default label weight. The labels keep 1 mm from the holes,
1 mm from each other and 0.8 mm from the plate edge. At the defaults the sweep is one row of 7 holes,
0.20 to 0.50 mm in 0.05 mm steps, within the `Slot clearance` range of 0.05 to 0.6 mm; a larger
start or step takes the last holes past the largest `Slot clearance` of 0.6 mm, to show where the
fit gets loose. The model shows only the plate. With Multi-material on it has two parts: Slot plate, the plate with its holes, in the core color, and Slot labels, the raised label text, in the backbone color. The lowest point of the labels is the top of the plate, so they touch it without overlapping and a slicer groups both as one object with two parts. With the switch off the labels are fused into one part, Slot plate, in the core color, with the same geometry. The plain test jaw is its own model, `Test: jaw`, with no settings of its own: one jaw on its
back like the real jaw, in PLA with the backbone color, a 20 mm wide section of the backbone bar (no
face, no grooves) with one tab of the real width, thickness and length, with nothing on the tab, like
the real jaw. It uses the shared Tab thickness, Tab width, Tab recess and Jaw settings. Print it once,
then try its tab in the holes of the plate. The best hole is the one the
Test: jaw tab's jaw slides into by hand and holds without rattling; set `Slot clearance` to that
hole's value. The default of 0.35 mm is the fourth hole of the default sweep. At the defaults the plate is 69.5 by 11.3 mm and prints
in about 14 minutes.

The page builds the models Test plate, Test: rear skin, Test: spring, Test: guides and Test: spring
grid only under the `TEST_MODELS` compile condition. `Package.swift` defines it for debug builds and
when the environment variable `SPRUE_TEST_MODELS` is set; `make serve` sets that variable, and the
deployed page does not, so it has Base, Jaw, Assembly, Test: slot sweep and Test: jaw.

## Code and documents

- `SprueHolderLayout` carries the coordinates: arms and end arms, tab slots, pads, the end relief
  start, the jaw bar, and the plan fillets (the arm root corners and the radii as `validated()`
  limits them). `RearProfile` holds the rear curve, the core outline, the end relief and
  where the keys sit.
- `BaseDesign` builds the arms, slots, the pad core and the arm root and tip fillets, and places
  the springs with their root fillets. `RearSkinDesign` builds the skin, the key
  slots and the keys. `JawDesign` builds the jaw.
- `HolderPart`, the generated glossary, the overview diagram, the help catalog, the parameter diagrams
  and their resources match the parameter list above: every parameter has a help entry, and the
  section assignment on the page follows the sections above.
- The tests cover the geometry: slots lie within their
  arms, tab ends are not below the arm bottom, the jaw bar clears the opposite arms, the pad and the
  jaw bar meet at the stop, the rear curve is vertical at the bed, the skin and core do not overlap and
  leave no air gap, the skin rests on the core, the keys lock the skin in the normal direction, and in
  the Base, the Assembly and the rear skin test piece the skin part's lowest point is at half the base
  height while the core part's is on the bed.

## Risks to settle by printing

- Bridge span: the pad bridges over the opposite arm tips and springs. At the defaults the bridged
  lanes are 9.25 mm and 9.8 mm wide (a working arm plus the gaps on its two sides). The test plate
  checks it. If the bridge prints badly, the pad can get a relief above each opposing arm tip and
  spring, with a sloped roof at a printable angle like the end relief, instead of a flat bridge.
- Jaw fit: the `Slot clearance` sets how freely a jaw slides in and how much it rocks when the holder is open, and may need adjusting for the printer with the slot sweep.
- The TPU skin on the rear curve: key depth and thickness may need adjusting for the printer.
- Tab strength: a PLA tab in a 3 mm thick backbone loads the arm around the slot. The slot wall sets
  the arm strength.

## Alternatives considered

- **A hook or snap on the tab.** Rejected: the jaw must come out easily and be replaceable, and a hook
  fights that.
- **Slicer-level overlap between skin and core.** Rejected: a TPU skin on PETG relies on adhesion that
  is weak. Modeled dovetail keys connect the parts physically.
- **A dish across the width of the pad.** Rejected: the rounded ramp is enough and keeps the geometry
  simple.
- **Separate print for the skin.** Rejected: the skin is part of the base print, so the base is one
  multi-material job.
