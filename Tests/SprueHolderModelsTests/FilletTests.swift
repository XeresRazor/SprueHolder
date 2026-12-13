import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The plan fillets of the base core: the pocket corner radius at every arm root, the arm tip
/// radius at the tip corners of every working arm, and the spring root fillets where the end runs
/// of each spring meet the arm tip and the opposite spine.
struct FilletTests {
    let frame = BaseDesign(SprueHolderInput.defaults)
    var layout: SprueHolderLayout { frame.layout }
    var input: SprueHolderInput { frame.layout.input }
    var fullZ: Interval { Interval(0, input.height) }
    var maxSqueeze: Double { input.preload + input.openingTravel }

    /// A small cube around a point at mid height.
    func probe(x: Double, y: Double, size: Double = 0.02) -> any Geometry3D {
        box(Interval(center: x, length: size), Interval(center: y, length: size), Interval(center: input.height / 2, length: size))
    }

    func solid(_ p: any Geometry3D, in g: any Geometry3D, size: Double = 0.02) async throws -> Bool {
        try await overlapVolume(p, g) > 0.99 * size * size * size
    }

    /// Empty up to the Boolean arithmetic where a probe or a band only touches the geometry.
    func empty(_ p: any Geometry3D, in g: any Geometry3D) async throws -> Bool {
        try await overlapVolume(p, g) < 1e-9
    }

    /// The input the baseline below was recorded at: a 70 by 57 mm base with 3 arms per half,
    /// 6 mm spines, a 14 mm spring, a 6 mm thumbrest and 6 mm of opening travel, and a 1.2 mm skin
    /// with three 1.2 mm keys. The base of the defaults has other sizes, so the comparison with the
    /// recorded base keeps this input.
    static var recorded: SprueHolderInput {
        var i = SprueHolderInput.defaults
        i.width = 70
        i.depth = 57
        i.armsPerHalf = 3
        i.spineThickness = 6
        i.thumbrestHeight = 6
        i.springLength = 14
        i.openingTravel = 6
        i.skinThickness = 1.2
        i.skinKeys = 3
        i.keyDepth = 1.2
        i.preload = 1.5
        i.jawHeight = 15
        i.faceLayer = 1.6
        i.verticalGrooves = 9
        i.horizontalGrooves = 4
        i.grooveWidth = 1
        i.grooveDepth = 0.6
        i.tabThickness = 4.4
        return i
    }

    /// The recorded input with all three radii at 0.
    static func unfilleted(arms: Int) -> SprueHolderInput {
        var i = recorded
        i.armsPerHalf = arms
        i.pocketCornerRadius = 0
        i.armTipRadius = 0
        i.springRootFillet = 0
        return i
    }

    // MARK: (a) No fillets

    /// The base without fillets: the arms per half, the piece, its volume, its vertex count and its
    /// bounds, with the skin starting at half the base height and the default three keys. The core
    /// and the skin together have the volume of the base the fillets start from (341d99e), whose
    /// skin reached the bed, within 2e-7 mm^3 at every arm count, and the springs are as they were.
    /// The rear corner cutters reach past the faces of the half (`BaseDesign.cornerOvershoot`) and
    /// leave no face without volume on the side, the back or the bed.
    static let baseline: [(arms: Int, piece: String, volume: Double, points: Int, min: [Double], max: [Double])] = [
        (2, "core", 29010.484993095, 5088, [0.0, 0.0, 0.0], [70.0, 57.0, 13.200000002980232]),
        (2, "skin", 3828.227022999, 1134, [0.0, 0.49650729447603226, 4.0], [70.0, 56.50349270552397, 14.399999998509884]),
        (2, "a", 13379.409051961, 538, [0.0, 0.0, 0.0], [70.0, 37.0, 13.200000002980232]),
        (2, "b", 13379.409051961, 542, [0.0, 20.0, 0.0], [70.0, 57.0, 13.200000002980232]),
        (2, "springs", 2266.612811623, 4032, [6.300000002980234, 5.9799999967217445, 0.0], [63.69999999701977, 51.020000003278255, 8.0]),
        (3, "core", 28184.723898010, 7143, [0.0, 0.0, 0.0], [70.0, 57.0, 13.200000002980232]),
        (3, "skin", 3828.227022999, 1118, [0.0, 0.49650729447603226, 4.0], [70.0, 56.50349270552397, 14.399999998509884]),
        (3, "a", 13005.861551961, 564, [0.0, 0.0, 0.0], [70.0, 37.0, 13.200000002980232]),
        (3, "b", 13005.861551961, 567, [0.0, 20.0, 0.0], [70.0, 57.0, 13.200000002980232]),
        (3, "springs", 2185.859676201, 6048, [6.299999998013178, 5.9799999967217445, 0.0], [63.70000000198681, 51.020000003278255, 8.0]),
        (4, "core", 33766.967332109, 9192, [0.0, 0.0, 0.0], [85.0, 57.0, 13.200000002980232]),
        (4, "skin", 4667.603710192, 1130, [0.0, 0.49650729447603226, 4.0], [85.0, 56.50349270552397, 14.399999998509884]),
        (4, "a", 15545.018938945, 587, [0.0, 0.0, 0.0], [85.0, 37.0, 13.200000002980232]),
        (4, "b", 15545.018938945, 589, [0.0, 20.0, 0.0], [85.0, 57.0, 13.200000002980232]),
        (4, "springs", 2692.325296738, 8064, [6.300000000000001, 5.9799999967217445, 0.0], [78.7, 51.020000003278255, 8.0]),
        (5, "core", 41064.528766012, 11244, [0.0, 0.0, 0.0], [103.55, 57.0, 13.200000002980232]),
        (5, "skin", 5705.632879979, 1107, [0.0, 0.49650729447603226, 4.0], [103.55, 56.50349270552397, 14.399999998509884]),
        (5, "a", 18859.183474119, 609, [0.0, 0.0, 0.0], [103.55, 37.0, 13.200000002980232]),
        (5, "b", 18859.183474119, 615, [0.0, 20.0, 0.0], [103.55, 57.0, 13.200000002980232]),
        (5, "springs", 3365.406620923, 10080, [6.300000000000001, 5.9799999967217445, 0.0], [97.25, 51.020000003278255, 8.0]),
    ]

    static func pieces(_ input: SprueHolderInput) -> [String: any Geometry3D] {
        let design = SprueHolderDesign(input), base = design.base()
        return ["core": base.core, "skin": base.skin, "a": design.frame.body(of: .a),
                "b": design.frame.body(of: .b), "springs": design.frame.springs()]
    }

    static func measured(_ g: any Geometry3D) async throws -> (volume: Double, points: Int, bounds: BoundingBox3D) {
        try await ModelFileGenerator.evaluate { e in
            let m = await e.measurements(of: g)
            return (await m.volume, m.pointCount, m.boundingBox!)
        }
    }

    @Test(arguments: 2...5)
    func `with the three radii at 0 the base is the base without fillets`(_ arms: Int) async throws {
        let pieces = Self.pieces(Self.unfilleted(arms: arms))
        for row in Self.baseline where row.arms == arms {
            let m = try await Self.measured(pieces[row.piece]!)
            #expect(abs(m.volume - row.volume) < 1e-6, "\(arms) arms, \(row.piece): volume \(m.volume)")
            #expect(m.points == row.points, "\(arms) arms, \(row.piece): \(m.points) vertices")
            let lo = [m.bounds.minimum.x, m.bounds.minimum.y, m.bounds.minimum.z]
            let hi = [m.bounds.maximum.x, m.bounds.maximum.y, m.bounds.maximum.z]
            for i in 0..<3 {
                #expect(abs(lo[i] - row.min[i]) < 1e-6 && abs(hi[i] - row.max[i]) < 1e-6, "\(arms) arms, \(row.piece): bounds")
            }
        }
    }

    @Test func `at the recorded input the fillets change the core and the springs`() async throws {
        // Control: the comparison above can fail
        let pieces = Self.pieces(Self.recorded)
        for name in ["a", "b", "springs"] {
            let row = Self.baseline.first { $0.arms == 3 && $0.piece == name }!
            let m = try await Self.measured(pieces[name]!)
            #expect(m.volume > row.volume + 1, "\(name): \(m.volume)")
            #expect(m.points != row.points, "\(name)")
        }
    }

    // MARK: (b) Pocket corners

    /// The slot the lane beside a pocket corner belongs to.
    func laneSlot(of corner: SprueHolderLayout.PocketCorner) -> Int {
        let slots = layout.slots
        if corner.toward > 0 { return slots.firstIndex { abs($0.upper - corner.x) < 1e-9 }! + 1 }
        return slots.firstIndex { abs($0.lower - corner.x) < 1e-9 }! - 1
    }

    @Test func `the pocket corners are both sides of every working arm and the inner side of each end arm, beside the other half's working arms`() {
        for half in Half.allCases {
            let corners = layout.pocketCorners(of: half)
            #expect(corners.count == 2 * input.armsPerHalf, "\(half)")
            var expected: [Double] = []
            for k in layout.workingSlots(of: half) + [layout.endSlot(of: half)] {
                if k > 0, layout.workingSlots(of: half.other).contains(k - 1) { expected.append(layout.slots[k].lower) }
                if layout.workingSlots(of: half.other).contains(k + 1) { expected.append(layout.slots[k].upper) }
            }
            #expect(corners.map(\.x).sorted() == expected.sorted(), "\(half)")
            for c in corners {
                #expect(layout.workingSlots(of: half.other).contains(laneSlot(of: c)), "\(half) \(c.x)")
            }
        }
        // The side of the outer working arm that faces the other half's end arm has no corner at the
        // spine: the pad behind the end relief fills the lane there
        #expect(!layout.pocketCorners(of: .a).contains { abs($0.x - layout.slots[1].lower) < 1e-9 })
        #expect(layout.pocketCorners(of: .a).contains { abs($0.x - layout.slots[layout.endSlot(of: .a)].lower) < 1e-9 })
        #expect(layout.pocketCorners(of: .b).contains { abs($0.x - layout.slots[0].upper) < 1e-9 })
    }

    @Test func `every pocket corner is filled with the pocket corner radius and stays clear of the spring`() async throws {
        let p = layout.pocketCornerRadius
        // Ruling 2 at the defaults: the margin plus the guide clearance less 0.1 mm
        #expect(abs(p - 0.65) < 1e-12)
        // The help text quotes it
        #expect(HelpCatalog.entries.first { $0.label == "Pocket corner radius" }!.text.contains("which makes \(SVG.num(p)) mm at the defaults"))
        let out = p * (1 - 1 / 2.0.squareRoot())
        for half in Half.allCases {
            let body = frame.body(of: half)
            let y0 = layout.spineFaceY(of: half), dy = half == .a ? 1.0 : -1.0
            for c in layout.pocketCorners(of: half) {
                let name = "\(half) corner at \(c.x)"
                // Filled in the corner, empty just past the arc at 45 degrees
                #expect(try await solid(probe(x: c.x + c.toward * 0.04, y: y0 + dy * 0.04), in: body), "\(name): corner")
                #expect(try await solid(probe(x: c.x + c.toward * (out - 0.03), y: y0 + dy * (out - 0.03)), in: body), "\(name): inside the arc")
                #expect(try await empty(probe(x: c.x + c.toward * (out + 0.03), y: y0 + dy * (out + 0.03)), in: body), "\(name): outside the arc")
                // The fillet ends on the spine face at the radius
                #expect(try await solid(probe(x: c.x + c.toward * (p - 0.2), y: y0 + dy * 0.01, size: 0.01), in: body, size: 0.01), "\(name): foot")
                #expect(try await empty(probe(x: c.x + c.toward * (p + 0.03), y: y0 + dy * 0.01, size: 0.01), in: body), "\(name): past the foot")
                // At least 0.1 mm from the spring's outer edge
                let springX = layout.springX(slot: laneSlot(of: c))
                let edge = c.toward > 0 ? springX.lower : springX.upper
                #expect(abs(edge - c.x) - p >= 0.1 - 1e-9, "\(name)")
                let band = box(Interval(min(edge, edge - c.toward * 0.1), max(edge, edge - c.toward * 0.1)),
                               Interval(min(y0, y0 + dy * 2), max(y0, y0 + dy * 2)), fullZ)
                #expect(try await empty(band, in: body), "\(name): band beside the spring")
            }
        }
        // Control: with no pocket radius the corner is empty
        var square = SprueHolderInput.defaults
        square.pocketCornerRadius = 0
        let plain = BaseDesign(square), c = layout.pocketCorners(of: .a)[0]
        #expect(try await empty(probe(x: c.x + c.toward * 0.04, y: input.spineThickness + 0.04), in: plain.body(of: .a)))
    }

    // MARK: (c) Arm tips

    @Test func `every working arm tip corner is rounded with the arm tip radius and the spring stands on the flat tip`() async throws {
        let r = layout.armTipRadius
        #expect(r == 0.5)
        let diagonal = r * (1 - 1 / 2.0.squareRoot())
        for half in Half.allCases {
            let body = frame.body(of: half)
            let tip = layout.armTipY(of: half), inward = half == .a ? -1.0 : 1.0
            #expect(abs(tip - (half == .a ? layout.armY(of: .a).upper : layout.armY(of: .b).lower)) < 1e-12)
            for k in layout.workingSlots(of: half) {
                let x = layout.slots[k]
                for (cx, sx) in [(x.lower, 1.0), (x.upper, -1.0)] {
                    let name = "\(half) arm \(k) corner at \(cx)"
                    #expect(try await empty(probe(x: cx + sx * 0.03, y: tip + inward * 0.03), in: body), "\(name): cut")
                    #expect(try await empty(probe(x: cx + sx * (diagonal - 0.03), y: tip + inward * (diagonal - 0.03)), in: body), "\(name): outside the arc")
                    #expect(try await solid(probe(x: cx + sx * (diagonal + 0.03), y: tip + inward * (diagonal + 0.03)), in: body), "\(name): inside the arc")
                    // The side is straight up to the arc, the tip is flat from the arc
                    #expect(try await solid(probe(x: cx + sx * 0.02, y: tip + inward * (r + 0.03)), in: body), "\(name): side")
                    #expect(try await solid(probe(x: cx + sx * (r + 0.03), y: tip + inward * 0.02), in: body), "\(name): tip face")
                }
                // The removed corners lie outside the spring's X range, so the end run stands on
                // the flat tip over its whole width
                let springX = layout.springX(slot: k)
                #expect(x.lower + r <= springX.lower + 1e-12 && x.upper - r >= springX.upper - 1e-12)
                let under = box(springX, Interval(min(tip, tip + inward * 0.05), max(tip, tip + inward * 0.05)), fullZ)
                #expect(abs(try await overlapVolume(under, body) - springX.length * 0.05 * input.height) < 1e-6, "\(half) arm \(k): flat tip")
            }
            // The end arm tip keeps the rear radius, not the arm tip radius
            let e = layout.endSlot(of: half), ex = layout.slots[e], et = half == .a ? layout.endArmY(of: .a).upper : layout.endArmY(of: .b).lower
            #expect(layout.endArmTipRadius == 2.5)
            #expect(try await empty(probe(x: ex.lower + diagonal + 0.03, y: et + inward * (diagonal + 0.03)), in: body), "\(half) end arm")
        }
        // Control: with no arm tip radius the corner is solid
        var square = SprueHolderInput.defaults
        square.armTipRadius = 0
        let plain = BaseDesign(square), x = layout.slots[layout.workingSlots(of: .a)[0]]
        #expect(try await solid(probe(x: x.lower + 0.03, y: layout.armTipY(of: .a) - 0.03), in: plain.body(of: .a)))
    }

    // MARK: (d) Spring roots

    /// One end of a spring as the test sees it, worked out from the spring's shape: the face it
    /// stands on, the direction from the face into the spring, the free end of the end run and the
    /// direction away from the run, the turn that leaves the face and its side, and whether the
    /// face is an arm tip.
    struct SpringEnd {
        let face: Double, dir: Double
        let butt: Double, outward: Double
        let turnX: Double, turnSide: Double
        let tip: Bool
    }

    func ends(of half: Half, slot k: Int) -> [SpringEnd] {
        let w = layout.springSpan, t = input.beamThickness, n = input.folds
        let gap = (input.springLength - Double(n) * t) / Double(n - 1)
        let turnX = w / 2 - t - gap / 2, center = layout.slots[k].center
        let y = layout.springY(of: half)
        let lastRight = (n - 1) % 2 == 0
        let lastTurnRight = (n - 2) % 2 == 0
        return [
            SpringEnd(face: y.lower, dir: 1, butt: center - w / 2, outward: -1,
                      turnX: center + turnX, turnSide: 1, tip: half == .a),
            SpringEnd(face: y.upper, dir: -1, butt: center + (lastRight ? w / 2 : -w / 2), outward: lastRight ? 1 : -1,
                      turnX: center + (lastTurnRight ? turnX : -turnX), turnSide: lastTurnRight ? 1 : -1, tip: half == .b),
        ]
    }

    @Test func `both sides of each end run blend into the face it stands on`() async throws {
        let f = layout.springRootFillet, t = input.beamThickness, m = input.springMargin
        #expect(f == 0.5)
        let n = input.folds
        let gap = (input.springLength - Double(n) * t) / Double(n - 1)
        let outer = gap / 2 + t
        let lift = layout.springLiftFillet
        #expect(abs(lift - min(f, outer / 4)) < 1e-12)
        #expect(abs(layout.springTurnOuterRadius - outer) < 1e-12)
        let springs = frame.springs()
        for half in Half.allCases {
            for k in layout.workingSlots(of: half) {
                for end in ends(of: half, slot: k) {
                    let name = "\(half) spring \(k) at y \(end.face)"
                    func at(_ dx: Double, _ dy: Double) -> any Geometry3D { probe(x: dx, y: end.face + end.dir * dy) }
                    // The free end of the run: the fillet center, flat on a spine face; beside the
                    // rounded tip corner (margin 0.5, radius 0.5) it blends into the arc instead
                    let r = layout.armTipRadius
                    let cy = end.tip ? -r + ((r + f) * (r + f) - (f + r - m) * (f + r - m)).squareRoot() : f
                    #expect(cy <= t + 1e-12, "\(name): the fillet ends on the run's end face")
                    let cx = end.butt + end.outward * f
                    let toCorner = (x: end.butt - cx, y: -cy), length = (toCorner.x * toCorner.x + toCorner.y * toCorner.y).squareRoot()
                    #expect(try await solid(at(end.butt + end.outward * 0.03, 0.03), in: springs), "\(name): in the corner")
                    #expect(try await empty(at(cx + 0.8 * f * toCorner.x / length, cy + 0.8 * f * toCorner.y / length), in: springs), "\(name): inside the arc")
                    #expect(try await solid(at(cx + 1.1 * f * toCorner.x / length, cy + 1.1 * f * toCorner.y / length), in: springs), "\(name): between arc and corner")
                    // Where the turn leaves the face
                    let reach = 2 * (outer * lift).squareRoot()
                    let mid = (outer * lift).squareRoot()
                    let turnHeight = outer - (outer * outer - mid * mid).squareRoot()
                    #expect(try await solid(at(end.turnX + end.turnSide * mid, turnHeight / 2), in: springs), "\(name): under the turn")
                    #expect(try await empty(at(end.turnX + end.turnSide * reach, 0.2 * lift), in: springs), "\(name): past the turn fillet")
                    #expect(reach <= outer + 1e-12, "\(name): within the spring's width")
                }
            }
        }
        // Control: with no root fillet the corner is empty
        var plain = SprueHolderInput.defaults
        plain.springRootFillet = 0
        let end = ends(of: .b, slot: layout.workingSlots(of: .b)[0])[0]
        #expect(try await empty(probe(x: end.butt - 0.03, y: end.face + 0.03), in: BaseDesign(plain).springs()))
    }

    @Test func `the root fillets only touch the spring beam and keep 0.1 mm from the neighbouring walls`() async throws {
        let f = layout.springRootFillet, lift = layout.springLiftFillet, outer = layout.springTurnOuterRadius
        let spring = SpringDesign(thickness: input.beamThickness, length: input.springLength, width: layout.springSpan,
                                  folds: input.folds, height: input.height)
        for half in Half.allCases {
            let fillets = frame.rootFillets(of: spring, half: half).extruded(height: input.height)
            let overlap = try await overlapVolume(fillets, spring.geometry())
            // The fillets reach `fuse` into the beam along the run ends and the outer curve of the
            // turns up to the tangent point
            let turnContact = outer * Foundation.atan2(2 * (outer * lift).squareRoot(), outer - lift)
            let bound = 1.25 * SpringDesign.fuse * input.height * (2 * f + 2 * turnContact)
            #expect(overlap > 0, "\(half): fused")
            #expect(overlap < bound, "\(half): overlap \(overlap) of at most \(bound)")
        }
        let springs = frame.springs()
        for half in Half.allCases {
            for k in layout.workingSlots(of: half) {
                let y = layout.springY(of: half).expanded(by: 0.1)
                let left = layout.slots[k - 1].upper, right = layout.slots[k + 1].lower
                #expect(try await empty(box(Interval(left - 0.5, left + 0.1), y, fullZ), in: springs), "\(half) \(k) left")
                #expect(try await empty(box(Interval(right - 0.1, right + 0.5), y, fullZ), in: springs), "\(half) \(k) right")
                // Positive control: the fillet at the free end reaches past the spring's edge
                let springX = layout.springX(slot: k)
                let start = layout.springY(of: half).lower
                let beside = box(Interval(springX.lower - 0.2, springX.lower), Interval(start, start + 0.05), fullZ)
                #expect(try await overlapVolume(beside, springs) > 1e-4, "\(half) \(k) beside")
            }
        }
    }

    // MARK: (e) Validation

    @Test func `the fillet limits and the defaults`() {
        #expect(SprueHolderLimits.pocketCornerRadius == 0...1.5)
        #expect(SprueHolderLimits.armTipRadius == 0...2)
        #expect(SprueHolderLimits.springRootFillet == 0...1.5)
        let d = SprueHolderInput.defaults
        #expect(d.pocketCornerRadius == 0.65 && d.armTipRadius == 0.5 && d.springRootFillet == 0.5)
        // The default pocket corner radius is the largest the defaults allow: the margin plus the
        // guide clearance less 0.1 mm
        #expect(abs(d.pocketCornerRadius - (d.springMargin + d.guideClearance - 0.1)) < 1e-12)
    }

    @Test func `validated leaves the three default radii unchanged`() {
        let d = SprueHolderInput.defaults, v = d.validated()
        #expect(v.pocketCornerRadius == d.pocketCornerRadius)
        #expect(v.armTipRadius == d.armTipRadius)
        #expect(v.springRootFillet == d.springRootFillet)
        // A larger radius is held to the limit, so the check above can fail
        var more = d
        more.pocketCornerRadius += 0.05
        #expect(abs(more.validated().pocketCornerRadius - d.pocketCornerRadius) < 1e-12)
    }

    @Test func `validated keeps each radius in its limits and clear of the spring, and is idempotent`() {
        var count = 0
        for margin in [0.2, 0.5, 1.0, 3.0] {
            for guide in [0.1, 0.25, 0.5] {
                for lines in [1, 2, 4] {
                    for r in [-1.0, 0, 0.3, 0.7, 1.5, 5] {
                        var i = SprueHolderInput.defaults
                        i.springMargin = margin
                        i.guideClearance = guide
                        i.beamThickness = i.beamThickness(forLines: lines)
                        i.pocketCornerRadius = r
                        i.armTipRadius = r
                        i.springRootFillet = r
                        let v = i.validated(), l = SprueHolderLayout(v)
                        let name = "margin \(margin) guide \(guide) lines \(lines) r \(r)"
                        let side = v.springMargin + min(v.guideClearance, v.reliefClearance) - 0.1
                        #expect(v.pocketCornerRadius >= 0 && v.pocketCornerRadius <= 1.5, "\(name)")
                        #expect(v.pocketCornerRadius <= side + 1e-12 && v.pocketCornerRadius <= l.armWidth / 4, "\(name)")
                        #expect(v.armTipRadius >= 0 && v.armTipRadius <= 2 && v.armTipRadius <= v.springMargin, "\(name)")
                        #expect(v.springRootFillet >= 0 && v.springRootFillet <= 1.5, "\(name)")
                        #expect(v.springRootFillet <= side + 1e-12 && v.springRootFillet <= v.beamThickness + 1e-12, "\(name)")
                        // The largest value the rules allow is taken
                        let p = min(max(r, 0), 1.5, max(side, 0), l.armWidth / 4)
                        #expect(abs(v.pocketCornerRadius - p) < 1e-12, "\(name)")
                        #expect(abs(v.armTipRadius - min(max(r, 0), 2, v.springMargin)) < 1e-12, "\(name)")
                        #expect(abs(v.springRootFillet - min(max(r, 0), 1.5, max(side, 0), v.beamThickness)) < 1e-12, "\(name)")
                        let w = v.validated()
                        #expect(w.pocketCornerRadius == v.pocketCornerRadius && w.armTipRadius == v.armTipRadius
                                && w.springRootFillet == v.springRootFillet, "\(name): idempotent")
                        count += 1
                    }
                }
            }
        }
        #expect(count == 216)
    }

    /// The smallest margin and a narrow guide gap on the narrowest arms, with the radii asked at
    /// their limits.
    static var extreme: SprueHolderInput {
        var i = SprueHolderInput.defaults
        i.springMargin = 0.2
        i.guideClearance = 0.25
        i.armsPerHalf = 5
        i.width = 40
        i.tabWidth = 4
        i.slotClearance = 0.05
        i.pocketCornerRadius = 1.5
        i.armTipRadius = 2
        i.springRootFillet = 1.5
        return i
    }

    @Test(arguments: [0.0, 0.5, 1.0])
    func `with extreme inputs the halves never intersect`(_ fraction: Double) async throws {
        let frame = BaseDesign(Self.extreme), v = frame.layout.input
        #expect(v.springMargin < 0.25 && frame.layout.armWidth < 7)
        #expect(v.pocketCornerRadius > 0.3 && v.armTipRadius > 0 && v.springRootFillet > 0.3)
        let s = fraction * (v.preload + v.openingTravel)
        let a = frame.body(of: .a).translated(y: s / 2), b = frame.body(of: .b).translated(y: -s / 2)
        #expect(try await overlapVolume(a, b) < 1e-9, "squeeze \(s)")
        // The springs of each half stay clear of the other half's arms beside them
        for half in Half.allCases {
            let l = frame.layout
            for k in l.workingSlots(of: half) {
                for x in [Interval(l.slots[k - 1].upper - 0.5, l.slots[k - 1].upper + 0.1),
                          Interval(l.slots[k + 1].lower - 0.1, l.slots[k + 1].lower + 0.5)] {
                    let lane = box(x, l.springY(of: half).expanded(by: 0.1), Interval(0, v.height))
                    #expect(try await overlapVolume(lane, frame.springs()) < 1e-9, "\(half) \(k) at \(x)")
                }
            }
        }
    }

    @Test(arguments: [0.0, 1.0])
    func `with the radii at their limits on the defaults the halves never intersect`(_ fraction: Double) async throws {
        var i = SprueHolderInput.defaults
        i.springMargin = 2
        i.pocketCornerRadius = 1.5
        i.armTipRadius = 2
        i.springRootFillet = 1.5
        let frame = BaseDesign(i), v = frame.layout.input
        // The root fillet is held to the beam thickness
        #expect(v.springMargin == 2 && v.pocketCornerRadius == 1.5 && v.armTipRadius == 2)
        #expect(v.springRootFillet == v.beamThickness)
        let s = fraction * (v.preload + v.openingTravel)
        let a = frame.body(of: .a).translated(y: s / 2), b = frame.body(of: .b).translated(y: -s / 2)
        #expect(try await overlapVolume(a, b) < 1e-9, "squeeze \(s)")
        #expect(try await solidVolumes(frame.geometry(squeezed: s)).count == 1)
    }

    // MARK: Viewing

    /// Writes the frame at the defaults and with the radii at their limits for the viewer when
    /// `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil))
    func `write the filleted frames for viewing`() async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        var limits = SprueHolderInput.defaults
        limits.springMargin = 2
        limits.pocketCornerRadius = 1.5
        limits.armTipRadius = 2
        limits.springRootFillet = 1.5
        for (name, input) in [("fillets default", SprueHolderInput.defaults), ("fillets limits", limits),
                              ("fillets extreme", Self.extreme)] {
            let frame = BaseDesign(input)
            let file = try await ModelFileGenerator.build(named: name) {
                frame.body(of: .a).inPart(name: "Half A", color: .steelBlue)
                frame.body(of: .b).inPart(name: "Half B", color: .orange)
                frame.springs().inPart(name: "Springs", color: .gray)
            }
            try await file.write(to: directory.appending(path: "\(name).3mf"))
        }
    }
}
