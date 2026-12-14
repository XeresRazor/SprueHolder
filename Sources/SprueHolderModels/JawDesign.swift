import Foundation
import Cadova

/// The full-width jaw: a stiff backbone (the bar with one tab per working arm of a half) and a TPU
/// face with raised pads, rectangles or circles (`PadStyle`) in rows (`PadLayout`), with grooves
/// between them. The rows are counted from the top, the row farthest from the tabs: the top row
/// stands the pad height above the base layer and each lower row is the pad height step lower
/// (`rowHeight(_:)`). The back face of the bar carries the jaw code of the pad settings
/// (`JawCode`, `codeRecess()`). Both halves use the same jaw.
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

    /// The height of the top row of pads above the base layer, held to
    /// `SprueHolderInput.maximumPadHeight`, so the face layer keeps at least one printed line under
    /// it. The base layer is the face layer less this height, and the top row reaches the face
    /// plane.
    public var padHeight: Double { min(input.padHeight, input.maximumPadHeight) }

    /// The height above the base layer of the pads of row `row`, counted from the top: row 0 is the
    /// row farthest from the tabs, the one with the largest jaw-local Z. Each row is the pad height
    /// step lower than the row above it, down to `SprueHolderLimits.minimumRowHeight` (or the top
    /// row's height when that is lower), so `max(floor, padHeight - row * step)` with
    /// `floor = min(padHeight, 0.4)`. The clamping pressure is highest at the bottom of the jaws and
    /// tips their tops outward; the lower pads near the tabs counter it. The top row is exactly the
    /// pad height; the lower rows are rounded to 1e-9 mm.
    public func rowHeight(_ row: Int) -> Double {
        guard row > 0 else { return padHeight }
        let floor = min(padHeight, SprueHolderLimits.minimumRowHeight)
        let stepped = ((padHeight - Double(row) * input.padHeightStep) * 1e9).rounded() / 1e9
        return max(floor, stepped)
    }

    /// The jaw-local Z of the middle of each row of pads, from the top down: element `i` is row `i`
    /// of `rowHeight(_:)`. The rows of the Square and Rounded cells, or of the circle centers for
    /// Circular (each staggered row of the diamond counts as a row).
    public var rowCenterZ: [Double] {
        let zs = input.padStyle == .circular ? padCircleCenters.map(\.y) : padCells.map(\.z.center)
        var rows: [Double] = []
        for z in zs.sorted(by: >) where rows.last.map({ abs($0 - z) > 1e-6 }) ?? true {
            rows.append(z)
        }
        return rows
    }

    /// The pad height of each row of the face, from the top down.
    public var rowHeights: [Double] { rowCenterZ.indices.map(rowHeight) }

    /// The jaw-local Z range of the pads of each row, from the top down: the pad length for Square
    /// and Rounded, the pad diameter for Circular, about the middle of the row.
    public var rowZ: [Interval] {
        let length = input.padStyle == .circular ? input.padDiameter : input.padLength
        return rowCenterZ.map { Interval(center: $0, length: length) }
    }

    /// The row, counted from the top, of a pad whose middle is at jaw-local `z`.
    public func row(atZ z: Double) -> Int? {
        rowCenterZ.firstIndex { abs($0 - z) <= 1e-6 }
    }

    /// Whether every row of pads has the same height: with no pad height step, with one row, or
    /// with a top row at or below the lowest row height.
    public var hasEqualRowHeights: Bool {
        let heights = rowHeights
        return heights.allSatisfy { abs($0 - (heights.first ?? 0)) < 1e-12 }
    }

    /// The X centers of the vertical grooves of the Square and Rounded pads: the middles of the
    /// gaps between neighbour pad columns, each a groove width wide. None for Circular.
    public var verticalGrooveX: [Double] {
        guard input.padStyle != .circular else { return [] }
        let xs = Array(Set(padCells.map(\.x.lower))).sorted()
        return zip(xs, xs.dropFirst()).map { ($0 + input.padWidth + $1) / 2 }
    }

    /// The Z centers of the horizontal grooves of the Square and Rounded pads: the middles of the
    /// gaps between neighbour pad rows, each a groove width wide. None for Circular.
    public var horizontalGrooveZ: [Double] {
        guard input.padStyle != .circular else { return [] }
        let zs = Array(Set(padCells.map(\.z.lower))).sorted()
        return zip(zs, zs.dropFirst()).map { ($0 + input.padLength + $1) / 2 }
    }

    /// The X and Z range of the block of Square or Rounded pads, from the outer edges of the outer
    /// pads. The face outside it, the margins, is the base layer, like the grooves.
    public var padBlock: (x: Interval, z: Interval)? {
        guard let first = padCells.first, let last = padCells.last else { return nil }
        return (Interval(first.x.lower, last.x.upper), Interval(first.z.lower, last.z.upper))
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
    /// across the tab, keeps it seated. With `engraved` the jaw code is cut into the back face of
    /// the bar (`codeRecess()`); by default it is when the Jaw code setting (`input.jawCode`) is on.
    public func backbone(engraved: Bool? = nil) -> any Geometry3D {
        let backbone = bar(y: Interval(-input.insertThickness, -input.faceLayer))
            .adding {
                // Tabs
                for x in tabCenters {
                    box(Interval(center: x, length: input.tabWidth), tabY, Interval(0, barZ.lower))
                }
            }
        guard engraved ?? input.jawCode, codeDepth > 0 else { return backbone }
        return backbone.subtracting { codeRecess() }
    }

    // MARK: Code

    /// The code engraved on the back face (`JawCode.text(for:)`).
    public var code: String { JawCode.text(for: input) }

    /// How deep the code is engraved into the back face: `JawCode.depth`, leaving at least
    /// `JawCode.backboneLeft` of the backbone.
    public var codeDepth: Double { JawCode.depth(backboneThickness: layout.backboneThickness) }

    /// A text in the Orbitron font of `JawCode.weight` at the letter height as its font size,
    /// centered on the origin.
    static func codeOutline(_ text: String) -> any Geometry2D {
        TestPieceDesign.labelOutline(text, weight: JawCode.weight, size: JawCode.letterHeight)
    }

    /// The code where it lies on the back face, in the (x, z) plane of the jaw (its 2D y is Z):
    /// centered on the bar and scaled so its capitals and digits are the letter height that
    /// `JawCode.layout` gives. Empty when the code does not fit. Seen from behind, from negative
    /// Y, X runs to the right and Z up, so the 2D text reads as drawn (`extrudedXZ` maps the 2D x
    /// to X and y to Z, and the side facing negative Y is the 2D top).
    public func codeOutline() -> any Geometry2D {
        let text = code
        let width = input.width, height = barZ.length, radius = cornerRadius
        let center = Vector2D(input.width / 2, barZ.center)
        return Self.codeOutline(text).measuringBounds { outline, box -> any Geometry2D in
            guard box.size.y > 0,
                  let fit = JawCode.layout(text: text, barWidth: width, barHeight: height, cornerRadius: radius,
                                           aspect: box.size.x / box.size.y)
            else { return Empty<D2>() }
            return outline
                .translated(-box.center)
                .scaled(fit.size / box.size.y)
                .translated(center)
        }
    }

    /// The solid cut from the back of the bar for the code: its outline (`codeOutline()`) from a
    /// little behind the back face to `codeDepth` into the backbone.
    public func codeRecess() -> any Geometry3D {
        extrudedXZ(codeOutline(), y: Interval(-input.insertThickness - 0.1, -input.insertThickness + codeDepth))
    }

    /// The TPU layer on the clamping side, over the full width and the full bar height: a base
    /// layer of the face layer less the pad height (the top row's), and on it the raised pads,
    /// each as high as its row (`rowHeight(_:)`): the top row reaches the face plane and the lower
    /// rows stop short of it. For Square and Rounded there is one pad per pad cell (`padCells`), so
    /// the grooves are the spaces between the pads: each pad is its cell (Square) or the capsule in
    /// its cell (Rounded). For Circular the pads are circles of the pad diameter at
    /// `padCircleCenters`, the groove width apart. Every pad is cut to the rounded bar outline and
    /// tapered by the pad slope (`pad(base:height:)`).
    ///
    /// Square pads with vertical walls, all of one height, are exactly the blocks left between the
    /// grooves and inside the margins, so that face is built by cutting the grooves and the margins
    /// into the layer (`groovedFace()`): the same solid as `padFace()`, without the extra mesh
    /// vertices where the pad walls would meet the sides of the base layer.
    public func face() -> any Geometry3D {
        input.padStyle == .square && padInset == 0 && droppedPadCount == 0 && hasEqualRowHeights
            ? groovedFace() : padFace()
    }

    /// The face layer with the grid of vertical and horizontal grooves, and the margins around the
    /// block of pads, cut into it from the face plane as deep as the pad height. Only for pads of
    /// one height.
    func groovedFace() -> any Geometry3D {
        let depth = Interval(-padHeight, 0)
        let w = input.grooveWidth
        let block = padBlock ?? (Interval(input.width / 2, input.width / 2), Interval(barZ.center, barZ.center))
        let full = (x: Interval(-1, input.width + 1), z: Interval(barZ.lower - 1, barZ.upper + 1))
        // The margins: the strips of face outside the block, where it does not reach the edges
        let margins = [
            (Interval(full.x.lower, block.x.lower), full.z), (Interval(block.x.upper, full.x.upper), full.z),
            (full.x, Interval(full.z.lower, block.z.lower)), (full.x, Interval(block.z.upper, full.z.upper)),
        ].filter {
            min($0.0.upper, input.width) - max($0.0.lower, 0) > 1e-9 && min($0.1.upper, barZ.upper) - max($0.1.lower, barZ.lower) > 1e-9
        }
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
                for (x, z) in margins {
                    box(x, depth, z)
                }
            }
    }

    /// The base layer with the pads of the pad style, slope and row heights on it.
    func padFace() -> any Geometry3D {
        let outline = Self.frontOutline(width: input.width, height: barZ.length, cornerRadius: cornerRadius)
            .translated(y: barZ.lower)
        return extrudedXZ(outline, y: Interval(-input.faceLayer, -padHeight))
            .adding {
                // Only the pads that reach into a rounded top corner need cutting to the outline
                for pad in keptPads {
                    self.pad(base: isInsideCorners(pad.bounds) ? pad.shape : pad.shape.intersecting { outline },
                             height: pad.height)
                }
            }
    }

    // MARK: Pads

    /// The rectangle of one Square or Rounded pad in the (x, z) plane of the face.
    public typealias PadCell = SprueHolderModels.PadCell

    /// The pad cells of the Square and Rounded styles: the pad rows of pads of the pad length, the
    /// groove width apart, in the pad columns, which fill the full width with pads of the derived
    /// pad width (`SprueHolderInput.padWidth`), the rows centered on the bar
    /// (`PadLayout.rectangles(...)`). Column by column from the left and from
    /// the bottom up in each column, so the last cell of a column is in the top row, row 0 of
    /// `rowHeight(_:)`.
    public var padCells: [PadCell] {
        PadLayout.rectangles(faceWidth: input.width, faceHeight: barZ.length, columns: input.padColumns,
                             padLength: input.padLength, spacing: input.grooveWidth, rows: input.padRows)
            .map { PadCell(x: $0.x, z: Interval($0.z.lower + barZ.lower, $0.z.upper + barZ.lower)) }
    }

    /// The smallest dimension of any pad, across or up the face: of the smallest pad cell, or the
    /// pad diameter for Circular.
    public var smallestPadDimension: Double {
        if input.padStyle == .circular { return input.padDiameter }
        return padCells.map { min($0.x.length, $0.z.length) }.min() ?? 0
    }

    /// The placement of the circular pads on the face of the bar, from its lower left corner, with
    /// the groove width as the spacing and at most the pad rows.
    public var padLayout: PadLayout {
        PadLayout(faceWidth: input.width, faceHeight: barZ.length, diameter: input.padDiameter,
                  spacing: input.grooveWidth, arrangement: input.padArrangement, rows: input.padRows)
    }

    /// The centers of the circular pads in the (x, z) plane of the face.
    public var padCircleCenters: [Vector2D] {
        padLayout.centers.map { Vector2D($0.x, $0.y + barZ.lower) }
    }

    /// One pad of the face before it is cut to the bar outline: its base outline in the (x, z)
    /// plane, the rectangle around it, and its radius, the radius of its round ends (0 for a
    /// Square pad, half the smallest dimension for a Rounded one, half the diameter for a circle).
    /// The outline is the core rectangle, the bounds shrunk by the radius on every side (a
    /// rectangle, a segment or a point), grown by the radius. Its row is counted from the top, and
    /// its height is the row's (`rowHeight(_:)`).
    struct FacePad {
        let shape: any Geometry2D
        let bounds: PadCell
        let radius: Double
        let row: Int
        let height: Double
    }

    /// Every pad of the pad style, in the order of `padCells` or `padCircleCenters`.
    var allPads: [FacePad] {
        let rows = rowCenterZ
        func row(_ z: Double) -> Int { rows.firstIndex { abs($0 - z) <= 1e-6 } ?? 0 }
        guard input.padStyle == .circular else {
            let rounded = input.padStyle == .rounded
            return padCells.map {
                let i = row($0.z.center)
                return FacePad(shape: padOutline($0, rounded: rounded), bounds: $0,
                               radius: rounded ? min($0.x.length, $0.z.length) / 2 : 0, row: i, height: rowHeight(i))
            }
        }
        let r = input.padDiameter / 2
        return padCircleCenters.map {
            let i = row($0.y)
            return FacePad(shape: Circle(diameter: input.padDiameter).translated(x: $0.x, y: $0.y),
                           bounds: PadCell(x: Interval($0.x - r, $0.x + r), z: Interval($0.y - r, $0.y + r)),
                           radius: r, row: i, height: rowHeight(i))
        }
    }

    /// The pads the face has: every pad whose top, after the cut to the bar outline and the inset
    /// of the slope at its row's height, holds a disk of `SprueHolderLimits.minimumPadTop`
    /// (`topHoldsMinimumDisk`).
    /// A pad clear of the rounded top corners keeps its whole outline, and `validated()` keeps its
    /// top at least that wide, so only pads under the corners can be left out.
    var keptPads: [FacePad] {
        allPads.filter { isInsideCorners($0.bounds) || topHoldsMinimumDisk($0) }
    }

    /// The pads left out of the face because the rounded top corners cut them too small.
    public var droppedPadCount: Int {
        allPads.filter { !isInsideCorners($0.bounds) && !topHoldsMinimumDisk($0) }.count
    }

    /// The rectangles around the pads the face has (`keptPads`).
    public var keptPadBounds: [PadCell] { keptPads.map(\.bounds) }

    /// The pads the face has, each as the rectangle around it, its row counted from the top and
    /// its height above the base layer.
    public var keptPadRows: [(bounds: PadCell, row: Int, height: Double)] {
        keptPads.map { ($0.bounds, $0.row, $0.height) }
    }

    /// Whether the top of a pad holds a disk of `minimumPadTop`: whether its base outline P, cut to
    /// the bar outline O and inset by the slope at the pad's height (`inset(height:)`), still
    /// contains a disk of that diameter.
    ///
    /// The method: both outlines are convex, and insetting an intersection of convex sets is the
    /// intersection of the insets, so the top holds the disk when `(P ⊖ a) ∩ (O ⊖ a)` is not
    /// empty, with `a = inset + minimumPadTop / 2` and `⊖` the inset by a distance.
    /// - P is a core rectangle K (possibly a segment or a point) grown by the pad radius ρ. Inset
    ///   by a it is K grown by ρ - a when a ≤ ρ, and otherwise K shrunk by a - ρ on every side
    ///   (empty when K is too narrow), grown by nothing.
    /// - O is the bar rectangle with the two top corners rounded with the corner radius R about
    ///   (R, top - R) and (W - R, top - R). Inset by a it is the rectangle shrunk by a, with its top
    ///   corners rounded with max(R - a, 0) about the same centers, or square when R ≤ a.
    /// - The two meet when the distance from the inset core to the inset bar outline is at most
    ///   the grown radius. That distance is a convex function over the core, so a nested ternary
    ///   search finds its least value to well under 1e-9 mm.
    /// The pads are built from polygons, which lie inside the true arcs, so a pad just at the limit
    /// can keep a hair less than the limit.
    func topHoldsMinimumDisk(_ pad: FacePad) -> Bool {
        let a = inset(height: pad.height) + SprueHolderLimits.minimumPadTop / 2
        let rho = pad.radius
        var core = (x: Interval(pad.bounds.x.lower + rho, pad.bounds.x.upper - rho),
                    z: Interval(pad.bounds.z.lower + rho, pad.bounds.z.upper - rho))
        var grown = rho - a
        if grown < 0 {
            let shrink = -grown
            guard core.x.length >= 2 * shrink - 1e-12, core.z.length >= 2 * shrink - 1e-12 else { return false }
            core = (Interval(core.x.lower + shrink, max(core.x.lower + shrink, core.x.upper - shrink)),
                    Interval(core.z.lower + shrink, max(core.z.lower + shrink, core.z.upper - shrink)))
            grown = 0
        }
        // The bar outline inset by a
        let r = cornerRadius, c = max(r, a), rounding = max(r - a, 0)
        let x0 = a, x1 = input.width - a, z0 = barZ.lower + a, z1 = barZ.upper - a
        guard x0 <= x1, z0 <= z1 else { return false }
        func distance(_ x: Double, _ z: Double) -> Double {
            for cx in [c, input.width - c] where (cx == c ? x < cx : x > cx) && z > barZ.upper - c {
                return max(((x - cx) * (x - cx) + (z - (barZ.upper - c)) * (z - (barZ.upper - c))).squareRoot() - rounding, 0)
            }
            let dx = max(x0 - x, 0, x - x1), dz = max(z0 - z, 0, z - z1)
            return (dx * dx + dz * dz).squareRoot()
        }
        func least(_ range: Interval, _ f: (Double) -> Double) -> Double {
            var lo = range.lower, hi = range.upper
            for _ in 0..<80 where hi - lo > 1e-12 {
                let m1 = lo + (hi - lo) / 3, m2 = hi - (hi - lo) / 3
                if f(m1) <= f(m2) { hi = m2 } else { lo = m1 }
            }
            return f((lo + hi) / 2)
        }
        let d = least(core.x) { x in least(core.z) { z in distance(x, z) } }
        return d <= grown + 1e-9
    }

    /// Whether a rectangle of the face lies inside the bar outline: below the rounded top corners,
    /// or between them.
    func isInsideCorners(_ bounds: PadCell) -> Bool {
        let r = cornerRadius
        return bounds.x.lower >= -1e-9 && bounds.x.upper <= input.width + 1e-9 && bounds.z.lower >= barZ.lower - 1e-9
            && bounds.z.upper <= barZ.upper + 1e-9
            && (bounds.z.upper <= barZ.upper - r + 1e-9 || (bounds.x.lower >= r - 1e-9 && bounds.x.upper <= input.width - r + 1e-9))
    }

    /// How far the top outline of the pads of the top row, the tallest, is inset from their base
    /// outline: the largest inset of the face.
    public var padInset: Double { inset(height: padHeight) }

    /// How far the top outline of a pad `height` high is inset from its base outline.
    public func inset(height: Double) -> Double { input.padSlope.inset(depth: height) }

    /// The steepest pad slope, no steeper than `slope`, that leaves at least
    /// `SprueHolderLimits.minimumPadTop` on top of the smallest pad. The rule uses the top row's
    /// inset, the largest, so every row keeps that top. 0 degrees always does.
    func steepestSlope(upTo slope: PadSlope) -> PadSlope {
        let smallest = smallestPadDimension
        return PadSlope.allCases
            .filter { $0.degrees <= slope.degrees }
            .last { $0 == .degrees0 || smallest - 2 * $0.inset(depth: padHeight) >= SprueHolderLimits.minimumPadTop - 1e-9 }
            ?? .degrees0
    }

    /// The base outline of the pad of a cell, in the (x, z) plane of the face: the cell for
    /// Square, the capsule in it for Rounded. Circular pads have their own outline (`allPads`).
    func padOutline(_ cell: PadCell, rounded: Bool) -> any Geometry2D {
        let w = cell.x.length, h = cell.z.length
        guard rounded else { return Rectangle(x: w, y: h).translated(x: cell.x.lower, y: cell.z.lower) }
        // A capsule with round ends of half the smallest dimension; a square cell gives a circle
        let shape: any Geometry2D = abs(w - h) < 1e-9 ? Circle(diameter: min(w, h)) : Stadium(x: w, y: h)
        return shape.translated(x: cell.x.center, y: cell.z.center)
    }

    /// One pad `height` high from its base outline in the (x, z) plane: from the top of the base
    /// layer (y = -padHeight) to y = height - padHeight, the face plane for the top row and short of
    /// it for the lower rows, with its top outline the base outline inset by `inset(height:)`. The
    /// outlines are convex, so the hull of the two is the exact frustum, with each wall leaning in
    /// by the pad slope. With no slope the walls are vertical.
    func pad(base: any Geometry2D, height: Double) -> any Geometry3D {
        let inset = inset(height: height)
        let solid: any Geometry3D = inset > 0
            ? base.offset(amount: -inset, style: .miter).lofted(transition: .convexHull, height: height) { base }
            : base.extruded(height: height)
        // The section at z = 0, the top, goes to y = 0, and z = height to y = -height; a lower row
        // then moves down onto the base layer
        let drop = padHeight - height
        return drop > 1e-12 ? solid.rotated(x: 90°).translated(y: -drop) : solid.rotated(x: 90°)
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
