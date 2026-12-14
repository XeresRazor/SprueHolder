import Foundation
import Cadova

/// One label: a plate with the text on its face, a curved back that follows the rear curve and a
/// dovetail tail with a detent bump on each flank, for one character or a short text.
///
/// The label is built in its seated frame: half A's frame with the label in a slot at x = 0 (the
/// back of the spine at y = 0, y into the base, the bed at z = 0). Its face leans `lean` degrees
/// from vertical, from `labelBedMargin` above the bed to `labelCrestMargin` under the crest, and the
/// front plane sits so the thinnest plate is `labelPlateMinimum`. The back is the rear curve offset
/// outward by the back gap. The tail is the dovetail of `LabelSlots`, standing on the ledge and
/// filling the groove up to where the back reaches the tip plane. `printOrientation(_:)` lays a
/// label part face down on the bed.
///
/// Two text styles: Inset, the text cut `insetDepth` into the face, whose second part fills the
/// cavities exactly; Raised, the text standing `raisedHeight` on a text hull `hullHeight` high,
/// inside a border `borderWidth` wide as tall as both, whose second part is the text alone.
public struct LabelDesign: Sendable {
    public enum TextStyle: Sendable {
        case inset, raised
    }

    public let profile: RearProfile
    public let text: String
    public let style: TextStyle
    public var insetDepth = 0.8
    public var raisedHeight = 0.6
    public var hullHeight = 0.4
    public var borderWidth = 0.8

    typealias L = SprueHolderLimits

    /// A label for the rear curve and crest of `layout`.
    public init(layout: SprueHolderLayout, text: String, style: TextStyle = .inset) {
        self.init(profile: RearProfile(layout), text: text, style: style)
    }

    public init(profile: RearProfile, text: String, style: TextStyle = .inset) {
        self.profile = profile
        self.text = text
        self.style = style
    }

    /// The samples of the rear curve the back follows. The base core uses the 32 chords of
    /// `RearProfile.curve()`; these include its points, so the back stays outside the core.
    public static let curveSamples = 96

    // MARK: The plate frame

    var lean: Double { L.labelLean * .pi / 180 }
    /// The outward normal of the face in the YZ plane, toward a user behind the holder.
    var faceNormal: ProfilePoint { ProfilePoint(y: -cos(lean), z: sin(lean)) }

    /// The height of the face: the length that fits between the bed margin and the crest margin
    /// at the lean, `(crest - 0.5) / cos(lean)` at the default margins.
    public var plateHeight: Double {
        (profile.crestZ - L.labelCrestMargin - L.labelBedMargin) / cos(lean)
    }

    /// The top edge of the face above the bed.
    public var faceTopZ: Double { profile.crestZ - L.labelCrestMargin }

    /// The rear curve from the crest to the bed.
    var curve: [ProfilePoint] { profile.curve(samples: Self.curveSamples) }

    /// The front plane `p . faceNormal = offset` and the center of the face on it. The plane is
    /// the back gap plus the thinnest plate out from the point of the curve that reaches farthest
    /// along the normal under the face.
    public var front: (offset: Double, center: ProfilePoint) {
        let n = faceNormal
        let centerZ = faceTopZ - plateHeight / 2 * cos(lean)
        let reach = curve
            .filter { $0.z >= L.labelBedMargin && $0.z <= faceTopZ }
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
        Rectangle(x: L.labelPlateWidth, y: plateHeight)
            .aligned(at: .center)
            .rounded(radius: L.labelCornerRadius)
    }

    /// The outline of the text in the plate frame.
    public var textOutline: any Geometry2D {
        LabelText.outline(text)
    }

    /// The plate and the tail with its bumps, without any text: the plate prism less the base and
    /// its back gap, except where the tail fills the groove. The tail lies inside the prism, so one
    /// cut gives the curved back and the tail together.
    func plateAndTail() -> any Geometry3D {
        let width = Interval(-L.labelPlateWidth, L.labelPlateWidth)
        // Deeper than the plate is thick anywhere (4.5 mm at its bottom at the defaults); the
        // envelope and the bed cut take everything past the back
        let deep = 10.0
        return onPlate(plateOutline.extruded(height: deep).translated(z: -deep))
            .subtracting {
                LabelSlots.alongX(envelope, over: width)
                    .subtracting {
                        // Tail
                        Polygon(LabelSlots.tailSection)
                            .extruded(height: profile.crestZ - L.labelLedgeZ)
                            .translated(z: L.labelLedgeZ)
                    }
                box(width, Interval(-100, 100), Interval(-100, L.labelBedMargin))
            }
            .adding {
                // Detent bumps
                LabelSlots.bumps()
            }
    }

    /// The inset text cavities: the text cut `insetDepth` into the face, reaching `beyond` out of it.
    func cavity(beyond: Double = 0) -> any Geometry3D {
        onPlate(textOutline.extruded(height: insetDepth + beyond).translated(z: -insetDepth))
    }

    /// The body of the label, the first part: Inset, the plate and the tail less the text
    /// cavities; Raised, the plate and the tail with the text hull and the border.
    public func body() -> any Geometry3D {
        switch style {
        case .inset:
            // The cutter passes through the face, so the cut leaves no sliver in the face plane
            return plateAndTail()
                .subtracting { cavity(beyond: 1) }
        case .raised:
            let border = plateOutline.subtracting { plateOutline.offset(amount: -borderWidth, style: .round) }
            return plateAndTail()
                .adding {
                    // Text hull
                    onPlate(textOutline.convexHull().extruded(height: hullHeight))
                    // Border
                    onPlate(border.extruded(height: hullHeight + raisedHeight))
                }
        }
    }

    /// The text, the second part: Inset, the fill of the cavities, flush with the face; Raised,
    /// the text on the hull.
    public func textPart() -> any Geometry3D {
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
    var printedFaceOffset: Double {
        style == .inset ? 0 : hullHeight + raisedHeight
    }

    /// A label part laid face down for printing: the face normal turned to -Z, the printed face on
    /// the bed at z = 0, the face centered on the origin in X and Y, so the print covers the plate
    /// outline, `labelPlateWidth` along X by `plateHeight` along Y. The slide axis is then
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

    /// A label part seated in the slot centered at `x` of half A.
    public func seated(_ geometry: any Geometry3D, at x: Double) -> any Geometry3D {
        geometry.translated(x: x)
    }
}
