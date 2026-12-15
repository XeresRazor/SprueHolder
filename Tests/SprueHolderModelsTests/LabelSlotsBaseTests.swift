import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The label slots in the base (docs/superpowers/specs/2026-12-14-sprue-labels-design.md): three
/// slots per spine at the fixed pitch, centered, cut into the core and the skin of both halves;
/// the strips that take the skin; the rear corners; the fit rules of `validated()`; the page's
/// Base description; and the base with Label slots off, which is the base without slots.
struct LabelSlotsBaseTests {
    typealias L = SprueHolderLimits

    /// The release page's input at a number of spring sections, with the slots on or off.
    static func input(sections: Int, slots: Bool = true) -> SprueHolderInput {
        var input = SprueHolderInput.defaults
        input.armsPerHalf = sections
        input.width = SprueHolderInput.width(forSections: sections)
        input.labelSlots = slots
        return input
    }

    static func measured(_ g: any Geometry3D) async throws -> (volume: Double, points: Int, triangles: Int, bounds: BoundingBox3D) {
        try await ModelFileGenerator.evaluate { e in
            let m = await e.measurements(of: g)
            return (await m.volume, m.pointCount, m.triangleCount, m.boundingBox!)
        }
    }

    typealias Row = (sections: Int, piece: String, volume: Double, points: Int, triangles: Int, min: [Double], max: [Double])

    /// The base before the label slots, recorded from the code before they were added (5ef848a):
    /// the core and the skin at the defaults of 2, 3 and 4 sections.
    static let withoutSlots: [Row] = [
        (2, "core", 20422.580057774, 5963, 11950, [0, 0, 0], [47.350000001490116, 64.349999999998559, 10.700000002980232]),
        (3, "core", 28068.232967595, 8478, 16996, [0, 0, 0], [65.900000000000006, 64.34999999999927, 10.700000002980232]),
        (4, "core", 35775.001343950, 10958, 21972, [0, 0, 0], [85, 64.349999999999568, 10.700000002980232]),
        (2, "skin", 3747.786839489, 1107, 2202, [0, 0.27250614762306213, 4], [47.350000000000001, 64.077493852376932, 12.399999998509884]),
        (3, "skin", 5215.496234594, 1105, 2194, [0, 0.27250614762306213, 4], [65.900000000000006, 64.077493852376932, 12.399999998509884]),
        (4, "skin", 6726.722619964, 1080, 2152, [0, 0.27250614762306213, 4], [85, 64.077493852376932, 12.399999998509884]),
    ]

    /// The base with its six label slots at the defaults of 2, 3 and 4 sections. The core gains the
    /// strips less the grooves and reaches the curve up to the strip top (z 11.70); the skin loses
    /// the strips; the size of the base does not change.
    static let withSlots: [Row] = [
        (2, "core", 20519.026688699, 7213, 14526, [0, 0, 0], [47.350000001490116, 64.349999999998559, 11.696968659758568]),
        (3, "core", 28167.824129902, 9695, 19534, [0, 0, 0], [65.900000000000006, 64.34999999999927, 11.696968659758568]),
        (4, "core", 35874.592506251, 12187, 24526, [0, 0, 0], [85, 64.349999999999568, 11.696968659758568]),
        (2, "skin", 2998.276064051, 1527, 3038, [0, 0.27250614762306213, 4], [47.350000000000001, 64.077493852376932, 12.399999998509884]),
        (3, "skin", 4462.840927773, 1606, 3196, [0, 0.27250614762306213, 4], [65.900000000000006, 64.077493852376932, 12.399999998509884]),
        (4, "skin", 5974.067313143, 1585, 3162, [0, 0.27250614762306213, 4], [85, 64.077493852376932, 12.399999998509884]),
    ]

    /// The core vertices of the base with its label slots when the detent was a sphere cap (abd40ac),
    /// at 2, 3 and 4 sections: the octagon cone takes most of them away.
    static let sphereCoreVertices = [2: 21549, 3: 24024, 4: 26525]

    @Test(arguments: 2...4)
    func `the octagon detent leaves the core with far fewer vertices than the sphere caps did`(_ sections: Int) {
        let core = Self.withSlots.first { $0.sections == sections && $0.piece == "core" }!
        let plain = Self.withoutSlots.first { $0.sections == sections && $0.piece == "core" }!
        // A loose upper bound: under 60 percent of the sphere version (7213, 9695 and 12187 at the
        // octagon), and the slots add under 2000 vertices to the core of the base without them
        #expect(Double(core.points) < 0.6 * Double(Self.sphereCoreVertices[sections]!), "\(core.points)")
        #expect(core.points - plain.points < 2000, "\(core.points - plain.points)")
    }

    static func check(_ rows: [Row], sections: Int, slots: Bool) async throws {
        let base = SprueHolderDesign(Self.input(sections: sections, slots: slots)).base()
        for row in rows where row.sections == sections {
            let m = try await Self.measured(row.piece == "core" ? base.core : base.skin)
            let name = "\(sections) sections, slots \(slots), \(row.piece)"
            #expect(abs(m.volume - row.volume) < 1e-6, "\(name): volume \(m.volume)")
            #expect(m.points == row.points && m.triangles == row.triangles, "\(name): \(m.points) vertices, \(m.triangles) triangles")
            let lo = [m.bounds.minimum.x, m.bounds.minimum.y, m.bounds.minimum.z]
            let hi = [m.bounds.maximum.x, m.bounds.maximum.y, m.bounds.maximum.z]
            for i in 0..<3 {
                #expect(abs(lo[i] - row.min[i]) < 1e-9 && abs(hi[i] - row.max[i]) < 1e-9, "\(name): bounds \(lo) \(hi)")
            }
        }
    }

    @Test(arguments: 2...4)
    func `with Label slots off the base is the base without slots, exactly`(_ sections: Int) async throws {
        try await Self.check(Self.withoutSlots, sections: sections, slots: false)
        // Nothing else of the input changes with the switch
        var on = Self.input(sections: sections).validated(), off = Self.input(sections: sections, slots: false).validated()
        #expect(on.labelSlots && !off.labelSlots)
        on.labelSlots = false
        off.labelSlots = false
        #expect(String(reflecting: on) == String(reflecting: off))
        #expect(SprueHolderLayout(off).labelSlotCenters.isEmpty)
    }

    @Test(arguments: 2...4)
    func `with Label slots on at the defaults the base has the recorded numbers and keeps its size`(_ sections: Int) async throws {
        try await Self.check(Self.withSlots, sections: sections, slots: true)
        for (a, b) in zip(Self.withSlots.filter { $0.sections == sections }, Self.withoutSlots.filter { $0.sections == sections }) {
            // The size: the width, the depth and the crest do not change
            #expect(a.min == b.min && a.max[0] == b.max[0] && a.max[1] == b.max[1])
            if a.piece == "skin" { #expect(a.max[2] == b.max[2] && a.volume < b.volume) }
        }
        // The core reaches the rear curve up to the strip top, still under the crest; the strip is
        // the sampled skin ribbon, which meets the exact strip top within 0.001 mm
        let top = LabelSlots(profile: RearProfile(SprueHolderLayout(Self.input(sections: sections).validated())), clearance: 0.25).stripTop.outer
        #expect(abs(Self.withSlots.first { $0.sections == sections && $0.piece == "core" }!.max[2] - top.z) < 1e-3)
    }

    // MARK: Position and pitch

    @Test func `three slots per spine at the 16 mm pitch, centered on 2, 3 and 4 sections`() {
        let expected: [Int: [Double]] = [2: [7.675, 23.675, 39.675], 3: [16.95, 32.95, 48.95], 4: [26.5, 42.5, 58.5]]
        for sections in 2...4 {
            let layout = SprueHolderLayout(Self.input(sections: sections).validated())
            let centers = layout.labelSlotCenters, w = layout.input.width
            #expect(centers.count == 3 && zip(centers, expected[sections]!).allSatisfy { abs($0 - $1) < 1e-9 }, "\(centers)")
            #expect(zip(centers, centers.dropFirst()).allSatisfy { abs($1 - $0 - L.labelPitch) < 1e-12 })
            // Symmetric about the middle, so half B's turned set is the same set
            #expect(zip(centers, centers.reversed()).allSatisfy { abs($0 + $1 - w) < 1e-9 })
            // The plates' side margin of the spec
            let margin = centers[0] - L.labelPlateWidth / 2
            #expect(abs(margin - [2: 0.675, 3: 9.95, 4: 19.5][sections]!) < 1e-9, "\(margin)")
        }
    }

    /// A small cube at a point.
    static func probe(_ x: Double, _ y: Double, _ z: Double, size: Double = 0.05) -> any Geometry3D {
        box(Interval(center: x, length: size), Interval(center: y, length: size), Interval(center: z, length: size))
    }

    @Test(arguments: 2...4)
    func `the grooves, dimples and strips are cut into both halves, half B turned about the center`(_ sections: Int) async throws {
        let design = SprueHolderDesign(Self.input(sections: sections))
        let base = design.base(), layout = design.layout, v = layout.input
        let slot = LabelSlots(profile: RearProfile(layout), clearance: v.labelClearance)
        let full = 0.05 * 0.05 * 0.05
        func at(_ half: Half, _ x: Double, _ y: Double, _ z: Double) -> any Geometry3D {
            half == .a ? Self.probe(x, y, z) : Self.probe(v.width - x, v.depth - y, z)
        }
        for half in Half.allCases {
            for c in layout.labelSlotCenters {
                // In the groove, in front of its floor: empty from the ledge up; behind the floor: core
                for z in [1.2, 4.0, 8.0] {
                    #expect(try await overlapVolume(at(half, c, slot.floorY - 0.05, z), Union { base.core; base.skin }) < 1e-12, "\(half) \(c) z \(z)")
                    #expect(abs(try await overlapVolume(at(half, c, slot.floorY + 0.05, z), base.core) - full) < 1e-9, "\(half) \(c) floor z \(z)")
                }
                // The ledge under the groove
                #expect(abs(try await overlapVolume(at(half, c, 1.5, 0.9), base.core) - full) < 1e-9)
                // A dimple in the flank beside the bump center
                let bump = LabelSlots.bumpFoot(side: 1)
                let flank = slot.grooveHalfWidth(atY: bump.y)
                #expect(try await overlapVolume(at(half, c + flank + 0.15, bump.y, bump.z), base.core) < 1e-12, "dimple \(half) \(c)")
                #expect(abs(try await overlapVolume(at(half, c + flank + 0.15, bump.y, bump.z + 1.3), base.core) - full) < 1e-9)
                // In the strip, beside the groove, just inside the rear curve above the skin start:
                // core, no skin
                let y = 1.4, z = 7.0
                #expect(abs(try await overlapVolume(at(half, c + 4.0, y, z), base.core) - full) < 1e-9, "strip \(half) \(c)")
                #expect(try await overlapVolume(at(half, c + 4.0, y, z), base.skin) < 1e-12)
                // Beside the strip, the same point is skin
                #expect(abs(try await overlapVolume(at(half, c + 5.0, y, z), base.skin) - full) < 1e-9, "beside \(half) \(c)")
            }
        }
    }

    @Test(arguments: 2...4)
    func `the core and each skin are one solid, the skin starts at half the base height and they do not overlap`(_ sections: Int) async throws {
        let base = SprueHolderDesign(Self.input(sections: sections)).base()
        #expect(try await solidVolumes(base.core).count == 1)
        // Each half's skin is one piece: a band along the crest with fingers between the strips
        #expect(try await solidVolumes(base.skin).count == 2)
        #expect(try await overlapVolume(base.core, base.skin) < 1e-5)
        let core = try #require(try await measure(base.core).bounds), skin = try #require(try await measure(base.skin).bounds)
        #expect(abs(core.minimum.z) < 1e-9 && abs(skin.minimum.z - SprueHolderInput.defaults.height / 2) < 1e-9)
    }

    @Test(arguments: 2...4)
    func `nothing but the strips and the grooves changes: pad, relief, lanes, springs, end arms and keys stay`(_ sections: Int) async throws {
        let on = SprueHolderDesign(Self.input(sections: sections)), off = SprueHolderDesign(Self.input(sections: sections, slots: false))
        let a = on.base(), b = off.base(), frame = on.frame
        let zones = Union {
            for half in Half.allCases {
                frame.labelStripSlabs(of: half)
                frame.labelGrooves(of: half)
            }
        }
        for (name, x, y) in [("core", a.core, b.core), ("skin", a.skin, b.skin)] {
            let gained = try await measure(x.subtracting { y }.subtracting { zones }).volume
            let lost = try await measure(y.subtracting { x }.subtracting { zones }).volume
            #expect(gained < 1e-5 && lost < 1e-5, "\(sections) sections, \(name): \(gained) \(lost)")
        }
        // The springs and the key counts are those of the base without slots
        #expect(try await abs(measure(on.frame.springs()).volume - measure(off.frame.springs()).volume) < 1e-9)
        #expect(on.frame.profile.teeth.count == off.frame.profile.teeth.count && on.frame.profile.teeth.count == 2)
        // Control: the zones are not the whole base
        #expect(try await measure(a.core.subtracting { zones }).volume > 0.3 * Self.withSlots[0].volume)
    }

    // MARK: Walls, keys and the rear corners

    @Test(arguments: [0.05, 0.25, 0.6])
    func `the walls of the slots keep 1 mm of core at every clearance`(_ c: Double) {
        let profile = RearProfile(SprueHolderLayout(SprueHolderInput.defaults.validated()))
        let slot = LabelSlots(profile: profile, clearance: c), wall = SprueHolderInput.keyWall
        // The floor to the lanes of the other half, from y = spine
        #expect(profile.spineThickness - slot.floorY >= wall - 1e-9)
        // The groove and the dimples to the strip edges
        #expect(L.labelStripWidth / 2 - slot.floorWidth / 2 >= wall)
        #expect(L.labelStripWidth / 2 - slot.dimpleOuterX >= wall)
        // The top of the floor to the skin
        #expect(slot.stripHoldsGroove)
        // The outer grooves clear of the rear corner rounding on 2 sections: 0.51 mm at 0.25, 0.29 at 0.6
        let clear = SprueHolderInput.defaults.width / 2 - L.labelPitch - slot.floorWidth / 2 - SprueHolderInput.defaults.rearRadius
        #expect(clear > 0, "\(clear)")
        if c == 0.25 { #expect(abs(clear - 0.51) < 0.005, "\(clear)") }
        if c == 0.6 { #expect(abs(clear - 0.29) < 0.01, "\(clear)") }
    }

    @Test func `the strips cut the lower key into the segments of the spec and leave the upper key whole`() async throws {
        // At the defaults the lower key runs x 5 to 42.35 and the strips cut it into two 7 mm
        // segments per half; the upper key lies above the strip top and runs on across the width
        let layout = SprueHolderLayout(SprueHolderInput.defaults.validated())
        let keys = layout.keyX, strips = layout.labelSlotCenters.map(LabelSlots.stripX(at:))
        #expect(abs(keys.lower - 5) < 1e-9 && abs(keys.upper - 42.35) < 1e-9)
        var segments: [Interval] = []
        var start = keys.lower
        for s in strips {
            if s.lower > start { segments.append(Interval(start, s.lower)) }
            start = max(start, s.upper)
        }
        if keys.upper > start { segments.append(Interval(start, keys.upper)) }
        #expect(segments.count == 2 && segments.allSatisfy { abs($0.length - 7) < 1e-9 }, "\(segments)")
        #expect(abs(segments[0].lower - 12.175) < 1e-9 && abs(segments[1].upper - 35.175) < 1e-9)
        let profile = RearProfile(layout), slot = LabelSlots(profile: profile, clearance: 0.25)
        let lower = profile.teeth.min { $0.map(\.z).max()! < $1.map(\.z).max()! }!
        let upper = profile.teeth.max { $0.map(\.z).min()! < $1.map(\.z).min()! }!
        // The lower key lies below the skin's end face at the strip top, the upper key wholly beyond it
        let t = profile.section(atY: profile.spineThickness).tangent, o = slot.stripTop.outer
        func side(_ p: ProfilePoint) -> Double { (p.y - o.y) * t.y + (p.z - o.z) * t.z }
        #expect(lower.allSatisfy { side($0) > 0 } && upper.allSatisfy { side($0) < 0 })
        // In the base: the lower key is skin between the strips and core inside them; the upper is skin across
        let base = SprueHolderDesign(.defaults).base()
        let lc = ProfilePoint(y: lower.map(\.y).reduce(0, +) / 4, z: lower.map(\.z).reduce(0, +) / 4)
        let uc = ProfilePoint(y: upper.map(\.y).reduce(0, +) / 4, z: upper.map(\.z).reduce(0, +) / 4)
        let full = 0.05 * 0.05 * 0.05
        #expect(abs(try await overlapVolume(Self.probe(15.675, lc.y, lc.z), base.skin) - full) < 1e-9)
        #expect(abs(try await overlapVolume(Self.probe(11.5, lc.y, lc.z), base.core) - full) < 1e-9)
        #expect(abs(try await overlapVolume(Self.probe(7.675 + 4, uc.y, uc.z), base.skin) - full) < 1e-9)
    }

    @Test func `the outer strips form the rounded rear corners in PETG and the plates stand off them`() async throws {
        // 2 sections: the outer strips reach 0.825 mm into the 4 mm corner zone
        let d = SprueHolderInput.defaults, r = d.rearRadius
        let strip = LabelSlots.stripX(at: SprueHolderLayout(d.validated()).labelSlotCenters[0])
        #expect(abs((r - strip.lower) - 0.825) < 1e-9)
        // The rounding takes at most 0.09 mm of depth from the strip, at its edge
        let taken = r - (r * r - (r - strip.lower) * (r - strip.lower)).squareRoot()
        #expect(taken < 0.09 && taken > 0.08, "\(taken)")
        // A plate stands off the rounded corner by up to 1.78 mm at its edge, 0.675 mm from the side
        let edge = strip.center - L.labelPlateWidth / 2
        let standOff = r - (r * r - (r - edge) * (r - edge)).squareRoot()
        #expect(abs(edge - 0.675) < 1e-9 && abs(standOff - 1.78) < 0.005, "\(standOff)")
        // In the base, both halves: the corner zone has the same rounded outline as without slots, the
        // strip is PETG there and the skin's corner band ends at the strip face
        let on = SprueHolderDesign(d).base(), off = SprueHolderDesign(Self.input(sections: 2, slots: false)).base()
        for half in Half.allCases {
            let back = half == .a ? Interval(-1, r) : Interval(d.depth - r, d.depth + 1)
            let corners = [Interval(-1, r), Interval(d.width - r, d.width + 1)]
            for xs in corners {
                let zone = box(xs, back, Interval(-1, 20))
                let a = try await overlapVolume(Union { on.core; on.skin }, zone), b = try await overlapVolume(Union { off.core; off.skin }, zone)
                #expect(abs(a - b) < 0.01, "\(half) corner: \(a) \(b)")
                // Inside the strip in the corner zone there is no skin
                let inStrip = xs.lower < 0 ? Interval(strip.lower, r) : Interval(d.width - r, d.width - strip.lower)
                #expect(try await overlapVolume(on.skin, box(inStrip, back, Interval(-1, 20))) < 1e-6, "\(half)")
                // Beside the strip the skin wraps the corner
                let outside = xs.lower < 0 ? Interval(-1, strip.lower) : Interval(d.width - strip.lower, d.width + 1)
                #expect(try await overlapVolume(on.skin, box(outside, back, Interval(-1, 20))) > 0.1, "\(half)")
            }
        }
    }

    // MARK: The fit rules of validated()

    @Test func `each fit rule turns the slots off and the Base description names the reason`() {
        let cases: [(String, LabelSlots.Misfit, (inout SprueHolderInput) -> Void)] = [
            ("narrow", .narrow, { $0.width = 40; $0.tabWidth = 4; $0.endArmWidth = 2 }),
            ("corner", .corner, { $0.rearRadius = 5 }),
            ("spine", .spine, { $0.spineThickness = 3.5 }),
            ("tail", .tail, { $0.spineThickness = 15 }),
            ("plate", .plate, { $0.height = 7 }),
            ("strip", .strip, { $0.spineThickness = 3.5 }),
        ]
        for (name, misfit, edit) in cases {
            var input = SprueHolderInput.defaults
            edit(&input)
            let v = input.validated()
            var on = v
            on.labelSlots = true
            #expect(!v.labelSlots, "\(name)")
            #expect(LabelSlots.misfits(SprueHolderLayout(on)).contains(misfit), "\(name): \(LabelSlots.misfits(SprueHolderLayout(on)))")
            let text = SprueHolderDesign(input).baseDescription(labelSlotsRequested: true)
            #expect(text.contains("The label slots are left out: ") && text.contains(misfit.reason), "\(name): \(text)")
            // Validation is idempotent
            #expect(v.validated().labelSlots == v.labelSlots)
        }
        // The defaults fit, and the description says how to use the slots
        #expect(LabelSlots.misfits(SprueHolderLayout(SprueHolderInput.defaults.validated())).isEmpty)
        let d = SprueHolderDesign(.defaults)
        #expect(d.baseDescription(labelSlotsRequested: true).contains("Each spine has three label slots 16 mm apart"))
        #expect(d.baseDescription(labelSlotsRequested: true).contains("The Label clearance is 0.25 mm."))
        #expect(SprueHolderDesign(Self.input(sections: 2, slots: false)).baseDescription(labelSlotsRequested: false)
            .hasSuffix("The spines have no label slots: the Label slots setting is off."))
        // Two reasons are joined
        var both = SprueHolderInput.defaults
        both.spineThickness = 3.5
        #expect(SprueHolderDesign(both).baseDescription(labelSlotsRequested: true).contains("\(LabelSlots.Misfit.spine.reason) and \(LabelSlots.Misfit.strip.reason)."))
        for text in LabelSlots.Misfit.allCases.map(\.reason) + [d.baseDescription(labelSlotsRequested: true)] {
            #expect(!text.contains("\u{2014}") && !text.lowercased().contains("ledge"))
        }
    }

    @Test func `the clearance is kept in its range and the release page always fits the slots`() {
        for c in [0.0, 0.05, 0.25, 0.6, 1.0] {
            var input = SprueHolderInput.defaults
            input.labelClearance = c
            #expect(input.validated().labelClearance == min(max(c, 0.05), 0.6))
        }
        // Every spring section count of the release page at every Label clearance: the slots fit
        for sections in L.springSections {
            for step in 1...12 {
                var input = Self.input(sections: sections)
                input.labelClearance = Double(step) * 0.05
                let v = input.validated()
                #expect(v.labelSlots && LabelSlots.misfits(SprueHolderLayout(v)).isEmpty, "\(sections) sections, \(input.labelClearance)")
            }
        }
    }

    /// Every rule `misfits(_:)` checks, measured afresh, for a base whose slots are on.
    static func slotProblems(_ v: SprueHolderInput) -> [String] {
        let layout = SprueHolderLayout(v), profile = RearProfile(layout)
        let slot = LabelSlots(profile: profile, clearance: v.labelClearance), wall = SprueHolderInput.keyWall
        var problems: [String] = []
        if 2 * L.labelPitch + L.labelPlateWidth > v.width + 1e-9 { problems.append("plates past the sides") }
        if layout.labelSlotCenters[0] - slot.floorWidth / 2 < v.rearRadius - 1e-9 { problems.append("groove in a corner") }
        if profile.spineThickness - (L.labelTipY + L.labelClearance.upperBound / 2) < wall - 1e-9 { problems.append("floor near the lanes") }
        if slot.runoutZ - L.labelLedgeZ < 6 - 1e-9 { problems.append("tail short") }
        if (profile.crestZ - 0.5) / cos(Double.pi / 6) < LabelText.capHeight + 2 - 1e-9 { problems.append("plate short") }
        let top = slot.stripTop
        if abs(top.outer.y - v.spineThickness) > 1e-6 || top.outer.z >= profile.crestZ - 1e-9 { problems.append("strip top off the curve") }
        if top.inner.z <= profile.skinStartZ { problems.append("strip below the skin start") }
        let f = (y: slot.floorY, z: slot.runoutZ)
        if ((f.y - top.inner.y) * (f.y - top.inner.y) + (f.z - top.inner.z) * (f.z - top.inner.z)).squareRoot() < wall - 1e-9 {
            problems.append("floor top near the skin")
        }
        return problems
    }

    @Test func `over the page ranges the slots are on exactly where every rule holds`() {
        var on = 0, off = 0
        for sections in L.springSections {
            for thumbrest in [3.0, 4, 15] {
                for depth in [30.0, 64.35, 120] {
                    for height in [4.0, 8, 15] {
                        for skin in [0.8, 1.7, 3] {
                            for z in [0.15, 0.6] {
                                var input = Self.input(sections: sections)
                                (input.thumbrestHeight, input.depth, input.height, input.skinThickness, input.zClearance) = (thumbrest, depth, height, skin, z)
                                let v = input.validated()
                                var asked = v
                                asked.labelSlots = true
                                let misfits = LabelSlots.misfits(SprueHolderLayout(asked))
                                let name = "\(sections) sections, thumbrest \(thumbrest), depth \(depth), height \(height), skin \(skin), z \(z)"
                                #expect(v.labelSlots == misfits.isEmpty, "\(name)")
                                if v.labelSlots {
                                    on += 1
                                    #expect(Self.slotProblems(v) == [], "\(name)")
                                } else {
                                    off += 1
                                }
                                #expect(v.validated().labelSlots == v.labelSlots, "\(name)")
                            }
                        }
                    }
                }
            }
        }
        print("LABEL SLOTS over the page ranges: \(on) on, \(off) off")
        #expect(on > 0 && off > 0)
        // The rear radius: on 2 sections the outer grooves keep clear up to 4 mm, on 4 sections up to 12 mm
        for (sections, radius, fits) in [(2, 0.0, true), (2, 4.0, true), (2, 4.5, true), (2, 5.0, false), (3, 12.0, true), (4, 12.0, true)] {
            var input = Self.input(sections: sections)
            input.rearRadius = radius
            #expect(input.validated().labelSlots == fits, "\(sections) sections, rear radius \(radius)")
        }
    }

    // MARK: The geometry across the ranges

    /// Extremes of the page ranges with the slots on: spring sections, rear radius, skin, thumbrest, Z clearance.
    static let extremes: [(sections: Int, rearRadius: Double, skin: Double, thumbrest: Double, z: Double)] = [
        (2, 0, 0.8, 4, 0.15), (2, 4, 3, 15, 0.6), (3, 12, 0.8, 15, 0.15), (3, 0, 3, 4, 0.6),
        (4, 12, 3, 4, 0.15), (4, 4, 0.8, 15, 0.6),
    ]

    @Test(.serialized, arguments: extremes.indices)
    func `at the extremes the slotted base is clean: one core, no overlap, nothing of the other half in a strip`(_ index: Int) async throws {
        let e = Self.extremes[index]
        var input = Self.input(sections: e.sections)
        (input.rearRadius, input.skinThickness, input.thumbrestHeight, input.zClearance) = (e.rearRadius, e.skin, e.thumbrest, e.z)
        let design = SprueHolderDesign(input), v = design.input, frame = design.frame
        let name = "\(e)"
        #expect(v.labelSlots, "\(name)")
        let base = design.base()
        #expect(try await solidVolumes(base.core).count == 1, "\(name)")
        #expect(try await solidVolumes(base.skin).count == 2, "\(name)")
        // Each half's skin against its own core; the whole core against the whole skin no worse than
        // without slots: at a 12 mm rear radius and a thick skin the springs overlap half B's skin
        // by a sliver of up to about 0.3 mm^3 near its rear corner, with or without the slots
        for half in Half.allCases {
            let own = try await overlapVolume(frame.body(of: half), design.skin.geometry(of: half))
            #expect(own < 1e-5, "\(name), \(half): \(own)")
        }
        var plain = input
        plain.labelSlots = false
        let without = SprueHolderDesign(plain).base()
        let overlap = try await overlapVolume(base.core, base.skin), before = try await overlapVolume(without.core, without.skin)
        #expect(overlap < before + 1e-5, "\(name): \(overlap) against \(before)")
        let skin = try #require(try await measure(base.skin).bounds)
        #expect(abs(skin.minimum.z - v.height / 2) < 1e-9, "\(name)")
        // The strips of half A meet nothing of half B, at rest or at the full squeeze
        let s = v.preload + v.openingTravel
        let other = Union { frame.body(of: .b); frame.body(of: .b).translated(y: -s); frame.springs() }
        #expect(try await overlapVolume(frame.labelStrips(of: .a), other) < 1e-6, "\(name)")
    }

    // MARK: The page models

    @Test func `the Base parts keep their names and the Assembly shows the slots and no labels`() async throws {
        for multi in [true, false] {
            var input = SprueHolderInput.defaults
            input.multiMaterial = multi
            let base = try await MultiMaterialTests.partInfos(of: SprueHolderDesign(input).coloredBase())
            #expect(Set(base.keys) == (multi ? ["Core", "Skin"] : ["Base"]))
            let assembly = try await MultiMaterialTests.partInfos(of: SprueHolderDesign(input).coloredAssembly(), semantic: .visual)
            #expect(Set(assembly.keys) == (multi ? ["Core", "Skin", "Backbones", "Faces"] : ["Base", "Jaws"]))
        }
        // The assembly's core is the slotted core, its halves moved and its springs squeezed: it gains
        // what the slotted base gains
        let on = SprueHolderDesign(.defaults).assembly(), off = SprueHolderDesign(Self.input(sections: 2, slots: false)).assembly()
        let gained = try await measure(on.core).volume - (try await measure(off.core).volume)
        #expect(abs(gained - (Self.withSlots[0].volume - Self.withoutSlots[0].volume)) < 1e-5, "\(gained)")
    }

    // MARK: The help

    @Test func `the numbers the Label slots and Label clearance texts quote are the design's`() throws {
        func text(_ label: String) throws -> String { try #require(HelpCatalog.entries.first { $0.label == label }).text }
        let slots = try text("Label slots"), clearance = try text("Label clearance")
        let layout = SprueHolderLayout(SprueHolderInput.defaults.validated()), profile = RearProfile(layout)
        #expect(slots.contains("\(SVG.num(L.labelPitch)) mm apart") && slots.contains("a \(SVG.num(L.labelLedgeZ)) mm step of PETG"))
        #expect(slots.contains("\(SVG.num(L.labelStripWidth)) mm wide") && slots.contains("the \(SVG.num(LabelSlots.slotSpan)) mm the three label plates span"))
        #expect(slots.contains("thinner than 4 mm") && L.labelTipY + L.labelClearance.upperBound / 2 + SprueHolderInput.keyWall == 4)
        #expect(slots.contains("a tail \(SVG.num(LabelSlots.minimumTail)) mm long") && slots.contains("an \(SVG.num(LabelText.capHeight)) mm character"))
        let face = LabelDesign(profile: profile, text: "A").faceBottom
        #expect(slots.contains("by 5.4 mm at its lowest edge") && abs(-face.y - 5.40) < 0.005, "\(face)")
        #expect(slots.contains("the skin keys end at the strips"))
        #expect(clearance.contains("at 0.25 mm the bumps press 0.143 mm") && abs(LabelSlots.insertionInterference(clearance: 0.25) - 0.143) < 0.0005)
        #expect(clearance.contains("from about 0.51 mm") && LabelSlots.insertionInterference(clearance: 0.505) > 0 && LabelSlots.insertionInterference(clearance: 0.515) < 0)
        #expect(clearance.contains("at least 1 mm of PETG to the other half's arms"))
        #expect(clearance.contains("The setting only appears while Label slots is on."))
    }
}
