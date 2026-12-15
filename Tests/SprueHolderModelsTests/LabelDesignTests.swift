import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// One label of `LabelDesign` and its text (`LabelText`), seated and in print orientation, in both
/// text styles.
struct LabelDesignTests {
    typealias L = SprueHolderLimits
    static let layout = SprueHolderLayout(SprueHolderInput.defaults.validated())
    static func label(_ text: String = "G", _ style: LabelDesign.TextStyle = .inset) -> LabelDesign {
        LabelDesign(layout: layout, text: text, style: style)
    }
    static let styles: [LabelDesign.TextStyle] = [.inset, .raised]

    // MARK: Text

    static func textBounds(_ text: String, maxWidth: Double? = L.labelWidthCap) async throws -> BoundingBox3D {
        try #require(try await measure(LabelText.outline(text, maxWidth: maxWidth).extruded(height: 1)).bounds)
    }

    @Test func `capitals are 11 mm tall, no character is wider than 12 mm, and wide ones are narrowed in X only`() async throws {
        for c in ["H", "E", "G", "A"] {
            let b = try await Self.textBounds(c)
            #expect(abs(b.size.y - 11) < 0.02, "\(c): \(b.size.y)")
            #expect(abs(b.center.x) < 1e-6 && abs(b.center.y) < 1e-6, "\(c) is centered")
        }
        var widths: [String] = []
        for c in ["M", "Q", "Y", "V", "W"] {
            let natural = try await Self.textBounds(c, maxWidth: nil)
            let capped = try await Self.textBounds(c)
            #expect(natural.size.x > 12 && abs(capped.size.x - 12) < 1e-6, "\(c): \(natural.size.x)")
            #expect(abs(capped.size.y - natural.size.y) < 1e-6, "\(c) keeps its height")
            widths.append(String(format: "%@ %.1f", c, natural.size.x))
        }
        print("LABEL TEXT natural widths at the 11 mm cap height: \(widths.joined(separator: ", "))")
        // Narrow characters keep their width
        #expect(abs(try await Self.textBounds("I").size.x - 2.0) < 0.1)
        #expect(abs(try await Self.textBounds("1").size.x - 5.5) < 0.15)
        // Lowercase is not scaled up to the cap height
        #expect(try await Self.textBounds("a").size.y < 10.5)
        for c in (Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ") + Array("0123456789")).map(String.init) {
            #expect(try await Self.textBounds(c).size.x <= 12 + 1e-6, "\(c)")
        }
    }

    // MARK: The plate

    @Test func `the plate is 14 by 13.74 mm, its face from 0.2 above the bed to 0.3 under the crest`() async throws {
        let label = Self.label()
        #expect(abs(label.plateHeight - 13.74) < 0.005 && abs(label.plateHeight - (Self.layout.crestZ - 0.5) / cos(Double.pi / 6)) < 1e-12)
        #expect(abs(label.faceTopZ - 12.1) < 1e-9)
        // The face 5.40 mm behind the back of the base at its bottom edge
        #expect(abs(label.faceBottom.y + 5.40) < 0.01 && abs(label.faceBottom.z - 0.2) < 1e-12, "\(label.faceBottom)")
        // The thinnest plate, along the normal, is 1.6 mm, near z 9.45, and 4.1 at the ledge
        let n = label.faceNormal, d = label.front.offset
        let points = RearProfile(Self.layout).curve(samples: 800).filter { $0.z >= 0.2 && $0.z <= label.faceTopZ }
        let thickness = points.map { (d - ($0.y * n.y + $0.z * n.z) - L.labelBackGap, $0.z) }
        let thinnest = try #require(thickness.min { $0.0 < $1.0 })
        #expect(abs(thinnest.0 - 1.6) < 0.002 && abs(thinnest.1 - 9.45) < 0.15, "\(thinnest)")
        let ledge = try #require(thickness.min { abs($0.1 - 1) < abs($1.1 - 1) })
        print("LABEL plate thickness along the normal: thinnest \(thinnest.0) at z \(thinnest.1), at the ledge \(ledge.0) (face to curve \(ledge.0 + L.labelBackGap))")
        // Face to back, at the sample nearest the ledge
        #expect(abs(ledge.0 - 4.1) < 0.05, "\(ledge)")
        // The face outline: 14.0 wide, rounded 2.0
        let outline = try #require(try await measure(label.plateOutline.extruded(height: 1)).bounds)
        #expect(abs(outline.size.x - 14) < 1e-6 && abs(outline.size.y - label.plateHeight) < 1e-6)
        let area = try await measure(label.plateOutline.extruded(height: 1)).volume
        #expect(abs(area - (14 * label.plateHeight - (4 - Double.pi) * 4)) < 0.05, "\(area)")
    }

    @Test(arguments: styles)
    func `each label body is one solid, and the text part is the text`(_ style: LabelDesign.TextStyle) async throws {
        let label = Self.label("G", style)
        #expect(try await solidVolumes(label.body()).count == 1)
        #expect(try await solidVolumes(label.fused()).count == 1)
        #expect(try await solidVolumes(label.textPart()).count == 1, "a G is one piece")
        #expect(try await overlapVolume(label.body(), label.textPart()) < 1e-6)
        // The seated label stands 0.2 above the bed; its top edge is 0.3 under the crest in both
        // forms: the raised plate is shortened at its top by its relief times tan 30
        let b = try #require(try await measure(label.fused()).bounds)
        #expect(abs(b.minimum.z - 0.2) < 1e-9 && abs(b.size.x - 14) < 1e-9, "\(b)")
        #expect(abs(b.maximum.z - 12.1) < 1e-6 && abs(label.topZ - 12.1) < 1e-9, "\(style): \(b.maximum.z)")
        // 8.10 mm deep at the bottom, face to tail tip (6.27 + 2.7 raised)
        #expect(abs(L.labelTipY - label.faceBottom.y - 8.10) < 0.01)
    }

    @Test func `the inset text is 0.8 deep and its fill is flush with the face`() async throws {
        let label = Self.label()
        let printed = try #require(try await measure(label.printOrientation(label.textPart())).bounds)
        #expect(abs(printed.minimum.z) < 1e-6 && abs(printed.maximum.z - 0.8) < 1e-6, "\(printed)")
        // The fill takes exactly the cavity: the body and the fill are the plain plate
        let plain = try await measure(label.plateAndTail()).volume
        let parts = try await measure(label.body()).volume + (try await measure(label.textPart()).volume)
        #expect(abs(plain - parts) < 1e-3, "\(plain) \(parts)")
    }

    @Test func `the raised text stands 0.6 on a 0.4 hull inside a 0.8 border that reaches the bed`() async throws {
        let label = Self.label("G", .raised)
        let body = label.printOrientation(label.body()), text = label.printOrientation(label.textPart())
        let t = try #require(try await measure(text).bounds)
        #expect(abs(t.minimum.z) < 1e-6 && abs(t.maximum.z - 0.6) < 1e-6, "\(t)")
        let b = try #require(try await measure(body).bounds)
        #expect(abs(b.minimum.z) < 1e-6)
        // Below the hull only the border: the plate outline less the outline inset by 0.8
        func slab(_ z: Interval) -> any Geometry3D { box(Interval(-10, 10), Interval(-10, 10), z) }
        let ring = 14 * label.plateHeight - (4 - Double.pi) * 4 - (12.4 * (label.plateHeight - 1.6) - (4 - Double.pi) * 1.44)
        let low = try await overlapVolume(body, slab(Interval(0, 0.6)))
        #expect(abs(low - ring * 0.6) < 0.02 * ring * 0.6, "\(low) \(ring * 0.6)")
        // The hull is the convex hull of the text, 0.4 high, under it
        let hull = try await overlapVolume(body, slab(Interval(0.6, 1.0))) - ring * 0.4
        let hullArea = try await measure(label.textOutline.convexHull().extruded(height: 1)).volume
        #expect(abs(hull - hullArea * 0.4) < 0.02 * hullArea * 0.4, "\(hull) \(hullArea * 0.4)")
        // Printed 7.62 mm high, 1.0 more than the inset label
        let inset = Self.label()
        let ib = try #require(try await measure(inset.printOrientation(inset.body())).bounds)
        #expect(abs(ib.size.z - 6.62) < 0.01 && abs(b.size.z - 7.62) < 0.01, "\(ib.size.z) \(b.size.z)")
    }

    // MARK: Print orientation

    @Test(arguments: styles)
    func `a label prints face down on its plate outline, the text mirrored from above`(_ style: LabelDesign.TextStyle) async throws {
        let label = Self.label("G", style)
        let b = try #require(try await measure(label.printOrientation(label.fused())).bounds)
        #expect(abs(b.minimum.z) < 1e-6)
        #expect(abs(b.size.x - 14) < 1e-6 && abs(b.size.y - label.plateHeight) < 1e-6, "\(b)")
        #expect(abs(b.center.x) < 1e-6 && abs(b.center.y) < 1e-6)
        // The printed point of the face center is on the bed at the origin
        let c = label.front.center
        let p = label.printPoint(Vector3D(0, c.y, c.z))
        #expect(abs(p.x) < 1e-9 && abs(p.y) < 1e-9 && abs(p.z - (style == .inset ? 0 : 1.0)) < 1e-9)
        // Seated, the text reads from behind the holder: an L has its stem at the left (-X seen
        // from behind, where +X is to the right) and its foot at the bottom. Printed face down it
        // keeps its X, and its foot points along -Y up the bed, so seen from above it is mirrored
        let l = Self.label("L", style)
        let text = l.textPart()
        func volume(_ g: any Geometry3D, x: Interval, y: Interval = Interval(-20, 20), z: Interval = Interval(-1, 20)) async throws -> Double {
            try await overlapVolume(g, box(x, y, z))
        }
        let left = try await volume(text, x: Interval(-10, -1)), right = try await volume(text, x: Interval(1, 10))
        #expect(left > 2 * right, "the stem is at the left: \(left) \(right)")
        let low = try await volume(text, x: Interval(1, 10), z: Interval(-1, 4))
        #expect(abs(low - right) < 1e-6, "the foot is at the bottom")
        let printed = l.printOrientation(text)
        #expect(abs(try await volume(printed, x: Interval(-10, -1)) - left) < 1e-6)
        // The bottom of the face lies at +Y on the bed: the foot there
        #expect(abs(try await volume(printed, x: Interval(1, 10), y: Interval(2, 20)) - right) < 1e-6)
    }

    @Test(arguments: styles)
    func `nothing of a label hangs over in print orientation but the bumps and the bridged faces`(_ style: LabelDesign.TextStyle) async throws {
        let label = Self.label("G", style)
        let centers = [1.0, -1.0].map { label.printPoint(LabelSlots.bumpFoot(side: $0)) }
        let bridged: [Double] = style == .inset ? [label.insetDepth] : [label.raisedHeight, label.hullHeight + label.raisedHeight]
        for multiMaterial in [true, false] {
            let geometry = multiMaterial ? label.printOrientation(label.body()) : label.printOrientation(label.fused())
            let triangles = try await MeshReader.triangles(of: geometry)
            var worst = 0.0, counted = 0
            for t in triangles {
                let n = t.normal
                guard n.z < -1e-6, t.area > 1e-8 else { continue }
                let zs = [t.a.z, t.b.z, t.c.z]
                // On the bed, or a horizontal bridge at one of the bridged heights
                if zs.allSatisfy({ abs($0) < 1e-6 }) { continue }
                if bridged.contains(where: { h in zs.allSatisfy { abs($0 - h) < 1e-6 } }) { continue }
                // On a detent bump
                if [t.a, t.b, t.c].allSatisfy({ v in centers.contains { (v - $0).magnitude < LabelSlots.bumpReach + 0.01 } }) { continue }
                counted += 1
                worst = max(worst, asin(min(1, -n.z)) * 180 / .pi)
            }
            print("OVERHANG label \(style) multi-material \(multiMaterial): the steepest downward face is \(worst) degrees past vertical over \(counted) faces")
            #expect(worst <= 45, "\(style) \(multiMaterial): \(worst)")
            #expect(counted > 0, "the tail flanks face down a little")
        }
    }

    @Test func `in print orientation the bump overhangs at most 63.5 degrees, on two small diagonal facets`() async throws {
        let label = Self.label("G")
        let tail = Polygon(LabelSlots.tailSection).extruded(height: 20)
        var worst = 0.0, faces: [Double] = []
        for side in [1.0, -1.0] {
            // The bump as the label prints it, outside the tail: its faces that face down
            let cone = label.printOrientation(LabelSlots.bump(side: side).subtracting { tail })
            for t in try await MeshReader.triangles(of: cone) where t.normal.z < -1e-6 && t.area > 1e-9 {
                let angle = Foundation.asin(min(1, -t.normal.z)) * 180 / .pi
                worst = max(worst, angle)
                if !faces.contains(where: { abs($0 - angle) < 1e-6 }) { faces.append(angle) }
            }
        }
        print("OVERHANG bump in print orientation: \(faces.sorted().map { String(format: "%.1f", $0) }) degrees past vertical")
        // The facet toward the plate and up, a triangle 0.22 deep; the flank itself is 12.95
        #expect(abs(worst - 63.46) < 0.01, "\(worst)")
        #expect(faces.contains { abs($0 - 12.95) < 0.01 } && faces.contains { abs($0 - 44.77) < 0.01 }, "\(faces)")
        // The bump stays one solid with the label body
        #expect(try await solidVolumes(label.body()).count == 1)
    }
}

/// The triangles of a geometry, read from its 3MF.
enum MeshReader {
    struct Triangle {
        let a: Vector3D, b: Vector3D, c: Vector3D
        var cross: Vector3D {
            let u = b - a, v = c - a
            return Vector3D(u.y * v.z - u.z * v.y, u.z * v.x - u.x * v.z, u.x * v.y - u.y * v.x)
        }
        var normal: Vector3D { cross / max(cross.magnitude, 1e-12) }
        var area: Double { cross.magnitude / 2 }
    }

    /// The triangles of every object of the 3MF of `geometry`, by object name.
    static func meshes(of geometry: any Geometry3D) async throws -> [String: [Triangle]] {
        let file = try await ModelFileGenerator.build(named: "mesh") { geometry }
        let directory = FileManager.default.temporaryDirectory.appending(path: "label-mesh-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let path = directory.appending(path: "model.3mf")
        try await file.data().write(to: path)
        let unzip = Process()
        unzip.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        unzip.arguments = ["-o", "-q", path.path, "-d", directory.path]
        try unzip.run()
        unzip.waitUntilExit()
        var result: [String: [Triangle]] = [:]
        let files = try FileManager.default.contentsOfDirectory(at: directory.appending(path: "3D"), includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "model" }
        for file in files {
            let model = try XMLDocument(contentsOf: file)
            for case let object as XMLElement in try model.nodes(forXPath: "//*[local-name()='object']") {
                let vertices = try object.nodes(forXPath: ".//*[local-name()='vertex']").compactMap { node -> Vector3D? in
                    guard let e = node as? XMLElement else { return nil }
                    func value(_ name: String) -> Double { Double(e.attribute(forName: name)?.stringValue ?? "") ?? 0 }
                    return Vector3D(value("x"), value("y"), value("z"))
                }
                let triangles = try object.nodes(forXPath: ".//*[local-name()='triangle']").compactMap { node -> Triangle? in
                    guard let e = node as? XMLElement else { return nil }
                    func index(_ name: String) -> Int { Int(e.attribute(forName: name)?.stringValue ?? "") ?? 0 }
                    return Triangle(a: vertices[index("v1")], b: vertices[index("v2")], c: vertices[index("v3")])
                }
                if !triangles.isEmpty {
                    result[object.attribute(forName: "name")?.stringValue ?? "", default: []] += triangles
                }
            }
        }
        return result
    }

    static func triangles(of geometry: any Geometry3D) async throws -> [Triangle] {
        try await meshes(of: geometry).values.flatMap { $0 }
    }
}
