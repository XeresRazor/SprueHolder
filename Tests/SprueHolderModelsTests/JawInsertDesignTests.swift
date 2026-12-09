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

    var reach: Double { input.ledgeThickness + input.hookClearance + input.hookLength }
    var outer: Double { input.prongGap / 2 + input.prongThickness }
    var plugLength: Double { insert.input.insertThickness * SprueHolderLayout.plugFraction }

    @Test func `the plug reaches below the ledge by the clearance and the hook length`() async throws {
        let bounds = try #require(try await measure(insert.backbone()).bounds)
        #expect(abs(bounds.minimum.z + reach) < 1e-9)
    }

    @Test func `the hooks reach out past the prongs`() async throws {
        let bounds = try #require(try await measure(insert.backbone()).bounds)
        // Below the body, the plug is wider than the two prongs by the hook depth on each side
        let plug = box(Interval(-20, 20), Interval(-5, 20), Interval(-reach - 1, -input.ledgeThickness))
        let below = try #require(try await measure(Intersection { insert.backbone(); plug }).bounds)
        let prongsWidth = input.prongGap + 2 * input.prongThickness
        #expect(abs(below.size.x - (prongsWidth + 2 * input.hookDepth)) < 1e-6)
        #expect(bounds.size.x == input.faceWidth)
    }

    @Test func `the plug is flush with the back face`() async throws {
        let below = box(Interval(-20, 20), Interval(-5, 20), Interval(-reach - 1, -0.01))
        let plug = try #require(try await measure(Intersection { insert.backbone(); below }).bounds)
        #expect(abs(plug.maximum.y - input.insertThickness) < 1e-9)
        #expect(abs(plug.minimum.y - (input.insertThickness - plugLength)) < 1e-9)
        // Printed face up, the plug sits on the bed
        let printed = try #require(try await measure(insert.printOrientation(Intersection { insert.backbone(); below })).bounds)
        #expect(abs(printed.minimum.z) < 1e-9)
        #expect(abs(printed.maximum.z - plugLength) < 1e-9)
        // Positive control: the body above is not on the bed, it is the part with the face
        let whole = try #require(try await measure(insert.printOrientation(insert.backbone())).bounds)
        #expect(whole.maximum.z > printed.maximum.z + 0.5)
    }

    @Test func `the plug stays behind the face layer`() {
        // The relief cut reaches 0.5 mm in front of the plug, and 0.4 mm of plate stays behind the face layer
        #expect(input.insertThickness - plugLength >= input.faceLayer + 0.9 - 1e-9)
    }

    @Test func `the hook's locking face is the hook clearance below the ledge underside`() async throws {
        // Just outside a prong only a hook is present
        let beside = box(Interval(outer + 0.05, 20), Interval(-5, 20), Interval(-reach - 1, -0.01))
        let hook = try #require(try await measure(Intersection { insert.backbone(); beside }).bounds)
        #expect(abs(hook.maximum.z + (input.ledgeThickness + input.hookClearance)) < 1e-6)
        #expect(abs(hook.minimum.z + reach) < 0.3)
    }

    @Test func `the hook narrows toward the tip`() async throws {
        let clearancePlane = -(input.ledgeThickness + input.hookClearance)
        let tip = -reach
        func width(_ z: Interval) async throws -> Double {
            let slab = box(Interval(-20, 20), Interval(-5, 20), z)
            return try #require(try await measure(Intersection { insert.backbone(); slab }).bounds).size.x
        }
        let nearTop = try await width(Interval(clearancePlane - 0.2, clearancePlane - 0.1))
        let nearTip = try await width(Interval(tip + 0.1, tip + 0.2))
        #expect(nearTop > nearTip + 0.2)
        // The prongs alone are as wide as the narrow end
        #expect(nearTip >= input.prongGap + 2 * input.prongThickness - 1e-9)
    }

    @Test func `the plug has a neck thinner than the plug, at the back and just above the ledge`() async throws {
        let prongX = Interval(input.prongGap / 2 + 0.1, outer - 0.1)
        // The plug's own Y range: the plate in front of it is not part of the plug
        let plugY = Interval(input.insertThickness - plugLength, 20)
        let neckZ = box(prongX, plugY, Interval(0.1, JawInsertDesign.neckLength - 0.1))
        let neck = try #require(try await measure(Intersection { insert.backbone(); neckZ }).bounds)
        #expect(abs(neck.size.y - input.neckThickness) < 1e-6)
        #expect(abs(neck.maximum.y - input.insertThickness) < 1e-9)
        // Through the ledge and above the neck the prong has the full plug length
        let throughLedge = box(prongX, plugY, Interval(-input.ledgeThickness, -input.ledgeThickness + 0.2))
        let mid = try #require(try await measure(Intersection { insert.backbone(); throughLedge }).bounds)
        #expect(abs(mid.size.y - plugLength) < 1e-6)
        let aboveNeck = box(prongX, plugY, Interval(JawInsertDesign.neckLength + 0.1, input.reliefDepth - 0.1))
        let upper = try #require(try await measure(Intersection { insert.backbone(); aboveNeck }).bounds)
        #expect(abs(upper.size.y - plugLength) < 1e-6)
    }

    // MARK: Relief slots

    func backbone(reliefDepth: Double) -> any Geometry3D {
        var i = SprueHolderInput.defaults
        i.reliefDepth = reliefDepth
        return JawInsertDesign(i).backbone()
    }

    @Test func `relief slots remove material beside and between the prongs`() async throws {
        let with = try await measure(backbone(reliefDepth: input.reliefDepth)).volume
        let without = try await measure(backbone(reliefDepth: 0)).volume
        // Removed: the two outer slots and the V gap over the plug length, and in the neck zone
        // also what the neck leaves out of each prong. The cut also reaches `reliefLead` in front of
        // the plug across the whole relief width.
        let slotWidth = 2 * 0.8 + input.prongGap
        let neck = JawInsertDesign.neckLength
        let expected = plugLength * slotWidth * input.reliefDepth
            + 2 * input.prongThickness * (plugLength - input.neckThickness) * neck
            + JawInsertDesign.reliefLead * (slotWidth + 2 * input.prongThickness) * input.reliefDepth
        #expect(without - with > 0)
        #expect(abs((without - with) - expected) < 0.02 * expected, "removed \(without - with), expected \(expected)")
    }

    @Test func `the slots are empty and the prongs are solid up to the relief depth`() async throws {
        let y = Interval(input.insertThickness - plugLength + 0.1, input.insertThickness - 0.1)
        let z = Interval(JawInsertDesign.neckLength + 0.2, input.reliefDepth - 0.2)
        let gap = box(Interval(-input.prongGap / 2 + 0.1, input.prongGap / 2 - 0.1), y, z)
        let outerSlot = box(Interval(outer + 0.1, outer + 0.7), y, z)
        let prong = box(Interval(input.prongGap / 2 + 0.1, outer - 0.1), y, z)
        #expect(try await overlapVolume(insert.backbone(), gap) < 1e-9)
        #expect(try await overlapVolume(insert.backbone(), outerSlot) < 1e-9)
        // Positive controls: the probes see material where it exists
        #expect(try await overlapVolume(insert.backbone(), prong) > 1)
        #expect(try await overlapVolume(backbone(reliefDepth: 0), gap) > 1)
        #expect(try await overlapVolume(backbone(reliefDepth: 0), outerSlot) > 1)
        // Above the relief the plate is whole again
        let above = box(Interval(-outer - 0.7, outer + 0.7), y, Interval(input.reliefDepth + 0.1, input.reliefDepth + 0.5))
        #expect(try await overlapVolume(insert.backbone(), above) > 1)
    }

    @Test func `the prongs hang free of the plate in front of them`() async throws {
        let plugFront = input.insertThickness - plugLength
        let prongX = Interval(input.prongGap / 2 + 0.1, outer - 0.1)
        let z = Interval(JawInsertDesign.neckLength + 0.2, input.reliefDepth - 0.2)
        let beforeProng = box(prongX, Interval(plugFront - 0.45, plugFront - 0.05), z)
        #expect(try await overlapVolume(insert.backbone(), beforeProng) < 1e-9)
        // Positive control: without the relief the plate fills the probe
        #expect(try await overlapVolume(backbone(reliefDepth: 0), beforeProng) > 1)
        // The probe is in the plate region: it sits behind the face layer
        #expect(plugFront - 0.45 > input.faceLayer)
        // Past the cut the plate is solid again, and beside the relief slots it is whole
        let behindCut = box(prongX, Interval(plugFront - 0.9, plugFront - 0.55), z)
        #expect(try await overlapVolume(insert.backbone(), behindCut) > 0.5)
        let besideSlot = box(Interval(outer + 0.9, outer + 1.5), Interval(plugFront - 0.45, plugFront - 0.05), z)
        #expect(try await overlapVolume(insert.backbone(), besideSlot) > 0.4)
    }

    @Test func `the prongs join the body at the relief depth and at the neck`() async throws {
        let plugFront = input.insertThickness - plugLength
        let prongX = Interval(input.prongGap / 2 + 0.1, outer - 0.1)
        let root = box(prongX, Interval(plugFront + 0.1, input.insertThickness - 0.1),
                       Interval(input.reliefDepth - 0.05, input.reliefDepth + 0.3))
        #expect(try await overlapVolume(insert.backbone(), root) > 0.5)
        // Positive control: a probe in the slot just below the root is empty
        let slot = box(Interval(input.prongGap / 2 - 0.4, input.prongGap / 2 - 0.1),
                       Interval(plugFront + 0.1, input.insertThickness - 0.1),
                       Interval(input.reliefDepth - 0.5, input.reliefDepth - 0.1))
        #expect(try await overlapVolume(insert.backbone(), slot) < 1e-9)
        let neck = box(prongX, Interval(input.insertThickness - input.neckThickness + 0.05, input.insertThickness - 0.05),
                       Interval(0.1, JawInsertDesign.neckLength - 0.1))
        #expect(try await overlapVolume(insert.backbone(), neck) > 0.1)
    }

    @Test func `the prongs stay joined to the body and the face is untouched`() async throws {
        for depth in [0.5, 4.0, 8.0] {
            #expect(try await solidVolumes(backbone(reliefDepth: depth)).count == 1, "relief \(depth)")
        }
        // No backbone material in the face layer
        let faceLayer = box(Interval(-20, 20), Interval(-1, input.faceLayer - 0.01), Interval(-10, 100))
        #expect(try await overlapVolume(insert.backbone(), faceLayer) < 1e-9)
        let plate = box(Interval(-20, 20), Interval(input.faceLayer + 0.01, input.faceLayer + 0.5), Interval(10, 20))
        #expect(try await overlapVolume(insert.backbone(), plate) > 1)
        // The face's volume does not depend on the relief
        var deep = SprueHolderInput.defaults
        deep.reliefDepth = 8
        var none = SprueHolderInput.defaults
        none.reliefDepth = 0
        let a = try await measure(JawInsertDesign(deep).face()).volume
        let b = try await measure(JawInsertDesign(none).face()).volume
        #expect(abs(a - b) < 1e-9)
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
