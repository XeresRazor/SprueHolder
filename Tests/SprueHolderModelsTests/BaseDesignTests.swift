import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

struct BaseDesignTests {
    let frame = BaseDesign(SprueHolderInput.withoutLabelSlots)
    var layout: SprueHolderLayout { frame.layout }
    var input: SprueHolderInput { frame.layout.input }
    var maxSqueeze: Double { input.preload + input.openingTravel }
    var fullZ: Interval { Interval(0, input.height) }

    /// The Y range of the pad of `half` behind its front face, without the spine.
    func bridgeY(of half: Half) -> Interval {
        half == .a ? Interval(input.spineThickness, layout.padFront(of: .a))
                   : Interval(layout.padFront(of: .b), input.depth - input.spineThickness)
    }

    /// A point of half A's profile placed for `half`: half B's is turned 180 degrees about Z,
    /// which for a profile running the full width only mirrors Y.
    func y(_ y: Double, for half: Half) -> Double { half == .a ? y : input.depth - y }

    /// A small cube around a point.
    func probe(x: Double, y: Double, z: Double, size: Double = 0.2) -> any Geometry3D {
        box(Interval(center: x, length: size), Interval(center: y, length: size), Interval(center: z, length: size))
    }

    // MARK: Slots

    @Test func `every working arm has a tab slot through its full height`() async throws {
        let slotArea = (input.tabWidth + input.slotClearance) * (input.tabThickness + input.slotClearance)
        for half in Half.allCases {
            let body = frame.body(of: half)
            for k in layout.workingSlots(of: half) {
                // The arm around the slot, a little larger than the slot, less the body, is the slot
                let around = box(layout.slotX(slot: k).expanded(by: 0.5), layout.slotY(of: half).expanded(by: 0.5), fullZ)
                let hole = try await measure(around.subtracting { body }).volume
                #expect(abs(hole - slotArea * input.height) < 1e-6, "slot \(k) of \(half)")
                // Positive control: the slot lies inside the arm, which has material around it
                let ring = try await overlapVolume(around, body)
                let ringArea = (input.tabWidth + input.slotClearance + 1) * (input.tabThickness + input.slotClearance + 1) - slotArea
                #expect(abs(ring - ringArea * input.height) < 1e-6, "ring \(k) of \(half)")
            }
        }
    }

    @Test func `end arms have no slot`() async throws {
        // At the defaults the low crest moves the relief to the pad front and the end arms stop
        // short, about at the slots, so the check runs on the higher crest of the keyed input,
        // where the end arms run the full arm length
        let frame = BaseDesign(SprueHolderInput.keyed), layout = frame.layout
        #expect(layout.endArmY(of: .a) == layout.armY(of: .a))
        for half in Half.allCases {
            // Where a working arm has its slot, as far as the end arm runs straight before its
            // rounded tip
            let e = layout.endSlot(of: half), slot = layout.slotY(of: half)
            let end = layout.endArmY(of: half), r = layout.endArmTipRadius
            let straight = half == .a ? Interval(end.lower, end.upper - r) : Interval(end.lower + r, end.upper)
            let span = Interval(max(slot.lower, straight.lower), min(slot.upper, straight.upper))
            #expect(span.length > 1, "\(half)")
            let where_ = box(layout.slots[e], span, fullZ)
            let expected = layout.slots[e].length * span.length * input.height
            #expect(abs(try await overlapVolume(where_, frame.body(of: half)) - expected) < 1e-6, "\(half)")
        }
    }

    // MARK: The halves

    @Test(arguments: [0.0, 1.5, 3, 4.5, 6, 7.5])
    func `the halves never intersect up to the full squeeze`(_ fraction: Double) async throws {
        let s = fraction / 7.5 * maxSqueeze
        let a = frame.body(of: .a).translated(y: s / 2)
        let b = frame.body(of: .b).translated(y: -s / 2)
        #expect(try await overlapVolume(a, b) < 1e-9, "squeeze \(s)")
    }

    @Test func `squeezed past the end relief the end arm meets the other half`() async throws {
        let s = maxSqueeze + SprueHolderLayout.endReliefMargin + 0.5
        let a = frame.body(of: .a).translated(y: s / 2)
        let b = frame.body(of: .b).translated(y: -s / 2)
        #expect(try await overlapVolume(a, b) > 1e-3)
    }

    @Test(arguments: [0.0, 3.75, 7.5])
    func `the frame never stands below the bed`(_ fraction: Double) async throws {
        let s = fraction / 7.5 * maxSqueeze
        let bounds = try #require(try await measure(frame.geometry(squeezed: s)).bounds)
        #expect(bounds.minimum.z > -1e-9)
        #expect(abs(bounds.minimum.z) < 1e-9)
    }

    @Test func `the base fills its footprint and the core top is under the skin at the crest`() async throws {
        let bounds = try #require(try await measure(frame.geometry()).bounds)
        #expect(abs(bounds.minimum.x) < 1e-6 && abs(bounds.maximum.x - input.width) < 1e-6)
        // Below the start of the skin the core reaches the back of each spine at the bed
        #expect(abs(bounds.minimum.y) < 1e-6)
        #expect(abs(bounds.maximum.y - input.depth) < 1e-6)
        #expect(abs(bounds.maximum.z - (layout.crestZ - input.skinThickness)) < 1e-6)
    }

    @Test func `the base and each half are one solid`() async throws {
        #expect(try await solidVolumes(frame.geometry()).count == 1)
        for half in Half.allCases {
            #expect(try await solidVolumes(frame.body(of: half)).count == 1, "\(half)")
        }
    }

    // MARK: End arms

    @Test func `the end arm covers the side of the neighbor's spring`() async throws {
        for half in Half.allCases {
            let e = layout.endSlot(of: half)
            let neighbor = e == 0 ? 1 : e - 1
            #expect(layout.owner(of: neighbor) == half.other)
            let springY = layout.springY(of: half.other)
            let armY = layout.armY(of: half)
            #expect(armY.lower <= springY.lower && armY.upper >= springY.upper, "\(half)")
            // The end arm is solid beside the whole spring
            let beside = box(layout.slots[e], springY, fullZ)
            let expected = layout.slots[e].length * springY.length * input.height
            #expect(abs(try await overlapVolume(beside, frame.body(of: half)) - expected) < 1e-6, "\(half)")
        }
    }

    @Test func `the end arm tips are rounded with the rear radius limited to half the end arm width`() async throws {
        let r = min(input.rearRadius, input.endArmWidth / 2)
        for half in Half.allCases {
            let e = layout.endSlot(of: half), x = layout.slots[e]
            let tip = half == .a ? layout.endArmY(of: .a).upper : layout.endArmY(of: .b).lower
            let inward = half == .a ? -1.0 : 1.0
            let body = frame.body(of: half)
            // The tip corners are cut away
            for cx in [x.lower + 0.15, x.upper - 0.15] {
                #expect(try await overlapVolume(probe(x: cx, y: tip + inward * 0.15, z: 4), body) < 1e-9, "corner \(half)")
            }
            // The middle of the tip reaches the full arm length
            #expect(try await overlapVolume(probe(x: x.center, y: tip + inward * 0.15, z: 4), body) > 7e-3, "middle \(half)")
            // The side is straight up to the start of the arc, and not beyond
            #expect(try await overlapVolume(probe(x: x.lower + 0.1, y: tip + inward * (r + 0.2), z: 4, size: 0.1), body) > 9e-4)
            #expect(try await overlapVolume(probe(x: x.lower + 0.1, y: tip + inward * (r - 1.5), z: 4, size: 0.1), body) < 1e-9)
        }
    }

    // MARK: Gaps

    @Test func `the thinnest guide gap equals the guide clearance`() async throws {
        let slots = layout.slots
        let gaps = (0..<(slots.count - 1)).map { slots[$0 + 1].lower - slots[$0].upper }
        #expect(abs(gaps.min()! - input.guideClearance) < 1e-9)
        // Measured on the geometry: a box in the gap is clear, a slightly wider one meets both arms
        let k = gaps.firstIndex { abs($0 - input.guideClearance) < 1e-9 }!
        let overlapY = layout.armY(of: .a).intersection(layout.armY(of: .b))!.expanded(by: -1)
        let both = Union { frame.body(of: .a); frame.body(of: .b) }
        let gap = Interval(slots[k].upper, slots[k + 1].lower)
        #expect(try await overlapVolume(box(gap, overlapY, fullZ), both) < 1e-9)
        let left = Interval(gap.lower - 0.01, gap.lower), right = Interval(gap.upper, gap.upper + 0.01)
        #expect(try await overlapVolume(box(left, overlapY, fullZ), both) > 1e-4)
        #expect(try await overlapVolume(box(right, overlapY, fullZ), both) > 1e-4)
    }

    // MARK: Pad

    @Test func `every part of the pad above an opposing arm is a bridge held by its own arms`() async throws {
        for half in Half.allCases {
            let body = frame.body(of: half)
            // Past the pocket fillets in the lane corners at the spine face
            let bridge = bridgeY(of: half).expanded(by: -0.2)
            let p = layout.pocketCornerRadius
            let y = half == .a ? Interval(bridge.lower + p, bridge.upper) : Interval(bridge.lower, bridge.upper - p)
            for k in layout.workingSlots(of: half.other) {
                let lane = Interval(layout.slots[k - 1].upper, layout.slots[k + 1].lower)
                for i in 0...4 {
                    let x = Interval(center: lane.lower + 0.1 + Double(i) * (lane.length - 0.2) / 4, length: 0.1)
                    // Nothing of the half below the bridge
                    #expect(try await overlapVolume(box(x, y, Interval(0, layout.jawBottomZ)), body) < 1e-9, "under \(k) \(i) \(half)")
                    // The bridge is there above it. The tip of the key slot nearest the spine
                    // grazes the bridge root (a few 1e-6 mm^3 of this probe).
                    let above = box(x, y, Interval(layout.jawBottomZ, layout.jawBottomZ + 0.5))
                    #expect(abs(try await overlapVolume(above, body) - 0.05 * y.length) < 1e-4, "bridge \(k) \(i) \(half)")
                }
                // Held on both sides along X by the half's own arms, up to the bridge
                for side in [Interval(lane.lower - 0.3, lane.lower), Interval(lane.upper, lane.upper + 0.3)] {
                    let leg = box(side, y, Interval(0, layout.jawBottomZ))
                    #expect(abs(try await overlapVolume(leg, body) - 0.3 * y.length * layout.jawBottomZ) < 1e-6, "leg \(k) \(half)")
                }
            }
        }
    }

    @Test func `the pad clears the other half's springs by the Z clearance`() async throws {
        for half in Half.allCases {
            let body = frame.body(of: half)
            // The other half's springs where they run under this half's pad. The ends of a spring
            // fuse into its arm and the spine, so they are left out.
            let under = Intersection {
                frame.springs()
                box(Interval(0, input.width), bridgeY(of: half).expanded(by: -0.1), Interval(-1, input.height + 1))
            }
            #expect(try await overlapVolume(under.translated(z: input.zClearance - 0.01), body) < 1e-9, "\(half)")
            // Positive control: lifted past the clearance the springs run into the bridges
            #expect(try await overlapVolume(under.translated(z: input.zClearance + 0.05), body) > 1e-3, "lifted \(half)")
        }
    }

    @Test func `the relief over the other half's end arm has a self-supporting roof`() async throws {
        // On the pad of the keyed input, where the relief starts at the end arm tip: at the
        // defaults the low crest moves it forward, to 1.3 mm behind the pad front, too little for
        // the roof checks below
        #expect(frame.profile.reliefStart > layout.endReliefStart && layout.padFront(of: .a) - frame.profile.reliefStart < 2.5)
        let frame = BaseDesign(SprueHolderInput.keyed), layout = frame.layout, input = layout.input
        let y0 = frame.profile.reliefStart
        let front = layout.padFront(of: .a)
        #expect(y0 > input.spineThickness && y0 < front)
        for half in Half.allCases {
            let e = layout.endSlot(of: half.other)
            let lane = e == 0 ? Interval(0, layout.slots[1].lower) : Interval(layout.slots[e - 1].upper, input.width)
            let body = frame.body(of: half)
            for d in [0.5, 1.5, 2.5] {
                let yy = y(y0 + d, for: half)
                // Clear under the 45 degree roof, solid just above it
                let under = box(lane.expanded(by: -0.1), Interval(center: yy, length: 0.1), Interval(0, layout.jawBottomZ + d - 0.1))
                #expect(try await overlapVolume(under, body) < 1e-9, "under \(d) \(half)")
                let roof = box(lane.expanded(by: -0.1), Interval(center: yy, length: 0.1), Interval(layout.jawBottomZ + d + 0.1, layout.jawBottomZ + d + 0.3))
                #expect(try await overlapVolume(roof, body) > 1e-3, "roof \(d) \(half)")
            }
            // Behind the relief the pad is solid down to the bed over the end lane
            let behind = box(lane.expanded(by: -0.1), Interval(center: y(y0 - 0.5, for: half), length: 0.2), Interval(0, layout.jawBottomZ))
            #expect(try await overlapVolume(behind, body) > 1e-3, "behind \(half)")
        }
    }

    @Test func `key slots run along X and stop short of the sides and the rounded rear corners`() async throws {
        let profile = RearProfile(layout)
        #expect(profile.teeth.count == input.skinKeys && input.skinKeys > 0)
        let inner = layout.keyX.lower, outer = layout.keyX.upper
        #expect(inner == max(RearProfile.keyEndWall, input.rearRadius + SprueHolderInput.keyWall))
        for half in Half.allCases {
            let body = frame.body(of: half)
            for tooth in profile.teeth {
                // A point inside the tooth, two thirds of the way from its neck to its inner end
                let neck = ProfilePoint(y: (tooth[0].y + tooth[3].y) / 2, z: (tooth[0].z + tooth[3].z) / 2)
                let end = ProfilePoint(y: (tooth[1].y + tooth[2].y) / 2, z: (tooth[1].z + tooth[2].z) / 2)
                let p = ProfilePoint(y: neck.y + (end.y - neck.y) * 2 / 3, z: neck.z + (end.z - neck.z) * 2 / 3)
                for x in [inner + 0.3, input.width / 2, outer - 0.3] {
                    #expect(try await overlapVolume(probe(x: x, y: y(p.y, for: half), z: p.z), body) < 1e-9, "slot at \(x) \(half)")
                }
                for x in [inner - 0.3, outer + 0.3] {
                    #expect(try await overlapVolume(probe(x: x, y: y(p.y, for: half), z: p.z), body) > 7e-3, "end wall at \(x) \(half)")
                }
            }
        }
    }

    // MARK: Rear corners

    @Test func `the rear corners are rounded in plan`() async throws {
        for half in Half.allCases {
            let body = frame.body(of: half)
            for x in [0.2, input.width - 0.2] {
                // Behind the core surface near the bed: cut away at the corner, present further in
                #expect(try await overlapVolume(probe(x: x, y: y(1.5, for: half), z: 0.5), body) < 1e-9, "corner \(x) \(half)")
                let inside = x < 1 ? 2.2 : input.width - 2.2
                #expect(try await overlapVolume(probe(x: inside, y: y(2.2, for: half), z: 0.5), body) > 7e-3, "inside \(x) \(half)")
            }
        }
        // Positive control: with no rear radius the corner probe meets the core
        var square = SprueHolderInput.defaults
        square.rearRadius = 0
        let plain = BaseDesign(square)
        #expect(try await overlapVolume(probe(x: 0.2, y: 1.5, z: 0.5), plain.body(of: .a)) > 7e-3)
    }

    // MARK: Springs

    @Test func `there is one spring under every working arm and none under the end arms`() async throws {
        let springs = frame.springs()
        #expect(try await solidVolumes(springs).count == 2 * input.armsPerHalf)
        for half in Half.allCases {
            let e = layout.endSlot(of: half)
            let lane = box(layout.slots[e], Interval(-1, input.depth + 1), Interval(-1, input.height + 1))
            #expect(try await overlapVolume(springs, lane) < 1e-9, "\(half)")
            for k in layout.workingSlots(of: half) {
                let column = box(layout.slots[k], layout.springY(of: half), fullZ)
                #expect(try await overlapVolume(springs, column) > 1, "spring \(k)")
            }
        }
    }

    @Test func `the frame is built from the layout as given`() {
        var odd = SprueHolderInput.defaults
        odd.endArmWidth = 50
        let raw = BaseDesign(layout: SprueHolderLayout(odd))
        #expect(raw.layout.input.endArmWidth == 50)
        #expect(BaseDesign(odd).layout.input.endArmWidth <= SprueHolderLimits.endArmWidth.upperBound)
    }

    // MARK: Viewing

    /// Writes the frame as 3MF files for the viewer when `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil))
    func `write the frame for viewing`() async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let frame = self.frame
        for (name, squeeze) in [("frame rest", 0.0), ("frame squeezed", maxSqueeze)] {
            let file = try await ModelFileGenerator.build(named: name) {
                frame.body(of: .a).translated(y: squeeze / 2).inPart(name: "Half A", color: .steelBlue)
                frame.body(of: .b).translated(y: -squeeze / 2).inPart(name: "Half B", color: .orange)
                frame.springs(squeezed: squeeze).inPart(name: "Springs", color: .gray)
            }
            try await file.write(to: directory.appending(path: "\(name).3mf"))
        }
    }
}
