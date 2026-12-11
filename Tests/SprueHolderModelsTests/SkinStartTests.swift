import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The rear skin starts at half the base height (`SprueHolderLayout.skinStartZ`), so in every model
/// that has both the lowest point of the skin differs from the lowest point of the core, and the
/// slicers group the two parts as one object. Below the start height the core carries the full rear
/// outline (the footing), so core and skin together keep the outline of a skin down to the bed.
struct SkinStartTests {
    static let heights = Array(stride(from: 4.0, through: 15, by: 1))

    static func input(height: Double) -> SprueHolderInput {
        var input = SprueHolderInput.defaults
        input.height = height
        return input.validated()
    }

    /// Shoelace area, absolute value.
    static func area(_ p: [ProfilePoint]) -> Double {
        var sum = 0.0
        for i in p.indices {
            let a = p[i], b = p[(i + 1) % p.count]
            sum += a.y * b.z - b.y * a.z
        }
        return abs(sum) / 2
    }

    /// A polygon clipped to the half plane above (`above`) or below `z` (Sutherland and Hodgman).
    static func clip(_ polygon: [ProfilePoint], z: Double, above: Bool) -> [ProfilePoint] {
        func keep(_ p: ProfilePoint) -> Bool { above ? p.z >= z : p.z <= z }
        var result: [ProfilePoint] = []
        for i in polygon.indices {
            let a = polygon[i], b = polygon[(i + 1) % polygon.count]
            if keep(a) { result.append(a) }
            if keep(a) != keep(b) {
                let f = (z - a.z) / (b.z - a.z)
                result.append(ProfilePoint(y: a.y + f * (b.y - a.y), z: z))
            }
        }
        return result
    }

    /// The outline of a skin that runs down to the bed: the ribbon between the curve and the
    /// offset curve, and the core under the offset curve.
    static func fullRibbon(_ p: RearProfile) -> [ProfilePoint] { p.curve() + p.offsetCurve().reversed() }
    static func fullCore(_ p: RearProfile) -> [ProfilePoint] {
        [ProfilePoint(y: 0, z: 0), ProfilePoint(y: p.padFront, z: 0)] + p.offsetCurve()
    }

    // MARK: Pure numbers

    @Test(arguments: heights)
    func `the skin starts at half the base height and the core reaches the bed`(_ height: Double) {
        let v = Self.input(height: height), layout = SprueHolderLayout(v), p = RearProfile(layout)
        #expect(layout.skinStartZ == v.height / 2)
        #expect(p.skinStartZ == layout.skinStartZ)
        #expect(abs(p.plainRibbon.map(\.z).min()! - v.height / 2) < 1e-12, "\(height)")
        #expect(abs(p.skinRibbon.map(\.z).min()! - v.height / 2) < 1e-12, "\(height)")
        #expect(p.coreOutline.map(\.z).min()! == 0)
        // The bottom face of the skin is horizontal: from the rear curve to the offset curve
        let start = p.skinStart
        #expect(start.outer.z == layout.skinStartZ && start.inner.z == layout.skinStartZ)
        #expect(start.outer.y < start.inner.y)
        // The core's rear boundary below the start is the rear curve itself, down to the back at the bed
        let surface = p.coreSurface
        #expect(surface.last! == ProfilePoint(y: 0, z: 0))
        let below = p.curve().filter { $0.z < layout.skinStartZ }
        #expect(Array(surface.suffix(below.count)) == below)
    }

    @Test(arguments: heights)
    func `core and skin fill the outline of a skin down to the bed`(_ height: Double) {
        let v = Self.input(height: height), p = RearProfile(SprueHolderLayout(v)), z = v.height / 2
        let ribbon = Self.fullRibbon(p), core = Self.fullCore(p)
        // The ribbon below the start belongs to the core: the full ribbon is the new ribbon plus the
        // PETG footing, and core plus skin is the same area as before
        let footing = Self.area(Self.clip(ribbon, z: z, above: false))
        #expect(footing > 0)
        #expect(abs(Self.area(p.plainRibbon) - Self.area(Self.clip(ribbon, z: z, above: true))) < 1e-6, "\(height)")
        #expect(abs(Self.area(ribbon) - (Self.area(p.plainRibbon) + footing)) < 1e-6, "\(height)")
        #expect(abs(Self.area(p.coreOutline) - (Self.area(core) + footing)) < 1e-6, "\(height)")
        #expect(abs(Self.area(p.coreOutline) + Self.area(p.plainRibbon) - Self.area(core) - Self.area(ribbon)) < 1e-6, "\(height)")
    }

    /// Every input of the key matrix: skin keys 2 to 12 at heights 4 to 15.
    static let keyCases: [(keys: Int, height: Double)] = (2...12).flatMap { n in heights.map { (n, $0) } }

    @Test(arguments: keyCases.indices)
    func `the keys sit on the skin and keep 1 mm of PETG`(_ index: Int) {
        let (keys, height) = Self.keyCases[index]
        var input = SprueHolderInput.defaults
        input.height = height
        input.skinKeys = keys
        let v = input.validated(), layout = SprueHolderLayout(v), p = RearProfile(layout)
        let name = "keys \(keys) height \(height)"
        let floor = layout.skinStartZ + SprueHolderInput.keyWall
        // At least one key, and the count is the one asked for when it fits, else the most that fit
        #expect(v.skinKeys >= 1, "\(name)")
        #expect(v.skinKeys == min(keys, p.maximumKeys(keyDepth: v.keyDepth)), "\(name)")
        #expect(p.teeth.count == v.skinKeys, "\(name)")
        // Every key slot and key lies in the skin region, the key wall above the start height
        for (i, tooth) in p.teeth.enumerated() {
            #expect(tooth.map(\.z).min()! >= floor - 1e-9, "\(name): key \(i) at \(tooth.map(\.z).min()!)")
        }
        // The free ranges the keys take lie there too, at both ends
        for range in p.keyRanges(keyDepth: v.keyDepth) {
            for s in [range.lower, range.upper] {
                let tooth = p.teeth(atArcLengths: [s], keyDepth: v.keyDepth)[0]
                #expect(tooth.map(\.z).min()! >= floor - 1e-6, "\(name): range end \(s)")
            }
        }
        // The 1 mm of core to the cuts under the pad, the pad front and the neighbor slots
        #expect(RearProfileTests.leastCore(v) >= SprueHolderInput.keyWall - 1e-6, "\(name)")
    }

    @Test func `the default key count is the most that fit the skin`() {
        let d = SprueHolderInput.defaults, v = d.validated()
        #expect(v.skinKeys == d.skinKeys && v.keyDepth == d.keyDepth)
        let p = RearProfile(SprueHolderLayout(v))
        #expect(p.maximumKeys(keyDepth: v.keyDepth) == d.skinKeys)
        // The skin covers the curve from the crest down to the start height, a part of the curve
        #expect(p.skinArcLength > 0.5 * p.arcLength && p.skinArcLength < p.arcLength)
        // The keys take only the parts of the skin where their slots keep the 1 mm of core
        #expect(p.usableLength(keyDepth: v.keyDepth) < p.skinArcLength)
    }

    // MARK: Geometry

    /// The volume of core plus skin of the base without fillets, per arm count, measured on the
    /// base whose skin reached the bed (341d99e: its core and skin volumes, summed).
    static let fullSkinVolumes: [Int: Double] = [
        2: 27893.514443942 + 4945.197572030, 3: 27067.753348857 + 4945.197572030,
        4: 32401.202118836 + 6033.368923316, 5: 39391.087484905 + 7379.074161072,
    ]

    @Test(arguments: 2...5)
    func `core and skin together keep the volume of a skin down to the bed`(_ arms: Int) async throws {
        let pieces = FilletTests.pieces(FilletTests.unfilleted(arms: arms))
        let core = try await measure(pieces["core"]!).volume, skin = try await measure(pieces["skin"]!).volume
        let expected = try #require(Self.fullSkinVolumes[arms])
        // The Boolean arithmetic differs by up to 2e-7 mm^3
        #expect(abs(core + skin - expected) < 1e-6, "\(arms) arms: \(core + skin) vs \(expected)")
    }
    /// The base, the assembly and the rear skin test piece as their models build them.
    enum Model: String, CaseIterable, Sendable { case base, assembly, rearSkinPiece, testPlate }

    /// The lowest z of the core and the skin parts of a model, from the mesh bounds of its parts.
    static func lowest(_ model: Model, _ v: SprueHolderInput) async throws -> (core: Double, skin: Double) {
        let design = SprueHolderDesign(v)
        let pieces = TestPieceDesign(v)
        let semantic: PartSemantic = model == .assembly ? .visual : .solid
        let geometry: any Geometry3D
        let coreName: String, skinName: String
        switch model {
        case .base:
            let base = design.base()
            geometry = Union {
                base.core.inPart(name: "Core")
                base.skin.inPart(name: "Skin")
            }
            (coreName, skinName) = ("Core", "Skin")
        case .assembly:
            let parts = design.assembly()
            geometry = Union {
                parts.core.inPart(name: "Core", semantic: .visual)
                parts.skin.inPart(name: "Skin", semantic: .visual)
            }
            (coreName, skinName) = ("Core", "Skin")
        case .rearSkinPiece:
            geometry = pieces.coloredPlate(of: [.rearSkin])
            (coreName, skinName) = ("Test pieces (PETG)", "Rear skin (TPU)")
        case .testPlate:
            geometry = pieces.coloredPlate()
            (coreName, skinName) = ("Test pieces (PETG)", "Rear skin (TPU)")
        }
        let bounds = try await ModelFileGenerator.evaluate { e in
            var result: [String: Double] = [:]
            for (part, g) in await e.parts(of: geometry, ofType: semantic) {
                if let b = await e.bounds(of: g) { result[part.name] = b.minimum.z }
            }
            return result
        }
        return (try #require(bounds[coreName]), try #require(bounds[skinName]))
    }

    @Test(arguments: Model.allCases)
    func `the skin part starts at half the height and the core part at the bed`(_ model: Model) async throws {
        let v = SprueHolderInput.defaults.validated()
        let z = try await Self.lowest(model, v)
        #expect(abs(z.core) < 1e-9, "\(model): core at \(z.core)")
        #expect(abs(z.skin - v.height / 2) < 1e-9, "\(model): skin at \(z.skin)")
        #expect(abs(z.skin - z.core) > 1, "\(model)")
    }

    @Test(arguments: [4.0, 15])
    func `the base parts start apart at the ends of the height range`(_ height: Double) async throws {
        let v = Self.input(height: height)
        let z = try await Self.lowest(.base, v)
        #expect(abs(z.core) < 1e-9 && abs(z.skin - height / 2) < 1e-9, "\(height): \(z)")
    }

    @Test(arguments: [4.0, 8, 15])
    func `the bottom face of the skin rests on the core`(_ height: Double) async throws {
        let v = Self.input(height: height)
        let skin = RearSkinDesign(v), frame = skin.frame, z = frame.layout.skinStartZ
        let lift = 0.01
        for half in Half.allCases {
            let s = skin.geometry(of: half), body = frame.body(of: half)
            // The lowest 0.01 mm of the skin, moved 0.01 mm down, lies in the core everywhere
            let bottom = Intersection {
                s
                box(Interval(-1, v.width + 1), Interval(-1, v.depth + 1), Interval(z, z + lift))
            }
            let layer = try await measure(bottom).volume
            #expect(layer > 0.5 * lift * v.width * v.skinThickness, "\(height) \(half): \(layer)")
            let unsupported = try await measure(bottom.translated(z: -lift).subtracting { body }).volume
            #expect(unsupported < 1e-6, "\(height) \(half): \(unsupported) mm^3 over air")
            #expect(try await overlapVolume(s, body) < 1e-5, "\(height) \(half): overlap")
            // No gap: core and skin fill the outline of a skin down to the bed over the half's own arms
            let both = try await measure(Union { body; s }).volume
            let sum = try await measure(body).volume + measure(s).volume
            #expect(abs(both - sum) <= 1e-3, "\(height) \(half)")
            let p = frame.profile
            for k in frame.layout.workingSlots(of: half) {
                let x = frame.layout.slots[k].expanded(by: -0.1)
                let under = frame.placed(frame.extrudedProfile(p.curve() + [ProfilePoint(y: p.padFront, z: 0)], x: x), for: half)
                #expect(try await measure(under.subtracting { body; s }).volume < 1e-4, "\(height) \(half) arm \(k)")
            }
        }
    }

    @Test func `the rounded rear corners are TPU above the start height and PETG below`() async throws {
        let v = SprueHolderInput.defaults.validated()
        let skin = RearSkinDesign(v), frame = skin.frame, start = frame.layout.skinStartZ
        let r = frame.layout.rearCornerRadius, curve = frame.profile.curve(samples: 400)
        func curveY(atZ z: Double) -> Double { curve.min { abs($0.z - z) < abs($1.z - z) }!.y }
        for half in Half.allCases {
            let s = skin.geometry(of: half), body = frame.body(of: half)
            for (cx, sx) in [(r, -1.0), (v.width - r, 1.0)] {
                for degrees in [15.0, 45.0, 75.0] {
                    let a = degrees * .pi / 180, ux = sx * cos(a), uy = -sin(a)
                    let px = cx + ux * (r - 0.15), py = r + uy * (r - 0.15)
                    for z in [0.5, start - 0.5, start + 0.5, start + 1.5] {
                        // Only where the rounded face is in front of the rear curve at this height
                        guard py > curveY(atZ: z) + 0.2 else { continue }
                        let at = box(Interval(center: px, length: 0.1), Interval(center: half == .a ? py : v.depth - py, length: 0.1),
                                     Interval(center: z, length: 0.1))
                        let (inside, outside) = z > start ? (s, body) : (body, s)
                        #expect(try await overlapVolume(at, inside) > 0.99e-3, "\(half) \(cx) \(degrees) \(z)")
                        #expect(try await overlapVolume(at, outside) < 1e-9, "\(half) \(cx) \(degrees) \(z)")
                    }
                }
            }
        }
    }
}
