import Cadova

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
