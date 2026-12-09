import Cadova

/// A box over three intervals.
func box(_ x: Interval, _ y: Interval, _ z: Interval) -> any Geometry3D {
    Box(x: x.length, y: y.length, z: z.length).translated(x: x.lower, y: y.lower, z: z.lower)
}

/// The base: two interleaved E-shaped halves joined by wavy springs. Each half carries a raised
/// jaw head and a thumbrest pad. Nothing hangs over the opposite half except a head's bridge, which
/// rests on two of its own half's arms and passes over the opposing arm between them.
public struct BaseDesign: Sendable {
    public let layout: SprueHolderLayout

    /// How far a joint reaches into the piece it joins, so the pieces fuse into one solid.
    static let fuse = 0.02

    public init(_ input: SprueHolderInput) {
        layout = SprueHolderLayout(input.validated())
    }

    /// A base over a layout used as given, without validation. The test pieces use it.
    init(layout: SprueHolderLayout) {
        self.layout = layout
    }

    var input: SprueHolderInput { layout.input }

    // MARK: Halves

    /// One half without its springs: frame, thumbrest pad and head.
    public func body(of half: Half) -> any Geometry3D {
        Union {
            frame(of: half)
            pad(of: half)
            head(of: half)
        }
    }

    /// The spine and the arms. Unless `exitShafts` is false, a vertical shaft is cut through the
    /// arms under each plug slot, so that a broken plug stub can fall out of the base.
    func frame(of half: Half, exitShafts: Bool = true) -> any Geometry3D {
        let l = layout
        let plain = Union {
            box(Interval(0, input.width), l.spineY(of: half), Interval(0, input.height))
            for k in l.slotIndices(of: half) {
                box(l.slots[k], l.armY(of: half), Interval(0, input.height))
            }
        }
        guard exitShafts else { return plain }
        return plain.subtracting {
            exitShaft(of: .a)
            exitShaft(of: .b)
        }
    }

    /// How far the hooks of a plug reach from the slot center: half the slot width plus the hook
    /// depth plus a margin along X, and half the plug length plus the plug clearance plus a margin
    /// along Y. The exit shaft and the post's void both use this footprint.
    var plugReach: (x: Double, y: Double) {
        (slotWidth / 2 + input.hookDepth + 0.3,
         layout.plugLength / 2 + input.plugClearance + 0.3)
    }

    /// The plug footprint under a plug slot, over the Z range `z`.
    func plugColumn(of half: Half, z: Interval) -> any Geometry3D {
        let reach = plugReach
        return box(
            Interval(center: layout.jawCenterX, length: 2 * reach.x),
            Interval(center: layout.plugCenterY(of: half), length: 2 * reach.y),
            z
        )
    }

    /// A vertical shaft under a plug slot, from below the base up to the arm tops.
    func exitShaft(of half: Half) -> any Geometry3D {
        plugColumn(of: half, z: Interval(-1, input.height + 1))
    }

    /// The thumbrest pad: a solid block on the half's own central arm, from the bed up to the
    /// raised top. It stops short of the opposite head, which is the stop of the stroke.
    func pad(of half: Half) -> any Geometry3D {
        box(layout.padX(of: half), layout.padY(of: half), Interval(0, layout.raisedTopZ))
    }

    /// A wing for the guides test piece, over an arm of the other half, over the X range `x`.
    func wing(of half: Half, x: Interval) -> any Geometry3D {
        raisedPlate(of: half, x: x, y: layout.wingY(of: half))
    }

    /// A plate at the thumbrest height, with a column down to the half's spine.
    func raisedPlate(of half: Half, x: Interval, y: Interval) -> any Geometry3D {
        let l = layout
        return Union {
            if let column = y.intersection(l.spineY(of: half)) {
                box(x, column, Interval(input.height - Self.fuse, l.raisedTopZ))
            }
            box(x, y, Interval(l.raisedBottomZ, l.raisedTopZ))
        }
    }

    /// The jaw head: a bar along X whose two legs stand on two arms of the half, with a U-shaped
    /// bracket and a floor ledge on top. Between the legs the head bridges over the opposing arm
    /// with the hook room beneath it. The pocket is open at the top and at the front. A slot in
    /// the ledge lets the plug through, and the legs leave room under the ledge for the hooks.
    func head(of half: Half) -> any Geometry3D {
        let l = layout
        let f = Self.fuse
        let headY = l.headY(of: half)
        let headX = l.headX(of: half)

        // The posts: where the head overlaps each of its leg arms, from the arm top to the head
        // bottom, leaving the plug's void clear
        let postY = l.armY(of: half).intersection(headY)!
        let posts = Union {
            for leg in l.legSlots(of: half) {
                box(l.slots[leg].intersection(headX)!, postY, Interval(input.height - f, l.headBottomZ + f))
            }
        }
        .subtracting { plugVoid(of: half) }

        // The bracket, with its pocket and the slot in the ledge
        // The cut reaches 0.1 mm past the head's front edge so that the pocket is open there
        let pocket = l.pocketY(of: half)
        let pocketCutY = half == .a
            ? Interval(pocket.lower - 0.1, pocket.upper)
            : Interval(pocket.lower, pocket.upper + 0.1)
        let pocketCut = box(l.pocketX, pocketCutY, Interval(l.ledgeTopZ, l.headTopZ + 1))
        let slotCut = box(
            Interval(center: l.jawCenterX, length: slotWidth),
            Interval(center: l.plugCenterY(of: half), length: l.plugLength + 2 * input.plugClearance),
            Interval(l.headBottomZ - 1, l.ledgeTopZ + 0.01)
        )
        let bracket = box(headX, headY, Interval(l.headBottomZ, l.headTopZ))
            .subtracting { pocketCut; slotCut }

        return Union { posts; bracket }
    }

    /// The width of the ledge slot along X: the two prongs and the gap between them, with the
    /// plug clearance on each side.
    var slotWidth: Double {
        input.prongGap + 2 * input.prongThickness + 2 * input.plugClearance
    }

    /// The space below a ledge that the hooks occupy, which the post must leave clear. It reaches
    /// the post's fused top (`fuse` above the head bottom), so no sliver of post stays in the slot.
    func plugVoid(of half: Half) -> any Geometry3D {
        plugColumn(of: half, z: Interval(input.height - 1, layout.headBottomZ + Self.fuse))
    }

    // MARK: Springs

    /// The springs of both halves. With `squeezed` > 0 the base is squeezed by that much: each
    /// half has moved `squeezed / 2` toward the other, so each spring is `squeezed` shorter.
    public func springs(squeezed: Double = 0) -> any Geometry3D {
        let l = layout
        let length = input.springLength - squeezed
        let spring = SpringDesign(
            thickness: input.beamThickness, length: length,
            amplitude: input.waveAmplitude, waves: input.waves, height: input.height
        )
        return Union {
            for half in Half.allCases {
                for k in l.slotIndices(of: half) {
                    spring.geometry().translated(x: l.slots[k].center, y: l.springY(of: half).lower + squeezed / 2)
                }
            }
        }
    }

    /// Both halves and the springs. `squeezed` = 0 is the printed position.
    public func geometry(squeezed: Double = 0) -> any Geometry3D {
        Union {
            body(of: .a).translated(y: squeezed / 2)
            body(of: .b).translated(y: -squeezed / 2)
            springs(squeezed: squeezed)
        }
    }
}
