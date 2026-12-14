import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The pads under the rounded top corners of the jaw. Each is cut to the bar outline and inset by
/// the slope, and a cut pad whose top cannot hold a disk of `SprueHolderLimits.minimumPadTop` is
/// left out of the face (`JawDesign.keptPads`). `JawDesign.topHoldsMinimumDisk` decides it from
/// the shapes; these tests check it against the 2D inset of the cut outline that the pad builder
/// makes, and check the face that is left.
struct CornerPadTests {
    static func input(_ style: PadStyle, _ slope: PadSlope, _ change: (inout SprueHolderInput) -> Void = { _ in }) -> SprueHolderInput {
        var v = SprueHolderInput.defaults
        v.padStyle = style
        v.padSlope = slope
        change(&v)
        return v
    }

    /// Three rows of 2 by 2 mm pads with the default 2.5 mm groove, 1 mm deep: the Rounded corner
    /// pads at 30 degrees keep about 0.14 mm on top, the Square ones about 0.26 mm.
    static func small(_ style: PadStyle, _ slope: PadSlope = .degrees30, radius: Double? = nil) -> JawDesign {
        JawDesign(input(style, slope) {
            $0.padRows = 3; $0.padColumns = 24; $0.padLength = 2; $0.padDiameter = 2; $0.padHeight = 1
            if let radius { $0.jawCornerRadius = radius }
        })
    }

    /// The bar outline of a jaw in the (x, z) plane of the face.
    static func outline(_ jaw: JawDesign) -> any Geometry2D {
        JawDesign.frontOutline(width: jaw.layout.input.width, height: jaw.barZ.length, cornerRadius: jaw.cornerRadius)
            .translated(y: jaw.barZ.lower)
    }

    /// The area of the top of a pad cut to the bar outline, inset further by half the least top:
    /// above 0 when its top holds a disk of the least top. The top is inset by the slope at the
    /// pad's own height, the height of its row.
    static func insetTopArea(_ jaw: JawDesign, _ pad: JawDesign.FacePad) async throws -> Double {
        let a = jaw.inset(height: pad.height) + SprueHolderLimits.minimumPadTop / 2
        let top = pad.shape.intersecting { outline(jaw) }.offset(amount: -a, style: .miter)
        return try await ModelFileGenerator.evaluate { e in await e.measurements(of: top).area }
    }

    /// Every pad cut by a corner is kept exactly when the 2D inset of its cut outline is not empty.
    static func checkAgainstInset(_ jaw: JawDesign, _ name: String) async throws {
        for pad in jaw.allPads where !jaw.isInsideCorners(pad.bounds) {
            let area = try await insetTopArea(jaw, pad)
            let kept = jaw.topHoldsMinimumDisk(pad)
            // The polygons of the arcs lie a hair inside the true arcs, so a pad just at the limit
            // may show a trace of area: the area of a disk of 0.01 mm would be 3e-4 mm^2
            #expect(kept ? area > 1e-4 : area < 1e-3, "\(name) \(pad.bounds): kept \(kept), area \(area)")
        }
    }

    // MARK: The pads the face leaves out

    @Test(arguments: [PadStyle.rounded, .square])
    func `the corner pads of three rows of 2 mm pads at 30 degrees are left out, and only they`(_ style: PadStyle) async throws {
        let jaw = Self.small(style)
        let v = jaw.layout.input
        // The nominal rule keeps 30 degrees: 2 - 2 tan 30 = 0.85 mm on top of an uncut pad
        #expect(v.padSlope == .degrees30 && v.width == 47.35 && v.armsPerHalf == 2)
        #expect(jaw.smallestPadDimension - 2 * jaw.padInset >= 0.4)
        // Two pads are left out: the end pads of the top row, in the rounded corners
        let dropped = jaw.allPads.filter { !jaw.keptPads.map(\.bounds).contains($0.bounds) }
        #expect(jaw.droppedPadCount == 2 && dropped.count == 2)
        let top = jaw.allPads.map(\.bounds.z.upper).max()!
        let r = jaw.cornerRadius
        for pad in dropped {
            #expect(abs(pad.bounds.z.upper - top) < 1e-9)
            #expect(pad.bounds.x.lower < r || pad.bounds.x.upper > v.width - r)
        }
        #expect(Set(dropped.map { $0.bounds.x.lower < v.width / 2 }) == [true, false])
        try await Self.checkAgainstInset(jaw, "\(style)")
        // At 0 degrees every corner pad holds the least top, so none is left out
        #expect(Self.small(style, .degrees0).droppedPadCount == 0)
    }

    static let devCases: [(PadStyle, PadSlope, Double)] = [PadStyle.square, .rounded, .circular].flatMap { style in
        [PadSlope.degrees0, .degrees45].flatMap { slope in [7.0, 10.0].map { (style, slope, $0) } }
    }

    @Test(arguments: devCases)
    func `the large corner radii of the development page leave no sliver`(_ style: PadStyle, _ slope: PadSlope, _ radius: Double) async throws {
        let jaw = Self.small(style, slope, radius: radius)
        let name = "\(style) \(slope) R \(radius)"
        #expect(jaw.cornerRadius == radius, "\(name)")
        try await Self.checkAgainstInset(jaw, name)
        // The count is the same for the same input
        #expect(jaw.droppedPadCount == Self.small(style, slope, radius: radius).droppedPadCount)
        #expect(jaw.keptPads.count + jaw.droppedPadCount == jaw.allPads.count)
    }

    @Test func `the counts of the pads left out on the development page`() {
        // 3 rows of 2 mm pads; 45 degrees is lowered to 30 by the rule on the nominal pad size,
        // since 2 mm pads 1 mm deep keep nothing on top at 45 degrees
        let expected: [String: Int] = [
            "square 0 7": 2, "square 0 10": 2, "square 45 7": 2, "square 45 10": 6,
            "rounded 0 7": 2, "rounded 0 10": 2, "rounded 45 7": 2, "rounded 45 10": 6,
            "circular 0 7": 0, "circular 0 10": 0, "circular 45 7": 0, "circular 45 10": 2,
        ]
        for (style, slope, radius) in Self.devCases {
            let jaw = Self.small(style, slope, radius: radius)
            let name = "\(style.rawValue) \(slope.rawValue) \(SVG.num(radius))"
            #expect(jaw.droppedPadCount == expected[name], "\(name): \(jaw.droppedPadCount)")
            #expect(jaw.allPads.count == (style == .circular ? 30 : 33))
            if slope == .degrees45 { #expect(jaw.layout.input.padSlope == .degrees30) }
        }
    }

    // MARK: The face that is left

    /// The volume of a pad from its cut outline: the outline inset by the slope over the height of
    /// its row, by Simpson's rule on five insets. The inset area is quadratic between the insets
    /// where an edge of the cut outline vanishes, so this is close to exact.
    static func padVolume(_ jaw: JawDesign, _ pad: JawDesign.FacePad) async throws -> Double {
        let base = jaw.isInsideCorners(pad.bounds) ? pad.shape : pad.shape.intersecting { outline(jaw) }
        let d = pad.height, i = jaw.inset(height: pad.height)
        var areas: [Double] = []
        for k in 0...4 {
            let s = i * Double(k) / 4
            let shape = s > 0 ? base.offset(amount: -s, style: .miter) : base
            areas.append(try await ModelFileGenerator.evaluate { e in await e.measurements(of: shape).area })
        }
        let h = d / 4
        return h / 3 * (areas[0] + 4 * areas[1] + 2 * areas[2] + 4 * areas[3] + areas[4])
    }

    @Test(arguments: [(PadStyle.rounded, PadSlope.degrees30, 3.0), (.square, .degrees30, 3.0), (.rounded, .degrees45, 10.0),
                      (.circular, .degrees45, 10.0)])
    func `the face is the base layer and the frustums of the pads it keeps`(_ style: PadStyle, _ slope: PadSlope, _ radius: Double) async throws {
        let jaw = Self.small(style, slope, radius: radius)
        let input = jaw.layout.input
        let face = try await measure(jaw.face()).volume
        let layer = try await measure(Intersection {
            jaw.face()
            box(Interval(-1, input.width + 1), Interval(-input.faceLayer, -jaw.padHeight), Interval(-1, jaw.barZ.upper + 1))
        }).volume
        // The base layer is unchanged: the bar outline times the face layer less the pad height
        let r = jaw.cornerRadius
        let area = input.width * jaw.barZ.length - 2 * (r * r - Double.pi * r * r / 4)
        #expect(abs(layer - area * (input.faceLayer - jaw.padHeight)) < 0.1, "\(style) \(slope) \(radius)")
        // One solid per kept pad above the layer, and the pads add up to the rest of the face
        let pads = try await PadStyleTests.pads(jaw)
        #expect(pads.count == jaw.keptPads.count, "\(style) \(slope) \(radius)")
        var expected = 0.0
        for pad in jaw.keptPads { expected += try await Self.padVolume(jaw, pad) }
        #expect(abs(face - layer - expected) < 1e-3 * expected, "\(style) \(slope) \(radius): \(face - layer) vs \(expected)")
        // Every kept top holds a disk of the least top: the sheet just under the top of each kept
        // pad, the face plane less the drop of its row, has at least the area of that disk
        for pad in jaw.keptPads where !jaw.isInsideCorners(pad.bounds) {
            let top = pad.height - jaw.padHeight
            let sheet = box(pad.bounds.x.expanded(by: 0.01), Interval(top - 1e-4, top), pad.bounds.z.expanded(by: 0.01))
            let area = try await overlapVolume(jaw.face(), sheet) / 1e-4
            #expect(area >= Double.pi * 0.2 * 0.2, "\(style) \(slope) \(radius) \(pad.bounds): \(area)")
        }
    }

    // MARK: The defaults

    static let defaultCases: [(PadStyle, PadArrangement, PadSlope)] = [
        (PadStyle.square, PadArrangement.square), (.rounded, .square), (.circular, .square), (.circular, .diamond),
    ].flatMap { s in PadSlope.allCases.map { (s.0, s.1, $0) } }

    @Test(arguments: defaultCases)
    func `the default pads keep every corner pad at every slope`(_ style: PadStyle, _ arrangement: PadArrangement, _ slope: PadSlope) async throws {
        let jaw = JawDesign(Self.input(style, slope) { $0.padArrangement = arrangement })
        #expect(jaw.droppedPadCount == 0, "\(style) \(arrangement) \(slope)")
        #expect(jaw.keptPads.count == (style == .circular && arrangement == .diamond ? 8 : 12))
        try await Self.checkAgainstInset(jaw, "\(style) \(arrangement) \(slope)")
    }

    @Test func `the default Square face keeps all 12 pads and the grooved build`() async throws {
        let jaw = JawDesign(SprueHolderInput.defaults)
        #expect(jaw.keptPads.count == 12 && jaw.droppedPadCount == 0)
        let pads = try await PadStyleTests.pads(jaw)
        #expect(pads.count == 12)
        // The same solid as the pad builder
        #expect(abs(try await measure(jaw.face()).volume - (try await measure(jaw.padFace()).volume)) < 1e-6)
    }
}
