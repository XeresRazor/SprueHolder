import Foundation
import Cadova

/// One label: a plate with the text on its face, a curved back that follows the rear curve and one
/// to three dovetail tails with a detent bump on each flank, for one character or a short text.
///
/// The label is built in its seated frame: half A's frame with the label centered at x = 0 (the
/// back of the spine at y = 0, y into the base, the bed at z = 0). Its face leans `lean` degrees
/// from vertical, from `labelBedMargin` above the bed, and the front plane sits so the thinnest
/// plate is `labelPlateMinimum`. The back is the rear curve offset outward by the back gap. Each
/// tail is the dovetail of `LabelSlots`, standing on the ledge and filling the groove up to where
/// the back reaches the tip plane; a plate of `tails` tails has them at the slot pitch, centered,
/// and is `labelPlateWidth` plus a pitch per extra tail wide, or for a Label text wider than that
/// holds, as wide as the text and its margins, grown symmetrically about the tails.
/// `printOrientation(_:)` lays a label part face down on the bed.
///
/// Two text styles: Inset, the text cut `insetDepth` into the face, whose second part fills the
/// cavities exactly; Raised, the text standing `raisedHeight` on a text hull `hullHeight` high,
/// inside a border `borderWidth` wide as tall as both, whose second part is the text alone. Where
/// a corner of the text reaches into a rounded inner corner of the border, the border gives way to
/// the text, so the two parts never overlap.
///
/// Every form ends `labelCrestMargin` under the crest at its top edge. The inset face does; the
/// raised form stands its relief (hull and text) out of the face, which leans back over the plate
/// at its top edge, so its plate and border are shortened there by the relief times the tangent of
/// the lean, and the border's top edge meets the same line. The text keeps its size and is
/// centered on the shortened face.
///
/// The text is one line, or for a Label text that Word wrap splits, two `lines` with one smaller
/// cap height (`wrappedCapHeight`), each centered along X, one above the other `lineGap` apart, the
/// block centered on the face; the plate follows the longer line.
public struct LabelDesign: Sendable {
    /// How the text stands on the face.
    public enum TextStyle: String, CaseIterable, Sendable, ParameterChoice {
        /// The text cut into the face.
        case inset
        /// The text standing on a hull on the face, inside a border.
        case raised

        public var displayName: String {
            switch self {
            case .inset: "Inset"
            case .raised: "Raised"
            }
        }
    }

    /// How a text wider than the face allows is made to fit.
    public enum TextFit: Sendable {
        /// Narrowed along X only, so the cap height stays: a single character.
        case narrowed
        /// The plate grows wider than its tails to hold the text at its size: the string of a
        /// Label plate.
        case grown
    }

    public let profile: RearProfile
    public let text: String
    /// The lines of the text: the text itself, or the two lines of a wrapped Label text.
    public var lines: [String]
    public let style: TextStyle
    /// The font of the text.
    public var font = LabelFont.orbitron
    public var insetDepth = 0.8
    public var raisedHeight = 0.6
    public var hullHeight = 0.4
    public var borderWidth = 0.8
    /// The cap height of the text.
    public var characterHeight = LabelText.capHeight
    /// The number of tails, 1 to 3, at the slot pitch.
    public var tails = 1
    public var fit = TextFit.narrowed

    typealias L = SprueHolderLimits

    /// A label for the rear curve and crest of `layout`.
    public init(layout: SprueHolderLayout, text: String, style: TextStyle = .inset) {
        self.init(profile: RearProfile(layout), text: text, style: style)
    }

    public init(profile: RearProfile, text: String, style: TextStyle = .inset) {
        self.profile = profile
        self.text = text
        self.lines = [text]
        self.style = style
    }

    /// A label of the Labels settings of `input` (the font, the text style, its heights, the border
    /// and the character height) for the rear curve and crest of its layout, the text on `lines`
    /// (nil for one line).
    public init(input: SprueHolderInput, text: String, lines: [String]? = nil, tails: Int = 1, fit: TextFit = .narrowed) {
        self.init(profile: RearProfile(SprueHolderLayout(input)), text: text, style: input.textStyle)
        self.lines = lines ?? [text]
        font = input.labelFont
        insetDepth = input.insetDepth
        raisedHeight = input.raisedHeight
        hullHeight = input.hullHeight
        borderWidth = input.borderWidth
        characterHeight = input.characterHeight
        self.tails = tails
        self.fit = fit
    }

    /// The samples of the rear curve the back follows. The base core uses the 32 chords of
    /// `RearProfile.curve()`; these include its points, so the back stays outside the core.
    public static let curveSamples = 96

    /// The least margin between the text and the plate edge: 1 mm, so a 12 mm character fits a
    /// 14 mm plate.
    public static var textMargin: Double { (L.labelPlateWidth - L.labelWidthCap) / 2 }
    /// The least gap between the raised text and the inner edge of the border.
    public static let borderGap = 0.2
    /// The gap between the two lines of a wrapped text, from the bottom of the first line's glyphs
    /// to the top of the second's: the text margin.
    public static let lineGap = 1.0

    // MARK: The plate frame

    var lean: Double { L.labelLean * .pi / 180 }
    /// The outward normal of the face in the YZ plane, toward a user behind the holder.
    var faceNormal: ProfilePoint { ProfilePoint(y: -cos(lean), z: sin(lean)) }

    /// How far the printed face stands out of the face: the hull and the text of the raised form,
    /// 0 for the inset form.
    public var relief: Double { style == .inset ? 0 : hullHeight + raisedHeight }

    /// The height of the face of the inset form: the length that fits between the bed margin and
    /// the crest margin at the lean, `(crest - 0.5) / cos(lean)` at the default margins.
    public var fullPlateHeight: Double {
        (profile.crestZ - L.labelCrestMargin - L.labelBedMargin) / cos(lean)
    }

    /// How much shorter the raised plate is at its top edge than the inset plate: the relief times
    /// the tangent of the lean, so the top edge of its border ends at the crest margin too.
    public var topShortening: Double { relief * tan(lean) }

    /// The height of the face, up the face from its bottom edge: the full height for the inset form,
    /// shortened at the top by `topShortening` for the raised form.
    public var plateHeight: Double { fullPlateHeight - topShortening }

    /// The top edge of the face above the bed.
    public var faceTopZ: Double { L.labelBedMargin + plateHeight * cos(lean) }

    /// The highest point of the seated label: the top edge of the printed face, the face of the
    /// inset form or the face of the border of the raised form, `labelCrestMargin` under the crest.
    public var topZ: Double { faceTopZ + relief * sin(lean) }

    /// The width of the plate of the tails: one plate per tail and the pitch between them.
    public var tailsPlateWidth: Double { L.labelPlateWidth + L.labelPitch * Double(tails - 1) }

    /// The width of the text at its height scale (the font scale and any further scale for a tall
    /// glyph), from the font's tables: of its longer line for a wrapped text.
    public var naturalTextWidth: Double {
        (lines.map { LabelText.width($0, font: font, capHeight: characterHeight) }.max() ?? 0) * heightScale
    }

    /// Whether the text is on more than one line.
    public var isWrapped: Bool { lines.count > 1 }

    /// The width of the plate: the plate of the tails, or for a grown plate whose text is wider than
    /// that holds, the text at its height scale and the margin on each side, at most
    /// `labelPlateMaximum`. The text keeps its size; the plate grows symmetrically about the center
    /// of the tails. A text wider than the widest plate holds is narrowed along X only.
    public var plateWidth: Double {
        guard fit == .grown else { return tailsPlateWidth }
        return min(max(tailsPlateWidth, naturalTextWidth + 2 * textMarginForStyle), L.labelPlateMaximum)
    }

    /// The X of each tail from the plate center: the slot pitch apart, centered.
    public var tailOffsets: [Double] {
        (0..<tails).map { (Double($0) - Double(tails - 1) / 2) * L.labelPitch }
    }

    /// The least margin between the text and the plate edge: `textMargin`, or for the raised form
    /// the border and `borderGap` when that is more.
    public var textMarginForStyle: Double {
        style == .inset ? Self.textMargin : max(Self.textMargin, borderWidth + Self.borderGap)
    }

    /// The widest the text may be: the plate less the margin on each side, 12 mm on a 14 mm plate.
    public var textWidthLimit: Double { plateWidth - 2 * textMarginForStyle }

    /// The tallest the text may be: the face less the margin above and below.
    public var textHeightLimit: Double { plateHeight - 2 * textMarginForStyle }

    /// The rear curve from the crest to the bed.
    var curve: [ProfilePoint] { profile.curve(samples: Self.curveSamples) }

    /// The front plane `p . faceNormal = offset` and the center of the face on it. The plane is
    /// the back gap plus the thinnest plate out from the point of the curve that reaches farthest
    /// along the normal under the face of the inset form, so both forms share it.
    public var front: (offset: Double, center: ProfilePoint) {
        let n = faceNormal
        let centerZ = faceTopZ - plateHeight / 2 * cos(lean)
        let reach = curve
            .filter { $0.z >= L.labelBedMargin && $0.z <= profile.crestZ - L.labelCrestMargin }
            .map { $0.y * n.y + $0.z * n.z }
            .max() ?? 0
        let offset = reach + L.labelBackGap + L.labelPlateMinimum
        return (offset, ProfilePoint(y: (offset - centerZ * n.z) / n.y, z: centerZ))
    }

    /// Where the face meets the bottom of the plate, in YZ.
    public var faceBottom: ProfilePoint {
        let n = faceNormal, offset = front.offset, z = L.labelBedMargin
        return ProfilePoint(y: (offset - z * n.z) / n.y, z: z)
    }

    /// Places geometry built in the plate frame (x along X, y up the face, z out of the face, the
    /// face at z = 0, centered on the face) on the seated plate at x = 0.
    func onPlate(_ geometry: any Geometry3D) -> any Geometry3D {
        let c = front.center
        return geometry
            .rotated(x: Angle(degrees: 90 - L.labelLean))
            .translated(y: c.y, z: c.z)
    }

    // MARK: Pieces

    /// The base and the space the back gap keeps around it, in the YZ plane: in front of and under
    /// the rear curve, grown by the back gap.
    var envelope: any Geometry2D {
        let far = profile.padFront + 10
        let points = curve + [ProfilePoint(y: 0, z: -5), ProfilePoint(y: far, z: -5), ProfilePoint(y: far, z: profile.crestZ)]
        return Polygon(points.map { Vector2D($0.y, $0.z) })
            .offset(amount: L.labelBackGap, style: .round)
    }

    /// The outline of the face in the plate frame.
    public var plateOutline: any Geometry2D {
        Rectangle(x: plateWidth, y: plateHeight)
            .aligned(at: .center)
            .rounded(radius: L.labelCornerRadius)
    }

    /// Whether the label has any text to draw: a space gives a blank plate.
    public var hasText: Bool { LabelText.isVisible(text, font: font) }

    /// The text scale of the font, the same for every label of it, whatever its text: 1, or less
    /// when the capitals and digits A to Z and 0 to 9 together at the character height
    /// (`LabelText.capitalsHeight`), from the tail of a J or a Q below the baseline to the round top
    /// of an O, are taller than `textHeightLimit`, so every capital and digit of the font has the
    /// same cap height and any text of them fits the face.
    public var fontScale: Double {
        let capitals = LabelText.capitalsHeight(font: font, capHeight: characterHeight)
        return capitals > textHeightLimit ? textHeightLimit / capitals : 1
    }

    /// The cap height of the font on this face: the character height times the font scale.
    public var fontCapHeight: Double { characterHeight * fontScale }

    /// The uniform scale of the text: the font scale, or less for a glyph still taller than
    /// `textHeightLimit` at the font's cap height, such as j, g, $ or an accented capital, so the
    /// whole glyph stays inside the face, its margins and the raised border.
    public var heightScale: Double {
        if isWrapped {
            // One scale for every line: the lines' glyph boxes and the gaps fill at most the face
            let gaps = Self.lineGap * Double(lines.count - 1)
            let height = lines.map { LabelText.height($0, font: font, capHeight: 1) }.reduce(0, +)
            let cap = height * wrappedCapHeight + gaps > textHeightLimit + 1e-9 ? (textHeightLimit - gaps) / height : wrappedCapHeight
            return cap / characterHeight
        }
        let scale = fontScale
        let height = LabelText.height(text, font: font, capHeight: characterHeight)
        return height * scale > textHeightLimit + 1e-9 ? textHeightLimit / height : scale
    }

    /// The cap height of the lines of a wrapped text before a tall glyph scales them down: the
    /// height at which as many lines of the font's capitals and digits (`LabelText.capitalsHeight`)
    /// and the line gaps between them fill the face less its margins, at most the font's cap
    /// height. 5.36 mm in Orbitron inset, 5.07 mm raised, at the defaults.
    public var wrappedCapHeight: Double {
        let count = Double(max(lines.count, 2))
        let capitals = LabelText.capitalsHeight(font: font, capHeight: 1)
        return min(fontCapHeight, (textHeightLimit - Self.lineGap * (count - 1)) / (count * capitals))
    }

    /// The outline of the text in the plate frame: capitals the character height tall times the
    /// height scale, at most the text width limit wide (a single character is narrowed along X; a
    /// grown plate holds its text at its width). A wrapped text has its lines centered along X, one
    /// above the other `lineGap` apart by their glyph boxes, the block centered on the face.
    public var textOutline: any Geometry2D {
        let cap = characterHeight * heightScale
        guard isWrapped else {
            return LabelText.outline(text, font: font, capHeight: cap, maxWidth: textWidthLimit)
        }
        let heights = lines.map { LabelText.height($0, font: font, capHeight: cap) }
        let block = heights.reduce(0, +) + Self.lineGap * Double(lines.count - 1)
        // The center of each line: the top of the block less the lines and gaps above it and half its own height
        let centers = heights.indices.map { i in
            block / 2 - heights[..<i].reduce(0, +) - Self.lineGap * Double(i) - heights[i] / 2
        }
        let font = font, limit = textWidthLimit
        let placed: [any Geometry2D] = zip(lines, centers).map { line, y in
            LabelText.outline(line, font: font, capHeight: cap, maxWidth: limit).translated(y: y)
        }
        return Union {
            for line in placed { line }
        }
    }

    /// The plate and the tails with their bumps, without any text: the plate prism less the base and
    /// its back gap, except where the tails fill the grooves. The tails lie inside the prism, so one
    /// cut gives the curved back and the tails together.
    func plateAndTail() -> any Geometry3D {
        let width = Interval(-plateWidth, plateWidth)
        // Deeper than the plate is thick anywhere (4.5 mm at its bottom at the defaults); the
        // envelope and the bed cut take everything past the back
        let deep = 10.0
        return onPlate(plateOutline.extruded(height: deep).translated(z: -deep))
            .subtracting {
                LabelSlots.alongX(envelope, over: width)
                    .subtracting {
                        // Tails
                        for x in tailOffsets {
                            Polygon(LabelSlots.tailSection)
                                .extruded(height: profile.crestZ - L.labelLedgeZ)
                                .translated(x: x, z: L.labelLedgeZ)
                        }
                    }
                box(width, Interval(-100, 100), Interval(-100, L.labelBedMargin))
            }
            .adding {
                // Detent bumps
                for x in tailOffsets {
                    LabelSlots.bumps().translated(x: x)
                }
            }
    }

    /// The inset text cavities: the text cut `insetDepth` into the face, reaching `beyond` out of it.
    func cavity(beyond: Double = 0) -> any Geometry3D {
        onPlate(textOutline.extruded(height: insetDepth + beyond).translated(z: -insetDepth))
    }

    /// The body of the label, the first part: Inset, the plate and the tails less the text
    /// cavities; Raised, the plate and the tails with the text hull and the border. A blank label
    /// is the plate and the tails, with the border in the raised form.
    public func body() -> any Geometry3D {
        switch style {
        case .inset:
            guard hasText else { return plateAndTail() }
            // The cutter passes through the face, so the cut leaves no sliver in the face plane
            return plateAndTail()
                .subtracting { cavity(beyond: 1) }
        case .raised:
            // The border less the text: on the face shortened at its top edge, the corners of a
            // character 12 mm wide reach 0.16 mm into the rounded inner corners of the border
            let text = textOutline, visible = hasText
            let border = plateOutline.subtracting {
                plateOutline.offset(amount: -borderWidth, style: .round)
                if visible { text }
            }
            return plateAndTail()
                .adding {
                    // Text hull
                    if visible {
                        onPlate(text.convexHull().extruded(height: hullHeight))
                    }
                    // Border
                    onPlate(border.extruded(height: hullHeight + raisedHeight))
                }
        }
    }

    /// The text, the second part: Inset, the fill of the cavities, flush with the face; Raised,
    /// the text on the hull. Empty for a blank label.
    public func textPart() -> any Geometry3D {
        guard hasText else { return Empty() }
        switch style {
        case .inset:
            return cavity()
        case .raised:
            return onPlate(textOutline.extruded(height: raisedHeight).translated(z: hullHeight))
        }
    }

    /// The label in one material: Inset, the body with its cavities open; Raised, the body and the
    /// text fused.
    public func fused() -> any Geometry3D {
        switch style {
        case .inset:
            return body()
        case .raised:
            return Union {
                body()
                textPart()
            }
        }
    }

    // MARK: Placing

    /// How far the printed face, the plane that lies on the bed, stands out of the front plane.
    var printedFaceOffset: Double { relief }

    /// A label part laid face down for printing: the face normal turned to -Z, the printed face on
    /// the bed at z = 0, the face centered on the origin in X and Y, so the print covers the plate
    /// outline, `plateWidth` along X by `plateHeight` along Y. The slide axis is then
    /// 90 - lean degrees from the bed normal.
    public func printOrientation(_ geometry: any Geometry3D) -> any Geometry3D {
        let f = front
        let turn = (L.labelLean + 90) * .pi / 180
        let y = f.center.y * cos(turn) - f.center.z * sin(turn)
        return geometry
            .rotated(x: Angle(degrees: L.labelLean + 90))
            .translated(y: -y, z: f.offset + printedFaceOffset)
    }

    /// Where a point of the seated label at x = 0 lies once `printOrientation(_:)` has laid it down.
    public func printPoint(_ p: Vector3D) -> Vector3D {
        let f = front
        let turn = (L.labelLean + 90) * .pi / 180
        func turned(_ y: Double, _ z: Double) -> (y: Double, z: Double) {
            (y * cos(turn) - z * sin(turn), y * sin(turn) + z * cos(turn))
        }
        let c = turned(f.center.y, f.center.z), q = turned(p.y, p.z)
        return Vector3D(p.x, q.y - c.y, q.z + f.offset + printedFaceOffset)
    }

    /// A label part seated with its plate centered at `x` of half A: a plate of one tail in the slot
    /// at `x`, of three tails in the three slots of a spine with `x` the middle one, of two tails in
    /// two neighbor slots with `x` halfway between them.
    public func seated(_ geometry: any Geometry3D, at x: Double) -> any Geometry3D {
        geometry.translated(x: x)
    }
}
