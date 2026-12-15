import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The sliver tolerances used below.
///
/// The core is cut by the offset curve as 32 chords, and the plain ribbon's inner edge is the same
/// 32 chords, so the two meet exactly. The key slots and the keys are the same trapezoids, whose
/// necks lie on the tangent of the true offset curve at the tooth center, up to about 0.02 mm
/// outside the chords. Built as the plain ribbon plus the teeth, that sliver lies inside the skin
/// and the core is cut by the same tooth, so it leaves neither an overlap nor a gap: the overlap
/// and gap tolerances only absorb the boolean arithmetic. `RearProfile.skinRibbon`, which drops
/// the chord samples under each neck and splices the teeth in, differs from the skin's
/// cross-section by these slivers alone, 0.027 mm^2 of 36.27 mm^2 at the defaults. `sliverArea`
/// (0.05 mm^2, 0.14 percent) bounds that difference in the YZ plane. Extruded, the skin ribbon
/// would overlap or miss the core by about 1.8 mm^3, which is why the skin is not built from it.
private let overlapTolerance = 1e-6
private let gapTolerance = 1e-4
private let sliverArea = 0.05

struct RearSkinTests {
    let skin = RearSkinDesign(SprueHolderInput.withoutLabelSlots)
    var frame: BaseDesign { skin.frame }
    var layout: SprueHolderLayout { frame.layout }
    var input: SprueHolderInput { layout.input }
    var profile: RearProfile { RearProfile(layout) }
    var maxSqueeze: Double { input.preload + input.openingTravel }
    var keyX: Interval { layout.keyX }

    func y(_ y: Double, for half: Half) -> Double { half == .a ? y : input.depth - y }

    /// A small cube around a point.
    func probe(x: Double, y: Double, z: Double, size: Double = 0.1) -> any Geometry3D {
        box(Interval(center: x, length: size), Interval(center: y, length: size), Interval(center: z, length: size))
    }

    /// Shoelace area, absolute value.
    func area(_ p: [ProfilePoint]) -> Double {
        var sum = 0.0
        for i in p.indices {
            let a = p[i], b = p[(i + 1) % p.count]
            sum += a.y * b.z - b.y * a.z
        }
        return abs(sum) / 2
    }

    /// The unit outward normal of the polyline `c` at index `i`, from its neighbors (up and toward
    /// the back, away from the core).
    func normal(_ c: [ProfilePoint], _ i: Int) -> ProfilePoint {
        let a = c[max(i - 1, 0)], b = c[min(i + 1, c.count - 1)]
        let dy = b.y - a.y, dz = b.z - a.z, n = (dy * dy + dz * dz).squareRoot()
        return ProfilePoint(y: dz / n, z: -dy / n)
    }

    /// A point inside a tooth, `f` of the way from the middle of its neck to the middle of its
    /// inner end.
    func inside(_ tooth: [ProfilePoint], _ f: Double) -> ProfilePoint {
        let neck = ProfilePoint(y: (tooth[0].y + tooth[3].y) / 2, z: (tooth[0].z + tooth[3].z) / 2)
        let end = ProfilePoint(y: (tooth[1].y + tooth[2].y) / 2, z: (tooth[1].z + tooth[2].z) / 2)
        return ProfilePoint(y: neck.y + (end.y - neck.y) * f, z: neck.z + (end.z - neck.z) * f)
    }

    // MARK: Skin and core

    @Test func `the skin does not intersect the frame`() async throws {
        for half in Half.allCases {
            let s = skin.geometry(of: half)
            #expect(try await overlapVolume(s, frame.body(of: half)) < overlapTolerance, "own \(half)")
            #expect(try await overlapVolume(s, frame.body(of: half.other)) < overlapTolerance, "other \(half)")
        }
    }

    @Test(arguments: [0.0, 0.5, 1.0])
    func `squeezed, the skins stay clear of the other half and the springs`(_ fraction: Double) async throws {
        let s = fraction * maxSqueeze
        for half in Half.allCases {
            let mine = skin.geometry(of: half, squeezed: s)
            let other = frame.body(of: half.other).translated(y: half == .a ? -s / 2 : s / 2)
            #expect(try await overlapVolume(mine, other) < overlapTolerance, "\(half) at \(s)")
            #expect(try await overlapVolume(mine, frame.springs(squeezed: s)) < overlapTolerance, "springs \(half) at \(s)")
        }
        #expect(try await overlapVolume(skin.geometry(of: .a, squeezed: s), skin.geometry(of: .b, squeezed: s)) < 1e-9)
    }

    @Test func `skin and core fill the pad with no gap`() async throws {
        for half in Half.allCases {
            let body = frame.body(of: half), s = skin.geometry(of: half)
            let both = try await measure(Union { body; s }).volume
            let sum = try await measure(body).volume + measure(s).volume
            #expect(abs(both - sum) <= 0.001 * sum, "\(half)")
            // Over the half's own working arm the region under the curve is solid down to the bed
            for k in layout.workingSlots(of: half) {
                let x = layout.slots[k].expanded(by: -0.1)
                let under = frame.placed(frame.extrudedProfile(
                    profile.curve() + [ProfilePoint(y: layout.padFront(of: .a), z: 0)], x: x), for: half)
                let gap = try await measure(under.subtracting { body; s }).volume
                #expect(gap < gapTolerance, "gap over arm \(k) of \(half): \(gap)")
            }
        }
    }

    @Test func `the outer surface is the rear curve`() async throws {
        let c = profile.curve()
        for half in Half.allCases {
            let solid = Union { frame.body(of: half); skin.geometry(of: half) }
            for i in stride(from: 1, to: c.count - 1, by: 3) {
                let n = normal(c, i)
                for x in [0.5 + RearProfile.keyEndWall, input.width / 2, input.width - 1] {
                    // Skip the rounded rear corners near the bed
                    if c[i].y < input.rearRadius && (x < input.rearRadius || x > input.width - input.rearRadius) { continue }
                    let inner = probe(x: x, y: y(c[i].y - 0.1 * n.y, for: half), z: c[i].z - 0.1 * n.z, size: 0.08)
                    let outer = probe(x: x, y: y(c[i].y + 0.1 * n.y, for: half), z: c[i].z + 0.1 * n.z, size: 0.08)
                    #expect(try await overlapVolume(inner, solid) > 0.99 * 0.08 * 0.08 * 0.08, "inside at \(i), \(x), \(half)")
                    #expect(try await overlapVolume(outer, solid) < 1e-9, "outside at \(i), \(x), \(half)")
                }
            }
        }
    }

    @Test func `the cross-section is the skin ribbon within the sliver`() async throws {
        let slab = 0.1
        let section = try await overlapVolume(
            skin.geometry(of: .a), box(Interval(center: input.width / 2, length: slab), Interval(-1, input.depth + 1), Interval(-1, 20))
        ) / slab
        #expect(abs(section - area(profile.skinRibbon)) < sliverArea, "section \(section), ribbon \(area(profile.skinRibbon))")
        // At the end walls the skin is the plain ribbon
        let wall = try await overlapVolume(
            skin.geometry(of: .a), box(Interval(center: RearProfile.keyEndWall / 2 + 0.5, length: slab), Interval(5, input.depth), Interval(-1, 20))
        ) / slab
        let plainBeyondFive = try await overlapVolume(
            frame.extrudedProfile(profile.plainRibbon, x: Interval(0, slab)), box(Interval(0, slab), Interval(5, input.depth), Interval(-1, 20))
        ) / slab
        #expect(abs(wall - plainBeyondFive) < 1e-6)
    }

    @Test func `the skin covers the crest and ends at the pad front`() async throws {
        for half in Half.allCases {
            let b = try #require(try await measure(skin.geometry(of: half)).bounds)
            #expect(abs(b.minimum.x) < 1e-6 && abs(b.maximum.x - input.width) < 1e-6)
            // From the start of the skin, half the base height, up to the crest
            #expect(abs(b.minimum.z - layout.skinStartZ) < 1e-6 && abs(b.maximum.z - layout.crestZ) < 1e-6)
            // At the back it reaches the rear curve where the skin starts
            let front = layout.padFront(of: half), back = profile.skinStart.outer.y
            if half == .a {
                #expect(abs(b.minimum.y - back) < 1e-6 && abs(b.maximum.y - front) < 1e-6)
            } else {
                #expect(abs(b.minimum.y - front) < 1e-6 && abs(b.maximum.y - (input.depth - back)) < 1e-6)
            }
            // Its front end face is exposed at the pad front, above the core's front face
            let s = skin.geometry(of: half), body = frame.body(of: half)
            let f = y(layout.padFront(of: .a) - 0.06, for: half)
            #expect(try await overlapVolume(probe(x: input.width / 2, y: f, z: layout.crestZ - 0.6), s) > 0.99e-3)
            #expect(try await overlapVolume(probe(x: input.width / 2, y: f, z: layout.crestZ - input.skinThickness - 0.5), body) > 0.99e-3)
        }
    }

    @Test func `the skin has its rear corners rounded like the core`() async throws {
        for half in Half.allCases {
            let s = skin.geometry(of: half)
            // Just above the start of the skin, inside the skin's thickness behind the core
            let z = layout.skinStartZ + 0.5, back = 1.2
            for x in [0.15, input.width - 0.15] {
                #expect(try await overlapVolume(probe(x: x, y: y(back, for: half), z: z), s) < 1e-9, "corner \(x) \(half)")
                let inside = x < 1 ? input.rearRadius + 0.2 : input.width - input.rearRadius - 0.2
                #expect(try await overlapVolume(probe(x: inside, y: y(back, for: half), z: z), s) > 0.99e-3, "inside \(x) \(half)")
            }
            // The corner cutter takes the same plan shape out of skin and core: the union is
            // rounded, so a probe just outside the arc is empty and one just inside it is solid
            let union = Union { s; frame.body(of: half) }
            let r = input.rearRadius, a = 45.0 * .pi / 180
            let cx = r - r * cos(a), cy = r - r * sin(a)
            #expect(try await overlapVolume(probe(x: cx - 0.15, y: y(cy - 0.15, for: half), z: 0.5), union) < 1e-9)
            #expect(try await overlapVolume(probe(x: cx + 0.15, y: y(cy + 0.15, for: half), z: 0.5), union) > 0.99e-3)
        }
        var square = SprueHolderInput.withoutLabelSlots
        square.rearRadius = 0
        let plain = RearSkinDesign(square)
        #expect(try await overlapVolume(probe(x: 0.15, y: 1.2, z: layout.skinStartZ + 0.5), plain.geometry(of: .a)) > 0.99e-3)
    }

    @Test(arguments: [4.0, 8.0, 1.0])
    func `the skin wraps the rounded rear corners above its start, so their faces are TPU there`(_ radius: Double) async throws {
        var edited = SprueHolderInput.withoutLabelSlots
        edited.rearRadius = radius
        let skin = RearSkinDesign(edited), frame = skin.frame, v = frame.layout.input
        let r = frame.layout.rearCornerRadius, t = v.skinThickness, start = frame.layout.skinStartZ
        let profile = RearProfile(frame.layout)
        let curve = profile.curve(samples: 400), offset = profile.offsetCurve(samples: 400)
        // The Y of a polyline running down from the crest at height z
        func y(of line: [ProfilePoint], atZ z: Double) -> Double { line.min { abs($0.z - z) < abs($1.z - z) }!.y }
        func y(_ y: Double, for half: Half) -> Double { half == .a ? y : v.depth - y }
        for half in Half.allCases {
            let s = skin.geometry(of: half), body = frame.body(of: half)
            // The corner centers, and the direction from each center out into its corner
            for (cx, sx) in [(r, -1.0), (v.width - r, 1.0)] {
                for degrees in [15.0, 45.0, 75.0] {
                    let a = degrees * .pi / 180, ux = sx * cos(a), uy = -sin(a)
                    let rimY = r + uy * (r - 0.15), coreY = r + uy * (r - t - 0.15)
                    let rim = probe(x: cx + ux * (r - 0.15), y: y(rimY, for: half), z: 0)
                    // Low on the back of the spine, below the start of the skin: the rounded face is PETG
                    for z in [0.5, 1.0] where rimY > y(of: curve, atZ: z) + 0.1 {
                        let at = rim.translated(z: z)
                        #expect(try await overlapVolume(at, body) > 0.99e-3, "rim core \(radius) \(half) \(cx) \(degrees) \(z)")
                        #expect(try await overlapVolume(at, s) < 1e-9, "rim skin \(radius) \(half) \(cx) \(degrees) \(z)")
                    }
                    // Above the start, where the rounded face lies in front of the rear curve: just
                    // inside the face is skin, no core
                    for z in [start + 0.5, start + 1.5] where rimY > y(of: curve, atZ: z) + 0.2 {
                        let at = rim.translated(z: z)
                        #expect(try await overlapVolume(at, s) > 0.99e-3, "rim \(radius) \(half) \(cx) \(degrees) \(z)")
                        #expect(try await overlapVolume(at, body) < 1e-9, "rim core \(radius) \(half) \(cx) \(degrees) \(z)")
                        // Just inside the band, where it lies in front of the core surface: core again
                        if r - t > 0.5 && coreY > y(of: offset, atZ: z) + 0.2 {
                            let core = probe(x: cx + ux * (r - t - 0.15), y: y(coreY, for: half), z: z)
                            #expect(try await overlapVolume(core, body) > 0.99e-3, "core \(radius) \(half) \(cx) \(degrees) \(z)")
                            #expect(try await overlapVolume(core, s) < 1e-9, "core skin \(radius) \(half) \(cx) \(degrees) \(z)")
                        }
                    }
                }
            }
            // Skin and core together are the square-cornered half with its skin, rounded by the
            // outer corners: the band fills what the core gives up, with no gap and no overlap
            let whole = Union {
                frame.squareBody(of: half)
                frame.placed(Union {
                    frame.extrudedProfile(profile.plainRibbon, x: Interval(0, v.width))
                    for tooth in profile.teeth { frame.extrudedProfile(tooth, x: frame.layout.keyX) }
                }, for: half)
            }.subtracting { frame.rearCorners(of: half) }
            let both = try await measure(Union { body; s }).volume
            let expected = try await measure(whole).volume
            #expect(abs(both - expected) < 1e-3, "\(radius) \(half): \(both) vs \(expected)")
            #expect(try await overlapVolume(s, body) < overlapTolerance, "overlap \(radius) \(half)")
        }
    }

    /// The width the arms per half call for (`validated()` widens the base for 4 and 5 arms), with
    /// the fillets at their defaults or all at 0.
    @Test(arguments: [2, 3, 4, 5], [true, false])
    func `the core of each half stays inside the skin at the back and the rear corners`(arms: Int, fillets: Bool) async throws {
        var edited = SprueHolderInput.withoutLabelSlots
        edited.armsPerHalf = arms
        if !fillets { (edited.pocketCornerRadius, edited.armTipRadius, edited.springRootFillet) = (0, 0, 0) }
        let skin = RearSkinDesign(edited), frame = skin.frame, v = frame.layout.input, t = v.skinThickness
        let start = frame.layout.skinStartZ
        for half in Half.allCases {
            let body = frame.body(of: half)
            // Below the start of the skin the core reaches the back of the base at the bed; above
            // it the core starts a skin thickness in from the back
            let b = try #require(try await measure(body).bounds)
            let upper = try #require(try await measure(Intersection {
                body
                box(Interval(-1, v.width + 1), Interval(-1, v.depth + 1), Interval(start, layout.crestZ + 1))
            }).bounds)
            if half == .a {
                #expect(abs(b.minimum.y) < 1e-6, "\(arms) arms \(half): back of the core at \(b.minimum.y)")
                #expect(upper.minimum.y > t - 0.05, "\(arms) arms \(half): back of the core above the start at \(upper.minimum.y)")
            } else {
                #expect(abs(b.maximum.y - v.depth) < 1e-6, "\(arms) arms \(half): back of the core at \(b.maximum.y)")
                #expect(upper.maximum.y < v.depth - t + 0.05, "\(arms) arms \(half): back of the core above the start at \(upper.maximum.y)")
            }
            // No core behind the core surface of the rear curve or outside its rounded rear corners
            let behind = frame.placed(frame.extrudedProfile(frame.rearCutter, x: Interval(-1, v.width + 1)), for: half)
            #expect(try await overlapVolume(body, behind) < overlapTolerance, "\(arms) arms \(half): core behind the curve")
            #expect(try await overlapVolume(body, frame.coreCorners(of: half)) < overlapTolerance,
                    "\(arms) arms \(half): core in a rear corner")
            // Nothing of the core, not even a face without volume, lies 0.05 mm or more outside it:
            // above the start of the skin in the back shell of the skin or in the corner squares
            // outside the rounded core corners, and below it outside the rounded outer corners
            let r = frame.layout.rearCornerRadius, back0 = half == .a ? 0.0 : v.depth, inward = half == .a ? 1.0 : -1.0
            @Sendable func outside(_ corner: Vector2D, _ toward: Vector2D, keep: Double) -> any Geometry2D {
                Rectangle(r - 0.05).subtracting { Circle(radius: keep + 0.05).translated(x: r, y: r) }
                    .scaled(toward).translated(corner)
            }
            @Sendable func corners(keep: Double) -> any Geometry2D {
                Union {
                    outside(Vector2D(0, back0), Vector2D(1, inward), keep: keep)
                    outside(Vector2D(v.width, back0), Vector2D(-1, inward), keep: keep)
                }
            }
            // The core in a corner meets the band of the skin at the start height, so the upper zone
            // starts 0.05 mm above it
            let cornerZones = Union {
                corners(keep: r - t).extruded(height: layout.crestZ + 1 - start - 0.05).translated(z: start + 0.05)
                corners(keep: r).extruded(height: start + 1).translated(z: -1)
            }
            let cm = try await measure(Intersection { body; cornerZones }); #expect(cm.bounds == nil, "\(arms) arms \(half): core outside a rear corner \(cm)")
            let s = skin.geometry(of: half)
            let back = half == .a ? Interval(-1, t - 0.05) : Interval(v.depth - t + 0.05, v.depth + 1)
            let shell = box(Interval(-1, v.width + 1), back, Interval(start + 0.05, layout.crestZ + 1))
            #expect(try await measure(Intersection { body; shell }).bounds == nil, "\(arms) arms \(half): core in the back shell")
            #expect(try await overlapVolume(s, shell) > 0, "\(arms) arms \(half): skin at the back")
            #expect(try await overlapVolume(s, body) < overlapTolerance, "\(arms) arms \(half): overlap")
        }
    }

    @Test func `without the band the rounded corner face would show core`() async throws {
        // Positive control for the test above: at the defaults the outer rounding alone cuts into
        // the core, so the band has work to do
        // At 5 degrees from the side the band lies in front of the core surface just above the
        // start of the skin, behind the 3 mm skin of the defaults
        let half = Half.a, r = layout.rearCornerRadius, a = 5.0 * .pi / 180
        let point = probe(x: r - cos(a) * (r - 0.15), y: r - sin(a) * (r - 0.15), z: layout.skinStartZ + 0.5)
        let outerOnly = frame.squareBody(of: half).subtracting { frame.rearCorners(of: half) }
        #expect(try await overlapVolume(point, outerOnly) > 0.99e-3)
        #expect(try await overlapVolume(point, frame.body(of: half)) < 1e-9)
    }

    @Test func `the skin stays out of the lanes under the pad and the end relief`() async throws {
        for half in Half.allCases {
            let s = skin.geometry(of: half)
            for k in layout.workingSlots(of: half.other) {
                let lane = box(Interval(layout.slots[k - 1].upper, layout.slots[k + 1].lower),
                               frame.bridgeY(of: half), Interval(0, layout.jawBottomZ))
                #expect(try await overlapVolume(s, lane) < 1e-9, "lane \(k) \(half)")
            }
            let relief = frame.placed(frame.extrudedProfile(frame.profile.endRelief, x: frame.endLane(of: half.other)), for: half)
            #expect(try await overlapVolume(s, relief) < 1e-9, "relief \(half)")
        }
    }

    // MARK: Keys

    @Test func `each key fills its key slot and is wider at its inner end`() async throws {
        for half in Half.allCases {
            let s = skin.geometry(of: half), body = frame.body(of: half)
            for (i, tooth) in profile.teeth.enumerated() {
                let neck = hypot(tooth[3].y - tooth[0].y, tooth[3].z - tooth[0].z)
                let end = hypot(tooth[2].y - tooth[1].y, tooth[2].z - tooth[1].z)
                #expect(end > neck)
                // The slot is full of skin: the tooth prism is all skin and none of it core
                let prism = frame.placed(frame.extrudedProfile(tooth, x: keyX), for: half)
                let volume = area(tooth) * keyX.length
                #expect(abs(try await overlapVolume(prism, s) - volume) < 1e-6, "key \(i) \(half)")
                #expect(try await overlapVolume(prism, body) < overlapTolerance, "slot \(i) \(half)")
                // A pull along the normal hits the core: the key moved 0.2 out of the pad meets it
                let key = Intersection { s; prism }
                let out = ProfilePoint(y: -(tooth[1].y + tooth[2].y - tooth[0].y - tooth[3].y) / 2,
                                       z: -(tooth[1].z + tooth[2].z - tooth[0].z - tooth[3].z) / 2)
                let d = hypot(out.y, out.z)
                let moved = key.translated(y: (half == .a ? 1 : -1) * 0.2 * out.y / d, z: 0.2 * out.z / d)
                #expect(try await overlapVolume(moved, body) > 1e-2, "pull \(i) \(half)")
            }
        }
    }

    @Test func `the keys stop the end wall short of the sides`() async throws {
        for half in Half.allCases {
            let s = skin.geometry(of: half), body = frame.body(of: half)
            for tooth in profile.teeth {
                let p = inside(tooth, 2.0 / 3)
                for x in [keyX.lower + 0.2, input.width / 2, keyX.upper - 0.2] {
                    #expect(try await overlapVolume(probe(x: x, y: y(p.y, for: half), z: p.z), s) > 0.99e-3, "key at \(x) \(half)")
                }
                for x in [keyX.lower - 0.2, keyX.upper + 0.2] {
                    let at = probe(x: x, y: y(p.y, for: half), z: p.z)
                    #expect(try await overlapVolume(at, s) < 1e-9, "no key at \(x) \(half)")
                    #expect(try await overlapVolume(at, body) > 0.99e-3, "end wall at \(x) \(half)")
                }
            }
        }
    }

    // MARK: Thickness

    @Test func `the skin is the skin thickness along the normal`() async throws {
        // The points of the curve midway between neighboring keys, where the skin has no key; with
        // fewer than two keys, three points spread over the skin
        let dense = profile.curve(samples: 1000)
        let centers = profile.toothCenters
        let skinned = dense.filter { $0.z > layout.skinStartZ + 1 }
        let points = centers.count >= 2
            ? (0..<(centers.count - 1)).map { j in
                ProfilePoint(y: (centers[j].y + centers[j + 1].y) / 2, z: (centers[j].z + centers[j + 1].z) / 2)
            }
            : [1, 2, 3].map { skinned[skinned.count * $0 / 4] }
        #expect(!points.isEmpty)
        let rodWidth = 0.05
        for half in Half.allCases {
            let s = skin.geometry(of: half)
            for (j, mid) in points.enumerated() {
                let i = dense.indices.min { hypot(dense[$0].y - mid.y, dense[$0].z - mid.z) < hypot(dense[$1].y - mid.y, dense[$1].z - mid.z) }!
                let p = dense[i], n = normal(dense, i)
                // A thin rod along the normal from 0.5 outside the curve to 1 mm past the skin inside it
                let angle = Foundation.atan2(-n.y, n.z)
                let rod = box(Interval(center: input.width / 2, length: rodWidth), Interval(center: 0, length: rodWidth),
                              Interval(-(input.skinThickness + 1), 0.5))
                    .rotated(x: Angle(radians: angle))
                    .translated(y: p.y, z: p.z)
                let placedRod = frame.placed(rod, for: half)
                let thickness = try await overlapVolume(placedRod, s) / (rodWidth * rodWidth)
                #expect(abs(thickness - input.skinThickness) < 0.05, "at \(j) \(half): \(thickness)")
            }
        }
    }

    @Test func `all is both halves' skins`() async throws {
        let s = 2.0
        let sum = try await measure(skin.geometry(of: .a, squeezed: s)).volume + measure(skin.geometry(of: .b, squeezed: s)).volume
        #expect(abs(try await measure(skin.all(squeezed: s)).volume - sum) < 1e-6)
        // Each skin's back edge, where it starts on the rear curve, moves with its half
        let back = profile.skinStart.outer.y
        let a = try #require(try await measure(skin.geometry(of: .a, squeezed: s)).bounds)
        #expect(abs(a.minimum.y - (back + s / 2)) < 1e-6)
        let b = try #require(try await measure(skin.geometry(of: .b, squeezed: s)).bounds)
        #expect(abs(b.maximum.y - (input.depth - back - s / 2)) < 1e-6)
    }

    // MARK: Viewing

    /// Writes the core and the skin as a 3MF file for the viewer when `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil))
    func `write the skin for viewing`() async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let frame = self.frame, skin = self.skin
        let file = try await ModelFileGenerator.build(named: "skin") {
            frame.geometry().inPart(name: "Core", color: .steelBlue)
            skin.all().inPart(name: "Skin", color: .orange)
        }
        try await file.write(to: directory.appending(path: "skin.3mf"))
    }
}
