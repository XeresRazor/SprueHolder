import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The holder assembled: the frame, the skin and both jaws seated, squeezed open by
/// `preload + openingTravel * opening`. The expectations come from the layout's numbers and from
/// the geometry's own extents.
struct SprueHolderDesignTests {
    static let openings = [0.0, 0.5, 1.0]

    let assembly = SprueHolderDesign(SprueHolderInput.defaults)
    var layout: SprueHolderLayout { assembly.layout }
    var input: SprueHolderInput { assembly.input }

    func assembly(_ change: (inout SprueHolderInput) -> Void) -> SprueHolderDesign {
        var i = SprueHolderInput.defaults
        change(&i)
        return SprueHolderDesign(i)
    }

    /// The squeeze the formula gives for an opening.
    func squeeze(_ opening: Double, _ i: SprueHolderInput) -> Double {
        i.preload + i.openingTravel * min(max(opening, 0), 1)
    }

    /// A half moved toward the other by half the squeeze: half A up in Y, half B down.
    func shift(_ half: Half, _ squeezed: Double) -> Double {
        half == .a ? squeezed / 2 : -squeezed / 2
    }

    /// Everything above the arms: the box over the whole base from `z` up.
    func above(_ z: Double, _ i: SprueHolderInput) -> any Geometry3D {
        box(Interval(-1, i.width + 1), Interval(-20, i.depth + 20), Interval(z, 100))
    }

    /// The pad of `half` (core and skin) moved with its half, above the jaw bar bottom, where only
    /// the pad stands.
    func padAboveArms(_ a: SprueHolderDesign, _ half: Half, squeezed: Double) -> any Geometry3D {
        Intersection {
            Union {
                a.frame.body(of: half).translated(y: shift(half, squeezed))
                a.skin.geometry(of: half, squeezed: squeezed)
            }
            above(a.layout.jawBottomZ + 0.01, a.input)
        }
    }

    /// The gap along Y between the front face of `half`'s pad and the back of the other half's jaw
    /// bar, measured in the geometry.
    func stopGap(_ a: SprueHolderDesign, _ half: Half, squeezed: Double) async throws -> Double {
        let pad = try #require(try await measure(padAboveArms(a, half, squeezed: squeezed)).bounds)
        let bar = try #require(try await measure(Intersection {
            a.installedBackbone(of: half.other, squeezed: squeezed)
            above(a.layout.jawBottomZ, a.input)
        }).bounds)
        return half == .a ? bar.minimum.y - pad.maximum.y : pad.minimum.y - bar.maximum.y
    }

    /// Checks at one squeeze that each jaw backbone meets nothing of the frame, the springs or the
    /// skin, since its tabs sit in their slots with the slot clearance; and that the faces meet
    /// nothing of the base.
    func expectNoCollisions(_ a: SprueHolderDesign, squeezed: Double, _ label: String) async throws {
        let springs = a.frame.springs(squeezed: squeezed)
        let skins = a.skin.all(squeezed: squeezed)
        for half in Half.allCases {
            let backbone = a.installedBackbone(of: half, squeezed: squeezed)
            let own = a.frame.body(of: half).translated(y: shift(half, squeezed))
            let other = a.frame.body(of: half.other).translated(y: shift(half.other, squeezed))
            #expect(try await overlapVolume(backbone, own) < 1e-9, "\(label) \(half) own body")
            #expect(try await overlapVolume(backbone, other) < 1e-9, "\(label) \(half) other body")
            #expect(try await overlapVolume(backbone, springs) < 1e-9, "\(label) \(half) springs")
            #expect(try await overlapVolume(backbone, skins) < 1e-9, "\(label) \(half) skin")
            let face = a.installedFace(of: half, squeezed: squeezed)
            #expect(try await overlapVolume(face, a.frame.geometry(squeezed: squeezed)) < 1e-9, "\(label) \(half) face, core")
            #expect(try await overlapVolume(face, skins) < 1e-9, "\(label) \(half) face, skin")
        }
    }

    // MARK: Squeeze

    @Test func `the default preview opening is half`() {
        #expect(SprueHolderDesign.defaultPreviewOpening == 0.5)
    }

    @Test func `the squeeze is the preload plus the opening travel times the opening, limited to 0 to 1`() {
        for opening in [-1.0, 0, 0.25, 0.5, 1, 2] {
            #expect(abs(assembly.assemblySqueeze(opening: opening) - squeeze(opening, input)) < 1e-12)
        }
        #expect(abs(assembly.assemblySqueeze(opening: 0) - 2) < 1e-12)
        #expect(abs(assembly.assemblySqueeze(opening: 1) - 7) < 1e-12)
        #expect(abs(assembly.assemblySqueeze() - 4.5) < 1e-12)
    }

    @Test(arguments: openings)
    func `the parts are the squeezed frame, the skins and both seated jaws`(_ opening: Double) async throws {
        let s = squeeze(opening, input)
        let parts = assembly.assembly(opening: opening)
        let core = try await measure(parts.core)
        let coreBounds = try #require(core.bounds)
        // Each half moves toward the other by half the squeeze, so the base is shorter by the
        // squeeze. Below the start of the skin the core reaches each back, so the core alone and
        // the core with the skin both span the full squeezed depth.
        #expect(abs(coreBounds.minimum.y - s / 2) < 1e-6)
        #expect(abs(coreBounds.maximum.y - (input.depth - s / 2)) < 1e-6)
        let whole = try #require(try await measure(Union { parts.core; parts.skin }).bounds)
        #expect(abs(whole.size.y - (input.depth - s)) < 1e-6)
        #expect(abs(core.volume - (try await measure(assembly.frame.geometry(squeezed: s)).volume)) < 1e-6)
        #expect(abs(try await measure(parts.skin).volume - (try await measure(assembly.skin.all(squeezed: s)).volume)) < 1e-6)
        let one = try await measure(assembly.jaw.backbone()).volume
        #expect(abs(try await measure(parts.backbones).volume - 2 * one) < 1e-6)
        let face = try await measure(assembly.jaw.face()).volume
        #expect(abs(try await measure(parts.faces).volume - 2 * face) < 1e-3)
    }

    // MARK: Faces

    @Test func `at opening 0 the two faces just touch`() async throws {
        let s = squeeze(0, input)
        let a = try #require(try await measure(assembly.installedFace(of: .a, squeezed: s)).bounds)
        let b = try #require(try await measure(assembly.installedFace(of: .b, squeezed: s)).bounds)
        // Half A's face plane is its lower Y, half B's its upper Y
        #expect(abs(a.minimum.y - b.maximum.y) < 1e-6)
        #expect(try await overlapVolume(assembly.installedFace(of: .a, squeezed: s), assembly.installedFace(of: .b, squeezed: s)) < 1e-9)
        // Control: squeezed 0.5 mm less than the preload, the faces overlap
        let less = s - 0.5
        #expect(try await overlapVolume(assembly.installedFace(of: .a, squeezed: less), assembly.installedFace(of: .b, squeezed: less)) > 1)
    }

    @Test(arguments: openings)
    func `the faces open by the opening travel times the opening`(_ opening: Double) async throws {
        let s = squeeze(opening, input)
        let a = try #require(try await measure(assembly.installedFace(of: .a, squeezed: s)).bounds)
        let b = try #require(try await measure(assembly.installedFace(of: .b, squeezed: s)).bounds)
        #expect(abs((a.minimum.y - b.maximum.y) - input.openingTravel * opening) < 1e-6)
    }

    // MARK: Stops

    // The pad front of half A is `padFront(.a) = backY(.b) - (openingTravel + preload)` at rest.
    // Squeezed by s, half A's pad moves up by s / 2 and half B's bar down by s / 2, so the gap is
    // `openingTravel + preload - s`. With `s = preload + openingTravel * opening` the preload
    // cancels and the gap is exactly `openingTravel * (1 - opening)`: 5, 2.5 and 0 at the defaults.
    // Half B is the same turned 180 degrees.
    @Test(arguments: openings)
    func `the gap between each pad front and the other half's jaw bar is the travel still to go`(_ opening: Double) async throws {
        let s = squeeze(opening, input)
        for half in Half.allCases {
            let gap = try await stopGap(assembly, half, squeezed: s)
            #expect(abs(gap - input.openingTravel * (1 - opening)) < 1e-6, "\(half) opening \(opening)")
        }
    }

    @Test func `at the default travel the stop gap is 5, 2.5 and 0 mm at opening 0, 0.5 and 1`() async throws {
        let d = SprueHolderInput.defaults
        #expect(d.openingTravel == 5)
        for (opening, expected) in [(0.0, 5.0), (0.5, 2.5), (1.0, 0.0)] {
            #expect(abs(expected - d.openingTravel * (1 - opening)) < 1e-12)
            for half in Half.allCases {
                let gap = try await stopGap(assembly, half, squeezed: squeeze(opening, d))
                #expect(abs(gap - expected) < 1e-6, "\(half) opening \(opening)")
            }
        }
    }

    @Test func `squeezed past opening 1 the bar runs into the pad front, only at the stop face`() async throws {
        let delta = 0.1, s = squeeze(1, input) + delta
        let i = input
        for half in Half.allCases {
            let bar = assembly.installedBackbone(of: half.other, squeezed: s)
            let pad = Union {
                assembly.frame.body(of: half).translated(y: shift(half, s))
                assembly.skin.geometry(of: half, squeezed: s)
            }
            let hit = try await measure(Intersection { bar; pad })
            let bounds = try #require(hit.bounds)
            // A slab `delta` thick at the pad front, across the whole width
            #expect(abs(bounds.size.y - delta) < 1e-6, "\(half)")
            #expect(bounds.minimum.x < 0.01 && bounds.maximum.x > i.width - 0.01, "\(half)")
            #expect(bounds.minimum.z >= layout.jawBottomZ - 1e-9, "\(half)")
            // Over the other half's end arm lane the relief leaves the part of the front face above
            // its 45 degree roof as the stop, and the bar meets nothing of the relief behind it.
            // Squeezed `delta` past the stop, the bar reaches `delta` behind the pad front, where
            // the roof is `delta` lower.
            let profile = RearProfile(layout)
            let roof = layout.jawBottomZ + max(0, profile.padFront - delta - profile.reliefStart)
            let lane = assembly.frame.endLane(of: half.other)
            let corner = try #require(try await measure(Intersection {
                bar; pad
                box(lane, Interval(-20, i.depth + 20), Interval(-1, 100))
            }).bounds, "\(half)")
            #expect(abs(corner.size.y - delta) < 1e-6, "\(half)")
            #expect(abs(corner.minimum.z - roof) < 1e-3, "\(half)")
        }
    }

    @Test func `the crest overlaps the jaw bar in Z by at least 3 mm`() async throws {
        // The pad's front face (core and skin) above the jaw bar bottom, in a thin slab behind the front
        let front = layout.padFront(of: .a)
        let slab = try #require(try await measure(Intersection {
            Union { assembly.frame.body(of: .a); assembly.skin.geometry(of: .a) }
            box(Interval(-1, input.width + 1), Interval(front - 0.05, front), Interval(layout.jawBottomZ, 100))
        }).bounds)
        let bar = Interval(layout.jawBottomZ, layout.jawTopZ)
        let overlap = min(slab.maximum.z, bar.upper) - max(slab.minimum.z, bar.lower)
        #expect(overlap >= 3)
        #expect(abs(slab.maximum.z - layout.crestZ) < 1e-6)
        #expect(layout.crestZ - layout.jawBottomZ >= 3)
    }

    /// At the lowest and the highest jaw the pad front still stops against the bar, which it
    /// overlaps by at least 3 mm, the gap closes exactly at the full squeeze and nothing collides.
    @Test(arguments: [8.0, 32.0])
    func `the pad stop works at both ends of the jaw height range`(_ height: Double) async throws {
        let a = assembly { $0.setJawHeight(height) }
        #expect(a.input.jawHeight == height)
        let l = a.layout
        // The bar runs from the jaw bottom to the jaw top, the pad front from the jaw bottom to the crest
        let overlap = min(l.crestZ, l.jawTopZ) - l.jawBottomZ
        #expect(overlap >= 3, "jaw height \(height): overlap \(overlap) mm")
        let front = l.padFront(of: .a)
        let slab = try #require(try await measure(Intersection {
            Union { a.frame.body(of: .a); a.skin.geometry(of: .a) }
            box(Interval(-1, a.input.width + 1), Interval(front - 0.05, front), Interval(l.jawBottomZ, 100))
        }).bounds)
        #expect(min(slab.maximum.z, l.jawTopZ) - max(slab.minimum.z, l.jawBottomZ) >= 3)
        let s = squeeze(1, a.input)
        for half in Half.allCases {
            #expect(abs(try await stopGap(a, half, squeezed: s)) < 1e-6, "\(height) \(half)")
        }
        try await expectNoCollisions(a, squeezed: s, "jaw height \(height)")
    }

    // MARK: Collisions

    @Test(arguments: openings)
    func `no jaw meets the frame, the springs or the skin except its own tabs in their slots`(_ opening: Double) async throws {
        let a = assembly
        try await expectNoCollisions(a, squeezed: squeeze(opening, a.input), "opening \(opening)")
    }

    @Test func `the seated tabs lie inside their slots, which they fill but for the clearance`() async throws {
        let i = input
        let s = squeeze(0.5, i)
        for half in Half.allCases {
            let slots = Union {
                for k in layout.workingSlots(of: half) {
                    box(layout.slotX(slot: k), layout.slotY(of: half), Interval(0, i.height))
                }
            }.translated(y: shift(half, s))
            let backbone = assembly.installedBackbone(of: half, squeezed: s)
            let inArms = Intersection { backbone; box(Interval(-1, i.width + 1), Interval(-20, i.depth + 20), Interval(0, i.height)) }
            // Below the arm top the backbone is only the tabs, and all of them lie in the slots
            let tabs = try await measure(inArms).volume
            #expect(abs(tabs - (try await overlapVolume(inArms, slots))) < 1e-6, "\(half)")
            let expected = i.tabWidth * i.tabThickness * (i.height - i.tabRecess) * Double(i.armsPerHalf)
            #expect(abs(tabs - expected) < 1e-6, "\(half)")
            // The slots are larger by the clearance in X and in Y
            let slotVolume = (i.tabWidth + i.slotClearance) * (i.tabThickness + i.slotClearance) * i.height * Double(i.armsPerHalf)
            #expect(abs(try await measure(slots).volume - slotVolume) < 1e-6, "\(half)")
        }
    }

    @Test(arguments: Half.allCases)
    func `a jaw never meets the other half's arms or springs at any opening`(_ half: Half) async throws {
        for opening in [0.0, 0.25, 0.5, 0.75, 1.0] {
            let s = squeeze(opening, input)
            let backbone = assembly.installedBackbone(of: half, squeezed: s)
            let other = Union {
                assembly.frame.body(of: half.other).translated(y: shift(half.other, s))
                assembly.frame.springs(squeezed: s)
            }
            #expect(try await overlapVolume(backbone, other) < 1e-9, "\(half) opening \(opening)")
            #expect(try await overlapVolume(assembly.installedFace(of: half, squeezed: s), other) < 1e-9, "\(half) opening \(opening)")
        }
    }

    @Test(arguments: Half.allCases)
    func `the jaw bar's underside clears the other half's arms by the Z clearance`(_ half: Half) async throws {
        let s = squeeze(0.5, input)
        for k in layout.workingSlots(of: half.other) {
            let lane = box(layout.slots[k], Interval(-20, input.depth + 20), Interval(-1, 100))
            let bar = try #require(try await measure(Intersection { assembly.installedBackbone(of: half, squeezed: s); lane }).bounds)
            // The other half's arm under the bar, away from its own pad
            let armY = layout.armY(of: half.other)
            let tipY = (half.other == .a ? armY.upper - 2 : armY.lower + 2) + shift(half.other, s)
            let tip = Interval(center: tipY, length: 2)
            let arm = try #require(try await measure(Intersection {
                assembly.frame.body(of: half.other).translated(y: shift(half.other, s))
                box(layout.slots[k], tip, Interval(-1, 100))
            }).bounds)
            #expect(abs(bar.minimum.z - layout.jawBottomZ) < 1e-9, "slot \(k)")
            #expect(abs(arm.maximum.z - input.height) < 1e-9, "slot \(k)")
            #expect(abs((bar.minimum.z - arm.maximum.z) - input.zClearance) < 1e-9, "slot \(k)")
        }
    }

    @Test(arguments: [0.4, 0.0, 2.0])
    func `every tab end is the tab recess above the arm bottom, never below the bed`(_ recess: Double) async throws {
        let a = assembly { $0.tabRecess = recess }
        let s = squeeze(1, a.input)
        for half in Half.allCases {
            let backbone = a.installedBackbone(of: half, squeezed: s)
            #expect(abs(try #require(try await measure(backbone).bounds).minimum.z - recess) < 1e-9, "\(half)")
            for k in a.layout.workingSlots(of: half) {
                let column = box(a.layout.slots[k], Interval(-20, a.input.depth + 20), Interval(-1, 100))
                let tab = try #require(try await measure(Intersection { backbone; column }).bounds)
                #expect(abs(tab.minimum.z - recess) < 1e-9, "\(half) slot \(k)")
                #expect(tab.minimum.z >= 0)
            }
            // The bar's underside is at the jaw bar bottom
            let bar = try #require(try await measure(Intersection {
                backbone
                box(Interval(-1, a.input.width + 1), Interval(-20, a.input.depth + 20), Interval(a.layout.jawBottomZ - 1e-6, 100))
            }).bounds)
            #expect(abs(bar.minimum.z - a.layout.jawBottomZ) < 1e-5)
        }
    }

    @Test func `jaw B is jaw A turned 180 degrees about the holder's center`() async throws {
        let s = squeeze(0.5, input)
        let a = assembly.installedBackbone(of: .a, squeezed: s)
        let b = assembly.installedBackbone(of: .b, squeezed: s)
        let turned = a.rotated(z: 180°).translated(x: input.width, y: input.depth)
        let volume = try await measure(b).volume
        #expect(abs(try await overlapVolume(turned, b) - volume) < 1e-6)
        // Half A's jaw faces -Y: its face is below its backbone
        let faceA = try #require(try await measure(assembly.installedFace(of: .a, squeezed: s)).bounds)
        let backA = try #require(try await measure(a).bounds)
        #expect(faceA.maximum.y <= backA.minimum.y + layout.backboneThickness + 1e-9)
        #expect(abs(faceA.minimum.y - (layout.faceY(of: .a) + s / 2)) < 1e-6)
    }

    // MARK: Arm counts

    /// The full squeeze for each arm count at the default springs, with the width grown so the
    /// arms keep their default width.
    @Test(arguments: [2, 3, 4, 5])
    func `the full squeeze works for every arm count`(_ arms: Int) async throws {
        let a = assembly {
            $0.armsPerHalf = arms
            $0.width = 23.5 * Double(arms)
        }
        #expect(a.layout.isFeasible)
        #expect(a.input.springLength == SprueHolderInput.defaults.springLength)
        #expect(a.input.beamThickness == SprueHolderInput.defaults.beamThickness)
        let s = squeeze(1, a.input)
        for half in Half.allCases {
            #expect(abs(try await stopGap(a, half, squeezed: s)) < 1e-6, "\(arms) \(half)")
        }
        let fa = try #require(try await measure(a.installedFace(of: .a, squeezed: s)).bounds)
        let fb = try #require(try await measure(a.installedFace(of: .b, squeezed: s)).bounds)
        #expect(abs((fa.minimum.y - fb.maximum.y) - a.input.openingTravel) < 1e-6)
        try await expectNoCollisions(a, squeezed: s, "\(arms) arms")
    }

    // MARK: Description

    @Test func `the description gives the sizes and the spring wall`() {
        let text = assembly.description
        #expect(text.contains("Base: 47.35 x 64.35 x 8 mm"))
        #expect(text.contains("jaws up to 20 mm"))
        #expect(text.contains("opening 5 mm"))
        #expect(text.contains("Spring wall: 2 lines x 0.42 mm = 0.84 mm"))
    }

    // MARK: Viewing

    /// Writes the assembly at openings 0, 0.5 and 1 as 3MF files for the viewer when
    /// `SPRUE_RENDER_DIR` is set, with parts Core, Skin, Backbones and Faces.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil), arguments: openings)
    func `write the assembly for viewing`(_ opening: Double) async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let parts = assembly.assembly(opening: opening)
        let name = "assembly \(opening)"
        let model = try await ModelFileGenerator.build(named: name) {
            parts.core.inPart(name: "Core", color: .steelBlue)
            parts.skin.inPart(name: "Skin", color: .orange)
            parts.backbones.inPart(name: "Backbones", color: .lightGray)
            parts.faces.inPart(name: "Faces", color: .red)
        }
        try await model.write(to: directory.appending(path: "\(name).3mf"))
    }
}
