import Foundation
import Cadova

/// The full-width jaw: a stiff backbone (the bar with one tab per working arm of a half) and a TPU
/// face with a grid of grooves. Both halves use the same jaw.
///
/// Built in the jaw-local frame: X along the width from 0 to `width`, the clamping face plane at
/// y = 0 with the jaw behind it toward negative Y (the face layer in `[-faceLayer, 0]`, the
/// backbone in `[-insertThickness, -faceLayer]`), and Z from the tab end (z = 0) up. The bar runs
/// from `jawBottomZ - tabBottomZ` to `jawTopZ - tabBottomZ`, so installed with its tab end at
/// `tabBottomZ` its lower edge floats the Z clearance above the arms.
///
/// `installed(_:for:)` places the jaw for a half. For half B it is a translation only (its back
/// faces negative Y in the base too). For half A the jaw is turned 180 degrees about Z, so its
/// local X runs from the right edge of the base to the left. The gap pattern is symmetric under
/// that turn, so the tabs land on half A's arms as they do on half B's.
public struct JawDesign: Sendable {
    public let layout: SprueHolderLayout

    public init(_ input: SprueHolderInput) {
        self.init(layout: SprueHolderLayout(input.validated()))
    }

    /// A jaw over a layout used as given, without validation. The test pieces use it.
    init(layout: SprueHolderLayout) {
        self.layout = layout
    }

    var input: SprueHolderInput { layout.input }

    // MARK: Dimensions

    /// The bar's Z range, measured from the tab end.
    public var barZ: Interval {
        Interval(layout.jawBottomZ - layout.tabBottomZ, layout.jawTopZ - layout.tabBottomZ)
    }

    /// The top corner radius, no larger than the bar height or half the width.
    var cornerRadius: Double { min(input.jawCornerRadius, barZ.length, input.width / 2) }

    /// The Y range of a tab: flush with the back face and `tabThickness` toward the face, so
    /// printed on its back the tabs lie on the bed.
    var tabY: Interval {
        Interval(-input.insertThickness, -input.insertThickness + input.tabThickness)
    }

    /// The groove depth, held to `SprueHolderInput.maximumGrooveDepth`, so the face layer keeps at
    /// least one printed line behind the groove root.
    public var grooveDepth: Double { min(input.grooveDepth, input.maximumGrooveDepth) }

    /// The X centers of the vertical grooves: spread over the full width with half a pitch at each
    /// edge. The count is held so the pitch is at least twice the groove width plus 1 mm, as
    /// `SprueHolderInput.validated()` holds it.
    public var verticalGrooveX: [Double] {
        let n = min(input.verticalGrooves, Int(input.width / (2 * input.grooveWidth + 1) + 1e-9))
        guard n > 0 else { return [] }
        let pitch = input.width / Double(n)
        return (0..<n).map { (Double($0) + 0.5) * pitch }
    }

    /// The Z centers of the horizontal grooves: spread evenly over the bar height, a pitch from the
    /// bar bottom and the bar top. The count is held so neighbor grooves, and the bar edges, leave
    /// at least one groove width between them.
    public var horizontalGrooveZ: [Double] {
        let n = min(input.horizontalGrooves, max(0, Int(barZ.length / (2 * input.grooveWidth)) - 1))
        guard n > 0 else { return [] }
        let pitch = barZ.length / Double(n + 1)
        return (0..<n).map { barZ.lower + Double($0 + 1) * pitch }
    }

    /// The tab X centers in the jaw-local frame, left to right: the centers of half B's working
    /// arms, since half B's jaw is placed without turning. Turned 180 degrees for half A, they land
    /// on half A's arm centers (`width - x`), because the layout is symmetric under the turn.
    public var tabCenters: [Double] {
        layout.workingSlots(of: .b).map { layout.slots[$0].center }
    }

    // MARK: Retention

    // The features sit on the two X edges of each tab, in the plane of the plate, and span the
    // tab's full thickness in Y. They never cover the tab's front or back face, so the jaw printed
    // on its back lies flat and the features print as plain vertical walls.

    /// The length of a crush rib along Z.
    public static let ribLength = 0.8

    /// How much larger the dimple radius is than the bump radius.
    public static let dimpleClearance = 0.05

    /// The least arm material left below a dimple, down to the arm bottom.
    public static let dimpleFloor = 0.6

    /// The tab length, from the tab end to the bar.
    public var tabLength: Double { barZ.lower }

    /// The Z range of the crush ribs: `ribLength` long, centered a third of the tab length above
    /// the tab end, so they lie in the lower two thirds of the tab.
    public var ribZ: Interval { Interval(center: tabLength / 3, length: Self.ribLength) }

    /// How much the tab with both ribs is wider than its slot: the ribs' total height less the
    /// slot clearance.
    public var ribInterference: Double { 2 * input.retentionDepth - input.slotClearance }

    /// The radius of the half-round detent bump.
    public var bumpRadius: Double { 2 * input.retentionDepth }

    /// The radius of the dimple in the slot side wall, around the same center as the bump.
    public var dimpleRadius: Double { bumpRadius + Self.dimpleClearance }

    /// How far inside the tab edge the bump center lies, so the bump stands the retention depth
    /// proud of the edge.
    public var bumpInset: Double { bumpRadius - input.retentionDepth }

    /// The bump center's Z above the tab end: as near the tab end as it can be while the bump's
    /// circle stays above the tab end and the dimple leaves `dimpleFloor` of arm below it.
    public var bumpCenterZ: Double {
        max(bumpRadius, Self.dimpleFloor + dimpleRadius - layout.tabBottomZ)
    }

    /// The bump centers in the jaw-local (x, z) plane, two per tab (left edge, then right edge),
    /// left to right.
    public var bumpCenters: [Vector2D] {
        tabCenters.flatMap { c in
            [Vector2D(c - input.tabWidth / 2 + bumpInset, bumpCenterZ),
             Vector2D(c + input.tabWidth / 2 - bumpInset, bumpCenterZ)]
        }
    }

    /// The retention features of the selected mode, outside the tab edges: a crush rib on each X
    /// edge of each tab (friction), or a half-round bump on each X edge near the tab end (detent).
    public func retentionFeatures() -> any Geometry3D {
        let d = input.retentionDepth, w = input.tabWidth
        return Union {
            switch input.retention {
            case .friction:
                for c in tabCenters {
                    box(Interval(c - w / 2 - d, c - w / 2), tabY, ribZ)
                    box(Interval(c + w / 2, c + w / 2 + d), tabY, ribZ)
                }
            case .detent:
                for (n, center) in bumpCenters.enumerated() {
                    let outward = n % 2 == 0 ? -1.0 : 1.0
                    let edge = center.x + outward * bumpInset
                    // 2D shapes are held at a fixed precision, so the chord is drawn a little
                    // inside the tab and then cut exactly at the edge, where the bump meets the tab
                    extrudedXZ(
                        Polygon(Self.bump(center: center, radius: bumpRadius, height: d, overlap: Self.bumpOverlap, outward: outward)),
                        y: tabY
                    )
                    .intersecting {
                        box(outward > 0 ? Interval(edge, edge + bumpRadius) : Interval(edge - bumpRadius, edge),
                            tabY, Interval(center: center.y, length: 2 * bumpRadius))
                    }
                }
            }
        }
    }

    /// How far the bump's drawn chord lies inside the tab before it is cut at the edge.
    static let bumpOverlap = 0.01

    /// The part of a circle beyond a chord, as (x, z) points: the circle of `radius` at `center`,
    /// cut by a chord `height + overlap` in from its edge along `outward` (1 or -1 in X). The arc
    /// has a vertex exactly at the apex and at the two points `height` in from the edge, so cut
    /// there the bump keeps the true chord.
    static func bump(center: Vector2D, radius r: Double, height h: Double, overlap: Double, outward: Double, samples: Int = 24) -> [Vector2D] {
        let point = { (a: Double) in Vector2D(center.x + outward * r * cos(a), center.y + r * sin(a)) }
        let inner = Foundation.acos((r - h - overlap) / r), edge = Foundation.acos((r - h) / r)
        let chordX = center.x + outward * (r - h - overlap)
        let arc = (0...samples).map { n in point(-edge + 2 * edge * Double(n) / Double(samples)) }
        return [Vector2D(chordX, center.y - r * Foundation.sin(inner))] + arc + [Vector2D(chordX, center.y + r * Foundation.sin(inner))]
    }

    // MARK: Geometry

    /// The bar's outline seen from the front, in the (x, z) plane: `width` by `height` from the
    /// origin, with the two top corners rounded.
    static func frontOutline(width: Double, height: Double, cornerRadius: Double) -> any Geometry2D {
        let outline = Rectangle(x: width, y: height)
        guard cornerRadius > 0 else { return outline }
        return outline.cuttingEdgeProfile(.fillet(radius: cornerRadius), on: .top)
    }

    /// The front outline of the bar extruded along Y over `y`, which lies at or below 0.
    func bar(y: Interval) -> any Geometry3D {
        extrudedXZ(
            Self.frontOutline(width: input.width, height: barZ.length, cornerRadius: cornerRadius)
                .translated(y: barZ.lower),
            y: y
        )
    }

    /// The stiff part: the bar behind the face layer, one tab per working arm of the half, from the
    /// tab end up to the bar, and the retention features on the tab edges.
    public func backbone() -> any Geometry3D {
        plainBackbone().adding { retentionFeatures() }
    }

    /// The backbone without the retention features: the bar and the plain tabs.
    func plainBackbone() -> any Geometry3D {
        bar(y: Interval(-input.insertThickness, -input.faceLayer))
            .adding {
                // Tabs
                for x in tabCenters {
                    box(Interval(center: x, length: input.tabWidth), tabY, Interval(0, barZ.lower))
                }
            }
    }

    /// The TPU layer on the clamping side, over the full width and the full bar height, with the
    /// grid of vertical and horizontal grooves cut into it from the face plane.
    public func face() -> any Geometry3D {
        let depth = Interval(-grooveDepth, 0)
        let w = input.grooveWidth
        return bar(y: Interval(-input.faceLayer, 0))
            .subtracting {
                // Vertical grooves, running along Z
                for x in verticalGrooveX {
                    box(Interval(center: x, length: w), depth, barZ)
                }
                // Horizontal grooves, running along X
                for z in horizontalGrooveZ {
                    box(Interval(0, input.width), depth, Interval(center: z, length: w))
                }
            }
    }

    // MARK: Placement

    /// Lies a jaw-local geometry on its back with the clamping face up: the back plane is on the
    /// bed (z = 0) and the face plane at z = `insertThickness`. The jaw's height runs along -Y.
    public func printOrientation(_ geometry: any Geometry3D) -> any Geometry3D {
        geometry
            .rotated(x: 90°)
            .translated(z: input.insertThickness)
    }

    /// Places a jaw-local geometry in the base for `half`: the tab end at `tabBottomZ` and the face
    /// plane at `faceY(of:)`. For half A the jaw is turned 180 degrees about Z.
    public func installed(_ geometry: any Geometry3D, for half: Half) -> any Geometry3D {
        switch half {
        case .b:
            geometry
                .translated(y: layout.faceY(of: .b), z: layout.tabBottomZ)
        case .a:
            geometry
                .rotated(z: 180°)
                .translated(x: input.width, y: layout.faceY(of: .a), z: layout.tabBottomZ)
        }
    }
}

/// A shape drawn in the (x, z) plane (its 2D y is Z) extruded along Y over `y`.
func extrudedXZ(_ shape: any Geometry2D, y: Interval) -> any Geometry3D {
    shape
        .extruded(height: y.length)
        // The shape's y becomes Z, and the extrusion runs from y = 0 toward negative Y
        .rotated(x: 90°)
        .translated(y: y.upper)
}
