import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The skin thickness rule of `validated()`: the skin is lowered, in 0.1 mm steps down to the
/// least skin of the page, until the core under it (the offset of the rear curve) runs without a
/// loop and keeps `SprueHolderInput.keyWall` over the lanes under the pad
/// (`RearProfile.skinFits`); only when the least skin does not fit is the thumbrest raised, in
/// 0.5 mm steps. It is nested in the serialized `PadMatrixTests`, so its cases run one at a time
/// with the matrix and do not crowd out the build time tests.
extension PadMatrixTests {
    struct SkinFitTests {
        static let spines = [3.0, 4, 8, 15]
        static let thumbrests = [3.0, 6, 15]
        static let heights = [4.0, 8, 15]
        static let skins = [0.8, 2.2, 3.0]

        static var sweep: [SprueHolderInput] {
            var inputs: [SprueHolderInput] = []
            for spine in spines { for thumbrest in thumbrests { for height in heights { for skin in skins {
                var input = SprueHolderInput.defaults
                input.spineThickness = spine
                input.thumbrestHeight = thumbrest
                input.height = height
                input.skinThickness = skin
                inputs.append(input)
            } } } }
            return inputs
        }

        @Test func `the defaults fit and are kept`() {
            let d = SprueHolderInput.defaults
            #expect(RearProfile(SprueHolderLayout(d)).skinFits)
            #expect(d.validated().skinThickness == d.skinThickness && d.validated().thumbrestHeight == d.thumbrestHeight)
        }

        @Test func `the default pad takes a skin of up to 2.2 mm`() {
            #expect(RearProfile.maximumSkinThickness(for: .defaults) == 2.2)
            var at = SprueHolderInput.defaults
            at.skinThickness = 2.2
            #expect(RearProfile(SprueHolderLayout(at)).skinFits)
            at.skinThickness = 2.3
            #expect(!RearProfile(SprueHolderLayout(at)).skinFits)
            // The page lowers a thicker skin to it
            at.skinThickness = 3
            #expect(at.validated().skinThickness == 2.2)
        }

        @Test func `across the ranges the validated skin fits, never grows, is lowered no further than needed and raises the thumbrest only at the least skin`() {
            for input in Self.sweep {
                let v = input.validated()
                let name = "spine \(input.spineThickness) thumbrest \(input.thumbrestHeight) height \(input.height) skin \(input.skinThickness)"
                #expect(RearProfile(SprueHolderLayout(v)).skinFits, "\(name)")
                #expect(v.skinThickness <= input.skinThickness + 1e-12, "\(name)")
                #expect(v.skinThickness >= SprueHolderLimits.skinThickness.lowerBound - 1e-12, "\(name)")
                if v.skinThickness < input.skinThickness - 1e-9 {
                    // The next 0.1 mm up would not fit
                    var thicker = v
                    thicker.skinThickness = min(input.skinThickness, ((v.skinThickness + 0.1) * 10).rounded() / 10)
                    #expect(!RearProfile(SprueHolderLayout(thicker)).skinFits, "\(name)")
                }
                // Idempotent, and the keys stay inside the validated skin
                let w = v.validated()
                #expect(w.skinThickness == v.skinThickness && w.thumbrestHeight == v.thumbrestHeight && w.skinKeys == v.skinKeys && w.keyDepth == v.keyDepth, "\(name)")
                #expect(v.keyDepth <= 2 * v.skinThickness - 0.1 + 1e-9, "\(name)")
                #expect(RearProfile(SprueHolderLayout(v)).teeth.count == v.skinKeys, "\(name)")
                // The thumbrest is raised only when the least skin does not fit
                if v.thumbrestHeight > max(input.thumbrestHeight, input.skinThickness + SprueHolderInput.keyWall) + 1e-9 {
                    #expect(v.skinThickness == SprueHolderLimits.skinThickness.lowerBound, "\(name)")
                }
            }
        }

        /// The spine at the ends of its range; the default spine is in `PadMatrixTests`.
        @Test(arguments: [3.0, 15])
        func `at the ends of the ranges the skin meets nothing of the other half`(_ spine: Double) async throws {
            for thumbrest in [3.0, 15] { for height in [4.0, 15] {
                var input = SprueHolderInput.defaults
                input.spineThickness = spine
                input.thumbrestHeight = thumbrest
                input.height = height
                input.skinThickness = 3
                let v = input.validated()
                let skin = RearSkinDesign(v), frame = skin.frame, layout = frame.layout
                let s = v.preload + v.openingTravel
                let mine = skin.geometry(of: .a)
                let other = Union {
                    frame.body(of: .b)
                    frame.body(of: .b).translated(y: -s)
                    frame.springs()
                    frame.springs(squeezed: s).translated(y: -s / 2)
                    for k in layout.workingSlots(of: .b) {
                        box(Interval(layout.slots[k - 1].upper, layout.slots[k + 1].lower), frame.bridgeY(of: .a), Interval(0, layout.jawBottomZ))
                    }
                }
                let name = "spine \(spine) thumbrest \(thumbrest) height \(height): skin \(v.skinThickness)"
                #expect(try await overlapVolume(mine, other) < 1e-5, "\(name)")
                #expect(try await overlapVolume(mine, frame.body(of: .a)) < 1e-5, "\(name)")
            } }
        }

        @Test func `a looping offset is found`() {
            // Control: the defaults with the thickest skin loop, so the predicate has work to do
            var thick = SprueHolderInput.defaults
            thick.skinThickness = 3
            #expect(!RearProfile(SprueHolderLayout(thick)).skinFits)
        }
    }
}
