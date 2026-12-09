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
    func `the layout is feasible and the face is within its limits`(_ size: (Int, Double)) {
        let asked = input(arms: size.0, width: size.1)
        let v = asked.validated()
        let l = SprueHolderLayout(v)
        #expect(l.isFeasible)
        #expect(v.faceWidth >= SprueHolderLimits.faceWidth.lowerBound - 1e-9)
        #expect(v.faceWidth >= l.plugFaceNeed)
        #expect(v.faceWidth <= l.maxFaceWidth + 1e-9)
        #expect(v.width >= asked.width)
        // A raised width is the smallest 2 mm step that gives the face its room
        let needed = max(SprueHolderLimits.faceWidth.lowerBound, l.plugFaceNeed)
        if v.width > asked.width {
            #expect(abs((v.width - asked.width).truncatingRemainder(dividingBy: 2)) < 1e-9
                    || v.width == SprueHolderLimits.width.upperBound)
            var smaller = v
            smaller.width -= 2
            #expect(SprueHolderLayout(smaller).maxFaceWidth < needed)
        }
        #expect(l.maxFaceWidth >= needed - 1e-9 || v.width == SprueHolderLimits.width.upperBound)
        #expect(v.validated().width == v.width && v.validated().faceWidth == v.faceWidth)
    }

    @Test func `the narrow default-depth combinations are widened`() {
        // Positive control: N = 5 at 40 mm cannot hold a 10 mm face, so validated raised the width
        let v = input(arms: 5, width: 40).validated()
        #expect(v.width > 40)
        var narrow = v
        narrow.width = 40
        #expect(SprueHolderLayout(narrow).maxFaceWidth < SprueHolderLimits.faceWidth.lowerBound)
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
    func `the insert fits and seats at the narrowest width`(_ arms: Int) async throws {
        let design = SprueHolderDesign(input(arms: arms, width: 40))
        let i = design.input
        func insert(_ half: Half) -> any Geometry3D {
            Union { design.installedBackbone(of: half); design.installedFace(of: half) }
        }
        for half in Half.allCases {
            #expect(try await overlapVolume(insert(half), design.base()) < 1e-6, "half \(half)")
            // Positive controls: shifted into the walls, and pulled up into the ledge
            let sign = half == .a ? 1.0 : -1.0
            #expect(try await overlapVolume(insert(half).translated(y: sign * i.headWall), design.base()) > 1)
            #expect(try await overlapVolume(insert(half).translated(x: i.headWall + i.pocketClearance), design.base()) > 1)
            let up = design.installedBackbone(of: half).translated(z: 0.5)
            #expect(try await overlapVolume(up, design.base()) > 1e-3, "lock \(half)")
        }
        let squeezed = design.base(squeezed: i.preload)
        let both = Union {
            design.installedBackbone(of: .a, squeezed: i.preload); design.installedFace(of: .a, squeezed: i.preload)
            design.installedBackbone(of: .b, squeezed: i.preload); design.installedFace(of: .b, squeezed: i.preload)
        }
        #expect(try await overlapVolume(both, squeezed) < 1e-6)
    }
}
