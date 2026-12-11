import Foundation
import Cadova

/// The slot sweep: a grid of arm blocks, each with one tab slot of its own clearance, and two test
/// jaws with one tab each, one with the friction ribs and one plain. Pushing the jaws into the
/// blocks shows which slot clearance a printer needs.
///
/// The columns step the X clearance (across the tab width, the sides the ribs press on) and the
/// rows the Y clearance (along the tab thickness), both as the total play like `slotClearance`:
/// the clearance of column `i` and row `j` is `slotSweepStart` plus `i` or `j` times
/// `slotSweepStep`.
///
/// A block is built in its own frame: X across the arm from 0 to the arm width, Y along the arm
/// from its end (y = 0, the arm tip) to `blockLength`, Z from the bed to the base height. The slot
/// lies the slot wall from the end, as in a real arm of the smallest depth. A raised label past the
/// slot names the block's two clearances.
public struct SlotSweepDesign: Sendable {
    public let input: SprueHolderInput

    public init(_ input: SprueHolderInput) {
        self.input = input.validated()
    }

    /// The layout of the holder with the page's values. The blocks take its arm width.
    var layout: SprueHolderLayout { SprueHolderLayout(input) }

    /// The real jaw. The test jaws take its tab, bar heights and ribs.
    var jaw: JawDesign { JawDesign(layout: layout) }

    // MARK: Dimensions

    /// The shortest block along Y, in mm.
    public static let minimumBlockLength = 24.0
    /// The gap between neighbor blocks, and between the jaws, in mm.
    public static let spacing = 3.0
    /// The width of a test jaw along X, in mm.
    public static let jawWidth = 20.0
    /// How far a label rises above its face, in mm.
    public static let labelHeight = 0.4
    /// How far a label keeps from the block edges, in mm.
    public static let labelMargin = 0.8
    /// How far a label keeps from the longest slot, in mm.
    public static let labelGap = 1.0
    /// The least length along Y that a label has: a long slot makes the block longer.
    public static let labelRoom = 12.0

    /// The X and Y clearances of the columns and the rows: the start plus the index times the step.
    public var clearances: (x: [Double], y: [Double]) {
        func steps(_ count: Int) -> [Double] {
            (0..<count).map { ((input.slotSweepStart + Double($0) * input.slotSweepStep) * 1e9).rounded() / 1e9 }
        }
        return (steps(input.slotSweepColumns), steps(input.slotSweepRows))
    }

    /// The width of a block along X: a working arm.
    public var blockWidth: Double { layout.armWidth }

    /// The height of a block: the base height.
    public var blockHeight: Double { input.height }

    /// The length of a block along Y: `minimumBlockLength`, or longer when the longest slot would
    /// leave the label less than `labelRoom`.
    public var blockLength: Double {
        let longest = slotY(row: clearances.y.count - 1).upper
        return max(Self.minimumBlockLength, longest + Self.labelGap + Self.labelRoom + Self.labelMargin)
    }

    /// The X range of the slot of a column in the block frame: the tab width plus the column's
    /// clearance, centered on the block.
    public func slotX(column: Int) -> Interval {
        Interval(center: blockWidth / 2, length: input.tabWidth + clearances.x[column])
    }

    /// The Y range of the slot of a row in the block frame: the tab thickness plus the row's
    /// clearance, starting the slot wall from the block end.
    public func slotY(row: Int) -> Interval {
        Interval(input.slotWall, input.slotWall + input.tabThickness + clearances.y[row])
    }

    /// Where a label may lie on the top face of every block: `labelMargin` inside the block edges,
    /// from `labelGap` past the longest slot to the far end.
    public var labelRegion: (x: Interval, y: Interval) {
        let longest = slotY(row: clearances.y.count - 1).upper
        return (
            Interval(Self.labelMargin, blockWidth - Self.labelMargin),
            Interval(longest + Self.labelGap, blockLength - Self.labelMargin)
        )
    }

    // MARK: Blocks

    /// The two clearances of a block, X over Y, with two decimals: `x0.25` over `y0.15`.
    public func labelText(column: Int, row: Int) -> String {
        String(format: "x%.2f\ny%.2f", clearances.x[column], clearances.y[row])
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

    /// The label of a block in the block frame, on its top face.
    public func label(column: Int, row: Int) -> any Geometry3D {
        Self.fittedLabel(labelText(column: column, row: row), weight: input.labelWeight, in: labelRegion, z: blockHeight)
    }

    /// One block in its own frame: the arm with the slot of the column and the row cut through its
    /// full height, and its label.
    public func block(column: Int, row: Int) -> any Geometry3D {
        box(Interval(0, blockWidth), Interval(0, blockLength), Interval(0, blockHeight))
            .subtracting {
                box(slotX(column: column), slotY(row: row), Interval(0, blockHeight))
            }
            .adding {
                label(column: column, row: row)
            }
    }

    /// The front left corner of a block in the grid: columns along X, rows along Y, `spacing` apart.
    public func blockOrigin(column: Int, row: Int) -> (x: Double, y: Double) {
        (Double(column) * (blockWidth + Self.spacing), Double(row) * (blockLength + Self.spacing))
    }

    /// Every block at its place in the grid, with the front left corner of the grid at the origin.
    public func blocks() -> any Geometry3D {
        Union {
            for column in clearances.x.indices {
                for row in clearances.y.indices {
                    let origin = blockOrigin(column: column, row: row)
                    block(column: column, row: row)
                        .translated(x: origin.x, y: origin.y)
                }
            }
        }
    }

    // MARK: Jaws

    /// A plain test jaw in the jaw-local frame of `JawDesign`, centered on x = 0: a `jawWidth` wide
    /// section of the bar of the backbone and one tab of the real width, thickness and length.
    func plainJawLocal() -> any Geometry3D {
        box(Interval(center: 0, length: Self.jawWidth), Interval(-input.insertThickness, -input.faceLayer), jaw.barZ)
            .adding {
                // Tab
                box(Interval(center: 0, length: input.tabWidth), jaw.tabY, Interval(0, jaw.tabLength))
            }
    }

    /// A test jaw in the jaw-local frame, with the friction ribs of the real jaw when `ribbed`.
    func jawLocal(ribbed: Bool) -> any Geometry3D {
        plainJawLocal()
            .adding {
                if ribbed {
                    jaw.frictionRibs(at: [0])
                }
            }
    }

    /// Lies a jaw-local test jaw geometry on its back like the real jaw (`JawDesign.printOrientation`),
    /// moved so the jaw starts at the origin: X from 0 to `jawWidth`, the bar top at y = 0 and the
    /// tab end at y = `barZ.upper`.
    public func printOrientation(_ geometry: any Geometry3D) -> any Geometry3D {
        jaw.printOrientation(geometry)
            .translated(x: Self.jawWidth / 2, y: jaw.barZ.upper)
    }

    /// The test jaw with the friction ribs, in print orientation.
    public func ribbedJaw() -> any Geometry3D {
        printOrientation(jawLocal(ribbed: true))
    }

    /// The test jaw without the friction ribs, in print orientation.
    public func plainJaw() -> any Geometry3D {
        printOrientation(jawLocal(ribbed: false))
    }

    /// The word raised on the front of a test jaw, so the two can be told apart off the bed.
    public static func jawMarkText(ribbed: Bool) -> String { ribbed ? "RIB" : "PLAIN" }

    /// The mark of a test jaw in print orientation: its word raised on the bar's front face, which
    /// is on top, `labelMargin` inside the bar edges.
    public func jawMark(ribbed: Bool) -> any Geometry3D {
        let region = (
            x: Interval(Self.labelMargin, Self.jawWidth - Self.labelMargin),
            y: Interval(Self.labelMargin, jaw.barZ.length - Self.labelMargin)
        )
        return Self.fittedLabel(
            Self.jawMarkText(ribbed: ribbed), weight: input.labelWeight, in: region, z: layout.backboneThickness
        )
    }

    /// A test jaw seated in the slot of a block, in the block frame: the tab centered in the slot,
    /// its end the tab recess above the bed and the bar over the block's top face, as the real jaw
    /// sits in its arm.
    func seatedJaw(ribbed: Bool, column: Int, row: Int) -> any Geometry3D {
        let backY = slotY(row: row).lower + clearances.y[row] / 2
        return jawLocal(ribbed: ribbed)
            .translated(x: blockWidth / 2, y: backY + input.insertThickness, z: input.tabRecess)
    }

    // MARK: The model

    /// The blocks in their grid and the two test jaws with their marks beside it, ribbed first,
    /// all on the bed.
    public func pieces() -> (blocks: any Geometry3D, jaws: any Geometry3D) {
        let gridWidth = Double(clearances.x.count) * (blockWidth + Self.spacing) - Self.spacing
        let jawX = gridWidth + 2 * Self.spacing
        return (
            blocks(),
            Union {
                for (k, ribbed) in [true, false].enumerated() {
                    Union {
                        ribbed ? ribbedJaw() : plainJaw()
                        jawMark(ribbed: ribbed)
                    }
                    .translated(x: jawX + Double(k) * (Self.jawWidth + Self.spacing))
                }
            }
        )
    }

    /// The sweep as named, colored parts: the blocks in PETG like the base and the jaws in PLA like
    /// the jaw backbone.
    public func colored() -> any Geometry3D {
        let parts = pieces()
        return Union {
            parts.blocks.inPart(name: "Slot blocks (PETG)", color: input.coreColor)
            parts.jaws.inPart(name: "Test jaws (PLA)", color: input.backboneColor)
        }
    }
}
