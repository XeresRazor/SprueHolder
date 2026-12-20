# SprueHolder

A parametric model kit sprue holder, written in Swift with [Cadova](https://github.com/tomasf/Cadova).
It is published as a web customizer at https://xeresrazor.github.io/SprueHolder/ and listed on
https://xeresrazor.github.io/.

The holder works like reversed tweezers: it is normally closed, and squeezing the base opens the
jaws. It holds a sprue upright by any edge, over a range of thicknesses, using soft clamp faces and
spring pressure.

## Parts

| Print | Count | Material | Page tab and 3MF parts |
|---|---|---|---|
| Base | 1 | PETG core with a TPU rear skin, three label slots per spine | Base: "Core" and "Skin" |
| Jaw | 2, identical | PLA (or PETG) backbone with a TPU face | Jaw: "Backbone" and "Face" |
| Labels | as needed | PLA or PETG plate, the text in a second filament | Labels: "Labels" (or "Label") and "Label text" |
| Test pieces | as needed | PETG, with TPU for the rear skin | Test plate and the Test tabs |

The Multi-material setting (the Output section, on by default) gives these parts. With it off, each
piece is the same geometry fused into one solid part for a printer with a single filament: the Base
tab has one part, "Base", in the core color, and the Jaw tab one part, "Jaw", in the backbone color.
The Assembly preview then has the parts "Base" and "Jaws". The skin color and the face color are
unused. The Test: slot sweep tab follows the switch too: on, the plate is the part "Slot plate" in the core color and the raised label text is the part "Slot labels" in the backbone color (the PLA of the test jaw), so the labels can print in another filament; off, the labels are fused into one part, "Slot plate", in the core color. The Test: label slots tab follows it as well: on, it has the parts "Label slot core" (the PETG section, core color), "Label slot text" (its raised clearance labels, backbone color), "Test label" (backbone color) and "Test label text" (the fill of the inset text, face color); off, "Label slot section" (the section and its labels fused, core color) and "Test label" (with its text cavities open, backbone color). The Labels tab follows it too: on, the plates are the part "Labels" (for the Letters and Numbers sets, or "Label" for one Character or Label plate) in the backbone color and the text is the part "Label text" in the face color; off, the labels are one part, "Labels" or "Label", in the backbone color, with the inset text cut open. The Test: jaw tab and the other test tabs keep their parts.

The base prints flat in one multi-material job, with no supports. It is two interleaved E shaped
halves joined by serpentine springs. Each half has a spine, its working arms and one solid end arm on
the outer side of the base; every working arm has a tab slot through its full height. In plan the
inside corners at the arm roots are filled with a small fillet, the tip corners of the working arms
are rounded, and the end runs of each spring blend into the arm tip and the spine they stand on. Over each
spine sits a thumb pad, a full-width bar that bridges the other half's arms and springs. A TPU skin
covers the rear curve of each pad and the back of its spine from the crest down to half the base
height, locked to the PETG core by dovetail keys, and wraps the rounded rear corners. Below the skin
the PETG core forms the rear curve down to the bed, so the skin rests on PETG, and since the skin's
lowest point lies above the core's, PrusaSlicer, Bambu Studio and OrcaSlicer load the core and the
skin of the base as one object with two parts. Squeezing the two pads together opens the jaws; the
pad stops against the other half's jaw bar after the opening travel.

With Label slots on (the Label connection section, on by default) each spine has three label
slots for the sprue labels that tell the runners in the holders apart, 16 mm apart and centered on
the width on every base, so the labels keep their spacing and one label fits every slot of either
half; half B has the same slots, turned with the half. A slot is a dovetail groove cut straight
down into the rear curve, standing on 1 mm of PETG at its bottom and open at the top, with a
shallow detent dimple in each flank, and its groove is the fixed tail of a label grown by half the
Label clearance (0.25 mm by default, 0.05 to 0.6 mm) on every face. The detent is a bump on each
flank of the tail, a low cone of eight flat facets from an octagon 1.43 mm across to a flat square
top 0.7 mm on a side, 0.3 mm proud, and the label dimple is that bump grown by half the
clearance. Around each slot a 9 mm PETG label strip reaches out to the rear curve from the start
of the skin up to the point of the curve over the inner face of the spine, where the skin ends
along the curve normal; the skin is cut away in the strips and the skin keys end at the strip
faces, so the skin of each half is a band along
the crest with fingers between the strips. On 2 sections the outer strips reach 0.825 mm into the
rounded rear corners, where the strip forms the corner in PETG, and the outer label plates stand
off the rounded corners by up to 1.78 mm. The base keeps its size; a seated label stands out
5.4 mm behind its half at its lowest edge. The page leaves the slots out, and the Base description
says why, on a base they do not fit (narrower than the 46 mm the plates span, outer slots in the
rounded corners, a spine under 4 mm, a rear curve too low for a 6 mm tail, a crest too low for the
plate, or a curve with no room for the strip); on the release page they always fit. With Label
slots off the base has no slots and is otherwise the same. The Assembly preview shows the slots and
no labels. The design is in `docs/superpowers/specs/2026-12-14-sprue-labels-design.md`.

The Labels tab makes the sprue labels for the slots, set by Label type: Letters, a set of 26 labels
A to Z on one bed of 6 by 5 labels, 99 x 80.7 mm; Numbers, 10 labels 0 to 9 on 4 by 3 labels,
65 x 47.2 mm; Character, one label of any one character of the font (a space gives a blank plate
to close a slot); Standard set, half of the labels any one Bandai kit manual needs (an odd count rounded up, 93 labels on 10 by 10, 167 x 167 mm), so two prints cover them all; or Label, one plate for a Label text of 1 to 16 characters with one, two or three
tails at the slot pitch. A Label plate is 14, 30 or 46 mm wide for a text up to 12, 28 or 44 mm
wide, so a plate of two tails sits in two neighbor slots and one of three in all three slots of a
spine; a wider text keeps its size and its plate grows to the text and 1 mm on each side, centered
on its three tails, so a long label overhangs the base, which only its tails touch. A Label plate
is at most 250 mm wide, so it prints on a 256 mm bed; a text wider than that holds is narrowed
along X only, and the model description says so. Longer text is cut to 16 characters. Word wrap,
listed for the Label type and off by default, sets a Label text wider than 44 mm on one line on two
lines instead, split at the space nearest its middle (or at its middle character), each centered,
with one smaller cap height so both lines fit the face: capitals 5.36 mm tall in Orbitron inset
(5.07 mm raised), and less in the fonts drawn smaller. A text that fits 44 mm stays on one line at
its size. The tails and the plate follow the longer line, and with Word wrap on a Label text has up
to 32 characters; the model description says when the text wraps and when it is cut. A label is a
plate whose face leans 30 degrees, with a back that follows the rear curve and a dovetail tail that
clicks into its slot. Label font sets the font of the labels of this tab: Orbitron (the default),
Noto Sans, Inter or Liberation Mono, all Bold. Each font has one text size for every label in it,
so all its capitals and digits are the same height: capitals 11 mm tall, or smaller where a capital
reaches below the baseline, so that the whole capital fits the face. Inset, capitals are 11 mm tall
in Orbitron, 10.71 mm in Inter (its Q), 8.97 mm in Noto Sans (its J) and 8.93 mm in Liberation Mono
(its Q); raised, 11, 10.18, 8.52 and 8.49 mm. The Letters and Numbers plates and beds are the same
in every font, and a Label plate and its tails follow the width of its text at that size. Orbitron has the Latin letters only; Noto Sans, Inter and
Liberation Mono also have Greek and Cyrillic, and Liberation Mono gives every character one width.
A single character is at most 12 mm wide, so a wider one (in Orbitron M, Q, V, W and Y) is narrowed
along X only, also as a Label text of one character, and a glyph still taller than the face allows
at the size of its font (j, g, $, an accented capital) scales its label down further, uniformly, to
fit it. A character the font does not have is
left out and the model description names it with the font. The jaw code and the test pieces keep
Orbitron whatever the Label font. Text style sets the form:
Inset cuts the text 0.8 mm into the face (Inset depth), Raised stands it 0.6 mm (Raised height) on
a 0.4 mm text hull inside a 0.8 mm border that reaches the bed with the text; Hull height, Border
width and Character height are development settings. Every label form ends 0.3 mm under the crest
at its top edge: the raised plate is shortened at its top edge by its relief times the tangent of
30 degrees, 13.16 instead of 13.74 mm, and its text keeps its size, centered on the face. The labels
print face down, 3 mm apart, with no supports. With Multi-material on the plate part and the
"Label text" part both lie on the bed, so keep them together as one object in the slicer. As solid
volume at 6 mm^3/s the Letters bed prints in about 38 minutes inset and 49 minutes raised, the
Numbers bed in 14 and 19 minutes, and one label in 1.4 and 1.9 minutes. Drop a label into a slot
from above and push it down until it clicks; lift it by the top of its plate to take it out.

The jaw is a full-width bar with a TPU face and one tab per working arm of its half. The face has
raised pads on a base layer of the face layer less the Pad height, in Pad rows (1 to 6) for every
style, with the groove width between neighbour pads. The rows step down toward the tabs: the top
row, the farthest from the tabs, stands the Pad height above the base layer and reaches the face
plane, and each lower row is 0.2 mm lower (the Pad height step), but never lower than 0.4 mm unless
the top row is (`JawDesign.rowHeight(_:)`). At the defaults the 2 rows are 1 and 0.8 mm high, and 3
rows are 1, 0.8 and 0.6 mm. The clamping pressure is highest at the bottom of the jaws and tips
their tops outward; the shorter pads at the bottom counter it. With Pad style Square and Rounded
the face has the Pad columns, which fill it from end to end with the groove width between them, so
the pad width follows from them: `(width - (columns - 1) * groove width) / columns`
(`SprueHolderInput.padWidth`). With Square each pad is a rectangle of that width and the Pad
length, and with Rounded it is a capsule in that rectangle, its corners rounded with half its
smallest dimension. The rows are stacked with no margin above or below, and the outer columns reach
the ends of the jaw: the default 2 rows of 6 columns make pads (47.35 - 5 * 2.5) / 6 = 5.81 mm wide
and 4.55 mm long on the 47.35 mm jaw, and a wider base with the same columns has wider pads. With
Circular the pads are round, of the Pad diameter,
spaced apart by the groove width and kept at least half the groove width from the edges. Pad
arrangement Square puts them on a square grid with a pitch of the diameter plus the groove width;
Diamond turns that grid 45 degrees, so the nearest neighbours lie on the diagonals at that pitch and
every other row is shifted by half a row pitch. The jaw height is not a setting: it follows the
rows, the pad size, the groove width and the Z clearance (`SprueHolderInput.jawHeight(forRows:)`),
12 mm for the default Square and Rounded pads, 15.4 mm for the default Circular pads on the square
grid and 13.21 mm on the diamond. Pad slope (0, 15, 30 or 45 degrees) leans the pad walls inward
from vertical for every style, so the top of each pad is its outline inset by its own height
times the tangent of the slope. The jaw prints lying on its back with the face up, so a sloped pad
narrows upward and never overhangs. The Jaw tab holds one jaw: print it twice, since the same
jaw fits both halves (the arm layout is symmetric under a half turn). The tabs are plain
rectangular blocks with nothing on their faces or edges, and each slides into its slot with the
Slot clearance (0.35 mm by default) in X and in Y. The jaw is held by that clearance fit and by the
squeeze pressure: the squeeze acts along Y, across the tabs, and presses each tab against its slot
wall, so even a loose jaw stays seated. A jaw has no hook: it lifts out by hand, or with a push on a
tab from underneath.

To assemble, press the first jaw into the slots of its half, squeeze the base to open the clamp
gap, press in the second jaw, and release. The jaw faces then press on each other with the preload.
The Assembly tab shows both jaws seated, squeezed partly open by its Assembly opening slider; it is
a preview, not a part to print.

## Jaw code

The Jaw code setting (Jaw section, on by default) engraves a short code into the back face of every
jaw; with it off the back face is plain. The code lets jaws printed with different settings
be told apart and the two jaws of one configuration paired. The code gives the pad settings the jaw
is built with, after the page has adjusted them (`SprueHolderInput.validated()`), as four fields in a
fixed order with nothing between them: `<style><grid>H<height>S<slope>` (`JawCode.text(for:)`).

| Field | Meaning | Example |
|---|---|---|
| Style | `S` Square, `R` Rounded, `C` Circular on the square grid, `D` Circular on the diamond | `S` |
| Grid | Square and Rounded: the pad columns, `x`, the pad rows. Circular: the pad diameter in mm, `x`, the pad rows | `6x2`, `4.5x3` |
| Height | `H` and the Pad height of the top row in tenths of a mm | `H10` |
| Slope | `S` and the Pad slope in degrees | `S0` |

The height is in tenths of a mm, rounded half up to a whole tenth: 1 mm is `H10`, 0.8 mm `H8` and
1.25 mm `H13`. The diameter is a whole number when it is one and has one decimal otherwise. A Square
code has `S` twice, as its style and as its slope field; the fixed order tells them apart
(`JawCode.fields(from:)` reads a code back by position). The slot clearance and the pad height step
are not part of the code.

| Jaw | Code |
|---|---|
| The default jaw: Square, 6 columns, 2 rows, 1 mm, 0 degrees | `S6x2H10S0` |
| Square, 6 columns, 2 rows, 1 mm, 15 degrees | `S6x2H10S15` |
| Rounded, 8 columns, 3 rows, 1.2 mm, 15 degrees | `R8x3H12S15` |
| Circular on the square grid, 5 mm, 2 rows, 1 mm, 30 degrees | `C5x2H10S30` |
| Circular on the diamond, 4.5 mm, 3 rows, 1.2 mm, 45 degrees | `D4.5x3H12S45` |

The code is cut 0.6 mm deep into the back face of the backbone, the face that lies on the bed when
the jaw prints, so it is in the first layers of the print. It is never deeper than the backbone less
1 mm. It sits on the bar above the tabs, centered across the width and up the bar, in Orbitron Bold
with letters 3 mm high, and reads left to right when you look at the back of the upright jaw. It
keeps 2 mm from every edge of the back face and from the rounded top corners. A code too wide for
the jaw at 3 mm is made smaller, down to 2 mm, and a code that does not fit at 2 mm is left out
(`JawCode.layout(text:barWidth:barHeight:cornerRadius:aspect:)`). The longest codes, such as
`D11.5x6H15S45`, fit the 47.35 mm jaw at 3 mm. The face is TPU and has no code. The Assembly preview shows the code on both
jaws when the setting is on; the plain test jaw of the Test: jaw tab has none.

## Parameters

The page groups the parameters into sections. Every parameter has a `?` button with help (see
Parameter help); the defaults are starting points to tune from the test prints.

| Section | Parameters |
|---|---|
| Base frame | Width, Depth, Height, Arms per half, Spine thickness, Guide clearance, Relief clearance, Thumbrest height, Z clearance, End arm width, Rear radius, Pocket corner radius, Arm tip radius |
| Springs | Beam lines, Spring length, Folds, Spring edge margin, Opening travel, Spring root fillet |
| Rear skin | Skin thickness, Skin keys, Key depth |
| Jaw | Insert thickness, Preload, Jaw corner radius, Face layer thickness, Pad style, Pad slope, Pad rows, then Pad columns and Pad length (Square and Rounded) or Pad diameter and Pad arrangement (Circular), then Groove width, Pad height, Jaw code and Pad height step |
| Jaw connection | Tab thickness, Tab width, Tab recess, Slot clearance, Slot wall |
| Label connection | Label slots, Label clearance (listed while Label slots is on) |
| Printer | Nozzle size, Line width |
| Colors | Core color, Skin color, Backbone color, Face color |
| Output | Multi-material |
| Assembly preview | Assembly opening (on the Assembly tab only) |
| Labels | Label type, then Label font, then Character (Character) or Label text and Word wrap (Label), then Text style, then Inset depth (Inset) or Raised height, Hull height and Border width (Raised), then Character height (on the Labels tab only) |
| Test spring grid | Label font weight, Spring thickness minimum and maximum, Base thickness start, end and variations (on the Test: spring grid tab only) |
| Test slot sweep | Slot sweep start, Slot sweep step, Slot sweep holes (on the Test: slot sweep tab only) |
| Test label slots | Label slot sweep start, Label slot sweep step, Label slot sweep slots (on the Test: label slots tab only) |

The table is the page of a development build. The deployed page (a release build) has only the
settings a user changes:

| Section | Parameters on the deployed page |
|---|---|
| Base frame | Spring sections |
| Jaw | Pad style, Pad slope, Pad rows, then Pad columns and Pad length (Square and Rounded) or Pad diameter and Pad arrangement (Circular), then Groove width and Pad height |
| Jaw connection | Slot clearance |
| Label connection | Label slots, Label clearance (listed while Label slots is on) |
| Printer | Nozzle size, Line width |
| Colors | Core color, Skin color, Backbone color, Face color |
| Output | Multi-material |
| Assembly preview | Assembly opening (on the Assembly tab only) |
| Labels | Label type, then Label font, then Character (Character) or Label text and Word wrap (Label), then Text style, then Inset depth (Inset) or Raised height (Raised) (on the Labels tab only) |
| Test slot sweep | Slot sweep start, Slot sweep step, Slot sweep holes (on the Test: slot sweep tab only) |
| Test label slots | Label slot sweep start, Label slot sweep step, Label slot sweep slots (on the Test: label slots tab only) |

Every other parameter is fixed at its default (`SprueHolderInput.defaults`) there, so the Springs
and Rear skin sections do not appear. In both builds the page shows the pad settings of the chosen
Pad style only: `main.swift` reads the pad columns and length, or the pad diameter and arrangement,
inside an `if` on the style, and a project-level parameter is on the page only while the project
reads it. The page lists the settings in the order the project reads them. Spring sections, 2 to 4, stands in place of Width and
Arms per half. A section is one working arm of each half, so the count sets the arms per half,
and the width follows from it (`SprueHolderInput.width(forSections:)`): every working arm keeps the default arm width of 8.75 mm,
so 2 sections give the default 47.35 mm, 3 sections 65.9 mm and 4 sections 85 mm. The springs,
their strain and the depth of 64.35 mm are the same at every count.

`validated()` keeps the values consistent. The main rules:

- The width is raised so that every working arm holds its tab slot with 1.2 mm of arm on each side:
  the default of 47.35 mm is the narrowest base for 2 arms per half, and three, four and five arms
  per half need 65.9 mm, 83.47 mm and 100.44 mm. The end arm is first held to the width of a working
  arm, so a wide end arm never widens the base by itself. At the defaults a working arm is 8.75 mm
  wide.
- The depth is raised to the smallest depth at which every tab slot keeps the slot wall between it
  and its arm tip: 64.35 mm at the defaults, which is the default.
- The crest of a pad stands at the height plus the Z clearance plus the thumbrest height (12.4 mm at
  the defaults), and the thumbrest height is at least the skin thickness plus 1 mm.
- The skin thickness is lowered in 0.1 mm steps where the rear curve turns more tightly than the
  skin is thick, until the core under the skin runs without a loop and keeps 1 mm over the other
  half's arms and springs (`RearProfile.skinFits`); only when even the 0.8 mm skin does not fit is
  the thumbrest raised, in 0.5 mm steps. The default pad takes a skin of up to 2.2 mm.
- Each pad grows by half of a change of the depth. The PETG core keeps at least 1 mm over the other
  half's arms and springs and over the 45 degree roof of the end arm relief: on a long pad or a low
  crest the rear curve starts nearer the back with a flat crest in front of it, and the relief starts
  further forward with shorter end arms. At the defaults both apply: the curve starts 6.3 mm from
  the back with the crest flat in front of it, the relief starts 1.3 mm behind the pad front and the
  end arms are 2.4 mm shorter than the working arms.
- The skin keys sit only where every key slot keeps at least 1 mm of PETG to the lane cut under the
  pad, the end arm relief, the start of the skin at half the base height, the pad front and the
  neighbor slots, and they stop 1 mm short of the rounded rear corners. The key count is lowered
  when they do not fit, and with fewer than two keys the keys get shallower, down to 0.3 mm. The
  default 1.7 mm skin is the thickest that still takes 2 keys 0.6 mm deep on the default pad (the
  default count and depth).
- The top row of pads, the tallest, leaves at least one printed line of the face layer under it
  (a pad height of at most 1.18 mm on a 1.6 mm face layer; the default 3 mm face layer takes the
  tallest pads of 1.5 mm). The pad height step is 0 to 0.5 mm (0.2 mm by default), and a lower row
  stops at 0.4 mm.
- The pad columns are 1 to 24 (6 by default), lowered to the most that keep the derived pad width
  at least 2 mm (`SprueHolderInput.maximumPadColumns`): 11 on the 47.35 mm jaw with the default
  2.5 mm grooves, 15 on 65.9 mm and 19 on 85 mm. The pad length is 2 to 20 mm (4.55 mm by
  default). The pad diameter (2 to 12 mm, 5 mm by default) is at most the width
  less the groove width, so at least one pad of every style fits across the jaw.
- The jaw height is derived from the pads of the chosen style
  (`SprueHolderInput.jawHeight(forRows:)`). Square and Rounded: the rows of the pad length with a
  groove width between them and no margin, plus the Z clearance, so 2 rows of 4.55 mm make
  4.55 + 2.5 + 4.55 + 0.4 = 12 mm. Circular: a pitch (the diameter plus the groove width) for the
  first row and a row step for each next one, the pitch on the square grid and the pitch divided by
  the square root of 2 on the diamond (`PadLayout.minimumFaceHeight(forRows:...)`), plus the Z
  clearance: 15.4 mm and 13.21 mm at the defaults. The height is raised to the next 0.01 mm. Below
  8 mm the jaw is 8 mm with the rows centered on the bar; rows that would make it taller than
  32 mm are lowered to the most that fit, at least one (6 rows of the default Square pads become 4,
  a jaw of 26.1 mm). The face also has at most 120 pads: the rows are lowered while the columns
  times the rows (the circles of the layout for Circular) are more, so 20 columns keep 6 rows and
  24 columns 5, and round 2 mm pads 0.4 mm apart keep 3 rows of 35 on the widest base of 85 mm.
  Should one row still be more, the columns are lowered, which the column limit never needs.
- The pad slope is lowered to the steepest choice that leaves at least 0.4 mm on top of the
  smallest pad, the smaller of the derived pad width and the pad length, or the pad diameter for
  Circular, at the height of the top row, the tallest: pads 2 mm long with a pad height of 1 mm
  take 30 degrees but not 45, and with a pad height of 1.5 mm 15 degrees. It is never raised. The pads under the rounded
  top corners are cut to the bar outline, and a cut pad whose top, inset by the slope at the height
  of its row, would not hold a 0.4 mm circle is left out of the face (`JawDesign.keptPads`); the
  defaults keep all their pads at every slope.
- A tab is no thicker than the backbone, the insert thickness less the face layer: 3 mm at the
  defaults, which is the default.
- The springs are fitted to the working arm width: the folds, the length, the edge margin and the
  beam thickness are adjusted in that order until the folds never touch and the turns fit the arm.
- The plan fillets stay clear of the springs. The pocket corner radius at the arm roots is at most
  the spring edge margin plus the guide clearance less 0.1 mm and a quarter of the working arm width
  (0.65 mm at the defaults, which is the default). The arm tip radius is at most the spring edge
  margin, so the spring stands on the flat part of the tip. The spring root fillet is at most the
  beam thickness and the spring edge margin plus the guide clearance less 0.1 mm.

## Test models

The page has extra tabs that print in minutes, each testing one mechanism with the page's
parameters. Print the test plate first, adjust the parameters, and print it again until the pieces
work. Each piece also has its own tab, so you can reprint just that one. Then print the full holder
with the same values.

| Tab | Tests | What to check |
|---|---|---|
| Test: rear skin | The rear skin and its keys | A 24 mm slice of a pad and its spine with the rear curve: the TPU skin lies on the PETG core, the keys fill their slots, and the skin cannot be peeled off by hand. The two cut sides of the slice show the keys in section, so you can see that each slot is full. |
| Test: spring | Two parallel serpentine springs between two blocks, with the spring root fillets of the base | Squeeze it by the opening travel plus the preload and release: it returns fully and does not crack. The full base has one spring per working arm, all in parallel, so with two arms per half (four springs) it is two times stiffer than this piece. |
| Test: guides | The guide and relief clearances | Two loose halves with two working arms and an end arm each, each with a bridge over the other half's arm: they slide along the squeeze axis, rock sideways only by the guide clearance, and cannot be lifted apart. |
| Test: spring grid | Spring thickness and base thickness | A grid of two-spring samples, labelled `w` for the spring wall in printed lines and `t` for the height in mm (for example `w2` is two lines, 0.84 mm at a 0.4 mm nozzle, and `t6.0` is 6 mm). The wall is the line count times the line width, which is 1.05 times the nozzle diameter unless you set the Line width parameter to your slicer's wall line width. Squeeze each one and pick the thinnest that returns fully and does not crack. |
| Test: slot sweep | The slot clearance | One plate, the base high, with one row of labelled through holes, each a tab slot of the real size. Like the Slot clearance, the clearance of a hole is added to both the tab width and the tab thickness, so each hole is the tab width plus its clearance by the tab thickness plus its clearance. The holes step from the start by the step, left to right: at the defaults one row of 7 holes, 0.20 to 0.50 mm in 0.05 mm steps. Each hole has one raised label behind it with its clearance (`0.35`), a second part when Multi-material is on. Every hole keeps 3 mm of wall from its neighbors and from the plate edge. The plate prints alone, with its labels in a second material when Multi-material is on; the Test: jaw tab provides the plain test jaw. The best hole is the one the Test: jaw tab's jaw slides into by hand and holds without rattling; set Slot clearance to that hole's value (the default 0.35 mm is the fourth hole). The default holes stay within the Slot clearance range of 0.05 to 0.6 mm; a larger start or step takes the last holes past the largest Slot clearance of 0.6 mm, to show where the fit gets loose. The plate is 69.5 by 11.3 mm and prints in about 14 minutes. |
| Test: jaw | Fit of the tab in the slot | One plain test jaw, on its back like the real jaw, in PLA with the backbone color: a 20 mm section of the jaw backbone with one tab of the real width, thickness and length, with nothing on the tab. It has no settings of its own and uses the Tab thickness, Tab width, Tab recess and Jaw settings. Print it once, then try its tab in the holes of the slot sweep plate. |
| Test: label slots | The fit of a sprue label in its slot | A section of the rear of a spine in PETG, the rear curve over the crest, with one row of label slots 12 mm apart, each the dovetail groove of a sprue label with its ledge and detent dimples at its own clearance. The section omits the TPU skin, since the groove walls are PETG in the base too. The clearances step from the start by the step, left to right (Label slot sweep start, Label slot sweep step, Label slot sweep slots): at the defaults 7 slots from 0.20 to 0.50 mm in 0.05 mm steps. Each slot has its clearance in raised text on the crest above it (`0.35`), a second part when Multi-material is on. One test label, a `G` with inset text, prints face down beside the section. Drop the label's tail into the open top of each slot and push it down: the best slot is the one the label presses into by hand with a click of the detent and holds without rattling; note its clearance. The default Label clearance, 0.25 mm, is the clearance this sweep found good: the label clicks in firmly. The section is 96 by 20.18 by 12.4 mm (12 mm per slot plus 6 mm at each end) and prints in about an hour as solid volume, the label in under 2 minutes. |
| Test plate | All of the above except the spring grid, the slot sweep and the label slots | One print job. |

## Third-party fonts

The labels on the spring grid, the slot sweep and the label slots, the text of the test label and
the jaw code use Orbitron (designed by Matt McInerney), licensed under the SIL Open Font License
1.1 (`Sources/Resources/Orbitron/OFL.txt`; a copy ships in the resource bundle as
`Orbitron-OFL.txt` beside the fonts). The label weight (Regular to Black) is a parameter of the
spring grid tab; the slot sweep uses the default weight. Orbitron Bold is also the default Label
font of the Labels tab.

The other Label fonts ship in the resource bundle with their licenses beside them, as flat files in
`Sources/Resources`:

| Font | File | License | License file |
|---|---|---|---|
| Noto Sans Bold | `NotoSans-Bold.ttf` | SIL Open Font License 1.1, Copyright 2022 The Noto Project Authors | `NotoSans-OFL.txt` |
| Inter Bold | `Inter-Bold.ttf` | SIL Open Font License 1.1, Copyright 2016-2019 The Inter Project Authors | `Inter-OFL.txt` |
| Liberation Mono Bold | `LiberationMono-Bold.ttf` (2.00.1) | SIL Open Font License 1.1, Copyright 2010 Google Corporation and 2012 Red Hat, Inc., Reserved Font Names Arimo, Tinos, Cousine and Liberation | `LiberationMono-License.txt` |

The fonts are unmodified, so the Reserved Font Names do not apply. The page's Third-party licenses
(`licenses.html`) lists the packages the customizer is built with, not the resources of this
package, so the font licenses are listed here and travel in the resource bundle with the fonts.

## Layout

- `SprueHolderModels`, the library:
  - `SprueHolderLimits` and `SprueHolderInput`: every parameter, its range and its default, and
    `validated()`.
  - `SprueHolderLayout`: every coordinate as a plain number.
  - `RearProfile`: the rear curve of the pads, the core outline, the skin with its keys, and where
    the keys may sit.
  - `SpringDesign`, `BaseDesign`, `RearSkinDesign`, `JawDesign`: the geometry.
  - `SprueHolderDesign`: the base, the jaw, and the jaws seated in the base.
  - `TestPieceDesign`: the test pieces and the test plate.
  - `HolderPart`, `Glossary`, `OverviewDiagram`, `HelpCatalog` and the parameter diagrams.
- `sprue-holder`, the executable: the customizer page's project. Built natively, every parameter has
  its default value and the 3MF files are written to `Models/`.
- `sprue-holder-diagrams`, the executable that writes `docs/glossary.md`,
  `docs/diagrams/overview.svg` and the help SVGs in `Sources/Resources`.

The design is described in `docs/superpowers/specs/2026-12-09-sprue-holder-design.md` (goals,
springs, guides, line widths) and `docs/superpowers/specs/2026-12-10-holder-redesign-design.md`
(arms, end arms, slots, pads, rear skin, jaws and stops).

## Diagrams and glossary

Every part of the holder has one name, listed with a number in [docs/glossary.md](docs/glossary.md).
[docs/diagrams/overview.svg](docs/diagrams/overview.svg) is a sheet that labels all of the parts
with the same numbers. It has six views: the top view of the base with both jaws seated, partly
squeezed open (the arms of both halves, the end arms, the tab slots under the jaw bars, the pads
and the springs); a section along Y through a working arm of half A (the rear curves with their
skins and keys, both jaw bars, the tab through its slot, the clamp gap, the opening travel and the
stop face of the pad); the jaw seen from its face side; a skin key beside its key slot; a tab in
its slot with the slot clearance beside it; and the middle label slot of half A with a raised label
seated, in a section through the slot center (the label strip, the slot ledge, the plate, the
tail, the text, the text hull and the border) and in a plan section at the detent with the label
drawn out of its slot (the groove and the label tail with their dimples and bumps). The sheet is drawn from
`SprueHolderLayout`, `RearProfile`, `JawDesign`, `LabelSlots`, `LabelDesign` and the default input
at 8 px per mm, with the details larger, so it follows the model.

The glossary lives in `Sources/SprueHolderModels/Diagrams/Glossary.swift` (`HolderPart`), and the
drawing code in `SVG.swift` and `OverviewDiagram.swift` beside it. The diagram code reads
numbers from `SprueHolderLayout`, `RearProfile`, `SpringDesign` and `JawDesign` and writes plain SVG
text; it builds no geometry. The generated files are checked by the tests, so regenerate them with
`make docs` and commit them when the model or the glossary changes.

## Parameter help

A parameter shows a `?` button next to its label that opens a popover with a short text and, for
most parameters, a diagram. Every parameter on the page has help. Every Base frame, Springs, Rear
skin, Jaw and Jaw connection parameter has text and a diagram, and the Label connection, Printer,
Colors, Output, Test spring grid, Assembly preview, Labels, Test slot sweep and Test label slots parameters
have text only, because a drawing would add nothing. The Slot clearance diagram shows a corner of a plain tab in its slot from above, with the
half clearance marked on each side. The Spring sections diagram shows the base from above at 2, 3
and 4 sections side by side, with the sections numbered and each width marked. The three plan fillets have close-ups from above, below the
pads: Pocket corner radius shows an arm root at its spine with the turn of the other half's spring
beside it and the 0.1 mm between them, Arm tip radius a corner of an arm tip with the spring edge
margin beside it, and Spring root fillet the free end of a run on a spine and the fillet under the
turn that leaves an arm tip. Everything lives in
`Sources/SprueHolderModels/Diagrams/`:

- `HelpCatalog.swift` has one entry per parameter: the label, the section, the text and, unless the
  entry is text only, the diagram id, the caption and the alt text of the diagram.
  `HelpCatalog.help(for:)` builds the `ParameterHelp` of the Cadova fork from it, with no image for a
  text-only entry.
- `ParameterDiagrams.swift` draws the diagram of each id as a 560 by 360 px SVG from the layout and
  the default input. It holds the frame, the shared helpers and the Springs diagrams;
  `BaseFrameDiagrams.swift`, `SkinDiagrams.swift`, `JawDiagrams.swift`, `GrooveDiagrams.swift`,
  `PadDiagrams.swift` and `ConnectionDiagrams.swift` hold the diagrams of the other sections, and `FilletDiagrams.swift` the
  diagrams of the three plan fillets.
  Text is at least 19 px, because the page scales the image to about 360 px wide.

To add help for a parameter:

1. Add its entry to `HelpCatalog.entries` and draw its diagram in `ParameterDiagrams`. For a text-only
   entry leave out the diagram, caption and alt text, and skip steps 2 and 3.
2. Generate the images with `make docs`.
3. Add `.copy("help-<id>.svg")` to the resources of the `SprueHolderResources` target (`Sources/Resources`) in `Package.swift`.
   The file must be flat in the target root, because the web build finds resources by name. Add the
   line after the file exists: SwiftPM does not build with a missing resource.
4. Pass `help: HelpCatalog.help(for: "<label>")` on the parameter in `Sources/sprue-holder/main.swift`,
   and commit the images with the code.

`sprue-holder-diagrams` takes the docs directory as its first argument (default `docs`) and the
resource directory as the optional second one (default `Sources/Resources`). The tests check that the
committed files match what the code generates, that each file is declared in `Package.swift`, and that
the page passes the help for exactly the catalog labels.

## Development

The Makefile has the common tasks:

| Target | Does |
|---|---|
| `make` or `make run` | `swift run sprue-holder`: builds the models with the default values and writes the 3MF files to `Models/` |
| `make serve` | Builds the web customizer (`generate-customizer`, which needs network access) and serves it at http://localhost:8000; `make serve PORT=9000` picks another port |
| `make serve-release` | Builds the customizer the way CI does, without the development test tabs and with only the settings users see, and serves it at http://localhost:8000. It unsets `SPRUE_TEST_MODELS` even if your shell has it set. Both serve targets write to `Customizer/`, so rebuild when you switch between them |
| `make update` | `swift package update`: updates the Cadova fork and rewrites `Package.resolved`, which you then commit |
| `make test` | `swift test`: the whole test suite |
| `make docs` | `swift run sprue-holder-diagrams docs Sources/Resources`: regenerates `docs/glossary.md`, the overview diagram and the help SVGs |

The development test tabs (Test plate, Test: rear skin, Test: spring, Test: guides and Test: spring
grid) are compiled in under the `TEST_MODELS` condition, which `Package.swift` defines for debug
builds (`make run`, `make test`) and whenever the environment variable `SPRUE_TEST_MODELS=1` is set.
`make serve` and `make customizer` set it, so the local page has every tab. The deployed page is
built without it and has only Base, Jaw, Assembly, Labels, Test: slot sweep, Test: jaw and Test: label slots.
`make serve-release` builds and serves that page. The customizer always compiles the model in
release mode for WebAssembly; the two targets differ only in the `TEST_MODELS` condition.

`swift build` builds everything; the first build is slow, since Cadova builds from source.

### The customizer page and the Cadova fork

The page groups its parameters into collapsible sections (see Parameters) and has a search box above
them. Each parameter says which section it belongs to with `section:` in
`Sources/sprue-holder/main.swift`; a test checks that every parameter is placed.

Sections and the help popovers are not in a Cadova release. The project builds Cadova from the
fork's branch `help-and-sections` (`https://github.com/XeresRazor/Cadova.git`, set in
`Package.swift`). To pick up new commits on that branch, run `make update` and commit the changed
`Package.resolved`.

The default values are starting points. Tune the spring beam lines (the wall of a spring run in
printed lines; the thickness is the lines times the line width, limited to 3 mm), the number of
folds, the preload, the clearances and the slot clearance from test prints (the slot sweep).
