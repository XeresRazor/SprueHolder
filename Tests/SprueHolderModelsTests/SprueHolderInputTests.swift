import Testing
@testable import SprueHolderModels

struct SprueHolderInputTests {
    @Test func `defaults are inside the limits`() {
        let d = SprueHolderInput.defaults
        #expect(SprueHolderLimits.width.contains(d.width))
        #expect(SprueHolderLimits.depth.contains(d.depth))
        #expect(SprueHolderLimits.height.contains(d.height))
    }

    @Test func `validated clamps out of range values`() {
        var input = SprueHolderInput.defaults
        input.width = 10_000
        input.height = -5
        let v = input.validated()
        #expect(v.width == SprueHolderLimits.width.upperBound)
        #expect(v.height == SprueHolderLimits.height.lowerBound)
    }
}
