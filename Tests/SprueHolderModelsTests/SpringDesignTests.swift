import Testing
import Cadova
@testable import SprueHolderModels

struct SpringDesignTests {
    func spring(amplitude: Double = 2, waves: Int = 2) -> SpringDesign {
        SpringDesign(thickness: 1.2, length: 14, amplitude: amplitude, waves: waves, height: 8)
    }

    @Test func `the spring is one solid`() async throws {
        let solids = try await solidVolumes(spring().geometry())
        #expect(solids.count == 1)
    }

    @Test func `the spring spans its length and height`() async throws {
        let bounds = try #require(try await measure(spring().geometry()).bounds)
        #expect(abs(bounds.minimum.z) < 1e-9)
        #expect(abs(bounds.maximum.z - 8) < 1e-9)
        // The ends fuse 0.02 mm into the arm tip and the spine
        #expect(abs(bounds.minimum.y - (-0.02)) < 1e-6)
        #expect(abs(bounds.maximum.y - 14.02) < 1e-6)
    }

    @Test func `the beam swings by the amplitude plus half its thickness`() async throws {
        let bounds = try #require(try await measure(spring(amplitude: 2).geometry()).bounds)
        #expect(bounds.maximum.x <= 2 + 0.6 + 1e-6)
        #expect(bounds.maximum.x >= 2 + 0.6 - 0.1)
        #expect(abs(bounds.minimum.x + bounds.maximum.x) < 0.1)
    }

    @Test func `zero amplitude gives a straight beam`() async throws {
        let m = try await measure(spring(amplitude: 0).geometry())
        let bounds = try #require(m.bounds)
        #expect(abs(bounds.size.x - 1.2) < 1e-6)
        #expect(abs(m.volume - 1.2 * 14.04 * 8) < 1e-3)
    }

    @Test func `more waves make the beam longer`() async throws {
        // The side walls grow with the path length
        func area(_ waves: Int) async throws -> Double {
            let geometry = spring(waves: waves).geometry()
            return try await ModelFileGenerator.evaluate { e in
                await e.measurements(of: geometry).surfaceArea
            }
        }
        let one = try await area(1)
        let four = try await area(4)
        #expect(four > one)
    }
}
