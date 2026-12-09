import Testing
import Cadova
@testable import SprueHolderModels

struct JawInsertDesignTests {
    let insert = JawInsertDesign(SprueHolderInput.defaults)
    var input: SprueHolderInput { insert.input }

    @Test func `the backbone is one solid`() async throws {
        #expect(try await solidVolumes(insert.backbone()).count == 1)
    }

    @Test func `the face is one solid`() async throws {
        #expect(try await solidVolumes(insert.face()).count == 1)
    }

    @Test func `the backbone and the face do not overlap and together fill the plate`() async throws {
        #expect(try await overlapVolume(insert.backbone(), insert.face()) < 1e-9)
        let bounds = try #require(try await measure(Union { insert.backbone(); insert.face() }).bounds)
        #expect(abs(bounds.minimum.y) < 1e-9)
        #expect(abs(bounds.maximum.y - input.insertThickness) < 1e-9)
        #expect(abs(bounds.size.x - input.faceWidth) < 1e-9)
    }

    @Test func `the body spans the pocket depth plus the jaw height`() async throws {
        let bounds = try #require(try await measure(insert.backbone()).bounds)
        #expect(abs(bounds.maximum.z - (input.pocketDepth + input.jawHeight)) < 1e-9)
    }

    @Test func `the plug reaches below the ledge by the hook length`() async throws {
        let bounds = try #require(try await measure(insert.backbone()).bounds)
        #expect(abs(bounds.minimum.z + (input.ledgeThickness + input.hookLength)) < 1e-9)
    }

    @Test func `the hooks reach out past the prongs`() async throws {
        let bounds = try #require(try await measure(insert.backbone()).bounds)
        // Below the body, the plug is wider than the two prongs by the hook depth on each side
        let plug = box(
            Interval(-20, 20), Interval(-5, 20),
            Interval(-(input.ledgeThickness + input.hookLength) - 1, -input.ledgeThickness)
        )
        let below = try #require(try await measure(Intersection { insert.backbone(); plug }).bounds)
        let prongsWidth = input.prongGap + 2 * input.prongThickness
        #expect(abs(below.size.x - (prongsWidth + 2 * input.hookDepth)) < 1e-6)
        #expect(bounds.size.x == input.faceWidth)
    }

    @Test func `the plug has a neck thinner than the plug`() async throws {
        let neckZ = box(
            Interval(-20, 20), Interval(-5, 20), Interval(-0.5, -0.1)
        )
        let neck = try #require(try await measure(Intersection { insert.backbone(); neckZ }).bounds)
        #expect(abs(neck.size.y - input.neckThickness) < 1e-6)
        let midZ = box(
            Interval(-20, 20), Interval(-5, 20), Interval(-input.ledgeThickness, -input.ledgeThickness + 0.2)
        )
        let mid = try #require(try await measure(Intersection { insert.backbone(); midZ }).bounds)
        #expect(mid.size.y > input.neckThickness + 0.5)
    }

    @Test func `the grooves remove material from the face`() async throws {
        var plain = SprueHolderInput.defaults
        plain.verticalGrooves = 0
        plain.horizontalGrooves = 0
        let withGrooves = try await measure(insert.face()).volume
        let without = try await measure(JawInsertDesign(plain).face()).volume
        #expect(without > withGrooves)
        let expected = input.faceWidth * (input.pocketDepth + input.jawHeight) * input.faceLayer
        #expect(abs(without - expected) < 1e-6)
    }

    @Test func `the grooves do not cut through the face layer`() async throws {
        let backboneSide = box(Interval(-20, 20), Interval(input.faceLayer, input.insertThickness), Interval(0, 100))
        #expect(try await overlapVolume(insert.face(), backboneSide) < 1e-9)
        let rootLayer = box(
            Interval(-20, 20), Interval(input.grooveDepth, input.faceLayer), Interval(0, 100)
        )
        // A solid, ungrooved layer remains behind every groove
        let m = try await measure(Intersection { insert.face(); rootLayer })
        #expect(m.volume > 0.9 * input.faceWidth * (input.pocketDepth + input.jawHeight) * (input.faceLayer - input.grooveDepth))
    }

    @Test func `the print orientation puts the face up on the bed`() async throws {
        let printed = insert.printOrientation(Union { insert.backbone(); insert.face() })
        let m = try await measure(printed)
        let bounds = try #require(m.bounds)
        #expect(abs(bounds.minimum.z) < 1e-9)
        #expect(abs(bounds.maximum.z - input.insertThickness) < 1e-9)
        // The TPU face is the top layer
        let top = box(
            Interval(-30, 30), Interval(0, insert.bodyHeight),
            Interval(input.insertThickness - input.faceLayer + 0.01, input.insertThickness + 1)
        )
        let faceLayer = try await measure(Intersection { insert.printOrientation(insert.face()); top }).volume
        #expect(faceLayer > 0)
        #expect(try await overlapVolume(insert.printOrientation(insert.backbone()), top) < 1e-9)
    }
}
