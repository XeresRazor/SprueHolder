import Foundation
import Cadova

/// The sprue holder: the base, the jaw insert, and the inserts seated in the base.
public struct SprueHolderDesign: Sendable {
    public let input: SprueHolderInput
    public let layout: SprueHolderLayout
    public let insert: JawInsertDesign
    let baseDesign: BaseDesign

    public init(_ input: SprueHolderInput) {
        let valid = input.validated()
        self.input = valid
        layout = SprueHolderLayout(valid)
        insert = JawInsertDesign(valid)
        baseDesign = BaseDesign(valid)
    }

    /// The base at its printed position, or squeezed by `squeezed`.
    public func base(squeezed: Double = 0) -> any Geometry3D {
        baseDesign.geometry(squeezed: squeezed)
    }

    /// Where an insert goes: its face at the printed `faceY`, moved with its half when the base is
    /// squeezed. Half B's insert is half A's turned 180 degrees about Z.
    func placed(_ geometry: any Geometry3D, in half: Half, squeezed: Double) -> any Geometry3D {
        let shift = (half == .a ? 1.0 : -1.0) * squeezed / 2
        let turned: any Geometry3D = half == .a ? geometry : geometry.rotated(z: 180°)
        return turned.translated(x: layout.jawCenterX, y: layout.faceY(of: half) + shift, z: layout.ledgeTopZ)
    }

    public func installedBackbone(of half: Half, squeezed: Double = 0) -> any Geometry3D {
        placed(insert.backbone(), in: half, squeezed: squeezed)
    }

    public func installedFace(of half: Half, squeezed: Double = 0) -> any Geometry3D {
        placed(insert.face(), in: half, squeezed: squeezed)
    }

    /// The base squeezed by the preload, with both inserts seated, split by material.
    public func assembly() -> (base: any Geometry3D, backbones: any Geometry3D, faces: any Geometry3D) {
        let squeezed = input.preload
        return (
            base(squeezed: squeezed),
            Union {
                installedBackbone(of: .a, squeezed: squeezed)
                installedBackbone(of: .b, squeezed: squeezed)
            },
            Union {
                installedFace(of: .a, squeezed: squeezed)
                installedFace(of: .b, squeezed: squeezed)
            }
        )
    }

    /// The text the page shows under the title.
    public var description: String {
        func mm(_ value: Double) -> String {
            var text = String(format: "%.2f", value)
            while text.hasSuffix("0") { text.removeLast() }
            if text.hasSuffix(".") { text.removeLast() }
            return text
        }
        let top = layout.insertTopZ
        return "Base: \(mm(input.width)) x \(mm(input.depth)) x \(mm(input.height)) mm, " +
            "jaws up to \(mm(top)) mm, opening \(mm(input.stroke)) mm"
    }
}
