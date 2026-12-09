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
| Base | 1 | PETG | Two interleaved E-shaped halves joined by serpentine springs, and two jaw pockets |
| Jaw insert | 2, identical | PLA backbone, TPU face | Flat plate with a grid-grooved face, and a snap plug |

### Base

The base is one print containing both halves. One E has its spine at the bottom and its arms
pointing up. The other E has its spine at the top and its arms pointing down. The arms interleave.
The only connections between the halves are the serpentine springs. Between the arms there is a
sliding clearance, so the halves move freely along the squeeze axis (Y) and are guided by the arms.

Each half carries one jaw head above its arm tip, reaching toward the center. The jaw heads sit on
opposite sides of the clamping gap. One head is above the gap and belongs to the bottom half. The
other is below the gap and belongs to the top half. Squeezing the halves together moves the first
head up and the second down, which opens the gap. Releasing the halves lets the springs close it.

The base prints flat on the bed. The springs flex in the XY plane, along the layers, which is the
strong direction for the material.

### Guides, thumbrests and stops

The springs allow motion in every direction, so the base halves are constrained by their geometry.

- **Alternating arm guides (X).** Each arm of one half sits in a gap between two arms of the other
  half. In the first gap the arm bears on its left neighbor and has a wider relief on its right. In
  the next gap the sides swap. Alternating the bearing side across the arms constrains the halves
  in both directions along X, so the base cannot rack sideways, while every arm keeps a clearance
  that prints in place. The bearing side has the guide clearance and the relief side has the relief
  clearance.
- **Thumbrests.** Each half has a raised thumbrest on its spine. It rises above the arms and
  extends over the arms of the opposite half, at a height above their tops by the Z clearance. The
  rest is a flat pad that the user presses to squeeze the base. The two halves squeeze toward each
  other from opposite sides.
- **Z constraint.** Because each thumbrest overhangs the opposite half's arms, the arms cannot lift
  past it. The base lying on its bed constrains the other direction. Together they hold the halves
  in the same plane while the springs flex.
- **Maximum opening.** The thumbrest's inner edge faces the back of the jaw insert that sits on the
  opposite half's arm. After the stroke, the thumbrest contacts the back of that jaw and stops the
  squeeze. The stroke is the gap between the two at rest, and the springs are designed to travel
  further than the stroke so that they never reach their own limit.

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

- **Plug.** Each insert has a PLA plug with two prongs and a V-shaped gap between them. Each prong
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
  pocket. A new insert then drops in.

The plug prongs are PLA, which is brittle. They flex once during installation. The default hook
depth is small for that reason and is tuned from test prints.

## Parameters

Every default lives in `SprueHolderInput.defaults` and every range in `SprueHolderLimits`. The
defaults below are starting values to be tuned from the first prints.

### Base

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Width | 70 mm | 40 to 160 mm | Overall size along X |
| Depth | 50 mm | 30 to 120 mm | Overall size along Y, at rest |
| Height | 8 mm | 4 to 15 mm | Base thickness along Z. The base is a low plate; the jaws stand above it |
| Arms per half | 3 | 2 to 5 | The E shape |
| Arm width | 5 mm | 2 to 12 mm | |
| Spine thickness | 6 mm | 3 to 15 mm | |
| Guide clearance | 0.25 mm | 0.1 to 0.5 mm | Gap on the bearing side of each arm |
| Relief clearance | 0.8 mm | 0.4 to 2 mm | Gap on the opposite side. Always larger than the guide clearance |
| Thumbrest height | 6 mm | 3 to 15 mm | Height of the pad above the top of the arms |
| Thumbrest overhang | 8 mm | 3 to 20 mm | How far the thumbrest extends over the opposite half's arms |
| Thumbrest width | 20 mm | 10 to 60 mm | Along X |
| Z clearance | 0.3 mm | 0.15 to 0.6 mm | Between the thumbrest and the arms beneath it |

### Springs

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Beam thickness | 1.2 mm | 0.6 to 3 mm | Main control of spring stiffness |
| Bends | 3 | 1 to 6 | More bends give more travel and a softer spring |
| Bend radius | 2 mm | 1 to 6 mm | |
| Stroke | 8 mm | 3 to 20 mm | Squeeze travel from rest to fully open. Sets the gap between each thumbrest and the back of the opposite jaw. Must stay under the springs' travel |

### Jaws

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Insert thickness | 6 mm | 3 to 15 mm | Together with the pocket gap, sets the preload |
| Face width | 24 mm | 10 to 60 mm | |
| Jaw height above base | 15 mm | 5 to 30 mm | How far the clamping face rises above the top of the base. The insert's total height is the base height plus this value, since the insert seats through the full pocket depth |
| Backbone thickness | 3 mm | 1.5 to 8 mm | PLA |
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
| Prong gap | 1.5 mm | 0.8 to 3 mm | The V gap that lets the prongs close |
| Plug clearance | 0.2 mm | 0.1 to 0.5 mm | Between the plug and the through slot |
| Pocket clearance | 0.15 mm | 0.05 to 0.4 mm | Between the insert body and the pocket |

### Colors

One color each for the PETG base, the PLA backbone and the TPU face. Colors do not change geometry.

`validated()` moves every value into its range and keeps dependent values consistent. Groove depth
stays within the face layer, the stroke stays within the spring's travel, and the relief clearance
stays larger than the guide clearance.

## Code structure

The library follows the Gridfinity packages' split.

- `SprueHolderLimits`: the ranges.
- `SprueHolderInput`: the defaults and `validated()`.
- `SprueHolderDesign`: the entry point. It builds the base and the jaw insert from a validated input.
- `BaseDesign`: the two E bodies with their alternating arm guides, the thumbrests, and the jaw
  pockets with their through slots.
- `SpringDesign`: the serpentine flexure.
- `JawInsertDesign`: the PLA backbone, the TPU face with its groove grid, and the plug.

The `sprue-holder` executable reads each parameter inside `Project(packageRelative: "Models")`, in
the order the page lists them, and reads a parameter only when the build uses it.

## Page models

- **Base.** One part, "Base", in the PETG color.
- **Jaw insert.** Two parts, "Backbone" (PLA) and "Face" (TPU), placed in the print orientation: flat
  with the face up. The download is one insert. Print it twice.
- **Assembly.** An optional preview tab that shows both inserts seated in the base at the resting
  position, for checking fits before printing.

## Testing

- Input tests: the defaults sit inside the limits, and `validated()` clamps and keeps dependent
  values consistent.
- Geometry tests on the built models:
  - The base is one connected body.
  - The two halves of the base never touch except at the springs. Each arm has the guide clearance
    on its bearing side and the relief clearance on the other, and the bearing sides alternate.
  - Each thumbrest clears the opposite half's arms by the Z clearance and overlaps them in plan.
  - At the full stroke the thumbrest contacts the back of the opposite jaw, and the springs are not
    at their own limit.
  - The inserts are thicker than the pocket gap by the intended preload.
  - The plug passes through the slot with the plug clearance, and its hooks sit below the ledge.
  - A broken plug stub can move down through the slot without touching the base.
- Build time: the slowest configuration in range builds within the budget for a browser build, as
  recorded for the Gridfinity customizers.

## Alternatives considered

- **Single multi-material print with the jaws printed in place.** Rejected because the jaws would
  need a gap between them to print, so they could not rest in contact under spring pressure.
- **Two identical halves joined by a slide-together lock.** Rejected once the base became a single
  print. The inserts supply the preload, so no lock between the halves is needed.
- **Pins or a top plate to retain the jaws.** Rejected because they add parts and tolerance work,
  and they do not offer a clean way to clear a broken jaw.
