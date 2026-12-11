import Foundation
import Cadova

/// The slot sweep: one plate with a grid of labelled through holes, each the tab slot of its own
/// clearance, and optionally a plain test jaw with one tab of the real size. Pushing the jaw into
/// the holes shows which slot clearance a printer needs.
///
/// The columns step the X clearance (across the tab width) and the
/// rows the Y clearance (along the tab thickness), both as the total play like `slotClearance`: the
/// clearance of column `i` and row `j` is `slotSweepStart` plus `i` or `j` times `slotSweepStep`.
///
/// The plate lies in its own frame: X from 0 at the left, Y from 0 at the front, Z from the bed to
/// the base height. The grid lies at the front right of it, columns left to right and row 0 at the
/// back, so the rows read downward. A band `labelBand` wide on the left holds the row labels and a
/// band `labelBand` deep at the back holds the column labels, each a raised label such as `x0.35`
/// over its column or `y0.35` beside its row.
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
    /// The width of the left band and the depth of the back band, which hold the labels, in mm.
    public static let labelBand = 16.0
    /// The gap between the plate and the test jaw on the bed, in mm.
    public static let spacing = 3.0
    /// The width of the test jaw along X, in mm.
    public static let jawWidth = 20.0
    /// How far a label rises above its face, in mm.
    public static let labelHeight = 0.4
    /// How far a label keeps from the plate edge, in mm.
    public static let labelMargin = 0.8
    /// How far a label keeps from the cell of a hole, in mm.
    public static let labelGap = 0.5

    /// The X and Y clearances of the columns and the rows: the start plus the index times the step.
    public var clearances: (x: [Double], y: [Double]) {
        func steps(_ count: Int) -> [Double] {
            (0..<count).map { ((input.slotSweepStart + Double($0) * input.slotSweepStep) * 1e9).rounded() / 1e9 }
        }
        return (steps(input.slotSweepColumns), steps(input.slotSweepRows))
    }

    /// The height of the plate: the base height.
    public var plateHeight: Double { input.height }

    /// The distance between hole centers along X and Y: the largest hole plus the wall.
    public var pitch: (x: Double, y: Double) {
        (input.tabWidth + clearances.x.last! + Self.wall, input.tabThickness + clearances.y.last! + Self.wall)
    }

    /// The front left corner of the grid, in the plate frame: past the label band on the left and
    /// half a wall from the front edge.
    public var gridOrigin: (x: Double, y: Double) { (Self.labelBand, Self.wall / 2) }

    /// The size of the plate along X and Y: the label band, the grid cells and half a wall past
    /// the last column, and half a wall, the grid cells and the label band along Y.
    public var plateSize: (x: Double, y: Double) {
        (Self.labelBand + Double(clearances.x.count) * pitch.x + Self.wall / 2,
         Self.wall / 2 + Double(clearances.y.count) * pitch.y + Self.labelBand)
    }

    /// The X range of the hole of a column in the plate frame: the tab width plus the column's
    /// clearance, centered in its cell.
    public func holeX(column: Int) -> Interval {
        Interval(center: gridOrigin.x + (Double(column) + 0.5) * pitch.x, length: input.tabWidth + clearances.x[column])
    }

    /// The Y range of the hole of a row in the plate frame: the tab thickness plus the row's
    /// clearance, centered in its cell. Row 0 is at the back.
    public func holeY(row: Int) -> Interval {
        let fromFront = Double(clearances.y.count - 1 - row)
        return Interval(center: gridOrigin.y + (fromFront + 0.5) * pitch.y, length: input.tabThickness + clearances.y[row])
    }

    // MARK: Labels

    /// The X clearance of a column over its holes, with two decimals: `x0.35`.
    public func columnLabelText(column: Int) -> String { String(format: "x%.2f", clearances.x[column]) }

    /// The Y clearance of a row beside its holes, with two decimals: `y0.35`.
    public func rowLabelText(row: Int) -> String { String(format: "y%.2f", clearances.y[row]) }

    /// Where the label of a column may lie on the top face: over its cell in the back band,
    /// `labelGap` inside the cell edges and `labelMargin` from the plate edge.
    public func columnLabelRegion(column: Int) -> (x: Interval, y: Interval) {
        let left = gridOrigin.x + Double(column) * pitch.x
        return (
            Interval(left + Self.labelGap, left + pitch.x - Self.labelGap),
            Interval(gridOrigin.y + Double(clearances.y.count) * pitch.y + Self.labelGap, plateSize.y - Self.labelMargin)
        )
    }

    /// Where the label of a row may lie on the top face: beside its cell in the left band.
    public func rowLabelRegion(row: Int) -> (x: Interval, y: Interval) {
        let bottom = gridOrigin.y + Double(clearances.y.count - 1 - row) * pitch.y
        return (
            Interval(Self.labelMargin, gridOrigin.x - Self.labelGap),
            Interval(bottom + Self.labelGap, bottom + pitch.y - Self.labelGap)
        )
    }

    /// The raised text on a top face at `z`, as large as fits in `region` (at most the spring grid
    /// label size), turned to read along Y when that makes it larger, and centered in the region.
    static func fittedLabel(
        _ text: String, weight: FontWeight, in region: (x: Interval, y: Interval), z: Double
    ) -> any Geometry3D {
        let width = region.x.length, length = region.y.length
        let center = Vector2D(region.x.center, region.y.center)
        return TestPieceDesign.labelOutline(text, weight: weight)
            .measuringBounds { outline, box in
                let size = box.size
                let flat = min(width / size.x, length / size.y)
                let turned = min(width / size.y, length / size.x)
                let scale = min(1, max(flat, turned))
                outline
                    .translated(-box.center)
                    .rotated(turned > flat ? 90° : 0°)
                    .scaled(scale)
                    .translated(center)
            }
            .extruded(height: labelHeight + TestPieceDesign.labelSink)
            .translated(z: z - TestPieceDesign.labelSink)
    }

    /// The label of a column in the plate frame, on the top face.
    public func columnLabel(column: Int) -> any Geometry3D {
        Self.fittedLabel(columnLabelText(column: column), weight: input.labelWeight,
                         in: columnLabelRegion(column: column), z: plateHeight)
    }

    /// The label of a row in the plate frame, on the top face.
    public func rowLabel(row: Int) -> any Geometry3D {
        Self.fittedLabel(rowLabelText(row: row), weight: input.labelWeight,
                         in: rowLabelRegion(row: row), z: plateHeight)
    }

    // MARK: Plate

    /// The plate: a rectangle the base high with a through hole for every column and row, and the
    /// raised labels of the columns and rows.
    public func plate() -> any Geometry3D {
        let size = plateSize
        return box(Interval(0, size.x), Interval(0, size.y), Interval(0, plateHeight))
            .subtracting {
                for column in clearances.x.indices {
                    for row in clearances.y.indices {
                        box(holeX(column: column), holeY(row: row), Interval(0, plateHeight))
                    }
                }
            }
            .adding {
                for column in clearances.x.indices { columnLabel(column: column) }
                for row in clearances.y.indices { rowLabel(row: row) }
            }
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

    /// The test jaw seated in the hole of a column and row, in the plate frame: the tab centered in
    /// the hole, its end the tab recess above the bed and the bar over the top face, as the real
    /// jaw sits in its arm.
    func seatedJaw(column: Int, row: Int) -> any Geometry3D {
        testJawLocal()
            .translated(x: holeX(column: column).center, y: holeY(row: row).center - jaw.tabY.center, z: input.tabRecess)
    }

    // MARK: The model

    /// The plate and the test jaw beside it, both on the bed.
    public func pieces() -> (plate: any Geometry3D, jaw: any Geometry3D) {
        (plate(), testJaw().translated(x: plateSize.x + Self.spacing))
    }

    /// The sweep as named, colored parts: the plate in PETG like the base and, when `jaw`, the
    /// test jaw in PLA like the jaw backbone.
    public func colored(jaw: Bool) -> any Geometry3D {
        let parts = pieces()
        return Union {
            parts.plate.inPart(name: "Slot plate (PETG)", color: input.coreColor)
            if jaw {
                parts.jaw.inPart(name: "Test jaw (PLA)", color: input.backboneColor)
            }
        }
    }
}
