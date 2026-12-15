import Cadova
@testable import SprueHolderModels

/// The volume and bounds of a geometry.
func measure(_ geometry: any Geometry3D) async throws -> (volume: Double, bounds: BoundingBox3D?) {
    try await ModelFileGenerator.evaluate { e in
        let volume = await e.measurements(of: geometry).volume
        let bounds = await e.bounds(of: geometry)
        return (volume, bounds)
    }
}

/// The volumes of a geometry's solids: its connected components of positive volume (more than
/// 1e-6 mm^3, so zero-volume leftovers do not count).
func solidVolumes(_ geometry: any Geometry3D) async throws -> [Double] {
    try await ModelFileGenerator.evaluate { e in
        var volumes: [Double] = []
        for part in await e.components(of: geometry) {
            volumes.append(await e.measurements(of: part).volume)
        }
        return volumes.filter { $0 > 1e-6 }
    }
}

/// The volume where two geometries overlap.
func overlapVolume(_ a: any Geometry3D, _ b: any Geometry3D) async throws -> Double {
    try await measure(Intersection { a; b }).volume
}

extension SprueHolderInput {
    /// The defaults with Label slots off: the base of the redesign, whose skin and keys run the
    /// whole width. The tests of the skin, its keys and the core under it use it, and
    /// `LabelSlotsBaseTests` checks that the slots change nothing outside their strips and grooves.
    static var withoutLabelSlots: SprueHolderInput {
        var input = SprueHolderInput.defaults
        input.labelSlots = false
        return input
    }

    /// The defaults with a 1.2 mm skin under a 6 mm thumbrest and 3 keys 1.2 mm deep, which
    /// `validated()` keeps. On this higher crest the end relief starts at the end arm tip and the
    /// end arms run the full arm length, which the low crest of the defaults changes, and three
    /// deeper keys fit, so the tests of the relief, the end arms and the key spacing use it. Its
    /// Label slots are off, like `withoutLabelSlots`.
    static var keyed: SprueHolderInput {
        var input = SprueHolderInput.withoutLabelSlots
        input.skinThickness = 1.2
        input.thumbrestHeight = 6
        input.skinKeys = 3
        input.keyDepth = 1.2
        return input
    }
}

extension SprueHolderInput {
    /// Sets the pads of the Square style for a jaw height `height` from 8 to 32 mm, in 0.01 mm
    /// steps: two pad rows whose pad length, with the groove width and the Z clearance, makes it
    /// (`jawHeight(forRows:)`). Set the groove width and the Z clearance first.
    mutating func setJawHeight(_ height: Double) {
        padRows = 2
        padLength = (height - zClearance - grooveWidth) / 2
        jawHeight = height
    }
}
