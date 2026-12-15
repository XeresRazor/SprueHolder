import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The label slot of `LabelSlots`: the groove, the ledge, the dimples and the label strip, at the
/// numbers of the sprue labels design (docs/superpowers/specs/2026-12-14-sprue-labels-design.md).
struct LabelSlotsTests {
    typealias L = SprueHolderLimits
    static let profile = RearProfile(SprueHolderLayout(SprueHolderInput.defaults.validated()))
    /// The default Label clearance.
    static let standard = SprueHolderInput.defaults.labelClearance
    static let clearances = [0.05, standard, 0.6]

    static func slot(_ c: Double) -> LabelSlots { LabelSlots(profile: profile, clearance: c) }

    /// The depth of the rear curve at height `z`, from 800 samples.
    static func curveY(atZ z: Double) -> Double {
        let c = profile.curve(samples: 800)
        for (a, b) in zip(c, c.dropFirst()) where a.z >= z && b.z <= z {
            let f = a.z == b.z ? 0 : (a.z - z) / (a.z - b.z)
            return a.y + f * (b.y - a.y)
        }
        return 0
    }

    // MARK: Inputs

    @Test func `the label settings have their defaults and limits and are validated into them`() {
        let d = SprueHolderInput.defaults
        #expect(d.labelSlots && d.labelClearance == 0.25)
        #expect(L.labelClearance == 0.05...0.6)
        var low = d, high = d
        low.labelClearance = 0
        high.labelClearance = 1
        #expect(low.validated().labelClearance == 0.05 && high.validated().labelClearance == 0.6)
        // The fixed sizes of the design
        #expect(L.labelPitch == 16 && L.labelTipWidth == 6 && L.labelTipY == 2.7 && L.labelFlankAngle == 15)
        #expect(L.labelLedgeZ == 1 && L.labelBackGap == 0.175 && L.labelPlateWidth == 14 && L.labelCornerRadius == 2)
        #expect(L.labelStripWidth == 9 && L.labelBumpRadius == 1 && L.labelBumpHeight == 0.3)
        #expect(L.labelLean == 30 && L.labelPlateMinimum == 1.6 && L.labelWidthCap == 12)
        #expect(L.labelBedMargin == 0.2 && L.labelCrestMargin == 0.3)
        // Control: the defaults pass unchanged
        #expect(d.validated().labelClearance == d.labelClearance && d.validated().labelSlots)
    }

    @Test func `the default Label clearance is 0.25 mm, kept by validation, with 0.143 mm of interference per side`() {
        let d = SprueHolderInput.defaults
        #expect(d.labelClearance == 0.25)
        #expect(d.validated().labelClearance == 0.25)
        // A firm click: the bumps press 0.143 mm into each plain flank while the label slides down
        let interference = LabelSlots.insertionInterference(clearance: d.labelClearance)
        #expect(abs(interference - 0.143) < 0.0005, "\(interference)")
        // The numbers derived from it: the floor, the floor and flank gaps, the dimple
        let slot = Self.slot(d.labelClearance)
        #expect(abs(slot.floorY - 2.825) < 1e-12 && abs(slot.floorY - L.labelTipY - 0.125) < 1e-12)
        #expect(abs(slot.dimpleRadius - 1.125) < 1e-12 && L.labelBackGap == 0.175)
    }

    // MARK: The groove

    @Test(arguments: [(0.05, 2.725, 6.07, 10.53), (0.25, 2.825, 6.33, 10.65), (0.35, 2.875, 6.46, 10.71), (0.6, 3.0, 6.78, 10.84)])
    func `the groove is the tail grown by half the clearance`(_ c: (Double, Double, Double, Double)) {
        let slot = Self.slot(c.0)
        #expect(abs(slot.floorY - c.1) < 1e-9 && abs(slot.floorY - (L.labelTipY + c.0 / 2)) < 1e-12)
        #expect(abs(slot.floorWidth - c.2) < 0.005, "\(slot.floorWidth)")
        #expect(abs(slot.runoutZ - c.3) < 0.01, "\(slot.runoutZ)")
        // The floor keeps at least 1 mm of core to the lanes of the other half, from y = spine
        #expect(Self.profile.spineThickness - slot.floorY >= SprueHolderInput.keyWall - 1e-9)
        // Each flank is half the clearance out from the tail flank, along its normal, at every depth
        for y in [0.0, 1.0, 2.7] {
            let gap = (slot.grooveHalfWidth(atY: y) - LabelSlots.tailHalfWidth(atY: y)) * cos(15 * Double.pi / 180)
            #expect(abs(gap - c.0 / 2) < 1e-12)
        }
    }

    @Test func `the tail is 6 mm at its tip and 4.55 mm at the back of the base, the groove has the spec's depths`() {
        #expect(abs(2 * LabelSlots.tailHalfWidth(atY: 2.7) - 6) < 1e-12)
        #expect(abs(2 * LabelSlots.tailHalfWidth(atY: 0) - 4.55) < 0.005)
        let slot = Self.slot(Self.standard)
        // The floor at 1.175 mm from the lanes, and the mouth at the ledge
        #expect(abs(Self.profile.spineThickness - slot.floorY - 1.175) < 1e-9)
        let mouth = 2 * slot.grooveHalfWidth(atY: Self.curveY(atZ: 1))
        #expect(abs(mouth - 4.82) < 0.02, "\(mouth)")
        // The groove depth along Y: the floor less the rear curve
        for (z, depth) in [(1.0, 2.81), (4.0, 2.55), (6.0, 2.17), (8.0, 1.53), (10.0, 0.49)] {
            #expect(abs(slot.floorY - Self.curveY(atZ: z) - depth) < 0.02, "z \(z): \(slot.floorY - Self.curveY(atZ: z))")
        }
    }

    /// A 20 mm block of the rear profile, the core out to the rear curve, without slots.
    static func block() -> any Geometry3D {
        let points = [ProfilePoint(y: 0, z: 0), ProfilePoint(y: profile.padFront, z: 0)]
            + profile.curve(samples: LabelDesign.curveSamples).dropLast()
        return LabelSlots.alongX(Polygon(points.map { Vector2D($0.y, $0.z) }), over: Interval(0, 20))
    }

    @Test(arguments: clearances)
    func `the groove is cut from the ledge to the runout with its floor and flanks where the numbers say`(_ c: Double) async throws {
        let slot = Self.slot(c)
        let core = Self.block().subtracting { slot.groove(at: 10) }
        func probe(_ x: Double, _ y: Double, _ z: Double) async throws -> Double {
            try await PadStyleTests.probe(core, x: x, y: y, z: z, size: 0.01)
        }
        let full = 1e-6
        // Inside the groove, just in front of the floor, is empty from the ledge up
        for z in [1.1, 4.0, 8.0] {
            #expect(try await probe(10, slot.floorY - 0.02, z) < 1e-12, "z \(z)")
            #expect(abs(try await probe(10, slot.floorY + 0.02, z) - full) < 1e-12, "floor at z \(z)")
        }
        // The ledge: core under the groove below z 1.0
        #expect(abs(try await probe(10, 1.5, 0.98) - full) < 1e-12)
        #expect(try await probe(10, 1.5, 1.02) < 1e-12)
        // The flanks at the floor depth, at mid height
        let h = slot.grooveHalfWidth(atY: 2.0)
        for side in [1.0, -1.0] {
            #expect(try await probe(10 + side * (h - 0.02), 2.0, 3.0) < 1e-12)
            #expect(abs(try await probe(10 + side * (h + 0.02), 2.0, 3.0) - full) < 1e-12)
        }
        // Above the runout the floor plane lies outside the core: nothing is cut there
        let removed = try await measure(Self.block()).volume - (try await measure(core).volume)
        let above = try await overlapVolume(slot.groove(at: 10), Intersection {
            Self.block()
            box(Interval(0, 20), Interval(-5, 30), Interval(slot.runoutZ + 0.01, 20))
        })
        #expect(removed > 0 && above < 1e-9, "\(removed) \(above)")
        // The block keeps one solid
        #expect(try await solidVolumes(core).count == 1)
    }

    // MARK: The detent

    @Test func `the bump is a 1 mm cap 0.3 mm high at y 1.85, z 6.5 on both flanks`() async throws {
        for side in [1.0, -1.0] {
            let foot = LabelSlots.bumpFoot(side: side), center = LabelSlots.bumpCenter(side: side)
            #expect(abs(foot.y - 1.85) < 1e-12 && abs(foot.z - 6.5) < 1e-12)
            #expect(abs(abs(foot.x) - LabelSlots.tailHalfWidth(atY: 1.85)) < 1e-12)
            // The center lies inside the tail, the radius less the height from the flank
            let dx = foot.x - center.x, dy = foot.y - center.y
            #expect(abs((dx * dx + dy * dy).squareRoot() - 0.7) < 1e-12 && side * dx > 0)
        }
        // A spherical cap of radius 1 and height 0.3 on each flank: pi h^2 (3R - h) / 3 each
        let cap = Double.pi * 0.09 * (3 - 0.3) / 3
        let tail = Polygon(LabelSlots.tailSection).extruded(height: 20)
        let v = try await measure(LabelSlots.bumps().subtracting { tail }).volume
        #expect(abs(v - 2 * cap) < 0.03 * 2 * cap, "\(v) \(2 * cap)")
        // Each bump reaches 0.1 into the tail, so the two are one solid
        #expect(try await overlapVolume(LabelSlots.bumps(), tail) > 0.1)
        // 1.43 mm across on the flank, and inside the tip and the plate back by 0.17 and 0.53
        let across = 2 * (1 - 0.7 * 0.7).squareRoot()
        #expect(abs(across - 1.43) < 0.005)
        let tip = (2.7 - 1.85) / cos(15 * Double.pi / 180) - across / 2
        #expect(tip > 0.1, "\(tip)")
        // The bump with its root in the tail: within the tip, 1.6 across where it is rooted
        let b = try #require(try await measure(LabelSlots.bump(side: 1)).bounds)
        #expect(b.maximum.y < L.labelTipY, "\(b)")
        #expect(abs(b.size.z - 2 * (1 - 0.6 * 0.6).squareRoot()) < 0.01, "\(b)")
    }

    @Test(arguments: clearances)
    func `the dimple is the bump grown by half the clearance, 0.3 mm deep into the groove flank`(_ c: Double) {
        let slot = Self.slot(c)
        #expect(abs(slot.dimpleRadius - (1 + c / 2)) < 1e-12)
        // From the sphere center the groove flank is 0.7 + c / 2 away, so the dimple is 0.3 deep
        let depth = slot.dimpleRadius - (0.7 + c / 2)
        #expect(abs(depth - 0.3) < 1e-12)
        // Its steepest face, at its upper edge, is within 45 degrees of vertical
        let a = (0.7 + c / 2) / slot.dimpleRadius
        let angle = Foundation.atan2((1 - a * a).squareRoot(), a) * 180 / .pi
        #expect(angle <= 45, "\(c): \(angle)")
        if c == Self.standard {
            let across = 2 * (slot.dimpleRadius * slot.dimpleRadius - (0.7 + c / 2) * (0.7 + c / 2)).squareRoot()
            #expect(abs(slot.dimpleRadius - 1.125) < 1e-12)
            #expect(abs(across - 1.53) < 0.005 && abs(angle - 42.8) < 0.1, "\(across) \(angle)")
        }
    }

    @Test func `the bumps press 0.143 mm into the flanks at the default clearance and none from about 0.51`() {
        #expect(abs(LabelSlots.insertionInterference(clearance: Self.standard) - 0.143) < 0.001)
        // Up to 0.35 the tip meets the floor first: the pressed tail gains half the clearance times sin 15
        #expect(abs(LabelSlots.insertionInterference(clearance: 0.25) - (0.3 - 0.125 - 0.125 * sin(15 * Double.pi / 180))) < 1e-12)
        #expect(LabelSlots.insertionInterference(clearance: 0.5) > 0 && LabelSlots.insertionInterference(clearance: 0.52) < 0)
        // Past 0.35 the plate back meets the rear curve before the tip meets the floor
        #expect(abs(LabelSlots.insertionInterference(clearance: 0.5) - (0.3 - 0.25 - 0.175 * sin(15 * Double.pi / 180))) < 1e-12)
        // The report: per clearance, the interference while sliding (pressed to the floor) and the
        // gap around the seated bump, which is half the clearance
        for c in stride(from: 0.20, through: 0.501, by: 0.05) {
            print(String(format: "DETENT clearance %.2f: interference %.3f mm per side pressed to the floor, %.3f centered; seated gap %.3f",
                         c, LabelSlots.insertionInterference(clearance: c), L.labelBumpHeight - c / 2, c / 2))
        }
    }

    // MARK: The label strip

    @Test func `the strip runs from the start of the skin to the curve at the spine thickness`() {
        let slot = Self.slot(Self.standard)
        let top = slot.stripTop
        #expect(abs(top.outer.y - Self.profile.spineThickness) < 1e-9 && abs(top.outer.z - 11.70) < 0.01, "\(top.outer)")
        let dy = top.outer.y - top.inner.y, dz = top.outer.z - top.inner.z
        #expect(abs((dy * dy + dz * dz).squareRoot() - Self.profile.skinThickness) < 1e-9)
        #expect(LabelSlots.stripX(at: 10) == Interval(5.5, 14.5))
        // 1.56 mm of PETG from the top of the groove floor to the skin end face
        let floorTop = ProfilePoint(y: slot.floorY, z: slot.runoutZ)
        let ny = top.outer.y - top.inner.y, nz = top.outer.z - top.inner.z
        let toEndFace = abs((floorTop.y - top.outer.y) * nz - (floorTop.z - top.outer.z) * ny) / (ny * ny + nz * nz).squareRoot()
        #expect(abs(toEndFace - 1.56) < 0.005, "\(toEndFace)")
        let wall = ((floorTop.y - top.inner.y) * (floorTop.y - top.inner.y) + (floorTop.z - top.inner.z) * (floorTop.z - top.inner.z)).squareRoot()
        #expect(wall >= 1, "\(wall)")
        // PETG beside the groove floor and beside the dimples, to the strip edges
        for c in Self.clearances {
            let s = Self.slot(c)
            let beside = L.labelStripWidth / 2 - s.floorWidth / 2
            let dimple = L.labelStripWidth / 2 - (LabelSlots.bumpCenter(side: 1).x + s.dimpleRadius)
            #expect(beside >= 1 && dimple >= 1, "\(c): \(beside) \(dimple)")
        }
    }

    /// A 20 mm window of a spine pad of the defaults: the core with the key slots over x 2 to 18 and
    /// the skin with its keys, both from the profile, as `BaseDesign` and `RearSkinDesign` build
    /// them, without the lanes under the pad.
    static func padWindow() -> (core: any Geometry3D, skin: any Geometry3D) {
        let keys = Interval(2, 18), all = Interval(0, 20)
        @Sendable func along(_ points: [ProfilePoint], _ x: Interval) -> any Geometry3D {
            LabelSlots.alongX(Polygon(points.map { Vector2D($0.y, $0.z) }), over: x)
        }
        let core = along(profile.coreOutline, all)
            .subtracting {
                for tooth in profile.teeth { along(tooth, keys) }
            }
        let skin = along(profile.plainRibbon, all)
            .adding {
                for tooth in profile.teeth { along(tooth, keys) }
            }
        return (core, skin)
    }

    @Test func `the strip takes the skin and its keys, which end at the strip faces`() async throws {
        let slot = Self.slot(Self.standard)
        let window = Self.padWindow()
        let cut = slot.cut(core: window.core, skin: window.skin, at: 10)
        // Each is one solid, they do not overlap, and the skin still starts at half the base height
        #expect(try await solidVolumes(cut.core).count == 1)
        #expect(try await solidVolumes(cut.skin).count == 1)
        #expect(try await overlapVolume(cut.core, cut.skin) < 1e-6)
        let skinBounds = try #require(try await measure(cut.skin).bounds)
        #expect(abs(skinBounds.minimum.z - SprueHolderLayout(.defaults).skinStartZ) < 1e-9)
        // No skin in the strip below its top (and below the upper key, which lies beside the end
        // face), skin above it
        let strip = LabelSlots.stripX(at: 10)
        let lowestUpper = Self.profile.teeth.map { $0.map(\.z).min()! }.max()!
        let below = box(strip, Interval(-1, 30), Interval(0, min(slot.stripTop.inner.z, lowestUpper) - 0.01))
        #expect(try await overlapVolume(cut.skin, slot.strip(at: 10)) < 1e-6)
        #expect(try await overlapVolume(cut.skin, below) < 1e-6)
        #expect(try await overlapVolume(cut.skin, box(strip, Interval(-1, 30), Interval(slot.stripTop.outer.z, 20))) > 1)
        // The lower key: cut through in the strip, its slot filled with core; whole outside it
        let teeth = Self.profile.teeth
        let lower = try #require(teeth.min { $0.map(\.z).max()! < $1.map(\.z).max()! })
        #expect(lower.map(\.z).max()! < slot.stripTop.inner.z)
        let toothIn = LabelSlots.alongX(Polygon(lower.map { Vector2D($0.y, $0.z) }), over: Interval(strip.lower, strip.upper))
        let toothOut = LabelSlots.alongX(Polygon(lower.map { Vector2D($0.y, $0.z) }), over: Interval(2, strip.lower))
        let toothVolume = try await measure(toothIn).volume
        #expect(try await overlapVolume(cut.skin, toothIn) < 1e-6)
        let filled = try await overlapVolume(cut.core, toothIn) + (try await overlapVolume(slot.groove(at: 10), toothIn))
        #expect(filled >= toothVolume - 1e-6, "\(filled) \(toothVolume)")
        #expect(abs(try await overlapVolume(cut.skin, toothOut) - (try await measure(toothOut).volume)) < 1e-6)
        // Inside the strip the core reaches the rear curve: core and skin together are the outer section
        let band = box(strip, Interval(-1, 30), Interval(4.2, 5))
        let section = Intersection { Union { cut.core; cut.skin }; band }
        let outer = Intersection { Self.block().subtracting { slot.groove(at: 10) }; band }
        let together = try await measure(section).volume, whole = try await measure(outer).volume
        #expect(abs(together - whole) < 0.01 * whole, "\(together) \(whole): chords of 32 and 96 samples")
    }
}
