import Foundation
import Cadova

/// The full-width jaw: a stiff backbone (the bar with one tab per working arm of a half) and a TPU
/// face with raised pads, between grooves or round (`PadStyle`). Both halves use the same jaw.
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

    /// The tab length, from the tab end to the bar.
    public var tabLength: Double { barZ.lower }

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

    /// The stiff part: the bar behind the face layer and one tab per working arm of the half, from
    /// the tab end up to the bar. A tab is a plain rectangular block with nothing on its faces or
    /// edges: it slides into its slot with the slot clearance, and the squeeze, which acts along Y
    /// across the tab, keeps it seated.
    public func backbone() -> any Geometry3D {
        bar(y: Interval(-input.insertThickness, -input.faceLayer))
            .adding {
                // Tabs
                for x in tabCenters {
                    box(Interval(center: x, length: input.tabWidth), tabY, Interval(0, barZ.lower))
                }
            }
    }

    /// The TPU layer on the clamping side, over the full width and the full bar height: a base
    /// layer of the face layer less the groove depth, and on it the raised pads, as high as the
    /// groove depth. For Square and Rounded there is one pad per pad cell, so the grooves are the
    /// spaces between the pads: each pad is its cell (Square) or the capsule in its cell (Rounded).
    /// For Circular the pads are circles of the pad diameter at `padCircleCenters`, the groove
    /// width apart. Every pad is cut to the rounded bar outline and tapered by the pad slope
    /// (`pad(base:)`).
    ///
    /// Square pads with vertical walls are exactly the blocks left between the grooves, so that
    /// face is built by cutting the grooves into the layer (`groovedFace()`): the same solid as
    /// `padFace()`, without the extra mesh vertices where the pad walls would meet the sides of
    /// the base layer.
    public func face() -> any Geometry3D {
        input.padStyle == .square && padInset == 0 ? groovedFace() : padFace()
    }

    /// The face layer with the grid of vertical and horizontal grooves cut into it from the face
    /// plane.
    func groovedFace() -> any Geometry3D {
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

    /// The base layer with the pads of the pad style and slope on it.
    func padFace() -> any Geometry3D {
        let outline = Self.frontOutline(width: input.width, height: barZ.length, cornerRadius: cornerRadius)
            .translated(y: barZ.lower)
        return extrudedXZ(outline, y: Interval(-input.faceLayer, -grooveDepth))
            .adding {
                for base in padOutlines() {
                    pad(base: base.intersecting { outline })
                }
            }
    }

    // MARK: Pads

    /// The rectangle of one pad in the (x, z) plane of the face, between two grooves or a groove
    /// and the edge of the bar.
    public struct PadCell: Sendable, Equatable, CustomStringConvertible {
        public let x: Interval
        public let z: Interval

        public var description: String { "x \(x.lower)...\(x.upper), z \(z.lower)...\(z.upper)" }
    }

    /// The pad cells: the rectangles between the vertical and the horizontal grooves and the bar
    /// edges, column by column from the left and from the bottom up in each column.
    public var padCells: [PadCell] {
        let half = input.grooveWidth / 2
        func spans(_ centers: [Double], _ range: Interval) -> [Interval] {
            let edges = [range.lower] + centers.flatMap { [$0 - half, $0 + half] } + [range.upper]
            return stride(from: 0, to: edges.count, by: 2).map { Interval(edges[$0], edges[$0 + 1]) }
        }
        let zs = spans(horizontalGrooveZ, barZ)
        return spans(verticalGrooveX, Interval(0, input.width)).flatMap { x in zs.map { PadCell(x: x, z: $0) } }
    }

    /// The smallest dimension of any pad, across or up the face: of the smallest pad cell, or the
    /// pad diameter for Circular.
    public var smallestPadDimension: Double {
        if input.padStyle == .circular { return input.padDiameter }
        return padCells.map { min($0.x.length, $0.z.length) }.min() ?? 0
    }

    /// The placement of the circular pads on the face of the bar, from its lower left corner, with
    /// the groove width as the spacing.
    public var padLayout: PadLayout {
        PadLayout(faceWidth: input.width, faceHeight: barZ.length, diameter: input.padDiameter,
                  spacing: input.grooveWidth, arrangement: input.padArrangement)
    }

    /// The centers of the circular pads in the (x, z) plane of the face.
    public var padCircleCenters: [Vector2D] {
        padLayout.centers.map { Vector2D($0.x, $0.y + barZ.lower) }
    }

    /// The base outlines of the pads of the pad style in the (x, z) plane of the face.
    func padOutlines() -> [any Geometry2D] {
        guard input.padStyle == .circular else { return padCells.map(padOutline) }
        return padCircleCenters.map { Circle(diameter: input.padDiameter).translated(x: $0.x, y: $0.y) }
    }

    /// How far the top outline of each pad is inset from its base outline.
    public var padInset: Double { input.padSlope.inset(depth: grooveDepth) }

    /// The steepest pad slope, no steeper than `slope`, that leaves at least
    /// `SprueHolderLimits.minimumPadTop` on top of the smallest pad. 0 degrees always does.
    func steepestSlope(upTo slope: PadSlope) -> PadSlope {
        let smallest = smallestPadDimension
        return PadSlope.allCases
            .filter { $0.degrees <= slope.degrees }
            .last { $0 == .degrees0 || smallest - 2 * $0.inset(depth: grooveDepth) >= SprueHolderLimits.minimumPadTop - 1e-9 }
            ?? .degrees0
    }

    /// The base outline of the pad of a cell for Square or Rounded, in the (x, z) plane of the face.
    func padOutline(_ cell: PadCell) -> any Geometry2D {
        let w = cell.x.length, h = cell.z.length
        switch input.padStyle {
        case .square:
            return Rectangle(x: w, y: h).translated(x: cell.x.lower, y: cell.z.lower)
        case .rounded, .circular:
            // A capsule with round ends of half the smallest dimension; a square cell gives a circle
            let shape: any Geometry2D = abs(w - h) < 1e-9 ? Circle(diameter: min(w, h)) : Stadium(x: w, y: h)
            return shape.translated(x: cell.x.center, y: cell.z.center)
        }
    }

    /// One pad from its base outline in the (x, z) plane: from the top of the base layer
    /// (y = -grooveDepth) to the face plane (y = 0), with its top outline the base outline inset by
    /// `padInset`. The outlines are convex, so the hull of the two is the exact frustum, with each
    /// wall leaning in by the pad slope. With no slope the walls are vertical.
    func pad(base: any Geometry2D) -> any Geometry3D {
        let inset = padInset
        let solid: any Geometry3D = inset > 0
            ? base.offset(amount: -inset, style: .miter).lofted(transition: .convexHull, height: grooveDepth) { base }
            : base.extruded(height: grooveDepth)
        // The section at z = 0, the top, goes to y = 0, and z = grooveDepth to y = -grooveDepth
        return solid.rotated(x: 90°)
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
