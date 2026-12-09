import Foundation
import Cadova

/// A wavy spring beam whose centerline is a sine wave along Y. The thickness is measured along X
/// (horizontally), so the true beam thickness across its path is thickness times the cosine of the
/// slope angle where the beam is steep. Compressing it along Y bends it, like the wavy lines in the design sketch.
///
/// Local frame: centered on x = 0, running from y = 0 to y = `length`, z from 0 to `height`.
public struct SpringDesign: Sendable {
    public let thickness: Double
    public let length: Double
    public let amplitude: Double
    public let waves: Int
    public let height: Double

    /// How far the ends reach past y = 0 and y = length, to fuse into the arm tip and the spine.
    public static let fuse = 0.02

    public init(thickness: Double, length: Double, amplitude: Double, waves: Int, height: Double) {
        self.thickness = thickness
        self.length = length
        self.amplitude = amplitude
        self.waves = waves
        self.height = height
    }

    /// The beam's outline in the XY plane.
    func profile() -> any Geometry2D {
        let samplesPerWave = 24
        let steps = max(samplesPerWave, waves * samplesPerWave)
        var ys = [-Self.fuse]
        for i in 0...steps { ys.append(length * Double(i) / Double(steps)) }
        ys.append(length + Self.fuse)

        func centerX(_ y: Double) -> Double {
            guard y > 0, y < length else { return 0 }
            return amplitude * Foundation.sin(2 * Double.pi * Double(waves) * y / length)
        }

        let left = ys.map { Vector2D(centerX($0) - thickness / 2, $0) }
        let right = ys.map { Vector2D(centerX($0) + thickness / 2, $0) }
        return Polygon(left + right.reversed())
    }

    public func geometry() -> any Geometry3D {
        profile().extruded(height: height)
    }
}
