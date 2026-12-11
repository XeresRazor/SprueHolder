import Testing
import Cadova
@testable import SprueHolderModels

private func input(arms: Int, width: Double) -> SprueHolderInput {
    var i = SprueHolderInput.defaults
    i.armsPerHalf = arms
    i.width = width
    return i
}

private let sizes: [(Int, Double)] = (2...5).flatMap { n in [40.0, 70.0, 160.0].map { (n, $0) } }

/// Every arm count at the narrowest, the default and the widest width, through `validated()`.
struct SizeMatrixTests {
    @Test(arguments: sizes)
    func `the layout is feasible and every arm holds its tab slot`(_ size: (Int, Double)) {
        let asked = input(arms: size.0, width: size.1)
        let v = asked.validated()
        let l = SprueHolderLayout(v)
        #expect(l.isFeasible, "\(l.failedChecks)")
        #expect(l.armWidth >= v.tabWidth + v.slotClearance + 2.4 - 1e-9)
        #expect(v.width >= asked.width)
        #expect(v.endArmWidth <= l.armWidth + 1e-9)
        // A raised width is the smallest 0.01 mm step that gives the arms their room
        if v.width > asked.width {
            var smaller = v
            smaller.width -= 0.01
            #expect(SprueHolderLayout(smaller).armWidth < v.tabWidth + v.slotClearance + 2.4)
        }
        #expect(v.validated().width == v.width && v.validated().depth == v.depth)
    }

    @Test func `the narrow combinations are widened`() {
        // Positive control: N = 5 at 40 mm cannot hold the tab slots, so validated raised the width
        let v = input(arms: 5, width: 40).validated()
        #expect(v.width > 40)
        var narrow = v
        narrow.width = 40
        #expect(!SprueHolderLayout(narrow).isFeasible)
    }

    @Test(arguments: sizes)
    func `the base is one solid, the halves only meet through the springs, no arm is severed`(_ size: (Int, Double)) async throws {
        let base = BaseDesign(input(arms: size.0, width: size.1))
        #expect(try await solidVolumes(base.geometry()).count == 1)
        #expect(try await overlapVolume(base.body(of: .a), base.body(of: .b)) < 1e-9)
        for half in Half.allCases {
            #expect(try await solidVolumes(base.body(of: half)).count == 1, "half \(half)")
        }
    }

    @Test(arguments: [4, 5])
    func `the jaws seat at the narrowest width with only their ribs in the slots`(_ arms: Int) async throws {
        let design = SprueHolderDesign(input(arms: arms, width: 40))
        let i = design.input
        // Squeezed by the preload, the jaws just touch: each backbone meets its own half only by the
        // friction ribs' excess, and nothing else
        let s = i.preload
        let rib = 2 * (i.retentionDepth - i.slotClearance / 2) * i.tabThickness * JawDesign.ribLength * Double(i.armsPerHalf)
        for half in Half.allCases {
            let shift = half == .a ? s / 2 : -s / 2
            let own = design.frame.body(of: half).translated(y: shift)
            let other = design.frame.body(of: half.other).translated(y: -shift)
            let backbone = design.installedBackbone(of: half, squeezed: s)
            #expect(abs(try await overlapVolume(backbone, own) - rib) < 1e-6, "half \(half)")
            #expect(try await overlapVolume(backbone, other) < 1e-6, "half \(half)")
            #expect(try await overlapVolume(design.installedFace(of: half, squeezed: s), Union { own; other }) < 1e-6)
            // Positive control: pulled 0.5 mm toward the face, the tab hits its slot wall
            let pulled = backbone.translated(y: half == .a ? -0.5 : 0.5)
            #expect(try await overlapVolume(pulled, own) > rib + 1e-3, "pulled \(half)")
        }
    }
}
