import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The Circular pad style: raised circles of the pad diameter on the base layer of the face, placed
/// by `PadLayout` with the groove width as the spacing, as high as the groove depth and tapered by
/// the pad slope like the other styles. The groove counts do not apply to it.
struct CircularPadTests {
    static func jaw(_ arrangement: PadArrangement = .square, _ slope: PadSlope = .degrees0,
                    _ change: (inout SprueHolderInput) -> Void = { _ in }) -> JawDesign {
        var input = SprueHolderInput.defaults
        input.padStyle = .circular
        input.padArrangement = arrangement
        input.padSlope = slope
        change(&input)
        return JawDesign(input)
    }

    /// The pads of each arrangement at 5 mm (one row of the square grid on the default jaw, two
    /// diamond rows on the jaw raised to 13.21 mm) and 3 mm (two rows), and at 2.5 mm on a taller
    /// jaw with narrow spacing, where the top corners cut the corner pads.
    static let cases: [(PadArrangement, Double, Double, Double)] = PadArrangement.allCases.flatMap { arrangement in
        [(arrangement, 5.0, 2.5, 12.0), (arrangement, 3.0, 2.5, 12.0), (arrangement, 2.5, 1.0, 20.0)]
    }

    static func jaw(_ c: (PadArrangement, Double, Double, Double), _ slope: PadSlope = .degrees0) -> JawDesign {
        jaw(c.0, slope) { $0.padDiameter = c.1; $0.grooveWidth = c.2; $0.jawHeight = c.3 }
    }

    /// Whether a circle clears the rounded top corners of the bar.
    static func clearOfCorners(_ jaw: JawDesign, _ center: Vector2D) -> Bool {
        let r = jaw.cornerRadius, width = jaw.layout.input.width, radius = jaw.layout.input.padDiameter / 2
        guard r > 0 else { return true }
        for corner in [Vector2D(r, jaw.barZ.upper - r), Vector2D(width - r, jaw.barZ.upper - r)] {
            let inCornerX = corner.x == r ? center.x - radius < r : center.x + radius > width - r
            if inCornerX && center.y + radius > corner.y && (center - corner).magnitude + radius > r - 1e-9 { return false }
        }
        return true
    }

    @Test(arguments: cases)
    func `the circles are placed by the pad layout in the jaw frame`(_ c: (PadArrangement, Double, Double, Double)) {
        let jaw = Self.jaw(c)
        let input = jaw.layout.input
        let layout = PadLayout(faceWidth: input.width, faceHeight: jaw.barZ.length, diameter: input.padDiameter,
                               spacing: input.grooveWidth, arrangement: c.0)
        #expect(jaw.padCircleCenters.count == layout.centers.count)
        for (a, b) in zip(jaw.padCircleCenters, layout.centers) {
            #expect(abs(a.x - b.x) < 1e-12 && abs(a.y - (b.y + jaw.barZ.lower)) < 1e-12)
        }
        // The groove counts do not change the circles
        let other = Self.jaw(c.0) { $0.padDiameter = c.1; $0.grooveWidth = c.2; $0.jawHeight = c.3; $0.verticalGrooves = 0; $0.horizontalGrooves = 3 }
        #expect(other.padCircleCenters.map(\.x) == jaw.padCircleCenters.map(\.x) && other.padCircleCenters.map(\.y) == jaw.padCircleCenters.map(\.y))
    }

    @Test(arguments: cases)
    func `there is one round pad per circle, as wide as the diameter and as high as the groove depth`(_ c: (PadArrangement, Double, Double, Double)) async throws {
        let jaw = Self.jaw(c)
        let d = jaw.grooveDepth, D = jaw.layout.input.padDiameter
        let pads = try await PadStyleTests.pads(jaw)
        #expect(pads.count == jaw.padCircleCenters.count, "\(c)")
        let centers = jaw.padCircleCenters.sorted { abs($0.x - $1.x) > 1e-6 ? $0.x < $1.x : $0.y < $1.y }
        var full = 0
        for (pad, center) in zip(pads, centers) {
            #expect(abs(pad.bounds.minimum.y + d) < 1e-9 && abs(pad.bounds.maximum.y) < 1e-9)
            guard Self.clearOfCorners(jaw, center) else { continue }
            // A whole circle: its volume and its extents, within the polygon of the circle
            let area = Double.pi * D * D / 4
            #expect(pad.volume <= area * d + 1e-9 && pad.volume > 0.99 * area * d, "\(c): \(pad.volume)")
            #expect(abs(pad.bounds.size.x - D) < 2e-3 * D && abs(pad.bounds.size.z - D) < 2e-3 * D, "\(c)")
            #expect(abs(pad.bounds.center.x - center.x) < 2e-3 * D && abs(pad.bounds.center.z - center.y) < 2e-3 * D)
            full += 1
        }
        #expect(full >= pads.count - 2 && full > 0)
    }

    @Test func `a round pad is a disc: TPU just inside the circle and none just outside`() async throws {
        let jaw = Self.jaw()
        let face = jaw.face(), d = jaw.grooveDepth, r = jaw.layout.input.padDiameter / 2
        let center = jaw.padCircleCenters[2]
        for angle in [0.0, 45, 100, 200, 300] {
            let a = angle * Double.pi / 180
            let inside = try await PadStyleTests.probe(face, x: center.x + (r - 0.05) * cos(a), y: -d / 2, z: center.y + (r - 0.05) * sin(a))
            let outside = try await PadStyleTests.probe(face, x: center.x + (r + 0.05) * cos(a), y: -d / 2, z: center.y + (r + 0.05) * sin(a))
            #expect(abs(inside - 1e-6) < 1e-12 && outside < 1e-12, "\(angle)")
        }
        // Between two pads there is only the base layer
        let next = jaw.padCircleCenters[3]
        let between = (center + next) / 2
        #expect(try await PadStyleTests.probe(face, x: between.x, y: -d / 2, z: between.y) < 1e-12)
        #expect(abs(try await PadStyleTests.probe(face, x: between.x, y: -d - 0.1, z: between.y) - 1e-6) < 1e-12)
    }

    static let slopes: [(PadArrangement, PadSlope)] = PadArrangement.allCases.flatMap { a in
        [PadSlope.degrees15, .degrees30, .degrees45].map { (a, $0) }
    }

    @Test(arguments: slopes)
    func `a sloped round pad is a frustum, its top the circle inset by the depth times the tangent`(_ arrangement: PadArrangement, _ slope: PadSlope) async throws {
        let jaw = Self.jaw(arrangement, slope) { $0.padDiameter = 3 }
        let face = jaw.face()
        let d = jaw.grooveDepth, i = jaw.padInset, r = jaw.layout.input.padDiameter / 2
        #expect(jaw.layout.input.padSlope == slope)
        #expect(abs(i - d * tan(slope.degrees * Double.pi / 180)) < 1e-12)
        let pads = try await PadStyleTests.pads(jaw)
        #expect(pads.count == jaw.padCircleCenters.count)
        let centers = jaw.padCircleCenters.sorted { abs($0.x - $1.x) > 1e-6 ? $0.x < $1.x : $0.y < $1.y }
        for (pad, center) in zip(pads, centers) where Self.clearOfCorners(jaw, center) {
            // The volume of a cone frustum from radius r to r - i, within the circle's polygon
            let expected = Double.pi * d / 3 * (r * r + r * (r - i) + (r - i) * (r - i))
            #expect(abs(pad.volume - expected) < 0.012 * Double.pi * r * r * d, "\(slope): \(pad.volume) vs \(expected)")
            // The full circle at the base
            #expect(abs(pad.bounds.size.x - 2 * r) < 4e-3 * r)
        }
        // At mid height the wall is in by half the inset, at the top by all of it
        let c = centers[0]
        for (y, inset) in [(-d / 2, i / 2), (-0.01, i)] {
            let inside = try await PadStyleTests.probe(face, x: c.x - (r - inset - 0.03), y: y, z: c.y)
            let outside = try await PadStyleTests.probe(face, x: c.x - (r - inset + 0.03), y: y, z: c.y)
            #expect(abs(inside - 1e-6) < 1e-12 && outside < 1e-12, "\(slope) at \(y)")
        }
        // The top face is the inset circle: its area just under the face plane
        let sheet = box(Interval(center: c.x, length: 2 * r + 0.1), Interval(-1e-4, 1), Interval(center: c.y, length: 2 * r + 0.1))
        let top = try await overlapVolume(face, sheet) / 1e-4
        let s = r - i + 0.5e-4 * tan(slope.degrees * Double.pi / 180)
        #expect(abs(top - Double.pi * s * s) < 0.012 * Double.pi * r * r, "\(slope): \(top)")
        // Nothing overhangs: the section shrinks toward the face plane
        var previous = Double.infinity
        for fraction in [0.05, 0.5, 0.95] {
            let slice = box(Interval(center: c.x, length: 2 * r + 0.1), Interval(center: -d + fraction * d, length: 0.002),
                            Interval(center: c.y, length: 2 * r + 0.1))
            let area = try await overlapVolume(face, slice) / 0.002
            #expect(area < previous - 1e-3, "\(slope) at \(fraction)")
            previous = area
        }
    }

    @Test(arguments: cases)
    func `the base layer is the face layer less the groove depth and the jaw keeps its outline`(_ c: (PadArrangement, Double, Double, Double)) async throws {
        let jaw = Self.jaw(c, .degrees30)
        // The Square jaw of the same height: the jaw height the diamond was raised to, if it was
        var square = SprueHolderInput.defaults
        square.grooveWidth = c.2
        square.jawHeight = jaw.layout.input.jawHeight
        let plain = JawDesign(square)
        let input = jaw.layout.input
        let face = try await PadStyleTests.mesh(jaw.face()), plainFace = try await PadStyleTests.mesh(plain.face())
        #expect((face.bounds.minimum - plainFace.bounds.minimum).magnitude < 1e-6, "\(c)")
        #expect((face.bounds.maximum - plainFace.bounds.maximum).magnitude < 1e-6, "\(c)")
        #expect(try await solidVolumes(jaw.face()).count == 1)
        #expect(3 * face.triangles == 2 * face.edges)
        #expect(try await overlapVolume(jaw.face(), jaw.backbone()) < 1e-9)
        // A whole base layer under the pads
        let r = jaw.cornerRadius
        let layer = try await measure(Intersection {
            jaw.face()
            box(Interval(-1, input.width + 1), Interval(-input.faceLayer, -jaw.grooveDepth), Interval(-1, jaw.barZ.upper + 1))
        }).volume
        let area = input.width * jaw.barZ.length - 2 * (r * r - Double.pi * r * r / 4)
        #expect(abs(layer - area * (input.faceLayer - jaw.grooveDepth)) < 0.05)
        #expect(abs(input.faceLayer - jaw.grooveDepth - 2) < 1e-12)
        // The pads stay inside the rounded bar outline: the corners above them are empty
        for x in [0.1, input.width - 0.1] {
            #expect(try await PadStyleTests.probe(jaw.face(), x: x, y: -0.05, z: jaw.barZ.upper - 0.1, size: 0.1) < 1e-12)
        }
        // No two pads touch: every pad is its own solid above the base layer
        #expect(try await PadStyleTests.pads(jaw).count == jaw.padCircleCenters.count)
        // The backbone and the tabs are the default jaw's, and the jaw prints flat with the face up
        #expect(jaw.tabCenters == plain.tabCenters)
        let backbone = try await PadStyleTests.mesh(jaw.backbone()), reference = try await PadStyleTests.mesh(plain.backbone())
        #expect(abs(backbone.volume - reference.volume) < 1e-9)
        let printed = try #require(try await measure(jaw.printOrientation(Union { jaw.backbone(); jaw.face() })).bounds)
        #expect(abs(printed.minimum.z) < 1e-9 && abs(printed.maximum.z - input.insertThickness) < 1e-9)
    }

    // MARK: Validation

    @Test func `the pad diameter is 2 to 12 mm, 5 mm by default, and at least one pad fits`() {
        let d = SprueHolderInput.defaults
        #expect(d.padDiameter == 5 && d.padArrangement == .square)
        #expect(SprueHolderLimits.padDiameter == 2...12)
        func diameter(_ value: Double, _ change: (inout SprueHolderInput) -> Void = { _ in }) -> Double {
            var v = SprueHolderInput.defaults
            v.padStyle = .circular
            v.padDiameter = value
            change(&v)
            return v.validated().padDiameter
        }
        #expect(diameter(1) == 2 && diameter(5) == 5)
        // The default bar of 11.6 mm with the default groove width takes 9.1 mm, a 20 mm jaw the limit
        #expect(abs(diameter(12) - 9.1) < 1e-9)
        #expect(diameter(12) { $0.jawHeight = 20 } == 12 && diameter(20) { $0.jawHeight = 20 } == 12)
        // On the shortest jaw a 3 mm space leaves room for a pad of the bar height less the space
        let low = diameter(12) { $0.jawHeight = 8; $0.grooveWidth = 3 }
        #expect(abs(low - (8 - 0.4 - 3)) < 1e-9)
        var v = SprueHolderInput.defaults
        v.padStyle = .circular
        v.padDiameter = 12
        v.jawHeight = 8
        v.grooveWidth = 3
        let jaw = JawDesign(v)
        #expect(jaw.padCircleCenters.count == 6, "\(jaw.padCircleCenters.count)")
        // Every allowed input keeps at least one pad
        for height in [8.0, 12, 20, 32] {
            for width in [0.4, 1.5, 3] {
                for value in [2.0, 7, 12] {
                    for arrangement in PadArrangement.allCases {
                        var w = SprueHolderInput.defaults
                        w.padStyle = .circular
                        w.padArrangement = arrangement
                        w.jawHeight = height
                        w.grooveWidth = width
                        w.padDiameter = value
                        let validated = w.validated()
                        #expect(!JawDesign(validated).padCircleCenters.isEmpty, "\(height) \(width) \(value)")
                        #expect(String(reflecting: validated.validated()) == String(reflecting: validated))
                    }
                }
            }
        }
        // The rule holds for every style, so the value is ready when the style changes
        var square = SprueHolderInput.defaults
        square.padDiameter = 12
        square.jawHeight = 8
        #expect(abs(square.validated().padDiameter - (8 - 0.4 - 2.5)) < 1e-9)
    }

    @Test func `the slope rule applies to the pad diameter: at least 0.4 mm on top`() {
        func slope(_ diameter: Double, depth: Double, _ asked: PadSlope) -> PadSlope {
            var v = SprueHolderInput.defaults
            v.padStyle = .circular
            v.padDiameter = diameter
            v.grooveDepth = depth
            v.padSlope = asked
            return v.validated().padSlope
        }
        // 2 mm pads 1 mm deep: 45 degrees leaves nothing, 30 degrees 0.85 mm
        #expect(slope(2, depth: 1, .degrees45) == .degrees30)
        #expect(slope(2, depth: 1, .degrees30) == .degrees30)
        // 1.5 mm deep: 30 degrees leaves 0.27 mm, 15 degrees 1.2 mm
        #expect(slope(2, depth: 1.5, .degrees45) == .degrees15)
        #expect(slope(2, depth: 1.5, .degrees30) == .degrees15)
        // The default pads keep every slope
        for asked in PadSlope.allCases { #expect(slope(5, depth: 1, asked) == asked) }
        // The smallest pad of the Circular style is its diameter, whatever the groove counts
        let jaw = Self.jaw { $0.verticalGrooves = 30; $0.grooveWidth = 0.4 }
        #expect(jaw.smallestPadDimension == 5)
        // Sweep: the kept slope leaves 0.4 mm, the next steeper one would not, and validated is idempotent
        for diameter in [2.0, 2.5, 3, 4] {
            for depth in [0.2, 0.6, 1, 1.5] {
                for asked in PadSlope.allCases {
                    var v = SprueHolderInput.defaults
                    v.padStyle = .circular
                    v.padDiameter = diameter
                    v.grooveDepth = depth
                    v.padSlope = asked
                    let w = v.validated()
                    let top = w.padDiameter - 2 * w.padSlope.inset(depth: w.grooveDepth)
                    #expect(w.padSlope == .degrees0 || top >= 0.4 - 1e-9, "\(diameter) \(depth) \(asked)")
                    #expect(w.padSlope.degrees <= asked.degrees)
                    if w.padSlope != asked, let steeper = PadSlope.allCases.first(where: { $0.degrees > w.padSlope.degrees }) {
                        #expect(w.padDiameter - 2 * steeper.inset(depth: w.grooveDepth) < 0.4, "\(diameter) \(depth) \(asked)")
                    }
                    #expect(String(reflecting: w.validated()) == String(reflecting: w))
                }
            }
        }
    }

    @Test func `the styles are Square, Rounded and Circular`() {
        #expect(PadStyle.allCases.map(\.displayName) == ["Square", "Rounded", "Circular"])
        #expect(PadStyle(parameterString: "circular") == .circular)
        // The defaults keep the square pads and the default face
        #expect(SprueHolderInput.defaults.padStyle == .square)
    }

    // MARK: Viewing

    static let viewing: [(PadArrangement, PadSlope)] = PadArrangement.allCases.flatMap { a in PadSlope.allCases.map { (a, $0) } }

    /// Writes the jaw at Circular in each arrangement and slope, at 5, 3, 4 and 8 mm, in print
    /// orientation as 3MF files for the viewer when `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil), arguments: viewing)
    func `write the circular pads for viewing`(_ arrangement: PadArrangement, _ slope: PadSlope) async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        for diameter in [5.0, 3, 4, 8] {
            let jaw = Self.jaw(arrangement, slope) { $0.padDiameter = diameter }
            let name = "jaw circular \(arrangement.rawValue) \(SVG.num(diameter)) \(slope.rawValue)"
            try await ModelFileGenerator.build(named: name) {
                jaw.printOrientation(jaw.backbone()).inPart(name: "Backbone", color: .lightGray)
                jaw.printOrientation(jaw.face()).inPart(name: "Face", color: .crimson)
            }
            .write(to: directory.appending(path: "\(name).3mf"))
        }
    }
}
