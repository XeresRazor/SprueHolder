import Foundation

/// The diagrams of the Snap fit parameters. Most are a section across X through the plug of the
/// insert of half A, installed in its jaw head, at the plane of the necks near the back face: the
/// two prongs with their hooks through the plug slot in the ledge, the relief slots beside and
/// between them, and the hook room under the head. The neck thickness is a section along Y through
/// one prong, and the pocket clearance the same section across X, wider, at the side of the pocket.
extension ParameterDiagrams {
    public static let snapScale = 18.0

    static func snapFitDiagram(_ id: String, _ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String]? {
        switch id {
        case "neck-thickness": return neckThickness(v, layout)
        case "hook-depth", "prong-thickness", "prong-gap", "plug-clearance": return plugAcross(id, v, layout)
        case "ledge-thickness", "hook-length", "hook-clearance", "relief-depth": return plugUpright(id, v, layout)
        case "pocket-clearance": return pocketClearance(v, layout)
        default: return nil
        }
    }

    // MARK: The numbers

    /// The snap fit of half A in world X and Z: the X values are distances from the middle of the
    /// plug, the Z values heights above the bed.
    struct Snap {
        let center: Double
        let headBottom, ledgeBottom, ledgeTop, headTop, insertTop: Double
        /// The top of the hooks' flat locking face and the end of the plug.
        let hookTop, tip: Double
        let reliefTop: Double
        /// Half the prong gap, the outer face of a prong, the point of a hook, the wall of the plug
        /// slot, the outer edge of a relief slot, the side of the insert and the wall of the pocket.
        let gap, outer, hookPoint, slot, reach, side, pocket: Double

        init(_ v: SprueHolderInput, _ layout: SprueHolderLayout) {
            center = layout.jawCenterX
            headBottom = layout.headBottomZ
            ledgeTop = layout.ledgeTopZ
            ledgeBottom = ledgeTop - v.ledgeThickness
            headTop = layout.headTopZ
            insertTop = layout.insertTopZ
            hookTop = ledgeBottom - v.hookClearance
            tip = hookTop - v.hookLength
            reliefTop = ledgeTop + v.reliefDepth
            gap = v.prongGap / 2
            outer = gap + v.prongThickness
            hookPoint = outer + v.hookDepth
            slot = BaseDesign(layout: layout).slotWidth / 2
            reach = outer + JawInsertDesign.reliefWidth
            side = v.faceWidth / 2
            pocket = layout.pocketX.length / 2
        }

        func x(_ offset: Double) -> Double { center + offset }
    }

    /// The Y of the section across X: in the middle of the necks, against the back face.
    static func snapPlaneY(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> Double {
        layout.backY(of: .a) - min(v.neckThickness, layout.plugLength) / 2
    }

    /// The X of the section along Y: through the middle of the prong on the right.
    static func neckPlaneX(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> Double {
        layout.jawCenterX + v.prongGap / 2 + v.prongThickness / 2
    }

    struct Crop {
        let x: Interval, z: Interval
    }

    // MARK: Drawing helpers

    static func minus(_ a: Interval, _ b: Interval) -> [Interval] {
        var result: [Interval] = []
        if b.lower > a.lower { result.append(Interval(a.lower, min(a.upper, b.lower))) }
        if b.upper < a.upper { result.append(Interval(max(a.lower, b.upper), a.upper)) }
        return result.filter { $0.length > 1e-9 }
    }

    static func contains(_ i: Interval, _ value: Double) -> Bool { value >= i.lower && value <= i.upper }

    /// A rectangle cut to the crop, or nil when nothing of it is inside.
    static func cropBox(_ view: View, _ xs: Interval, _ zs: Interval, _ crop: Crop, _ attributes: [(String, String)]) -> String? {
        guard let x = xs.intersection(crop.x), let z = zs.intersection(crop.z) else { return nil }
        return box(view, x, z, attributes)
    }

    /// A polygon given in world coordinates, cut to the crop rectangle, or nil when nothing is left.
    static func cropPolygon(_ view: View, _ points: [(Double, Double)], _ crop: Crop, _ attributes: [(String, String)]) -> String? {
        var shape = points
        // Sutherland and Hodgman: cut by each side of the rectangle in turn
        let sides: [(inside: ((Double, Double)) -> Bool, cut: ((Double, Double), (Double, Double)) -> (Double, Double))] = [
            ({ $0.0 >= crop.x.lower }, { a, b in let t = (crop.x.lower - a.0) / (b.0 - a.0); return (crop.x.lower, a.1 + t * (b.1 - a.1)) }),
            ({ $0.0 <= crop.x.upper }, { a, b in let t = (crop.x.upper - a.0) / (b.0 - a.0); return (crop.x.upper, a.1 + t * (b.1 - a.1)) }),
            ({ $0.1 >= crop.z.lower }, { a, b in let t = (crop.z.lower - a.1) / (b.1 - a.1); return (a.0 + t * (b.0 - a.0), crop.z.lower) }),
            ({ $0.1 <= crop.z.upper }, { a, b in let t = (crop.z.upper - a.1) / (b.1 - a.1); return (a.0 + t * (b.0 - a.0), crop.z.upper) }),
        ]
        for side in sides {
            guard !shape.isEmpty else { break }
            var next: [(Double, Double)] = []
            for (index, current) in shape.enumerated() {
                let previous = shape[(index + shape.count - 1) % shape.count]
                switch (side.inside(previous), side.inside(current)) {
                case (true, true): next.append(current)
                case (true, false): next.append(side.cut(previous, current))
                case (false, true): next.append(side.cut(previous, current)); next.append(current)
                case (false, false): break
                }
            }
            shape = next
        }
        guard shape.count >= 3 else { return nil }
        return SVG.polygon(shape.map { (view.x($0.0), view.y($0.1)) }, attributes)
    }

    /// Fades at the four edges of the crop, where the drawing goes on.
    static func cropFades(_ view: View, _ crop: Crop) -> [String] {
        let left = view.x(crop.x.lower), right = view.x(crop.x.upper)
        let top = view.y(crop.z.upper), bottom = view.y(crop.z.lower)
        return [
            fade(.left, x: left - 1, y: top - 1, width: 22, height: bottom - top + 2),
            fadeRight(x: right - 21, y: top - 1, width: 22, height: bottom - top + 2),
            fade(.up, x: left - 1, y: top - 1, width: right - left + 2, height: 16),
            fade(.down, x: left - 1, y: bottom - 15, width: right - left + 2, height: 16),
        ]
    }

    // MARK: The section across the plug

    /// The view of the section across the plug: the middle of the plug at x 300 and the ledge top
    /// at y 191.
    static func plugView(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> View {
        let s = snapScale
        return View(ox: 300 - layout.jawCenterX * s, oy: 191 + layout.ledgeTopZ * s, scale: s)
    }

    /// The close-up crop around the plug, from x 201 to 399 and from y 74 to 294.5.
    static func plugCrop(_ layout: SprueHolderLayout) -> Crop {
        Crop(x: Interval(center: layout.jawCenterX, length: 11),
             z: Interval(layout.ledgeTopZ - 5.75, layout.ledgeTopZ + 6.5))
    }

    /// The section across X at `snapPlaneY` through the jaw head of half A with its insert in: the
    /// arms with the exit shafts, the posts of the head, the head with its pocket and plug slot,
    /// and the insert with its prongs and hooks.
    static func plugSection(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ view: View, _ crop: Crop) -> [String] {
        let n = Snap(v, layout)
        let reach = BaseDesign(layout: layout).plugReach
        let plane = snapPlaneY(v, layout)
        let shaftX = Interval(center: n.center, length: 2 * reach.x)
        let shafts = Half.allCases.map { Interval(center: layout.plugCenterY(of: $0), length: 2 * reach.y) }
        let inShaft = shafts.contains { contains($0, plane) }
        let purple = OverviewDiagram.purple
        var parts: [String] = []
        // The arms, cut by the exit shafts
        for k in 0..<layout.slotCount {
            let half: Half = k % 2 == 0 ? .a : .b
            guard contains(layout.armY(of: half), plane) else { continue }
            for piece in inShaft ? minus(layout.slots[k], shaftX) : [layout.slots[k]] {
                parts += [cropBox(view, piece, Interval(v.height - 3, v.height), crop, [
                    ("fill", OverviewDiagram.color(of: half)), ("data-role", "arm"), ("data-slot", String(k)),
                ])].compactMap { $0 }
            }
        }
        // The posts of the head on its legs, clear of the plug's void
        if let postY = layout.armY(of: .a).intersection(layout.headY(of: .a)), contains(postY, plane) {
            for leg in layout.legSlots(of: .a) {
                guard let xs = layout.slots[leg].intersection(layout.headX(of: .a)) else { continue }
                for piece in contains(shafts[0], plane) ? minus(xs, shaftX) : [xs] {
                    parts += [cropBox(view, piece, Interval(v.height, n.headBottom), crop, [
                        ("fill", purple), ("fill-opacity", "0.55"), ("data-role", "leg"),
                    ])].compactMap { $0 }
                }
            }
        }
        // The head: the ledge with the plug slot, and the walls beside the pocket
        let head = layout.headX(of: .a)
        let attributes = [("fill", purple), ("fill-opacity", "0.38"), ("stroke", purple), ("stroke-width", "1.4"), ("data-role", "head-a")]
        let left: [(Double, Double)] = [
            (head.lower, n.headBottom), (n.x(-n.slot), n.headBottom), (n.x(-n.slot), n.ledgeTop),
            (n.x(-n.pocket), n.ledgeTop), (n.x(-n.pocket), n.headTop), (head.lower, n.headTop),
        ]
        let right: [(Double, Double)] = [
            (n.x(n.slot), n.headBottom), (head.upper, n.headBottom), (head.upper, n.headTop),
            (n.x(n.pocket), n.headTop), (n.x(n.pocket), n.ledgeTop), (n.x(n.slot), n.ledgeTop),
        ]
        parts += [cropPolygon(view, left, crop, attributes), cropPolygon(view, right, crop, attributes)].compactMap { $0 }
        // The insert: the backbone with the relief slots, the prongs and the hooks, one outline
        let r = v.reliefDepth > 0 ? n.reach : n.outer
        let insert: [(Double, Double)] = [
            (n.x(-n.side), n.ledgeTop), (n.x(-r), n.ledgeTop), (n.x(-r), n.reliefTop), (n.x(-n.outer), n.reliefTop),
            (n.x(-n.outer), n.hookTop), (n.x(-n.hookPoint), n.hookTop), (n.x(-n.outer), n.tip), (n.x(-n.gap), n.tip),
            (n.x(-n.gap), n.reliefTop), (n.x(n.gap), n.reliefTop), (n.x(n.gap), n.tip), (n.x(n.outer), n.tip),
            (n.x(n.hookPoint), n.hookTop), (n.x(n.outer), n.hookTop), (n.x(n.outer), n.reliefTop), (n.x(r), n.reliefTop),
            (n.x(r), n.ledgeTop), (n.x(n.side), n.ledgeTop), (n.x(n.side), n.insertTop), (n.x(-n.side), n.insertTop),
        ]
        parts += [cropPolygon(view, insert, crop, [
            ("fill", OverviewDiagram.gray), ("stroke", mid), ("stroke-width", "0.9"), ("data-role", "insert"),
        ])].compactMap { $0 }
        parts += cropFades(view, crop)
        return parts
    }

    static func plugNote() -> String {
        SVG.text(24, 62, size: textSize, "Section across the plug, insert in place", fill: mid, [("class", "note")])
    }

    /// The labels at the left of the close-up: the insert, a relief slot, a prong, the ledge and a hook.
    static func plugLabels(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ view: View) -> [String] {
        let n = Snap(v, layout)
        let x = 190.0
        var parts: [String] = []
        func add(_ part: HolderPart, _ z: Double, to target: Point) {
            let y = view.y(z)
            parts.append(leader(from: Point(x: x + 4, y: y), to: target))
            parts.append(label(part, x, y + 7, anchor: "end"))
        }
        add(.jawInsert, n.ledgeTop + 5, to: Point(x: view.x(n.x(-4)), y: view.y(n.ledgeTop + 5)))
        let reliefZ = n.ledgeTop + min(3, v.reliefDepth / 2)
        add(.reliefSlot, n.ledgeTop + 3, to: Point(x: view.x(n.x(-(n.outer + n.reach) / 2)), y: view.y(reliefZ)))
        add(.prong, n.ledgeTop + 1, to: Point(x: view.x(n.x(-(n.gap + n.outer) / 2)), y: view.y(n.ledgeTop + 1)))
        add(.ledge, n.ledgeTop - 1, to: Point(x: view.x(n.x(-4)), y: view.y(n.ledgeTop - v.ledgeThickness / 2)))
        let hookZ = n.hookTop - 0.3 * v.hookLength
        add(.hook, hookZ, to: Point(x: view.x(n.x(-(n.outer + 0.35 * v.hookDepth))), y: view.y(hookZ)))
        return parts
    }

    // MARK: Hook depth, prong thickness, prong gap, plug clearance

    /// The close-up with a width marked below it, carried down from the parts through the exit shaft.
    static func plugAcross(_ id: String, _ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let n = Snap(v, layout)
        let view = plugView(v, layout)
        var parts = [plugNote()] + plugSection(v, layout, view, plugCrop(layout)) + plugLabels(v, layout, view)
        let tip = view.y(n.tip) + 3, y = 304.0
        let ends: (from: (x: Double, y: Double), to: (x: Double, y: Double)), amount: Double
        switch id {
        case "prong-thickness": ends = ((n.gap, tip), (n.outer, tip)); amount = v.prongThickness
        case "prong-gap": ends = ((-n.gap, tip), (n.gap, tip)); amount = v.prongGap
        case "hook-depth": ends = ((n.outer, tip), (n.hookPoint, view.y(n.hookTop) + 3)); amount = v.hookDepth
        default: ends = ((n.outer, tip), (n.slot, view.y(n.ledgeBottom) + 3)); amount = v.plugClearance
        }
        let x0 = view.x(n.x(ends.from.x)), x1 = view.x(n.x(ends.to.x))
        parts.append(extensionLine(id, Point(x: x0, y: ends.from.y), Point(x: x0, y: y + 8)))
        parts.append(extensionLine(id, Point(x: x1, y: ends.to.y), Point(x: x1, y: y + 8)))
        parts += dimensionLine(id, Point(x: x0, y: y), Point(x: x1, y: y))
        parts.append(dimensionText(id, x1 + (x1 - x0 < 30 ? 30 : 12), y + 7, "\(value(amount)) mm"))
        if id == "plug-clearance" {
            let z = view.y(n.ledgeTop - v.ledgeThickness / 2)
            parts.append(leader(from: Point(x: 398, y: z), to: Point(x: (view.x(n.x(n.outer)) + view.x(n.x(n.slot))) / 2, y: z)))
            parts.append(label(.plugSlot, 402, z + 7))
        }
        return parts
    }

    // MARK: Ledge thickness, hook length, hook clearance, relief depth

    /// The close-up with a height marked at its right, carried out from the parts.
    static func plugUpright(_ id: String, _ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let n = Snap(v, layout)
        let view = plugView(v, layout)
        var parts = [plugNote()] + plugSection(v, layout, view, plugCrop(layout)) + plugLabels(v, layout, view)
        let x = view.x(plugCrop(layout).x.upper) + 22
        let past = view.x(n.x(n.hookPoint)) + 3, beside = view.x(n.x(n.reach)) + 3
        let lower: (x: Double, z: Double), upper: (x: Double, z: Double), amount: Double
        switch id {
        case "ledge-thickness": lower = (past, n.ledgeBottom); upper = (beside, n.ledgeTop); amount = v.ledgeThickness
        case "hook-length": lower = (view.x(n.x(n.outer)) + 3, n.tip); upper = (past, n.hookTop); amount = v.hookLength
        case "hook-clearance": lower = (past, n.hookTop); upper = (past, n.ledgeBottom); amount = v.hookClearance
        default: lower = (beside, n.ledgeTop); upper = (beside, n.reliefTop); amount = v.reliefDepth
        }
        let y0 = view.y(lower.z), y1 = view.y(upper.z)
        parts.append(extensionLine(id, Point(x: lower.x, y: y0), Point(x: x + 8, y: y0)))
        parts.append(extensionLine(id, Point(x: upper.x, y: y1), Point(x: x + 8, y: y1)))
        parts += dimensionLine(id, Point(x: x, y: y0), Point(x: x, y: y1))
        parts.append(dimensionText(id, x + 12, (y0 + y1) / 2 + 7, "\(value(amount)) mm"))
        return parts
    }

    // MARK: Pocket clearance

    /// The view of the section at the side of the pocket: the ledge top at y 254.
    static func pocketSideView(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> View {
        let s = snapScale
        return View(ox: 200 - (layout.jawCenterX - 12.5) * s, oy: 254 + layout.ledgeTopZ * s, scale: s)
    }

    static func pocketSideCrop(_ layout: SprueHolderLayout) -> Crop {
        Crop(x: Interval(layout.jawCenterX - 12.5, layout.jawCenterX - 3),
             z: Interval(layout.ledgeTopZ - 2, layout.ledgeTopZ + 10))
    }

    /// The section across the plug, wider, at the left side of the pocket, with the gap between
    /// the side of the insert and the wall of the pocket marked above the head.
    static func pocketClearance(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let n = Snap(v, layout)
        let view = pocketSideView(v, layout)
        let crop = pocketSideCrop(layout)
        var parts = [SVG.text(24, 62, size: textSize, "Section across the jaw head, insert in place", fill: mid, [("class", "note")])]
        parts += plugSection(v, layout, view, crop)
        let x0 = view.x(n.x(-n.pocket)), x1 = view.x(n.x(-n.side))
        let top = view.y(n.headTop), y = view.y(n.headTop + 0.9)
        parts.append(extensionLine("pocket-clearance", Point(x: x0, y: top - 3), Point(x: x0, y: y - 8)))
        parts.append(extensionLine("pocket-clearance", Point(x: x1, y: top - 3), Point(x: x1, y: y - 8)))
        parts += dimensionLine("pocket-clearance", Point(x: x0, y: y), Point(x: x1, y: y))
        parts.append(dimensionText("pocket-clearance", x0 - 30, y + 7, "\(value(v.pocketClearance)) mm", anchor: "end"))
        // The head at the left, the insert and the ledge at the right
        let headY = view.y(n.ledgeTop + 4)
        let wallX = view.x((layout.headX(of: .a).lower + n.x(-n.pocket)) / 2)
        parts.append(leader(from: Point(x: 192, y: headY), to: Point(x: wallX, y: headY)))
        parts.append(label(.jawHead, 188, headY + 7, anchor: "end"))
        let right = view.x(crop.x.upper) + 12
        let insertY = view.y(n.ledgeTop + 6)
        parts.append(leader(from: Point(x: right - 4, y: insertY), to: Point(x: view.x(n.x(-5.5)), y: insertY)))
        parts.append(label(.jawInsert, right, insertY + 7))
        let ledgeY = view.y(n.ledgeTop - v.ledgeThickness / 2)
        parts.append(leader(from: Point(x: right - 4, y: ledgeY), to: Point(x: view.x(n.x(-5.5)), y: ledgeY)))
        parts.append(label(.ledge, right, ledgeY + 7))
        return parts
    }

    // MARK: Neck thickness

    /// The view of the section along Y through a prong: world Y to the right, from 0.75 mm in front
    /// of the face at x 201, and the ledge top at y 191 as in the close-up across the plug.
    static func neckView(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> View {
        let s = snapScale
        return View(ox: 201 - (layout.faceY(of: .a) - 0.75) * s, oy: 191 + layout.ledgeTopZ * s, scale: s)
    }

    static func neckCrop(_ layout: SprueHolderLayout) -> Crop {
        Crop(x: Interval(layout.faceY(of: .a) - 0.75, layout.headY(of: .a).upper + 0.75),
             z: Interval(layout.ledgeTopZ - 5.75, layout.ledgeTopZ + 6.5))
    }

    /// The section along Y through the middle of the right prong of half A, with the insert in: the
    /// face and the backbone, the relief slot in front of the prong, the neck against the back face
    /// just above the ledge, the ledge with the plug slot, and the back wall. The thickness of the
    /// neck is marked across it.
    static func neckThickness(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let n = Snap(v, layout)
        let view = neckView(v, layout)
        let crop = neckCrop(layout)
        let x0 = neckPlaneX(v, layout)
        let reach = BaseDesign(layout: layout).plugReach
        let purple = OverviewDiagram.purple
        let face = layout.faceY(of: .a), back = layout.backY(of: .a)
        let plug = Interval(back - layout.plugLength, back)
        let slotY = Interval(center: layout.plugCenterY(of: .a), length: layout.plugLength + 2 * v.plugClearance)
        let headY = layout.headY(of: .a)
        var parts = [SVG.text(24, 62, size: textSize, "Section along a prong, insert in place", fill: mid, [("class", "note")])]
        // The arm under the prong, cut by the exit shafts
        let inShaftX = abs(x0 - layout.jawCenterX) <= reach.x
        if let k = layout.slots.firstIndex(where: { contains($0, x0) }) {
            let half: Half = k % 2 == 0 ? .a : .b
            var pieces = [layout.armY(of: half)]
            if inShaftX {
                for h in Half.allCases {
                    let shaft = Interval(center: layout.plugCenterY(of: h), length: 2 * reach.y)
                    pieces = pieces.flatMap { minus($0, shaft) }
                }
            }
            for piece in pieces {
                parts += [cropBox(view, piece, Interval(v.height - 3, v.height), crop, [
                    ("fill", OverviewDiagram.color(of: half)), ("data-role", "arm"),
                ])].compactMap { $0 }
            }
            // A post of the head, where this arm is one of its legs
            if layout.legSlots(of: .a).contains(k), let postY = layout.armY(of: .a).intersection(headY) {
                let shaft = Interval(center: layout.plugCenterY(of: .a), length: 2 * reach.y)
                for piece in inShaftX ? minus(postY, shaft) : [postY] {
                    parts += [cropBox(view, piece, Interval(v.height, n.headBottom), crop, [
                        ("fill", purple), ("fill-opacity", "0.55"), ("data-role", "leg"),
                    ])].compactMap { $0 }
                }
            }
        }
        // The head: the ledge in front of the plug slot, and the ledge and the back wall behind it
        let attributes = [("fill", purple), ("fill-opacity", "0.38"), ("stroke", purple), ("stroke-width", "1.4"), ("data-role", "head-a")]
        let front: [(Double, Double)] = [
            (headY.lower, n.headBottom), (slotY.lower, n.headBottom), (slotY.lower, n.ledgeTop), (headY.lower, n.ledgeTop),
        ]
        let behind: [(Double, Double)] = [
            (slotY.upper, n.headBottom), (headY.upper, n.headBottom), (headY.upper, n.headTop),
            (back, n.headTop), (back, n.ledgeTop), (slotY.upper, n.ledgeTop),
        ]
        parts += [cropPolygon(view, front, crop, attributes), cropPolygon(view, behind, crop, attributes)].compactMap { $0 }
        // The backbone with the relief cut in front of the prong and the neck
        let neckLength = JawInsertDesign.neckLength
        let neck = back - v.neckThickness
        let cut = plug.lower - JawInsertDesign.reliefLead
        let top = n.insertTop, faceBack = face + v.faceLayer
        var outline: [(Double, Double)] = [(faceBack, n.ledgeTop)]
        if v.reliefDepth > neckLength {
            outline += [(cut, n.ledgeTop), (cut, n.reliefTop), (plug.lower, n.reliefTop), (plug.lower, n.ledgeTop + neckLength),
                        (neck, n.ledgeTop + neckLength), (neck, n.ledgeTop)]
        } else if v.reliefDepth > 0 {
            outline += [(cut, n.ledgeTop), (cut, n.reliefTop), (neck, n.reliefTop), (neck, n.ledgeTop)]
        }
        outline += [(plug.lower, n.ledgeTop), (plug.lower, n.tip), (back, n.tip), (back, top), (faceBack, top)]
        parts += [cropPolygon(view, outline, crop, [
            ("fill", OverviewDiagram.gray), ("stroke", mid), ("stroke-width", "0.9"), ("data-role", "backbone"),
        ])].compactMap { $0 }
        // The face layer, thinner where this plane runs along a vertical groove, and the
        // horizontal grooves cut into it
        let centers = grooveCenters(v, layout)
        let onGroove = centers.x.contains { abs($0 - x0) < v.grooveWidth / 2 }
        let faceFront = onGroove ? face + v.grooveDepth : face
        parts += [cropBox(view, Interval(faceFront, faceBack), Interval(n.ledgeTop, top), crop, [
            ("fill", OverviewDiagram.red), ("stroke", mid), ("stroke-width", "0.8"), ("data-role", "face"),
        ])].compactMap { $0 }
        if !onGroove {
            for z in centers.z {
                parts += [cropBox(view, Interval(face - 0.01, face + v.grooveDepth), Interval(center: z, length: v.grooveWidth), crop, [
                    ("fill", "#FFFFFF"), ("data-role", "groove"),
                ])].compactMap { $0 }
            }
        }
        parts += cropFades(view, crop)
        // The neck, across its middle; its value at the right, past the back wall
        let y = view.y(n.ledgeTop + min(neckLength, v.reliefDepth > 0 ? v.reliefDepth : neckLength) / 2)
        let a = view.x(neck), b = view.x(back)
        parts += dimensionLine("neck", Point(x: a, y: y), Point(x: b, y: y))
        let textX = view.x(crop.x.upper) + 12
        let tail = b + (b - a < 30 ? 22 : 0)
        parts.append(SVG.line(tail, y, textX - 6, y, [("stroke", ink), ("stroke-width", "1.2")]))
        parts.append(dimensionText("neck", textX, y + 7, "\(value(v.neckThickness)) mm"))
        parts.append(label(.neck, textX, y - 20))
        // Labels: the face, the backbone, the relief slot and the ledge at the left; the back
        // wall and the prong at the right
        let leftX = 190.0
        func left(_ part: HolderPart, _ z: Double, to targetY: Double) {
            let yy = view.y(z)
            parts.append(leader(from: Point(x: leftX + 4, y: yy), to: Point(x: view.x(targetY), y: yy)))
            parts.append(label(part, leftX, yy + 7, anchor: "end"))
        }
        left(.face, n.ledgeTop + 5.5, to: (faceFront + faceBack) / 2)
        left(.backbone, n.ledgeTop + 3.7, to: (faceBack + cut) / 2)
        left(.reliefSlot, n.ledgeTop + min(2.2, max(v.reliefDepth - 0.4, 0.2)), to: (cut + plug.lower) / 2)
        left(.ledge, n.ledgeTop - v.ledgeThickness / 2, to: (headY.lower + slotY.lower) / 2)
        let wallY = view.y((n.ledgeTop + n.headTop) / 2 + 1)
        parts.append(leader(from: Point(x: textX - 4, y: wallY), to: Point(x: view.x((back + headY.upper) / 2), y: wallY)))
        parts.append(label(.backWall, textX, wallY + 7))
        let prongY = view.y(n.hookTop - 0.6)
        parts.append(leader(from: Point(x: textX - 4, y: prongY), to: Point(x: view.x(back - 0.5), y: prongY)))
        parts.append(label(.prong, textX, prongY + 7))
        return parts
    }
}
