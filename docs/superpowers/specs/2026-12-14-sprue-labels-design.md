# Sprue holder: sprue labels

Interchangeable letters and numbers that slide into the back of the base to tell the runners in
the holders apart. Each spine of the base has three dovetail label slots; a label is a small plate
with a dovetail tail on its back that drops into a slot from above and clicks into place. This
document describes the label slots in the base, the labels, the Labels tab of the page and the
tests. `2026-12-10-holder-redesign-design.md` describes the base, the jaws and the rear skin, and
this design uses its terms: Base, Core, Skin, Spine, Pad, Crest, Rear curve, Jaw, Slot clearance,
Test models.

Every number below is at the default settings (2 spring sections, a width of 47.35 mm, a Label
clearance of 0.25 mm) unless a row says otherwise. The geometry comes from a prototype built on
the real `SprueHolderDesign`, `BaseDesign` and `RearProfile` (the rear curve sampled at 800
points), so the dimensions are measured, not estimated.

## Goals

- Identify the runners: a letter, a number, or a short string on the back of each half, readable
  from behind the holder.
- Make the labels interchangeable: the same label fits every slot of every base size, on either
  half, and comes out by hand.
- Keep the symbol spacing the same on every base: three slots per spine at a fixed pitch.
- Keep the labels out of the way: they follow the rear curve, stay below the crest and clear of
  the bed, and touch no moving part.
- Print everything without supports: the base still prints flat, and a label prints face down so
  its face takes the finish of the print plate.
- Support one or two materials, like the base and the jaw.

## Parts

| Print | Count | Material | Contents |
|---|---|---|---|
| Base | 1 | PETG core, TPU skin | The base of the redesign, with three label slots on each spine and a PETG label strip around each slot |
| Label | Any | PLA, PETG or similar; text in a second filament | A plate with the text on its face, a curved back and one to three dovetail tails with detent bumps |

The labels print on their own bed from the Labels tab: a full set of letters or numbers, one
character, or one plate with a whole string. The colors are colors only: the label plate takes the
backbone color and the text the face color, so a multi-material label prints in two filaments of
the user's choice.

![Three labels seated in the prototype base](../../diagrams/labels/renders/prototype-three-labels-seated.png)

The render is of the prototype geometry, which has the slots, the plates and the tails of this
design but not the label strip or the detent.

### Glossary

`HolderPart` gains two groups, numbered after the existing 28 parts so that no number changes:

| Number | Name | Group | Summary |
|---|---|---|---|
| 29 | Label slot | Label slot (PETG core) | The vertical dovetail groove in the rear curve of a spine that a label tail slides into; three per spine |
| 30 | Label strip | Label slot (PETG core) | The 9 mm band of core around a label slot that reaches out to the rear curve, where the skin is cut away |
| 31 | Slot ledge | Label slot (PETG core) | The 1 mm of PETG at the bottom of a label slot that the tail stands on |
| 32 | Detent dimple | Label slot (PETG core) | The shallow octagonal recess in each flank of a label slot that a detent bump clicks into |
| 33 | Label | Label | One label print: plate, text and tails |
| 34 | Label plate | Label | The plate: the face leaning 30 degrees and the back that follows the rear curve |
| 35 | Tail | Label | The dovetail on the back of a label that slides into a label slot |
| 36 | Detent bump | Label | The low octagonal bump with a flat square top on each flank of a tail |
| 37 | Label text | Label | The text, inset into the face or raised on it |
| 38 | Text hull | Label | Raised form: the layer under the text whose outline is the convex hull of the text |
| 39 | Border | Label | Raised form: the rim of the plate that reaches the face plane of the text |

The label diagrams use these numbers. The overview diagram (`docs/diagrams/overview.svg`) calls out
all 39 parts: its View 6 is the middle label slot of half A with a raised label (an I) seated, in a
section through the slot center and in a plan section at the detent with the label drawn 3 mm out
of its slot.

## Label slots

### Position and pitch

Each spine has three label slots, centered on the width of the base at a fixed pitch of 16 mm:
their centers are at `width / 2 - 16`, `width / 2` and `width / 2 + 16`. The pitch does not change
with the size of the base, so the symbols are the same distance apart on every holder, and a
label made for one base fits any other. Half B has the same set turned 180 degrees about the center
of the base (a turn, not a mirror), so the slot positions, seen from behind each half, are the same
and one label fits both halves with its text reading the right way.

| Base | Width | Slot centers (x) | Plate edges | Side margin to the outer plates |
|---|---|---|---|---|
| 2 sections | 47.35 mm | 7.675, 23.675, 39.675 | 0.675 to 46.675 | 0.675 mm |
| 3 sections | 65.9 mm | 16.95, 32.95, 48.95 | 9.95 to 55.95 | 9.95 mm |
| 4 sections | 85 mm | 26.5, 42.5, 58.5 | 19.5 to 65.5 | 19.5 mm |

On 3 and 4 sections the slots cluster in the middle of the spine, with plain rear curve on both
sides. That is the point of a fixed pitch: the labels keep the same spacing, and the slots do not
spread to fill the width.

[![Rear views at 2, 3 and 4 sections](../../diagrams/labels/label-layout.svg)](../../diagrams/labels/label-layout.svg)

### The groove

A label slot is a dovetail groove cut straight down into the rear curve, a prism along Z, so a
label slides in vertically. The tail is a fixed part of the label (below), and the groove is the
tail grown by half the `Label clearance` on every face, like a tab slot is the tab plus the
`Slot clearance`. In half A's frame, with the back of the spine at y = 0 and y running into the
base:

| Item | Value | Note |
|---|---|---|
| Groove floor | y = 2.7 + clearance / 2: 2.825 mm | A vertical plane. 2.725 at a clearance of 0.05, 3.0 at 0.6 |
| Floor width | 6.33 mm | 6.07 at 0.05, 6.78 at 0.6 |
| Flank angle | 15 degrees from the Y axis | The groove narrows toward the back of the base |
| Mouth at the rear curve | 4.82 mm at z 1.0 | Wider higher up, where the curve is deeper; 6.33 where the floor runs out |
| Bottom | z 1.0 mm | The slot ledge, 1 mm of PETG the tail stands on |
| Top | Open, where the floor plane meets the rear curve: z 10.65 mm | The label drops in from above. 10.53 at 0.05, 10.84 at 0.6 |
| Groove depth along Y | 2.81 at z 1, 2.55 at z 4, 2.17 at z 6, 1.53 at z 8, 0.49 at z 10 | The floor less the rear curve |
| PETG to the lanes | 1.175 mm | The floor to y = 4, where the lanes of the other half begin. At least 1 mm (`keyWall`) at every clearance |

The floor is a plane at the same depth for every slot, so the three slots are identical. The
middle and right slots of each half lie over the lanes cut under the pad for the other half's arms
and springs (y over 4, z below 8.4); the floor keeps the 1 mm of core the redesign keeps over the
lanes at every clearance and every arm count. The groove never comes near a moving part: the jaw
bars and the other half's arms stay more than 14 mm away at the full squeeze, and the end relief
starts at y 17.9.

[![Section through a slot and a seated label, and the plan section through the detent](../../diagrams/labels/label-section.svg)](../../diagrams/labels/label-section.svg)

![The prototype in section through a slot center](../../diagrams/labels/renders/prototype-seated-section.png)

The prototype section shows the groove, the ledge and the seated label; it has the rear skin in
front of the groove above z 4, where this design has the label strip.

### Label strip

The groove walls are PETG over their whole length. Around each slot the core reaches out to the
rear curve, and the skin is cut away there:

| Item | Value | Note |
|---|---|---|
| Width | 9.0 mm, the slot center plus and minus 4.5 | Fixed. Keeps 1.34 mm of PETG beside the groove floor and 1.22 mm beside the dimples (1.11 and 1.03 at a clearance of 0.6) |
| Bottom | z 4.0, the start of the skin | Below it the core already forms the rear curve |
| Top | The point of the rear curve at y = spine thickness: (y 4.0, z 11.70) | 1.56 mm of PETG from the top of the groove floor to the skin |
| Inside the strip | The core fills the rear curve; no skin | The strip is hidden behind a seated label: it is 9 mm wide under a 14 mm plate |

The skin ends at the strip in three faces. The two side faces are planes across X at the strip
edges. The top end face runs along the normal of the rear curve at the strip top, where the curve
is 33 degrees from the bed, from the curve to the core surface (1.70 mm, the skin thickness), so
the skin has a square end there like at its start. Above the strip top the skin runs on across the
whole width, so the skin of each half stays one piece: a band along the crest with fingers down to
the skin start between the strips. Its lowest point is still at half the base height, so the
slicers still load the core and the skin as one object with two parts.

**Keys.** The skin keys cut by a strip end at the strip side faces (cut-through): the key and its
key slot run up to the strip, and the strip core closes the end of the key slot. At the defaults
this cuts the lower key (z 5.0 to 5.84) into two 7.0 mm segments per half (x 12.175 to 19.175 and
28.175 to 35.175); its part over x 5 to 12.175 lies inside the left strip. The upper key (z 10.1 to
10.7, y 5.9 to 6.74) lies above the strip top, about 1 mm from the skin end face, and runs on across
the full width. On 3 sections the lower key segments are 7.45, 7, 7 and 7.45 mm long, on 4 sections
17, 7, 7 and 17 mm. With more keys (development builds) every key on the part of the curve the
strips cover is cut the same way.

### Detent dimple

Each flank of the groove has one dimple: the detent bump of the tail grown by half the Label
clearance, every face of the bump moved out by that much along its normal, so the gap around the
seated bump is half the clearance on every facet. It has the bump's shape: a recess of eight flat
facets from an octagonal outline on the groove flank down to a flat square floor, on the same
center as the seated bump, y 1.85, z 6.5. At the default clearance the outline is 1.52 mm across
its horizontal and vertical flats and 1.56 mm across the four diagonal ones, the floor is a square
0.79 mm on a side, and the floor is 0.3 mm deep into the flank. The dimple belongs to the slot and
follows the clearance; the bump is fixed. The cutter is the convex hull of an octagon inside the
groove, a quarter of the clearance out from the tail flank, and the square floor: 12 corners.

The base prints with the groove flank vertical, so the upper facets of the dimple are its ceiling.
The facet over the square, under the flat top side of the octagon, is the steepest: 39.4 degrees
from vertical at every clearance (it falls 0.365 mm over its 0.3 mm depth); the two diagonal facets
beside it are 34.8 degrees from vertical. The base still prints without supports.

### Rear corners

The outer slots on a 2-section base come close to the rounded rear corners (plan radius 4 mm). The
outer groove edges are 4.51 mm from the sides at the floor, 0.51 mm clear of the corner rounding
(0.29 mm at a clearance of 0.6). The outer strips reach 0.825 mm into the 4 mm corner zone; the
corner rounding cuts everything of the half in the corner, the strip included, and takes at most
0.09 mm of depth from the strip there. In that zone the strip core forms the corner surface, and
the skin's corner band continues beyond the strip edge. In the model this is one rule: within the
slab of a strip (the strip width along X, on the bed side of the skin's end face at the strip
top) the core's corner cutters round the core with the rear radius itself, through its full
height, instead of a skin thickness further in, so the skin's corner band ends at the strip faces
and the corner surface there is the strip's. The skin is cut by the same slabs, which hold nothing
else of the skin, so the skin and the strip meet only in the strip faces.

A label is the same part in every slot, so its back is the rear curve extruded straight along X.
Over the rounded corners the outer plates of a 2-section base stand off the base: by up to 1.78 mm
at the plate edge, 0.675 mm in from the side. They are held by their tails like every other plate.
On 3 and 4 sections no plate comes near a corner.

### Empty slots

An empty slot is an open notch in the rear slope: 4.82 to 6.33 mm wide, from the ledge to z 10.65,
in a PETG strip. No dust insert or filler part is provided. A Character label with a space as its
character is a blank plate (below), for anyone who wants to close a slot.

### Label slots off

The `Label slots` setting (on by default) adds the slots, the strips and the dimples. With it off
the base is the base of the redesign, unchanged.

## Label

### Plate

| Item | Value | Note |
|---|---|---|
| Face | 14.0 mm wide by 13.74 mm, corners rounded 2.0 mm | Seen square to the face. 13.16 mm for the raised form, shortened at its top edge (Inset and raised forms) |
| Lean | The face 30 degrees from vertical | Its normal points 30 degrees above horizontal, toward a user behind the holder |
| Face top edge | z 12.1, 0.3 mm under the crest | The tallest plate under the crest at this lean. In the raised form the top edge of the border face is at z 12.1 and the face itself at z 11.6 |
| Face bottom edge | z 0.2 | The label never touches the table, so it never holds the base up |
| Face at the bottom edge | 5.40 mm behind the back of the base | 6.27 mm for the raised form, whose relief adds 1.0 mm along the face normal |
| Back | The rear curve offset outward by the back gap, 0.175 mm | Straight along X; seats on the curve from z 0.2 to 11.17 |
| Thickness | 1.6 mm at its thinnest (z 9.45), 4.1 mm at the ledge | Along the face normal, face to back. A wedge that lies along the rear curve |
| Top edge of the plate | Square to the face, meeting the back at z 11.17 | |
| Overall, seated | 14.0 wide, 11.9 tall (z 0.2 to 12.1), 8.10 deep at the bottom (face to tail tip) | |

The plate height follows the crest: it is the length of face that fits between z 0.2 and 0.3 mm
under the crest at a 30 degree lean, `(crest - 0.5) / cos 30`. The plate front plane is set so the
thinnest point of the plate is 1.6 mm; at the defaults that point is at z 9.45, where the curve is
59 degrees from the bed. Both forms share the front plane and the bottom edge.

### Tail

The tail is the dovetail that holds the label in its slot. It has a fixed size and shape, so a
label printed once fits a base of any Label clearance.

| Item | Value | Note |
|---|---|---|
| Tip | y 2.7, 6.0 mm wide | Faces the groove floor with half the clearance (0.125) |
| Flanks | 15 degrees, narrowing toward the plate | 4.55 mm wide at the back of the base (y 0) |
| Bottom | z 1.0, standing on the slot ledge | 0.8 mm above the bottom of the plate |
| Top | z 10.77, where the back reaches the tip plane | 9.77 mm long at every clearance. The groove floor runs out just below it, at z 10.65 |
| Back | Part of the plate | The tail is the wedge between the curved back and the tip plane, so it has no free underside |

The tip at y 2.7 is the floor of the groove at the largest Label clearance (0.6) less half that
clearance, so the groove floor never comes closer than 1 mm to the lanes.

### Detent bump

Each flank of the tail has one bump, a low cone of eight flat facets. It stands on a regular
octagon in the flank plane, 1.43 mm across the flats, with two flats horizontal (top and bottom)
and two vertical, and rises 0.3 mm to a flat square top 0.7 mm on a side, parallel to the flank
and with its sides horizontal and vertical. The four facets from the flats of the octagon to the
sides of the square are trapezoids that rise 0.3 mm over 0.365 mm, 39.4 degrees from the flank;
the four from the diagonal flats to the corners of the square are triangles that rise 0.3 over
0.22, 53.7 degrees. Its center is 0.85 mm in front of the tip (y 1.85) and 5.5 mm above the
bottom of the tail (z 6.5 seated), where the flank is 2.1 mm deep: on the flank it keeps 0.53 mm
from the plate back and 0.17 mm from the edge of the tip, and its top stands 0.15 mm past the side
of the tip face. The bump is the convex hull of the square top and the octagon of its facets 0.1
mm inside the tail, 12 corners, and it is one solid with the tail. It has a fixed size.

[![One label: face, side and back views](../../diagrams/labels/label-anatomy.svg)](../../diagrams/labels/label-anatomy.svg)

### Text

- **Font.** The `Label font` setting: Orbitron Bold (the default, bundled in `Sources/Resources`
  and used by the jaw code through `TestPieceDesign.labelOutline`), Noto Sans Bold, Inter Bold or
  Liberation Mono Bold, each a static font file in the same resources with its license file beside
  it (`LabelFont`). Cadova draws the text from the chosen file, the same way it draws Orbitron. The
  font applies to the labels of the Labels tab only (Letters, Numbers, Character and Label); the
  jaw code, the slot sweep numbers, the spring grid labels and the Test: label slots stay in
  Orbitron.

  | Font | Character map | Glyphs | Coverage | Widest capital at 11 mm |
  |---|---|---|---|---|
  | Orbitron Bold | Format 4 | 205 | Latin letters, digits and punctuation | W, 16.88 mm |
  | Noto Sans Bold | Format 12 | 3061 | Latin with its extensions, Greek, Cyrillic | W, 14.9 mm |
  | Inter Bold | Format 12 | 2487 | Latin with its extensions, Greek, Cyrillic, arrows | W, 15.1 mm |
  | Liberation Mono Bold | Format 4 (and a Macintosh format 6) | 2273 | Latin, Greek, Cyrillic; one advance for every character | A, 10.02 mm |

  `LabelText.Metrics` reads the character map of each font (formats 4, 6 and 12), its advances,
  glyph boxes and pair kerning, so the page knows the size of a text in any font before it builds
  any geometry.
- **Size.** The text is set at the font size that makes capital letters 11.0 mm tall (the
  `Character height`), so lowercase letters, digits and punctuation keep their natural
  proportions; a glyph is not scaled to its own bounding box. Each font is normalized by the height
  of its own H, which equals its OS/2 cap height in all four fonts (within 0.05 mm, measured). The
  text is centered on the face by its bounding box. 11 mm leaves 1.37 mm above and below the text on the 13.74 mm inset face and
  1.08 mm on the 13.16 mm raised face, enough for the 0.8 mm border of the raised form and 0.28 mm
  of rim; 12 mm would not fit.
- **Font scale.** Each font has one text scale, `LabelDesign.fontScale`, for every label of it,
  whatever its text: the capitals and digits A to Z and 0 to 9 together, from the lowest bottom to
  the highest top of their glyph boxes at the character height (`LabelText.capitalsHeight`), must
  fit the text height limit (below), so the scale is `min(1, limit / that height)`. Every label of
  the font (Letters, Numbers, Character and Label) is drawn at this scale, whether or not its text
  has the tall capital, so every capital and digit of a font has the same cap height, the
  character height times the scale. The model description says so when the scale is less than 1:
  "Capitals are 8.97 mm tall in this font so that every letter fits." At the defaults:

  | Font | A to Z and 0 to 9 at 11 mm | Scale, inset (limit 11.74 mm) | Capitals, inset | Scale, raised (limit 11.16 mm) | Capitals, raised |
  |---|---|---|---|---|---|
  | Orbitron | 11.02 mm | 1.0 | 11.0 mm | 1.0 | 11.0 mm |
  | Noto Sans | 14.40 mm, the tail of J to the top of O | 0.8151 | 8.97 mm | 0.7750 | 8.52 mm |
  | Inter | 12.06 mm, the tail of Q | 0.9737 | 10.71 mm | 0.9258 | 10.18 mm |
  | Liberation Mono | 14.46 mm, the tail of Q | 0.8121 | 8.93 mm | 0.7722 | 8.49 mm |
- **Width.** A single character (Letters, Numbers, Character) is at most 12.0 mm wide, leaving
  1.0 mm to each side of the plate. In every font a single glyph wider than 12.0 mm is narrowed to
  12.0 mm along X only, so every label of a font has the same cap height. At 11 mm, Orbitron Bold is
  11.0 mm wide for most capitals; M (12.4), Q (12.3), Y (12.2), V (14.5) and W (16.9) are narrowed,
  W to 71 percent of its width. I is 2.0 mm wide and 1 is 5.5 mm. The widths are taken at the
  font scale: Noto Sans narrows its W, 12.14 mm inset (11.55 mm raised, which fits), and Inter its
  wide capitals the same way (W 14.70 mm inset, 13.98 mm raised); no capital of Liberation Mono is
  wider than 8.14 mm at its scale.
- **Height.** The text is at most as tall as its face allows: the face height less twice the text
  margin (1.0 mm, or for the raised form the Border width and 0.2 mm when that is more), 11.74 mm
  inset and 11.16 mm raised at the defaults. Capitals and digits fit at the font scale. A glyph
  outside A to Z and 0 to 9 still taller than the limit at the font scale, with a descender, an
  accent or a tall ascender, scales its label down further, uniformly, to that height, so the whole
  glyph stays inside the face, above the bed and under the crest, and inside the raised border: in
  Orbitron at 11 mm, j is 15.11 mm tall, an accented capital such as Å 14.90, $ 14.15, | 14.06, g,
  p and q 12.37 and the ascenders of b, d, h, k and l 11.76. The rule is the same in every font,
  from that font's glyph boxes, on top of its font scale. The model description says when a text is
  scaled further for its height. The width and the height come from the font's own tables, so the
  page knows them before it builds any geometry.
- **Character set.** Letters makes A to Z (capitals), Numbers 0 to 9; every font has them.
  Character takes any single character the font has, including lowercase letters and punctuation;
  a space gives a blank plate, and so does a character the font does not have, which the model
  description names with the font. Label takes a string of 1 to 16 characters, or 1 to 32 with
  Word wrap on (below).

### Inset and raised forms

Every label comes in two forms, set by `Text style`.

| Form | Geometry | Multi-material on | Multi-material off |
|---|---|---|---|
| Inset | A plain plate with the text cut 0.8 mm (`Inset depth`) into the face | The text is a second part that fills the cavities exactly, flush with the face | The cavities stay open; in print their ceilings bridge the strokes, about 2 mm |
| Raised | The text stands 0.6 mm (`Raised height`) on a 0.4 mm text hull (`Hull height`) on the face, inside a 0.8 mm border (`Border width`) that reaches the text's face plane | The text is a second part; the hull, border, plate and tails are the first | One solid |

The text hull is the convex hull of the whole text outline, extruded on the face under the text: it
sits behind the text and does not extend past the text's outline hull. Printed face down, the text
is the first layers, the hull bridges over the counters between the strokes (6 to 7 mm in a G) and
the plate goes on top. The border is the plate outline less the plate outline inset by the border
width, as tall as the hull and the text together, so it reaches the bed with the text. The plate
rim between the border and the hull is then a short bridge, 0.28 mm above and below the text and
0.2 to 1.2 mm beside a full-width character (up to 5.2 mm beside an I), instead of a flat overhang
whose underside would be the visible face.

**The top edge.** Every label form ends 0.3 mm under the crest at its top edge (the face top edge
of the Plate table). The inset face does. The raised form stands its relief, the hull and the text,
1.0 mm out of the face, and the face leans back over the plate, so a border on the full face would
rise `relief * sin 30` above the face top edge, 0.5 mm, to 0.2 mm above the crest. The raised plate
and its border are therefore shortened at their top edge by `relief * tan 30`, 0.577 mm at the
defaults (1.155 mm at the largest Raised height and Hull height): the raised face is 13.16 mm tall
instead of 13.74 mm, from the same bottom edge at z 0.2, and the top edge of the border face lies
at z 12.1, 0.3 mm under the crest, like the inset face. The text keeps the cap height of its font
on the raised face (11 mm in Orbitron), and is centered on the shortened face, so the rim between the border and the hull is
0.28 mm above and below the text. On the shortened face the corners of a character 12 mm wide
(M, Q, V, W, Y) reach up to 0.16 mm into the rounded inner corners of the border (radius 1.2 mm); the
border gives way to the text there, so the text and the border never overlap.

## Fit and retention

| Gap | Value | Where |
|---|---|---|
| Floor gap | clearance / 2: 0.125 mm | Tail tip to groove floor |
| Flank gap | clearance / 2: 0.125 mm | Along the normal of each flank |
| Back gap | 0.175 mm, fixed | Plate back to rear curve, along the curve normal |
| Ledge | 0 | The tail stands on the ledge |
| Dimple | clearance / 2 around the bump | The dimple is the bump grown by half the clearance, every facet moved out by it |

- **Dovetail.** The flanks hold the label against a pull away from the base. Because they are only
  15 degrees from the Y axis, the label can move 0.48 mm away from the floor before the flanks
  bind (0.125 / sin 15). That play is why the detent is on the flanks, where it does not depend on
  how far the label sits from the floor.
- **Detent.** A label goes in from above: the tail drops into the open top of the groove and slides
  down until it stands on the ledge. The bumps meet the groove flanks about 3.8 mm before they
  seat, ride over them and click into the dimples. Pressed toward the floor (as a thumb on the face
  presses it) the label gains 0.032 mm of flank gap per side, so the bumps pass with 0.143 mm of
  interference per side at the default clearance, a firm click; the groove walls and the tail give
  that much and spring back. Above a clearance of 0.35 the plate back meets the rear curve before the tip
  meets the floor, so the pressed label gains at most the back gap times sin 15, 0.045 mm. The
  interference falls as the clearance grows and is gone at a clearance of about 0.51. The
  interference is the bump height less the flank gap, so it does not depend on the shape of the
  bump; the shape sets the ramp. The leading facet (the lower one as the label slides down)
  climbs onto the flank at 39.4 degrees from it, and over the square top the bump presses the
  full interference over a flat 0.7 mm wide. Seated, the bumps sit in the dimples with the
  clearance all around them, so the label is not loaded at rest; lifting it, the upper facets ride
  up the dimple's upper facets, also at 39.4 degrees.
- **Removal.** Lift the label straight up by the top of its plate: the bumps ride out of the
  dimples on their upper facets and the tail slides out of the open top.
- **Load.** A snag on the face pulls up and away from the base; the dovetail takes the pull away
  from the base and the detent the lift. The squeeze of the holder does not load the labels.

## Printing

### The base

The grooves, the strips and the dimples are vertical walls or recesses within 40 degrees of
vertical (the dimple ceiling, 39.4), so the base still prints flat with no supports. The ledge is a floor. The skin end faces
of the strip rest on core or are vertical.

### The labels

A label prints face down, so the face, and the text with it, takes the finish of the print plate.
In print orientation the slide axis is 60 degrees from the bed normal.

| Face | In print orientation |
|---|---|
| Label face and text | On the bed |
| Tail tip face | Faces up, 30 degrees from horizontal |
| Tail bottom (the face on the ledge) | Faces up, 60 degrees from horizontal |
| Curved back | Faces up at every point |
| Plate bottom (z 0.2 when seated) | Faces up, 60 degrees from horizontal |
| Plate edges | Vertical |
| Tail flanks | 12.9 degrees past vertical (15 degree flare at a 30 degree tilt) |
| Detent bumps | A 0.3 mm octagonal cone on a flank. Its square top faces 13.0 degrees past vertical like the flank; its lower facets 18.9, 29.4, 44.8 and, on the two small diagonal triangles toward the plate, 63.5 degrees, a short overhang 0.3 mm high |

Nothing hangs over, so a label needs no support. The print is 14.0 by 13.74 mm and 6.62 mm high
(14.0 by 13.16 mm and 7.62 mm high raised).

[![Print orientation, layers and materials](../../diagrams/labels/label-print.svg)](../../diagrams/labels/label-print.svg)

![The raised label in print orientation (prototype)](../../diagrams/labels/renders/prototype-raised-label-print-orientation.png)

### Plates

| Label type | Bed | Size, inset | Size, raised |
|---|---|---|---|
| Letters | 26 labels, A to Z, 6 columns by 5 rows | 99.0 by 80.7 mm | 99.0 by 77.8 mm |
| Numbers | 10 labels, 0 to 9, 4 columns by 3 rows | 65.0 by 47.2 mm | 65.0 by 45.5 mm |
| Character | 1 label | 14.0 by 13.74 mm | 14.0 by 13.16 mm |
| Label | 1 plate | 14.0, 30.0, 46.0 or up to 250.0 by 13.74 mm | 14.0, 30.0, 46.0 or up to 250.0 by 13.16 mm |

The grid has `ceil(sqrt(n))` columns and as many rows as the labels need, filled row by row from
the top left, with 3.0 mm between labels. The beds are centered on the origin. The largest, 99.0
by 80.7 mm, fits every common printer bed (the smallest common bed is 180 by 180 mm), so the page
has no bed-size setting. The widest Label plate is 250.0 mm, so it fits a 256 mm bed with 3 mm to
spare on each side; on a smaller bed it prints diagonally.

[![The print bed of each label type](../../diagrams/labels/label-plates.svg)](../../diagrams/labels/label-plates.svg)

### The Label type

A Label is one plate for a whole string of 1 to 16 characters (1 to 32 with Word wrap on, below),
with one to three tails at the slot pitch so it seats in neighboring slots of any base. Its width
follows the text width at the font scale of the Label font (capitals 11 mm tall in Orbitron), with
1.0 mm of margin each side; a text on one line is never scaled for its length:

| Text width | Tails | Plate width | Slots |
|---|---|---|---|
| One character, or up to 12.0 mm | 1, centered | 14.0 mm | Any one slot. A single character is narrowed to 12.0 mm like a Character label |
| 12.0 to 28.0 mm | 2, at -8 and +8 mm | 30.0 mm | Two neighbor slots: left and middle, or middle and right |
| 28.0 to 44.0 mm | 3, at -16, 0 and +16 mm | 46.0 mm | All three slots |
| 44.0 to 248.0 mm | 3, at -16, 0 and +16 mm | The text width plus 2.0 mm | All three; the plate reaches past the outer slots, and the model description says so |
| Over 248.0 mm | 3, at -16, 0 and +16 mm | 250.0 mm | All three; the text is narrowed along X only to 248.0 mm, its capitals keeping their height, and the model description says so |

The plate width is `max(14 + 16 * (tails - 1), text width + 2 * text margin)`, at most 250.0 mm,
where the text margin is 1.0 mm, or for the raised form the Border width and 0.2 mm when that is
more. Up to 44 mm of text the plate covers its slots exactly like single labels in them, with the
same 2.0 mm to its neighbors. A wider plate grows symmetrically about the center of its three
tails. A base has three slots per spine, so a plate never has a fourth tail. Every tail is the
same tail with its detent bumps. A text with a glyph outside A to Z and 0 to 9 still taller than
the face allows at the font scale is scaled down further, uniformly, as for a single character, and
its width is taken at that scale.

Seated in the three slots of a spine, a plate wider than the base overhangs it at both sides; only
the tails touch the base, so nothing collides (a seated 16-character Label overlaps neither the
core nor the skin). The model description says how far it reaches past the outer slots and past
the base. The widest plates of 16 characters, inset, at the font scale (the raised plates are
narrower, at the smaller raised scale):

| Font | 16 W | 16 of its widest Cyrillic capital (Ш or Ж) | ABCDEFGHIJKLMNOP |
|---|---|---|---|
| Orbitron | 287.07 mm of text, plate 250.0 (narrowed) | not in the font | plate 191.31 |
| Noto Sans | 194.28 mm of text, plate 196.28 | Ш 212.32 mm of text, plate 214.32 | plate 132.86 |
| Inter | 243.53 mm of text, plate 245.53 | Ж 254.87 mm of text, plate 250.0 (narrowed) | plate 159.86 |
| Liberation Mono | plate 132.21 | plate 131.04 (Ш) | plate 131.64 |

Liberation Mono gives every character one advance, so its 16-character plates are all about
131 to 132 mm; the proportional fonts range from short to the 250 mm cap.

### Word wrap

The `Word wrap` setting, listed only for the Label type and off by default, lets a long Label text
take two lines. Off, a Label text is one line of at most 16 characters, as above. On:

- **One line when it fits.** A text whose single line at its size fits three tails (the 3-tail text
  width limit, 44.0 mm at the defaults) stays on one line at its size, exactly as with Word wrap off.
- **The split.** A wider text is split into two lines at the space nearest the middle of the text,
  counted in characters, the first such space on a tie; the space is dropped and each line is
  trimmed of spaces. A text without a space is split after its middle character, the first line one
  character longer for an odd count. SPRUE RUNNER 12 gives SPRUE and RUNNER 12
  (`LabelPlateLayout.wrappedLines(_:)`).
- **The limit.** A Label text has at most 32 characters (`maximumWrappedLabelLength`); a longer
  one is cut to its first 32, after the characters the font does not have are left out and the
  ends trimmed, and the model description says so.
- **The size.** Both lines have one cap height, `LabelDesign.wrappedCapHeight`: the height at which
  two lines of the font's capitals and digits together (`LabelText.capitalsHeight`) and a 1.0 mm
  line gap (`LabelDesign.lineGap`, the text margin) fill the text height limit of the face, the
  face less the margins of the one-line fit, at most the font's one-line cap height. A text with a
  glyph taller than that, such as j, g or $, scales both lines down further by one scale, until
  their glyph boxes and the gap fill the limit. The plate keeps its height, 13.74 mm inset and
  13.16 mm raised. At the defaults:

  | Font | Capitals, inset (limit 11.74 mm) | Capitals, raised (limit 11.16 mm) |
  |---|---|---|
  | Orbitron | 5.36 mm | 5.07 mm |
  | Noto Sans | 4.10 mm | 3.88 mm |
  | Inter | 4.90 mm | 4.64 mm |
  | Liberation Mono | 4.09 mm | 3.87 mm |
- **The layout.** Each line is centered along X. The glyph box of the first line sits above that of
  the second, 1.0 mm apart, and the block of both is centered on the face, so the text keeps the
  margins of the one-line fit. In the raised form the text hull is the convex outline of both
  lines together.
- **Tails and plate.** The tails and the plate width follow the longer line at that size, by the
  table above: 1, 2 or 3 tails for a longer line up to 12, 28 or 44 mm, past that a plate of the
  longer line and 1.0 mm each side, at most 250 mm; a line wider than that plate holds is narrowed
  along X only to 248 mm.
- **The description.** It says when the text wraps, with the width of its one line, the two lines
  and their cap height ("so Word wrap sets it on two lines, SPRUE and RUNNER 12, with capitals
  5.36 mm tall so both fit the face"), names the longer line when the plate grows past its tails,
  and says when the text is cut at 32 characters.

The Letters, Numbers and Character types do not read the setting, and the page does not list it
for them.

### Print time

The times are solid-volume estimates at 6 mm^3/s, as in the other tests, without filament swaps.

| Bed | Inset | Raised |
|---|---|---|
| One label | 1.4 min | 1.9 min |
| Letters (26) | 38 min | 49 min |
| Numbers (10) | 14 min | 19 min |
| Label, 3 tails, 46 mm | about 5 min | about 6 min |
| Label SPRUE 12 in Orbitron, 85.26 mm | about 8 min | about 11 min |

A multi-material label has both filaments in its first 4 layers (inset, 0.8 mm at 0.2 mm layers)
or 3 layers (raised, the 0.6 mm text beside the border), so a bed needs only a few filament swaps.

## Size of the holder with labels

The base does not change size: the slots are cut into it and the strips lie within its outline.
The Depth, the Height and the crest are as in the redesign. A seated label stands out behind the
back of its half, by 5.40 mm at its lowest edge (6.27 mm raised), and stays 0.2 mm above the
table. With labels on both halves the holder is 75.2 mm deep at that height at the defaults
(76.9 mm raised) instead of 64.35 mm, while it still stands on the base alone. The Depth setting
keeps its meaning, the size of the base; its help says that labels add 5.4 mm per side. A Label
plate wider than the base reaches past its sides behind the spine, where nothing else of the
holder is.

## Parameters

### Label connection

A new project-level section after Jaw connection, in both builds and on every tab, like
`Slot clearance`. The Base reads both settings, so they are project-level; the Labels model reads
neither, because the label has a fixed size.

| Parameter | Default | Range | Notes |
|---|---|---|---|
| Label slots | On | On, Off | The three label slots per spine, their strips and their dimples. Off gives the base of the redesign |
| Label clearance | 0.25 mm | 0.05 to 0.6 mm, steps of 0.05 | Between a tail and its groove: the floor, the flanks and the dimples are the tail and its bumps grown by half of it. Listed only while Label slots is on |

The Label clearance is its own setting, not the Slot clearance: a dovetail sliding along its
length fits differently from a tab dropped into a hole, and the two can be tuned apart. The Slot
clearance defaults to 0.35 mm and the Label clearance to 0.25 mm, the clearance the Test: label
slots sweep found good.

### Labels tab

A new model tab, `Labels`, between Assembly and the test models. Its parameters are read only by
this model, so they appear on this tab and no other, in the section Labels, in this order:

| Parameter | Kind | Default | Range | Builds | Listed for |
|---|---|---|---|---|---|
| Label type | Choice: Letters, Numbers, Character, Label | Letters | | Both | Always |
| Label font | Choice: Orbitron, Noto Sans, Inter, Liberation Mono | Orbitron | | Both | Always |
| Character | Text, one character | A | Any character of the Label font | Both | Character |
| Label text | Text | A1 | 1 to 16 characters, 1 to 32 with Word wrap on | Both | Label |
| Word wrap | Switch | Off | On, Off | Both | Label |
| Text style | Choice: Inset, Raised | Inset | | Both | Always |
| Inset depth | Length | 0.8 mm | 0.4 to 1.0 mm, steps of 0.1 | Both | Inset |
| Raised height | Length | 0.6 mm | 0.4 to 1.2 mm, steps of 0.1 | Both | Raised |
| Hull height | Length | 0.4 mm | 0.2 to 0.8 mm, steps of 0.1 | Development | Raised |
| Border width | Length | 0.8 mm | 0.4 to 1.2 mm, steps of 0.1 | Development | Raised |
| Character height | Length | 11 mm | 6 to 11 mm, steps of 0.5 | Development | Always |

The model reads Character only for the Character type, Label text and Word wrap only for Label, Inset depth only
for Inset and the three raised settings only for Raised, so the page lists each only while it
applies, like the pad settings of the Jaw section. Label font follows Label type, so the two
settings every type lists come first and the font is chosen before the text it has to hold. A
release build has Label type, Label font, Character, Label text, Word wrap, Text style, Inset depth
and Raised height; Hull height, Border width and Character height are constants at their defaults there.

The Labels model also uses the project-level Multi-material (Output), Backbone color and Face color
(Colors) settings.

Inputs outside the rules are corrected, and the model description says how:

- **Character** trimmed of spaces; empty: a space, so a blank plate. More than one character: the
  first. A character the font does not have: a blank plate. A character that does not print, such
  as a tab, is named in words.
- **Label text** trimmed of spaces at both ends; empty: one blank 14 mm plate. More than 16
  characters, or 32 with Word wrap on: the first 16 or 32. Characters the font does not have are left out, and the description
  names them with the font.

[![The Labels tab and its parameters](../../diagrams/labels/label-model-options.svg)](../../diagrams/labels/label-model-options.svg)

### Limits and `validated()` rules

`SprueHolderLimits` gains `labelClearance` (0.05 to 0.6), `insetDepth`, `raisedHeight`,
`hullHeight`, `borderWidth` and `characterHeight` with the ranges above, and the fixed label sizes
(pitch 16, tail tip 6.0 at y 2.7, flank 15 degrees, ledge 1.0, back gap 0.175, plate 14.0, corner
radius 2.0, strip 9.0, bump 1.43 across the flats with a 0.7 top and 0.3 high, lean 30 degrees, thinnest plate 1.6, width
cap 12.0, margins 0.2 above the bed and 0.3 under the crest).

`validated()` changes:

1. It keeps the Label clearance in its range.
2. It keeps Label slots on only when the slots fit, and turns them off otherwise; the Base
   description then says why, as the Jaw model does for a jaw code left out:
   - the width is at least the slot span, 46.0 mm, so the plates stay within the sides;
   - the outer grooves stay clear of the rear corner rounding at the floor:
     `width / 2 - 16 - floor half width >= rear radius`;
   - the spine is at least 4.0 mm thick, so the floor at the largest clearance keeps 1 mm to the
     lanes;
   - the groove floor runs out at least 6 mm above the ledge, so the tail is at least 6 mm long and
     holds the detent;
   - the plate height `(crest - 0.5) / cos 30` is at least the 11 mm cap height plus 2.0 mm;
   - the strip has room on the curve: its top, the point of the curve at y = spine thickness, lies
     behind the curve front (on the curve, not on a flat crest) and above the start of the skin,
     and the top of the groove floor lies on the bed side of the skin's end face, at least 1 mm
     from it.

   The rules are plain numbers (`LabelSlots.misfits(_:)`, one `Misfit` per rule with the reason the
   Base description gives). Over the development ranges they turn the slots off on narrow bases,
   rear radii past 4.5 mm on 2 sections, spines under 4 mm or as thick as 15 mm (the floor then runs
   out too low for the tail), and crests under 11.76 mm.
3. It keeps the character height at most the face height of the form less twice the text margin:
   1.0 mm, or for the raised form the Border width and 0.2 mm when that is more. At the defaults
   that is 11.74 mm inset and 11.16 mm raised, so the character height stays 11 mm. The raised face is
   shortened at its top edge by its relief, so above a Raised height of 0.8 mm the rule lowers the
   character height a little, to 10.81 mm at 1.2 mm, and the model description says so.
4. Nothing else changes. The crest (the cap on the plate height), the thumbrest, the skin, the
   key count and depth and the key ranges along the curve keep their rules; the strips only cut
   the keys along X. The jaw rules, the 120-pad cap included, are unaffected.

In a release build every rule holds at every spring section count and every Label clearance, so
the slots are always there and one label set fits every base. In a development build a label
follows the rear curve and crest of the page's settings, so it fits a base built with the same
settings.

## Page models and test models

### Base

The Base model has the slots when Label slots is on. Its parts and their names do not change:
Core and Skin with Multi-material on, Base with it off. The Assembly shows the base with its slots
and no labels. Every default of the redesign is unchanged. The Base description gives the size of
the print and how it prints, and with the slots on says that each spine has three label slots
16 mm apart, how a label goes in and the Label clearance; when the page leaves them out it gives
the reasons, and with the setting off it says so.

| Base, 3MF part | 2 sections | 3 sections | 4 sections |
|---|---|---|---|
| Core, slots off | 20755.83 mm^3 | 28493.81 mm^3 | 36295.44 mm^3 |
| Core, slots on | 20852.28 mm^3 | 28593.40 mm^3 | 36395.03 mm^3 |
| Skin, slots off | 3908.78 mm^3 | 5439.56 mm^3 | 7015.72 mm^3 |
| Skin, slots on | 3159.27 mm^3 | 4686.90 mm^3 | 6263.07 mm^3 |

With the slots on the core reaches z 11.70, the strip top, instead of 10.70 at the crest under the
skin; the bounds of the base do not change.

### Labels

The Labels model is the bed of the chosen Label type, face down:

| Multi-material | Letters, Numbers | Character, Label | Color |
|---|---|---|---|
| On | Labels | Label | Backbone color: plates, tails, hulls, borders |
| On | Label text | Label text | Face color: the text |
| Off | Labels | Label | Backbone color: one solid per label |

Each printed label is one solid; the parts group the labels of a bed by material, so the user
assigns a filament to two parts, not to 52. The text part and the plate part both reach the bed:
the inset fill is the first 0.8 mm of the face and the raised text the first 0.6 mm beside the
border, so neither part can start higher. A slicer that keeps the parts of one object together
only when a part floats above the bed (as for the Core and the Skin of the Base) loads them as two
objects at the same place; the model description asks to keep them together (see Risks). A
Character label of a space has no text, so it has the plate part alone.
The model description names the type and form, says to print face down with the text in the second
filament, says how to fit a label (drop it into a slot from above and push it down until it
clicks), names the Label font, gives the cap height of a font drawn at a scale under 1, and
reports any correction of the input, a text scaled further for its height, and a Label plate grown past its tails, overhanging the base or with its text narrowed.

### Test: label slots

A release test model, in both builds, to find the Label clearance for a printer. It has three
settings of its own, read only by this model, so they appear on its tab and no other, in the
section Test label slots:

| Parameter | Kind | Default | Range |
|---|---|---|---|
| Label slot sweep start | Length | 0.20 mm | 0.05 to 0.6 mm, steps of 0.01 |
| Label slot sweep step | Length | 0.05 mm | 0.02 to 0.2 mm, steps of 0.01 |
| Label slot sweep slots | Count | 7 | 1 to 12 |

Slot i, counted from 0 at the left, has the clearance start + i * step: at the defaults
7 slots from 0.20 to 0.50 mm in 0.05 mm steps. Like the slot sweep, a larger start or step takes
the last slots past 0.6 mm, to show where the fit gets loose.

The piece is a section of the rear of a spine: the cross-section of the rear profile of the page's
layout (the bed from the back of the spine to the pad front, the pad front, the crest and the rear
curve down to the back at the bed) extruded along X, in PETG. It omits the TPU skin, since the
groove walls are PETG either way: in the base the label strip takes the skin away around each
slot. Each slot is the groove, the slot ledge and the detent dimples of this design at its
clearance. The slots are 12 mm apart, the pitch of the test piece, which leaves at least 2.5 mm of
PETG between two grooves; a groove wide enough to leave less widens the pitch. Each end reaches
6 mm past half a pitch beyond the outer slot center, so at the defaults the piece is 96 by 20.18
by 12.4 mm (7 x 12 + 2 x 6 mm long, the default pad deep, the crest high) and prints like the base,
bottom on the bed.

Above each slot the crest carries its clearance with two decimals (`0.20` to `0.50`) in raised
Orbitron Bold, 0.4 mm above the crest top, fitted to a band 3 mm deep that ends 0.8 mm behind the
pad front and to the pitch less 1 mm, so the labels keep 1 mm apart and lie far from the grooves.
One test label, a Character label of `G` in the inset form with the fixed tail and detent, prints
face down 5 mm in front of the pad front, centered on the piece.

| Multi-material | Part | Color | Contents |
|---|---|---|---|
| On | Label slot core | Core color | The PETG section with its slots |
| On | Label slot text | Backbone color | The raised clearance labels |
| On | Test label | Backbone color | The plate and the tail of the test label |
| On | Test label text | Face color | The fill of the inset text, flush with the face |
| Off | Label slot section | Core color | The section and its labels, one solid |
| Off | Test label | Backbone color | The plate and the tail with the text cavities open |

The clearance labels start on the crest, so their lowest point lies above the section's and a
slicer keeps the two as one object. The test label and its text fill both reach the bed (see
Risks).

Print it, then try the test label in each slot: drop its tail into the open top of the slot and
push it down. The best slot is the one the label presses into by hand with a click of the detent
and holds without rattling; note the clearance on its label. On the owner's printer the slot at
0.25 mm was the good fit, so 0.25 mm is the default Label clearance, the second slot of the default
sweep. The section is about 57 minutes and the test label about 1.4 minutes, as solid volume at
6 mm^3/s.

## Code and documents

- `SprueHolderLayout` carries the slot centers, and `LabelSlots` (new) the groove, strip and dimple
  geometry and the fit rules (`LabelSlots.fits(_:)` and `misfits(_:)`).
- `BaseDesign` cuts the grooves and dimples from the core and adds the strips to it, and rounds the
  rear corners of the core with the rear radius inside the strip slabs; `RearSkinDesign` cuts the
  strip slabs from the skin and its keys. The test pieces of `TestPieceDesign` have no label slots:
  the rear skin piece tests the skin and its keys across its whole slice.
- `LabelDesign` (new) builds one label: plate, tails, bumps and text in both forms, seated or in
  print orientation. `LabelText` fits the text in the Label font (`LabelFont`): the cap-height
  size, the 12 mm width cap and the string width, and reads the width of a text from the font's
  own tables (character map, advances, glyph boxes and kerning), so the page chooses the tails and
  the plate width and writes the description before any geometry is built. `LabelPlateLayout` lays out a bed and builds the parts
  of the Labels model; with Word wrap on it splits a wide Label text into the `lines` of its
  `LabelDesign` (`lines(for:input:)`, `wrappedLines(_:)`).
- `LabelPlateLayout.colored()` builds the parts of the Labels model, and `main.swift` has the Label
  connection section and the Labels model. `LabelSlotTestDesign` builds the Test: label slots model.
- `HolderPart` gains the two groups above; the glossary, the help catalog, the parameter help
  entries and their resources cover every new parameter, and the page sections follow the
  sections above. The Label connection and Labels settings have text-only help, like the other
  sections that hold no frame or jaw dimension.
- `docs/diagrams/labels/` holds the label diagrams of this document; each dimension in them carries
  a `data-dimension` name and a `data-value` for the tests.

## Tests

1. **Slot geometry.** At 2, 3 and 4 sections the slot centers are at width / 2 + {-16, 0, 16} on
   both halves, half B's the turn of half A's; the floor is at 2.7 + clearance / 2, the ledge at
   z 1.0 and the runout where the floor meets the curve; the strips are 9.0 wide from z 4.0 to the
   curve at y = spine thickness; the core and the skin are each one solid; the skin's lowest point
   is at half the base height and the core's on the bed.
2. **Walls.** At the clearances 0.05, 0.25 and 0.6: at least 1 mm of core from the floor to the
   lanes and from the groove and the dimples to the strip edges; the outer grooves clear of the
   rear corner rounding; the top of the floor at least 1 mm from the skin.
3. **Fit and clearance.** A seated label overlaps neither the core nor the skin (0 mm^3) at those
   clearances, in both forms and for 1, 2 and 3 tails; the floor, flank and dimple gaps are half
   the clearance and the back gap 0.175; the tail stands on the ledge; the label stays 0.2 above the
   bed and its top edge, in either form, 0.3 under the crest; the raised text keeps the cap height of
   its font and its border reaches the bed.
4. **Detent.** The bump is an octagonal cone 1.43 across the flats with a 0.7 square top, 0.3 high,
   at y 1.85, z 6.5 on both flanks: 8 sloped facets (4 at 39.4 and 4 at 53.7 degrees from the
   flank), 12 corners, one solid with the tail; each facet of the dimple lies half the clearance
   out from the bump's, and the dimple is 0.3 deep into the groove flank; the computed
   interference is 0.143 per side at 0.25. The base core with its slots has 7200, 9687 and 12187
   vertices at 2, 3 and 4 sections; the slots add under 2000 to the core without them.
5. **No collision.** With labels in all six slots and the jaws seated, nothing overlaps at rest and
   at the full squeeze: labels, jaws, the other half and its arms.
6. **Overhangs.** In print orientation no downward face of a label is more than 45 degrees from
   vertical except the bridged faces (inset cavity ceilings, the hull over the counters, the rim
   between the border and the hull) and the bumps, whose steepest facet is 63.5 degrees past
   vertical; the base's groove and dimple faces are within 45 degrees of vertical, the dimple
   ceiling 39.4.
7. **Label.** Plate 14.0 by 13.74 (13.16 raised) with 2.0 corners, thinnest 1.6, each label body one solid, the
   text reads correctly from behind the seated label and mirrored from above in print orientation.
8. **Text.** H 11.0 tall at the character height in every font (within 0.05 mm); one font scale
   per font, the face limit over the height of A to Z and 0 to 9 together, at most 1 (Orbitron 1.0,
   capitals 11 mm), for every label of the font; every capital and digit drawn with the same cap
   height (within 0.01 mm) in both forms, and a Label of ABC and of ABCDEFGHIJKLMNOP too; a glyph
   outside A to Z and 0 to 9 still taller than the face scaled further; no single glyph wider than 12.0,
   with wider ones (in Orbitron M, Q, V, W and Y) narrowed in X only; lowercase not scaled up; a
   missing glyph gives a blank plate; each font reads its own character map (formats 4, 6 and 12),
   with Latin, Greek and Cyrillic in Noto Sans, Inter and Liberation Mono and Orbitron's coverage
   unchanged; every glyph of every font, in both forms, fits its face by the numbers of the font
   tables, and a sample of each font stays above the bed and under the crest and seats in the slot
   without overlap.
9. **Label type.** The text widths 12, 28 and 44 switch between 1, 2 and 3 tails, the plates are
   14, 30 and 46 wide, a wider string keeps its size on a plate of its width plus 2 mm, at most
   250 mm, in every font, the widths taken at the font scale, and the widest possible plate is at most 250 mm; a 16-character plate
   builds within a 256 mm bed and seats its tails in the slots of the real base without overlap;
   the input corrections above, the 16-character cut included.
10. **Beds.** Letters 6 by 5 at 99.0 by 80.7, Numbers 4 by 3 at 65.0 by 47.2, no two labels closer
    than 3.0.
11. **Part names and colors.** Labels or Label and Label text with Multi-material on, one part with
    it off, in the backbone and face colors; the Base parts unchanged; Label slots off gives the
    base of the redesign, with the same volume.
12. **Page lists.** The Labels tab lists the parameters of the table for each type and style, in
    order, in release and development builds; Label clearance is listed only with Label slots on;
    every new parameter has a help entry.
13. **Validation.** Each fit rule turns the slots off when it fails, and the Base description says
    why.
14. **Diagrams.** Every `data-dimension` value in `docs/diagrams/labels/*.svg` matches the
    constant or the measured value it names, so the diagrams cannot drift from the design; the
    glossary numbers in the diagrams match `HolderPart`.
15. **Build time.** The Letters bed builds within the page's browser budget; the plate and tails
    are one shared geometry for every label of a bed.
16. **Word wrap.** Off by default and listed for the Label type only; off, every rule above holds
    unchanged. On: a text that fits 44 mm on one line stays on one line at its size; a wider one
    splits at the space nearest its middle, or at its middle character, the space dropped and the
    lines trimmed; one cap height for both lines from the face limit, the margins and the 1.0 mm
    gap, smaller for a tall glyph; the lines centered and inside the face and the plate; the tails
    and the plate width from the longer line; the cut at 32 characters; the description and help
    sentences; the other Label types unaffected.

## Decisions made in this design

Each of these is a choice the owner can veto.

1. The face leans 30 degrees from vertical and lies along the rear curve (the owner's choice).
2. The groove walls are PETG: a 9.0 mm label strip around each slot, from the skin start to the
   point of the rear curve at y = spine thickness (z 11.70), with no skin; the skin ends there in
   two side faces and an end face normal to the curve.
3. The skin keys cut by a strip end at the strip faces (cut-through): the strip core closes the key
   slot, so the key never shows in the groove and keeps its full length to the strip.
4. Retention is a detent: a 0.3 mm bump on each flank of the tail at y 1.85, z 6.5, in a dimple
   that is the bump grown by half the Label clearance. The bump is a low cone of eight flat facets
   from an octagon 1.43 across to a 0.7 mm square top, octagonal with flat tops so the dimple
   ceiling is a 39.4 degree facet: the detent is too small to need a curved surface, and the flat
   facets keep the base and the labels light (12 corners per bump or dimple). On the flanks, not the tip face,
   because the dovetail lets the tip move 0.48 mm from the floor at the default clearance.
5. The tail has a fixed size: 6.0 mm tip at y 2.7, 15 degree flanks, z 1.0 to the runout. The
   groove is the tail grown by half the clearance, so its floor moves with the clearance and keeps
   1 mm to the lanes at 0.6.
6. The back gap is fixed at 0.175 mm, so the label does not depend on the Label clearance.
7. Three slots per spine at a fixed 16 mm pitch, centered on the width; on 3 and 4 sections they
   cluster in the middle.
8. The plate is 14.0 by 13.74 mm with 2.0 mm corners; its height follows the crest.
9. One label fits every slot, so the outer plates of a 2-section base stand off the rounded rear
   corners by up to 1.78 mm; the plates are not shaped for the corners.
10. The labels may cover most of the TPU rear slope on a 2-section base; the crest flat stays free.
11. Characters are in the Label font, Orbitron Bold by default, or Noto Sans, Inter or Liberation
    Mono Bold, sized by an 11.0 mm cap height, at most 12.0 mm wide; a wider glyph (in Orbitron M, Q,
    Y, V, W) is narrowed in X only, so every label of a font has the same height. The Label font
    applies to the Labels tab only; the jaw code and the test pieces stay in Orbitron.
12. Letters are A to Z capitals, Numbers 0 to 9, Character any one character of the font, Label a
    string of 1 to 16 characters, or 1 to 32 with Word wrap on; a longer text is cut to 16 or 32
    and the page says so.
13. A Label plate has 1, 2 or 3 tails at the 16 mm pitch for a text up to 12, 28 or 44 mm wide, and
    is 14, 30 or 46 mm wide; a wider text keeps its size and the plate grows to the text and 1 mm
    each side, symmetrically about its three tails, up to 250 mm (a 256 mm bed), past which the text
    is narrowed in X only; the page says so. A Label text of one character has one tail and is
    narrowed like a Character label.
14. A 2-tail Label sits in two neighbor slots (left and middle, or middle and right), not in the two
    outer slots.
15. No dust insert or filler part; a Character label of a space is a blank plate.
16. The raised form keeps the bed-reaching border, so the plate rim bridges instead of overhanging.
17. Inset is the default Text style.
18. `Label slots` is a project-level switch, on by default; off gives the base of the redesign.
19. `Label clearance` is its own project-level setting in a new Label connection section, default
    0.25 mm, 0.05 to 0.6 mm, read by the Base; the Labels model does not read it. The owner printed
    Test: label slots and the slot at 0.25 mm was the good fit: a clearance of 0.25 mm gives the
    label a firm click, interference 0.143 mm per side.
20. A new Labels model tab with Label type, Label font, Character, Label text, Word wrap, Text
    style, Inset depth and Raised height in release builds, and Hull height, Border width and Character height in
    development builds.
21. Colors reuse the four existing settings: the label plate in the backbone color, the text in the
    face color.
22. The parts group the labels by material: Labels and Label text (Letters, Numbers) or Label and
    Label text (Character, Label); one part with Multi-material off.
23. Beds are a grid of `ceil(sqrt(n))` columns with 3.0 mm gaps: Letters 6 by 5, Numbers 4 by 3; no
    bed-size setting.
24. The base keeps its size and its Depth; the labels add 5.40 mm per side at their lowest edge.
25. The Assembly shows the slots but no labels.
26. A release test model, Test: label slots, checks the Label clearance: a PETG section of the rear
    of a spine with a row of slots at a sweep of clearances (7 slots from 0.20 to 0.50 mm in 0.05 mm
    steps at the defaults, 12 mm apart), each labelled on the crest, and one test label.
27. Every label form ends 0.3 mm under the crest at its top edge: the raised plate and its border
    are shortened at their top edge by the relief times tan 30, and the text keeps its size.
28. Each font has one text scale for all its labels, so every capital and digit of a font has the
    same cap height on every label (the owner's choice): the scale fits A to Z and 0 to 9 together
    to the face, whether or not a label has its tall capital, so Noto Sans, Inter and Liberation
    Mono, whose J or Q reaches below the baseline, are drawn smaller than Orbitron (8.97, 10.71 and
    8.93 mm capitals inset). A glyph outside A to Z and 0 to 9 still taller than the face scales
    its own label further.
29. Word wrap (the owner's choice), off by default, for the Label type only: a Label text wider
    than three tails hold on one line goes on two lines, split at the space nearest its middle,
    with one cap height for both lines (5.36 mm in Orbitron inset) derived from the face, its
    margins and a 1.0 mm line gap, and up to 32 characters.

## Risks to settle by printing

- **Detent force.** The click rests on 0.143 mm of interference per side at the default and on how
  much the PETG walls and the tail give; a printer that prints tight or loose changes it. Test:
  label slots settles it: on the owner's printer it found 0.25 mm, the default. If it is too stiff
  or too weak, the bump height is the one number to change.
- **Detent at large clearances.** Above a clearance of about 0.5 the bumps do not interfere, and the
  label is held by friction only.
- **The bump in print.** On a flank that is already 12.9 degrees past vertical, the two diagonal
  facets of the bump toward the plate are 63.5 degrees past vertical and may droop; they are
  triangles 0.3 mm high and do not need to be accurate.
- **Thin plate behind the text.** At the thinnest point (1.6 mm) a 0.8 mm inset leaves 0.8 mm
  behind the cavity, and the largest inset depth, 1.0 mm, leaves 0.6 mm.
- **The tail neck.** The tail is 4.55 mm wide at the back of the base; in PLA a hard knock on the
  face may break it there.
- **Two parts on the bed.** The plate part and the text part both reach the bed, so a slicer loads
  them as two objects at the same place; they must not be rearranged apart. The model description
  says so. Check PrusaSlicer, Bambu Studio and OrcaSlicer.
- **The thumb slope.** On a 2-section base the plates cover 42 of the 47.35 mm of the rear slope
  below the crest, so the thumb meets PLA or PETG plates there instead of TPU.

## Open questions

- Whether the Letters bed builds fast enough in the browser: 26 different glyphs, each with a
  hull or a cavity, on top of one shared plate geometry. Natively, built alone, the Letters bed
  takes about 0.6 s inset and 1.7 s raised.
- Whether the Labels tab should offer a subset of letters (for example A to F) for users with few
  holders.
- Whether a lowercase or accented character at the cap-height size reads well enough at 11 mm on a
  leaning face.

## Alternatives considered

- **The face 30 degrees from horizontal.** The text normal 30 degrees from the vertical slide
  axis. Rejected: with a vertical tail the plate becomes a block 10.5 mm proud of the back and
  about 2.4 times the volume, and it does not lie on the rear curve.
  ![The face 30 degrees from horizontal, in section (prototype)](../../diagrams/labels/renders/prototype-face-30-from-horizontal-section.png)
- **Raised blocks on the spine with deeper slots.** Standing blocks behind the spine to carry
  deeper grooves. Rejected: they make the base deeper and add overhangs and parts to the base print,
  while the strips give full PETG walls within the base outline.
- **Skin over the groove walls.** Keeping the TPU skin, so the groove walls are TPU above z 4 and
  the floor TPU above z 7.4. Rejected: only 3 mm of the tail would bear on PETG.
- **A tapered tail for a wedge fit.** A tail that narrows downward and jams in the groove. Rejected:
  the fit depends on how hard the label is pushed, it loosens with wear, and a taper has to be
  matched to the clearance.
- **Friction only.** Rejected: the face points 30 degrees upward, so a pull on it lifts the label
  out of the open top; a snag can pull it out.
- **A spherical bump and dimple.** A cap of a sphere of radius 1.0 mm, 0.3 high and 1.43 across,
  in a dimple of radius 1 + clearance / 2. Rejected: the detent is too small for a curved surface
  to print any differently from flat facets, and the sampled spheres made the base core about
  three times as heavy (21549 vertices at 2 sections against 7200) and the label about three and
  a half times (3322 against 944 for an inset G).
- **A size for each wrapped line.** Each line of a wrapped text drawn as large as its own glyphs
  allow. Rejected: the two lines of one label would differ in cap height, and so would labels of
  the same font; one scale for both lines keeps every wrapped label of a font alike.
- **One bump on the tail tip face, the dimple in the floor.** Rejected: the dovetail lets the tail
  move 0.48 mm away from the floor at the default clearance, so the bump would ride over the floor
  without a click.
- **A tail that follows the clearance.** The groove floor fixed at y 3.0 and the tail tip at
  3.0 - clearance / 2. Rejected: the label would depend on the base's clearance, while a fixed
  tail fits every base.
- **Scaling a long Label text down to fit three tails.** Rejected: every label keeps the same
  character height, so a long text grows its plate instead.
- **Scaling only a label whose text holds a tall capital.** Each label scaled for its own glyphs,
  so a J or a Q shrinks the labels that have it and no others. Rejected: the capitals of one font
  would differ in height from label to label (in Noto Sans the J label and every Label text with a
  J smaller than the rest), so a set of Letters would not read as one set.
- **A fourth tail for a long Label.** Rejected: a spine has three slots, so a wider plate keeps
  three tails and reaches past them.
- **No cap on the plate width.** Rejected: 16 wide capitals in Orbitron or Inter, with their
  margins, are up to 289 mm wide and would not print on a 256 mm bed, so the plate stops at 250 mm and the
  text narrows along X, as a single wide character does.
- **One 3MF part per label.** Rejected: 52 parts to assign filaments to for the letters; the parts
  group the labels by material instead.
- **Plates shaped for the rear corners, or a 15 mm pitch.** Rejected: the same label must fit every
  slot, and the pitch must be the same on every base.
