import Foundation

/// The diagrams of the Jaw head and insert parameters. Most are a section along Y, the squeeze
/// axis, through both jaw heads, on the central arm of half A inside the pocket and clear of the
/// plug: in the installed position with the inserts in, or as printed with the pockets empty. The
/// face width is the jaws from above in the installed position.
extension ParameterDiagrams {
    public static let jawScale = 6.5
    public static let faceScale = 7.0
    /// The pocket depth is drawn with the pockets empty and no inserts, so it is a closer view.
    public static let pocketScale = 9.0

    static func jawDiagram(_ id: String, _ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String]? {
        switch id {
        case "insert-thickness": return insertThickness(v, layout)
        case "preload": return preload(v, layout)
        case "face-width": return faceWidth(v, layout)
        case "jaw-height": return jawHeight(v, layout)
        case "pocket-depth": return pocketDepth(v, layout)
        case "head-wall": return headWall(v, layout)
        case "face-layer": return faceLayer(v, layout)
        default: return nil
        }
    }

    // MARK: The section through the jaws

    enum JawState {
        /// Squeezed by the preload with the inserts in, so the faces touch.
        case installed
        /// As printed, the pockets empty.
        case empty
        /// As printed, with each insert drawn as an outline where it would sit against its back wall.
        case ghosts
    }

    /// How far a half has moved along Y in a state: the inserts squeeze the base by the preload.
    static func shift(_ v: SprueHolderInput, _ half: Half, _ state: JawState) -> Double {
        guard state == .installed else { return 0 }
        return half == .a ? v.preload / 2 : -v.preload / 2
    }

    /// The Y and Z ranges of the two parts of an insert, the backbone and the face, moved by `shift`.
    static func insertParts(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ half: Half, shift: Double)
        -> (backbone: Interval, face: Interval, z: Interval) {
        let back = layout.backY(of: half) + shift, face = layout.faceY(of: half) + shift
        let z = Interval(layout.ledgeTopZ, layout.insertTopZ)
        return half == .a
            ? (Interval(face + v.faceLayer, back), Interval(face, face + v.faceLayer), z)
            : (Interval(back, face - v.faceLayer), Interval(face - v.faceLayer, face), z)
    }

    /// The view of the jaw section: the middle of the clamping gap at x 260 and the insert top at
    /// y 110, or with `pocket` the closer view with the head top at y 150.
    static func jawView(_ v: SprueHolderInput, _ layout: SprueHolderLayout, pocket: Bool = false) -> View {
        let s = pocket ? pocketScale : jawScale
        let top = pocket ? (z: layout.headTopZ, y: 150.0) : (z: layout.insertTopZ, y: 110.0)
        return View(ox: 260 - layout.centerY * s, oy: top.y + top.z * s, scale: s)
    }

    /// The section along Y through both jaw heads in `state`.
    static func jawSection(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ view: View, _ state: JawState) -> [String] {
        let sA = shift(v, .a, state), sB = shift(v, .b, state)
        let crop = Interval(layout.headY(of: .b).lower + sB - 2.5, layout.headY(of: .a).upper + sA + 2.5)
        let zFrom = v.height - 3
        let blue = OverviewDiagram.blue, purple = OverviewDiagram.purple
        var parts: [String] = []
        // The arm of half A under both heads, and the cut runs of its spring past its tip
        let arm = layout.armY(of: .a)
        let tip = arm.upper + sA
        parts.append(box(view, Interval(crop.lower, min(tip, crop.upper)), Interval(zFrom, v.height), [("fill", blue), ("data-role", "arm")]))
        let squeeze = sA - sB
        let spring = SpringDesign(thickness: v.beamThickness, length: v.springLength - squeeze,
                                  width: layout.armWidth - 2 * v.springMargin, folds: v.folds, height: v.height)
        let localX = sectionX(v, layout) - layout.slots[layout.padSlot(of: .a)].center
        for i in 0..<spring.folds {
            let run = spring.runCenterline(i)
            guard localX >= min(run.x0, run.x1), localX <= max(run.x0, run.x1) else { continue }
            let ys = Interval(tip + spring.runY(i).lower, min(tip + spring.runY(i).upper, crop.upper))
            guard ys.length > 0 else { continue }
            parts.append(box(view, ys, Interval(zFrom, v.height), [("fill", blue), ("data-role", "run")]))
        }
        if let leg = arm.intersection(layout.headY(of: .a)) {
            parts.append(box(view, Interval(leg.lower + sA, leg.upper + sA), Interval(v.height, layout.headBottomZ),
                             [("fill", purple), ("fill-opacity", "0.55"), ("data-role", "leg")]))
        }
        parts.append(headSection(layout, view, half: .b, shift: sB))
        parts.append(headSection(layout, view, half: .a, shift: sA))
        // The inserts
        switch state {
        case .installed:
            for half in Half.allCases {
                let p = insertParts(v, layout, half, shift: shift(v, half, state))
                let name = OverviewDiagram.name(of: half)
                let outline = [("stroke", mid), ("stroke-width", "0.8")]
                parts.append(box(view, p.backbone, p.z, [("fill", OverviewDiagram.gray), ("data-role", "backbone-\(name)")] + outline))
                parts.append(box(view, p.face, p.z, [("fill", OverviewDiagram.red), ("data-role", "face-\(name)")] + outline))
            }
        case .ghosts:
            for half in Half.allCases {
                let p = insertParts(v, layout, half, shift: 0)
                let whole = Interval(min(p.backbone.lower, p.face.lower), max(p.backbone.upper, p.face.upper))
                parts.append(box(view, whole, p.z, [
                    ("fill", OverviewDiagram.gray), ("fill-opacity", "0.45"), ("stroke", ink), ("stroke-width", "1.2"),
                    ("stroke-dasharray", "5 3"), ("data-role", "ghost-\(OverviewDiagram.name(of: half))"),
                ]))
            }
        case .empty:
            break
        }
        // Fade the arm out at both ends and at the bottom
        let armTop = view.y(v.height) - 2, armHeight = 3 * view.scale + 4
        parts.append(fade(.left, x: view.x(crop.lower) - 1, y: armTop, width: 30, height: armHeight))
        parts.append(fadeRight(x: view.x(crop.upper) - 29, y: armTop, width: 30, height: armHeight))
        parts.append(fade(.down, x: view.x(crop.lower) - 2, y: view.y(zFrom) - 9, width: crop.length * view.scale + 4, height: 11))
        return parts
    }

    static func note(_ state: JawState) -> String {
        let text: String
        switch state {
        case .installed: text = "Installed position: the jaws touch"
        case .empty: text = "As printed, before the inserts go in"
        case .ghosts: text = "As printed, with the inserts drawn in place"
        }
        return SVG.text(24, 62, size: textSize, text, fill: mid, [("class", "note")])
    }

    // MARK: Insert thickness

    /// The installed section, with the thickness of the insert of half A marked above it.
    static func insertThickness(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = jawView(v, layout)
        var parts = [note(.installed)] + jawSection(v, layout, view, .installed)
        let p = insertParts(v, layout, .a, shift: shift(v, .a, .installed))
        let x0 = view.x(p.face.lower), x1 = view.x(p.backbone.upper), top = view.y(layout.insertTopZ), y = top - 18
        parts.append(extensionLine("insert", Point(x: x0, y: top - 3), Point(x: x0, y: y - 8)))
        parts.append(extensionLine("insert", Point(x: x1, y: top - 3), Point(x: x1, y: y - 8)))
        parts += dimensionLine("insert", Point(x: x0, y: y), Point(x: x1, y: y))
        parts.append(dimensionText("insert", x1 + 12, y + 7, "\(value(v.insertThickness)) mm"))
        let labelX = view.x(layout.headY(of: .a).upper + shift(v, .a, .installed)) + 14
        let jawY = view.y((layout.headTopZ + layout.insertTopZ) / 2)
        parts.append(leader(from: Point(x: labelX - 4, y: jawY), to: Point(x: view.x(p.backbone.center), y: jawY)))
        parts.append(label(.jawInsert, labelX, jawY + 7))
        let wallY = view.y((layout.ledgeTopZ + layout.headTopZ) / 2)
        let wall = Interval(layout.backY(of: .a), layout.headY(of: .a).upper)
        parts.append(leader(from: Point(x: labelX - 4, y: wallY), to: Point(x: view.x(wall.center + shift(v, .a, .installed)), y: wallY)))
        parts.append(label(.backWall, labelX, wallY + 7))
        return parts
    }

    // MARK: Preload

    /// The section as printed, with both inserts drawn where they would sit: they overlap by the
    /// preload in the middle.
    static func preload(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = jawView(v, layout)
        var parts = [note(.ghosts)] + jawSection(v, layout, view, .ghosts)
        let overlap = Interval(layout.faceY(of: .a), layout.faceY(of: .b))
        let x0 = view.x(overlap.lower), x1 = view.x(overlap.upper), top = view.y(layout.insertTopZ), y = top - 18
        parts.append(extensionLine("preload", Point(x: x0, y: top - 3), Point(x: x0, y: y - 8)))
        parts.append(extensionLine("preload", Point(x: x1, y: top - 3), Point(x: x1, y: y - 8)))
        parts += dimensionLine("preload", Point(x: x0, y: y), Point(x: x1, y: y))
        parts.append(dimensionText("preload", x1 + 30, y + 7, "\(value(v.preload)) mm"))
        let labelX = view.x(layout.headY(of: .b).lower) - 14
        let jawY = view.y((layout.headTopZ + layout.insertTopZ) / 2)
        let ghostB = insertParts(v, layout, .b, shift: 0)
        parts.append(leader(from: Point(x: labelX + 4, y: jawY), to: Point(x: view.x(ghostB.backbone.center), y: jawY)))
        parts.append(label(.jawInsert, labelX, jawY + 7, anchor: "end"))
        let rightX = view.x(layout.headY(of: .a).upper) + 14
        let wallY = view.y((layout.ledgeTopZ + layout.headTopZ) / 2)
        let wall = Interval(layout.backY(of: .a), layout.headY(of: .a).upper)
        parts.append(leader(from: Point(x: rightX - 4, y: wallY), to: Point(x: view.x(wall.center), y: wallY)))
        parts.append(label(.backWall, rightX, wallY + 7))
        return parts
    }

    // MARK: Jaw height

    /// The installed section, with the height of the insert of half A above its head marked at the right.
    static func jawHeight(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = jawView(v, layout)
        let sA = shift(v, .a, .installed)
        var parts = [note(.installed)] + jawSection(v, layout, view, .installed)
        let back = view.x(layout.backY(of: .a) + sA), headRight = view.x(layout.headY(of: .a).upper + sA)
        let x = headRight + 26
        let top = view.y(layout.insertTopZ), headTop = view.y(layout.headTopZ)
        parts.append(extensionLine("jaw", Point(x: back + 3, y: top), Point(x: x + 8, y: top)))
        parts.append(extensionLine("jaw", Point(x: headRight + 3, y: headTop), Point(x: x + 8, y: headTop)))
        parts += dimensionLine("jaw", Point(x: x, y: headTop), Point(x: x, y: top))
        parts.append(dimensionText("jaw", x + 12, (top + headTop) / 2 + 7, "\(value(v.jawHeight)) mm"))
        let labelX = view.x(layout.headY(of: .b).lower + shift(v, .b, .installed)) - 14
        let jawY = view.y((layout.headTopZ + layout.insertTopZ) / 2)
        let insertB = insertParts(v, layout, .b, shift: shift(v, .b, .installed))
        parts.append(leader(from: Point(x: labelX + 4, y: jawY), to: Point(x: view.x(insertB.backbone.center), y: jawY)))
        parts.append(label(.jawInsert, labelX, jawY + 7, anchor: "end"))
        let wallY = view.y((layout.ledgeTopZ + layout.headTopZ) / 2)
        let wallB = Interval(layout.headY(of: .b).lower, layout.backY(of: .b))
        parts.append(leader(from: Point(x: labelX + 4, y: wallY), to: Point(x: view.x(wallB.center + shift(v, .b, .installed)), y: wallY)))
        parts.append(label(.jawHead, labelX, wallY + 7, anchor: "end"))
        return parts
    }

    // MARK: Pocket depth

    /// The section as printed with the pockets empty, with the depth of the pocket of half A marked
    /// at the right: from the ledge top, a hidden line through the back wall, to the head top.
    static func pocketDepth(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = jawView(v, layout, pocket: true)
        var parts = [note(.empty)] + jawSection(v, layout, view, .empty)
        let back = view.x(layout.backY(of: .a)), headRight = view.x(layout.headY(of: .a).upper)
        let x = headRight + 26
        let ledge = view.y(layout.ledgeTopZ), top = view.y(layout.headTopZ)
        parts.append(SVG.line(back, ledge, x + 8, ledge, [
            ("stroke", mid), ("stroke-width", "1.1"), ("stroke-dasharray", "4 3"), ("data-extension", "pocket"),
        ]))
        parts.append(extensionLine("pocket", Point(x: headRight + 3, y: top), Point(x: x + 8, y: top)))
        parts += dimensionLine("pocket", Point(x: x, y: ledge), Point(x: x, y: top))
        parts.append(dimensionText("pocket", x + 12, (ledge + top) / 2 + 7, "\(value(v.pocketDepth)) mm"))
        // The pocket from above, the ledge from behind the head
        let pocket = layout.pocketY(of: .a)
        let pocketX = view.x(pocket.center)
        parts.append(leader(from: Point(x: pocketX, y: top - 20), to: Point(x: pocketX, y: (top + ledge) / 2)))
        parts.append(label(.pocket, pocketX, top - 26, anchor: "middle"))
        let ledgeY = view.y((layout.headBottomZ + layout.ledgeTopZ) / 2)
        parts.append(leader(from: Point(x: x + 22, y: ledgeY + 14), to: Point(x: headRight - 6, y: ledgeY)))
        parts.append(label(.ledge, x + 26, ledgeY + 26))
        return parts
    }

    // MARK: Head wall thickness

    /// The installed section, with the back wall of the head of half A marked above it.
    static func headWall(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = jawView(v, layout)
        let sA = shift(v, .a, .installed)
        var parts = [note(.installed)] + jawSection(v, layout, view, .installed)
        let x0 = view.x(layout.backY(of: .a) + sA), x1 = view.x(layout.headY(of: .a).upper + sA)
        let top = view.y(layout.headTopZ), y = top - 16
        parts.append(extensionLine("wall", Point(x: x0, y: top - 3), Point(x: x0, y: y - 8)))
        parts.append(extensionLine("wall", Point(x: x1, y: top - 3), Point(x: x1, y: y - 8)))
        parts += dimensionLine("wall", Point(x: x0, y: y), Point(x: x1, y: y))
        parts.append(dimensionText("wall", x1 + 30, y + 7, "\(value(v.headWall)) mm"))
        let wallY = view.y((layout.ledgeTopZ + layout.headTopZ) / 2)
        parts.append(leader(from: Point(x: x1 + 22, y: wallY), to: Point(x: (x0 + x1) / 2, y: wallY)))
        parts.append(label(.backWall, x1 + 26, wallY + 7))
        let labelX = view.x(layout.headY(of: .b).lower + shift(v, .b, .installed)) - 14
        let jawY = view.y((layout.headTopZ + layout.insertTopZ) / 2)
        let insertB = insertParts(v, layout, .b, shift: shift(v, .b, .installed))
        parts.append(leader(from: Point(x: labelX + 4, y: jawY), to: Point(x: view.x(insertB.backbone.center), y: jawY)))
        parts.append(label(.jawInsert, labelX, jawY + 7, anchor: "end"))
        return parts
    }

    // MARK: Face layer thickness

    /// The installed section, with the face layer of the insert of half A marked above it.
    static func faceLayer(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = jawView(v, layout)
        let sA = shift(v, .a, .installed), sB = shift(v, .b, .installed)
        var parts = [note(.installed)] + jawSection(v, layout, view, .installed)
        let p = insertParts(v, layout, .a, shift: sA)
        let x0 = view.x(p.face.lower), x1 = view.x(p.face.upper), top = view.y(layout.insertTopZ), y = top - 18
        parts.append(extensionLine("face", Point(x: x0, y: top - 3), Point(x: x0, y: y - 8)))
        parts.append(extensionLine("face", Point(x: x1, y: top - 3), Point(x: x1, y: y - 8)))
        parts += dimensionLine("face", Point(x: x0, y: y), Point(x: x1, y: y))
        parts.append(dimensionText("face", x1 + 30, y + 7, "\(value(v.faceLayer)) mm"))
        // The face of half B from the left, the backbone of half A from the right
        let pb = insertParts(v, layout, .b, shift: sB)
        let leftX = view.x(layout.headY(of: .b).lower + sB) - 14
        let faceY = view.y(layout.insertTopZ - 3)
        parts.append(leader(from: Point(x: leftX + 4, y: faceY), to: Point(x: view.x(pb.face.center), y: faceY)))
        parts.append(label(.face, leftX, faceY + 7, anchor: "end"))
        let rightX = view.x(layout.headY(of: .a).upper + sA) + 14
        let jawY = view.y((layout.headTopZ + layout.insertTopZ) / 2)
        parts.append(leader(from: Point(x: rightX - 4, y: jawY), to: Point(x: view.x(p.backbone.center), y: jawY)))
        parts.append(label(.backbone, rightX, jawY + 7))
        return parts
    }

    // MARK: Face width

    /// The jaws from above in the installed position, with the arms under them drawn light, and the
    /// width of the face of half A marked above the heads.
    static func faceWidth(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = faceScale
        let sA = shift(v, .a, .installed), sB = shift(v, .b, .installed)
        let view = View(ox: 230 - layout.jawCenterX * s, oy: 200 + layout.centerY * s, scale: s)
        let crop = Interval(layout.headY(of: .b).lower + sB - 3, layout.headY(of: .a).upper + sA + 3)
        let purple = OverviewDiagram.purple
        var parts = [note(.installed)]
        // The arms under the heads, light
        let heads = Interval(min(layout.headX(of: .a).lower, layout.headX(of: .b).lower),
                             max(layout.headX(of: .a).upper, layout.headX(of: .b).upper))
        for half in Half.allCases {
            let d = shift(v, half, .installed)
            let arm = layout.armY(of: half)
            guard let ys = Interval(arm.lower + d, arm.upper + d).intersection(crop) else { continue }
            for k in layout.slotIndices(of: half) where layout.slots[k].intersection(heads) != nil {
                parts.append(box(view, layout.slots[k], ys, [("fill", OverviewDiagram.color(of: half)), ("fill-opacity", "0.3"), ("data-role", "arm")]))
            }
        }
        for half in Half.allCases {
            let d = shift(v, half, .installed), name = OverviewDiagram.name(of: half)
            let head = layout.headY(of: half), pocket = layout.pocketY(of: half)
            parts.append(box(view, layout.headX(of: half), Interval(head.lower + d, head.upper + d), [
                ("fill", purple), ("fill-opacity", "0.38"), ("stroke", purple), ("stroke-width", "1.2"), ("data-role", "head-\(name)"),
            ]))
            parts.append(box(view, layout.pocketX, Interval(pocket.lower + d, pocket.upper + d), [("fill", "#FFFFFF")]))
            let p = insertParts(v, layout, half, shift: d)
            let faceX = Interval(center: layout.jawCenterX, length: v.faceWidth)
            let outline = [("stroke", mid), ("stroke-width", "0.8")]
            parts.append(box(view, faceX, p.backbone, [("fill", OverviewDiagram.gray), ("data-role", "backbone-\(name)")] + outline))
            parts.append(box(view, faceX, p.face, [("fill", OverviewDiagram.red), ("data-role", "face-\(name)")] + outline))
        }
        parts.append(fade(.up, x: 0, y: view.y(crop.upper) - 1, width: width, height: 16))
        parts.append(fade(.down, x: 0, y: view.y(crop.lower) - 15, width: width, height: 16))
        // The face width, above the heads, carried up from the back corners of the insert of half A
        let faceX = Interval(center: layout.jawCenterX, length: v.faceWidth)
        let p = insertParts(v, layout, .a, shift: sA)
        let x0 = view.x(faceX.lower), x1 = view.x(faceX.upper)
        let back = view.y(p.backbone.upper), y = view.y(layout.headY(of: .a).upper + sA) - 20
        parts.append(extensionLine("face-width", Point(x: x0, y: back - 3), Point(x: x0, y: y - 8)))
        parts.append(extensionLine("face-width", Point(x: x1, y: back - 3), Point(x: x1, y: y - 8)))
        parts += dimensionLine("face-width", Point(x: x0, y: y), Point(x: x1, y: y))
        parts.append(dimensionText("face-width", (x0 + x1) / 2, y - 10, "\(value(v.faceWidth)) mm", anchor: "middle"))
        // Labels at the right: the face of half B along the strip between the heads, and head A
        let labelX = view.x(layout.headX(of: .a).upper) + 12
        let faceB = insertParts(v, layout, .b, shift: sB).face
        let faceY = view.y(faceB.center)
        parts.append(leader(from: Point(x: labelX - 4, y: faceY), to: Point(x: x1 - 8, y: faceY)))
        parts.append(label(.face, labelX, faceY + 7))
        let headY = view.y(layout.headY(of: .a).center + sA)
        parts.append(leader(from: Point(x: labelX - 4, y: headY), to: Point(x: view.x(layout.headX(of: .a).upper) - 10, y: headY)))
        parts.append(label(.jawHead, labelX, headY + 7))
        return parts
    }
}
