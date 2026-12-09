import Foundation
import Cadova

/// The jaw insert. Built in its installed frame: origin at the middle of its X width, y = 0 at the
/// clamping face with the body behind it at y in [0, insertThickness], and z = 0 at the bottom of
/// the body, which sits on the head's ledge. The plug reaches down through the ledge.
public struct JawInsertDesign: Sendable {
    public let input: SprueHolderInput

    /// The length of the neck, measured down from the bottom of the body, in mm.
    static let neckLength = 1.0
    /// How far the geometry reaches past a face it joins, so parts fuse and cuts are clean.
    static let fuse = 0.02

    public init(_ input: SprueHolderInput) {
        self.input = input.validated()
    }

    public var bodyHeight: Double { input.pocketDepth + input.jawHeight }
    public var backboneThickness: Double { input.insertThickness - input.faceLayer }
    var plugLength: Double { input.insertThickness * SprueHolderLayout.plugFraction }
    /// The plug sits against the back face, so printed face up it lies on the bed.
    var plugCenterY: Double { input.insertThickness - plugLength / 2 }

    // MARK: Face

    /// The TPU layer on the face, with a grid of vertical and horizontal grooves.
    public func face() -> any Geometry3D {
        let half = input.faceWidth / 2
        let eps = Self.fuse
        return box(Interval(-half, half), Interval(0, input.faceLayer), Interval(0, bodyHeight))
            .subtracting {
                // Vertical grooves, running along Z
                for i in 0..<input.verticalGrooves {
                    let x = -half + Double(i + 1) * input.faceWidth / Double(input.verticalGrooves + 1)
                    box(
                        Interval(center: x, length: input.grooveWidth),
                        Interval(-eps, input.grooveDepth),
                        Interval(-eps, bodyHeight + eps)
                    )
                }
                // Horizontal grooves, running along X
                for j in 0..<input.horizontalGrooves {
                    let z = Double(j + 1) * bodyHeight / Double(input.horizontalGrooves + 1)
                    box(
                        Interval(-half - eps, half + eps),
                        Interval(-eps, input.grooveDepth),
                        Interval(center: z, length: input.grooveWidth)
                    )
                }
            }
    }

    // MARK: Backbone and plug

    /// How far the plug and its relief slots reach out along X: past each prong by the relief width.
    static let reliefWidth = 0.8
    /// How far the relief cut reaches in front of the prongs, so the prongs hang free of the plate.
    static let reliefLead = 0.5

    /// The PLA plate, the plug prongs with their necks, and the hooks. Relief slots run up beside
    /// and between the prongs, and the cut reaches `reliefLead` in front of them, so the prongs flex
    /// as cantilevers from `reliefDepth` above the ledge and are joined to the body only there.
    public func backbone() -> any Geometry3D {
        let half = input.faceWidth / 2
        let gap = input.prongGap / 2
        let reach = gap + input.prongThickness + Self.reliefWidth
        let yRange = Interval(center: plugCenterY, length: plugLength)
        let f = Self.fuse
        return Union {
            box(Interval(-half, half), Interval(input.faceLayer, input.insertThickness), Interval(0, bodyHeight))
                .subtracting {
                    if input.reliefDepth > 0 {
                        // The whole plug footprint, and a strip in front of it, is cleared. Then the
                        // prongs are put back. The face layer is never reached: validated() keeps 0.4 mm
                        // of plate behind it.
                        box(Interval(-reach, reach), Interval(yRange.lower - Self.reliefLead, yRange.upper + f), Interval(-f, input.reliefDepth))
                    }
                }
            plug()
        }
    }

    /// Two prongs with a gap between them. Each has an outward hook below the ledge. Through the
    /// ledge a prong has the full plug length. Just above the ledge it is a thin neck against the
    /// back face, and above the neck it is full length again, up to the relief depth.
    func plug() -> any Geometry3D {
        let reachDown = input.ledgeThickness + input.hookClearance + input.hookLength
        let gap = input.prongGap / 2
        let outer = gap + input.prongThickness
        let f = Self.fuse
        let yRange = Interval(center: plugCenterY, length: plugLength)
        let neckRange = Interval(input.insertThickness - input.neckThickness, input.insertThickness)
        let relief = input.reliefDepth

        @Sendable func prong(_ x: Interval) -> any Geometry3D {
            Union {
                // The prong through the ledge and down to the end of the hook
                box(x, yRange, Interval(-reachDown, 0))
                // The neck: thin along Y, just above the ledge
                box(x, neckRange, Interval(-f, Self.neckLength + f))
                // The cantilever above the neck, up to the end of the relief slots
                if relief > Self.neckLength {
                    box(x, yRange, Interval(Self.neckLength, relief + f))
                }
            }
        }

        return Union {
            prong(Interval(-outer, -gap))
            prong(Interval(gap, outer))
            hook(side: 1, from: outer)
            hook(side: -1, from: -outer)
        }
    }

    /// A wedge on the outside of a prong: a flat locking face on top, `hookClearance` below the
    /// ledge's underside, and a ramp that narrows toward the tip.
    func hook(side: Double, from x: Double) -> any Geometry3D {
        let top = -(input.ledgeThickness + input.hookClearance)
        let tip = -(input.ledgeThickness + input.hookClearance + input.hookLength)
        let d = input.hookDepth * side
        // The outline in the (x, z) plane, with a little overlap into the prong
        let overlap = 0.02 * side
        let outline = Polygon([
            Vector2D(x - overlap, top),
            Vector2D(x + d, top),
            Vector2D(x - overlap, tip),
        ])
        // Extrude along Y, then stand the outline up: (x, y) of the polygon becomes (x, z)
        return outline
            .extruded(height: plugLength)
            .rotated(x: 90°)
            .translated(y: plugCenterY + plugLength / 2)
    }

    // MARK: Print orientation

    /// Turns an installed-frame geometry so the clamping face is up and its lowest point is on the
    /// bed. The face is at the top, the backbone below it, and the plug lies flat behind the body.
    public func printOrientation(_ geometry: any Geometry3D) -> any Geometry3D {
        geometry
            .rotated(x: -90°)
            .translated(z: input.insertThickness)
    }
}
