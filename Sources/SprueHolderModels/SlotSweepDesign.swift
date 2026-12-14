import Foundation
import Cadova

/// The slot sweep: one plate with a single row of labelled through holes, each the tab slot of its
/// own clearance. The plain test jaw, with one tab of the real size, prints on its own: pushing it
/// into the holes shows which slot clearance a printer needs.
///
/// The page has one `slotClearance` for both directions, so each hole adds its clearance to both
/// the tab width and the tab thickness, like the real slot (`SprueHolderLayout.slotX(slot:)` and
/// `slotY(of:)`). The clearance of hole `i` is `slotSweepStart` plus `i` times `slotSweepStep`.
///
/// The raised labels are a part of their own when the page's Multi-material switch is on.
///
/// The plate lies in its own frame: X from 0 at the left, Y from 0 at the front, Z from the bed to
/// the base height. The holes run left to right along X on one line `rowY`, and a band behind them
/// holds one raised label per hole, such as `0.35`, reading along X.
public struct SlotSweepDesign: Sendable {
    public let input: SprueHolderInput

    public init(_ input: SprueHolderInput) {
        self.input = input.validated()
    }

    /// The layout of the holder with the page's values. It gives the test jaw its bar.
    var layout: SprueHolderLayout { SprueHolderLayout(input) }

    /// The real jaw. The test jaw takes its tab and bar heights.
    var jaw: JawDesign { JawDesign(layout: layout) }

    // MARK: Dimensions

    /// The least material between two holes, and between a hole and the plate edge, in mm.
    public static let wall = 3.0
    /// The width of the test jaw along X, in mm.
    public static let jawWidth = 20.0
    /// How far a label rises above its face, in mm.
    public static let labelHeight = 0.4
    /// How far a label keeps from the back edge of the plate, in mm.
    public static let labelMargin = 0.8
    /// How far the labels keep from the holes, in mm.
    public static let labelGap = 1.0
    /// The least distance between two adjacent labels, in mm.
    public static let labelSpacing = 1.0
    /// The depth of the band behind the holes that holds the labels, in mm: the most a label may be tall.
    public static let labelDepth = 3.0
    /// The least room along X for one label, in mm: the pitch is at least this plus `labelSpacing`.
    public static let labelMinimumWidth = 7.0

    /// The clearances of the holes, left to right: the start plus the index times the step.
    public var clearances: [Double] {
        (0..<input.slotSweepHoles).map { ((input.slotSweepStart + Double($0) * input.slotSweepStep) * 1e9).rounded() / 1e9 }
    }

    /// The largest clearance, of the last hole.
    var largestClearance: Double { clearances.max()! }

    /// The height of the plate: the base height, the height of the real arms.
    public var plateHeight: Double { input.height }

    /// The distance between hole centers along X: the widest hole plus the wall, and at least the
    /// room for a label plus the spacing between labels.
    public var pitch: Double {
        max(input.tabWidth + largestClearance + Self.wall, Self.labelMinimumWidth + Self.labelSpacing)
    }

    /// The Y of the center line of the row: the longest hole keeps the wall from the front edge.
    public var rowY: Double { Self.wall + (input.tabThickness + largestClearance) / 2 }

    /// The size of the plate along X and Y: half a wall, one pitch per hole and half a wall along X;
    /// the wall, the longest hole, the gap to the labels, the label band and the margin along Y.
    public var plateSize: (x: Double, y: Double) {
        (Self.wall + Double(clearances.count) * pitch,
         Self.wall + input.tabThickness + largestClearance + Self.labelGap + Self.labelDepth + Self.labelMargin)
    }

    /// The X range of a hole in the plate frame: the tab width plus its clearance, like the real
    /// slot, centered in its cell of one pitch.
    public func holeX(_ hole: Int) -> Interval {
        Interval(center: Self.wall / 2 + (Double(hole) + 0.5) * pitch, length: input.tabWidth + clearances[hole])
    }

    /// The Y range of a hole in the plate frame: the tab thickness plus its clearance, like the
    /// real slot, centered on the row.
    public func holeY(_ hole: Int) -> Interval {
        Interval(center: rowY, length: input.tabThickness + clearances[hole])
    }

    // MARK: Labels

    /// The clearance of a hole with two decimals: `0.35`.
    public func labelText(_ hole: Int) -> String { String(format: "%.2f", clearances[hole]) }

    /// Where the label of a hole may lie on the top face: behind its hole, its cell less half the
    /// label spacing on each side along X, and the label band along Y, `labelGap` behind the
    /// longest hole.
    public func labelRegion(_ hole: Int) -> (x: Interval, y: Interval) {
        let left = Self.wall / 2 + Double(hole) * pitch
        let front = rowY + (input.tabThickness + largestClearance) / 2 + Self.labelGap
        return (
            Interval(left + Self.labelSpacing / 2, left + pitch - Self.labelSpacing / 2),
            Interval(front, front + Self.labelDepth)
        )
    }

    /// The raised text on a top face at `z`, reading along X, as large as fits in `region` (at most
    /// the spring grid label size) and centered in it. It reaches `sink` below `z` so that it fuses
    /// with the face; with a `sink` of 0 its lowest point is `z` and it only touches the face.
    static func fittedLabel(
        _ text: String, weight: FontWeight, in region: (x: Interval, y: Interval), z: Double,
        sink: Double = TestPieceDesign.labelSink
    ) -> any Geometry3D {
        let width = region.x.length, length = region.y.length
        let center = Vector2D(region.x.center, region.y.center)
        return TestPieceDesign.labelOutline(text, weight: weight)
            .measuringBounds { outline, box in
                let size = box.size
                let scale = min(1, width / size.x, length / size.y)
                outline
                    .translated(-box.center)
                    .scaled(scale)
                    .translated(center)
            }
            .extruded(height: labelHeight + sink)
            .translated(z: z - sink)
    }

    /// The label of a hole in the plate frame, on the top face, in the default label weight (the
    /// page has no weight setting on this tab).
    public func label(_ hole: Int) -> any Geometry3D {
        Self.fittedLabel(labelText(hole), weight: input.labelWeight, in: labelRegion(hole), z: plateHeight)
    }

    /// The label of a hole as a part of its own: its lowest point is the top of the plate, so it
    /// touches the plate without overlapping it.
    func separateLabel(_ hole: Int) -> any Geometry3D {
        Self.fittedLabel(labelText(hole), weight: input.labelWeight, in: labelRegion(hole), z: plateHeight, sink: 0)
    }

    /// The raised labels alone, one behind each hole, from the top of the plate up `labelHeight`.
    public func labels() -> any Geometry3D {
        Union {
            for hole in clearances.indices { separateLabel(hole) }
        }
    }

    // MARK: Plate

    /// The plate alone: a rectangle the base high with a through hole for every clearance, and no
    /// labels.
    public func plate() -> any Geometry3D {
        let size = plateSize
        return box(Interval(0, size.x), Interval(0, size.y), Interval(0, plateHeight))
            .subtracting {
                for hole in clearances.indices {
                    box(holeX(hole), holeY(hole), Interval(0, plateHeight))
                }
            }
    }

    /// The plate with its raised labels fused into one solid.
    public func fused() -> any Geometry3D {
        Union { plate(); labels() }
    }

    // MARK: The test jaw

    /// The test jaw in the jaw-local frame of `JawDesign`, centered on x = 0: a `jawWidth` wide
    /// section of the bar of the backbone and one plain tab of the real width, thickness and length.
    func testJawLocal() -> any Geometry3D {
        box(Interval(center: 0, length: Self.jawWidth), Interval(-input.insertThickness, -input.faceLayer), jaw.barZ)
            .adding {
                // Tab
                box(Interval(center: 0, length: input.tabWidth), jaw.tabY, Interval(0, jaw.tabLength))
            }
    }

    /// Lies a jaw-local test jaw geometry on its back like the real jaw (`JawDesign.printOrientation`),
    /// moved so the jaw starts at the origin: X from 0 to `jawWidth`, the bar top at y = 0 and the
    /// tab end at y = `barZ.upper`.
    public func printOrientation(_ geometry: any Geometry3D) -> any Geometry3D {
        jaw.printOrientation(geometry)
            .translated(x: Self.jawWidth / 2, y: jaw.barZ.upper)
    }

    /// The test jaw in print orientation.
    public func testJaw() -> any Geometry3D {
        printOrientation(testJawLocal())
    }

    /// The test jaw seated in a hole, in the plate frame: the tab centered in the hole, its end the
    /// tab recess above the bed and the bar over the top face, as the real jaw sits in its arm.
    func seatedJaw(_ hole: Int) -> any Geometry3D {
        testJawLocal()
            .translated(x: holeX(hole).center, y: holeY(hole).center - jaw.tabY.center, z: input.tabRecess)
    }

    // MARK: The model

    /// The slot sweep model. With `multiMaterial` on it has two parts: Slot plate, the plate with
    /// its holes in the core color, and Slot labels, the raised label text in the backbone color
    /// (the PLA of the test jaw). The labels' lowest point is the top of the plate, so a slicer keeps
    /// the two together as one object. Off, the labels are fused into one solid part named Slot
    /// plate in the core color.
    public func colored() -> any Geometry3D {
        if input.multiMaterial {
            return Union {
                plate().inPart(name: "Slot plate", color: input.coreColor)
                labels().inPart(name: "Slot labels", color: input.backboneColor)
            }
        }
        return fused().inPart(name: "Slot plate", color: input.coreColor)
    }

    /// The plain test jaw in print orientation as a named part: PLA like the jaw backbone.
    public func coloredJaw() -> any Geometry3D {
        testJaw().inPart(name: "Test jaw (PLA)", color: input.backboneColor)
    }
}
