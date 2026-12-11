import Foundation

/// The diagrams of the insert thickness, preload, jaw height and face layer parameters. Each is a
/// section along Y, the squeeze axis, through the first working arm of half A around the clamp gap:
/// half A's jaw with its tab down its slot, and half B's jaw bar floating over the arm. They show
/// the installed position with both jaws in, or the base as printed with the jaws drawn where they
/// would sit. They draw `SprueHolderLayout`. The jaw corner radius is a close-up of the top right
/// corner of the jaw of half A seen from the clamp gap.
extension ParameterDiagrams {
    public static let jawScale = 10.0

    static func jawDiagram(_ id: String, _ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String]? {
        switch id {
        case "insert-thickness": return insertThickness(v, layout)
        case "preload": return preload(v, layout)
        case "jaw-height": return jawHeight(v, layout)
        case "face-layer": return faceLayer(v, layout)
        case "jaw-corner-radius": return jawCornerRadius(v, layout)
        default: return nil
        }
    }

    // MARK: The section through the jaws

    enum JawState {
        /// Squeezed by the preload with both jaws in, so the faces touch.
        case installed
        /// As printed, without the jaws.
        case empty
        /// As printed, with each jaw drawn as an outline where it would sit in its slots.
        case ghosts
    }

    /// How far a half has moved along Y in a state: the jaws squeeze the base by the preload.
    static func shift(_ v: SprueHolderInput, _ half: Half, _ state: JawState) -> Double {
        guard state == .installed else { return 0 }
        return half == .a ? v.preload / 2 : -v.preload / 2
    }

    /// The Y ranges of the backbone, the face and the tab of a jaw, moved by `shift`.
    static func jawParts(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ half: Half, shift: Double)
        -> (backbone: Interval, face: Interval, tab: Interval) {
        func moved(_ i: Interval) -> Interval { Interval(i.lower + shift, i.upper + shift) }
        let face = half == .a ? Interval(layout.faceY(of: .a), layout.backboneY(of: .a).lower)
                              : Interval(layout.backboneY(of: .b).upper, layout.faceY(of: .b))
        return (moved(layout.backboneY(of: half)), moved(face), moved(layout.tabY(of: half)))
    }

    /// The view of the jaw section: the middle of the clamp gap at x 260 and the jaw top at y 104.
    static func jawView(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> View {
        let s = jawScale
        return View(ox: 260 - layout.centerY * s, oy: 104 + layout.jawTopZ * s, scale: s)
    }

    /// The crop of the jaw section: from behind half B's jaw to behind half A's, and from 3 mm below
    /// the arm top to the jaw top.
    static func jawCrop(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> Crop {
        let reach = v.preload / 2
        return Crop(x: Interval(layout.backY(of: .b) - reach - 2.5, layout.backY(of: .a) + reach + 3),
                    z: Interval(v.height - 3, layout.jawTopZ + 0.3))
    }

    /// The section around the jaws in `state`, faded out at both ends and at the bottom.
    static func jawSection(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ view: View, _ state: JawState) -> [String] {
        let crop = jawCrop(v, layout)
        var parts = ySection(v, layout, view, crop, state)
        let top = view.y(v.height) - 2, height = 3 * view.scale + 4
        parts.append(fade(.left, x: view.x(crop.x.lower) - 1, y: top, width: 30, height: height))
        parts.append(fadeRight(x: view.x(crop.x.upper) - 29, y: top, width: 30, height: height))
        parts.append(fade(.down, x: view.x(crop.x.lower) - 2, y: view.y(crop.z.lower) - 11, width: crop.x.length * view.scale + 4, height: 13))
        return parts
    }

    static func note(_ state: JawState) -> String {
        let text: String
        switch state {
        case .installed: text = "Installed position: the jaws touch"
        case .empty: text = "As printed, before the jaws go in"
        case .ghosts: text = "As printed, with the jaws drawn in place"
        }
        return SVG.text(24, 62, size: textSize, text, fill: mid, [("class", "note")])
    }

    // MARK: Insert thickness

    /// The installed section, with the thickness of the jaw of half A marked above it.
    static func insertThickness(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = jawView(v, layout)
        let crop = jawCrop(v, layout)
        var parts = [note(.installed)] + jawSection(v, layout, view, .installed)
        let p = jawParts(v, layout, .a, shift: shift(v, .a, .installed))
        let x0 = view.x(p.face.lower), x1 = view.x(p.backbone.upper), top = view.y(layout.jawTopZ), y = top - 18
        parts.append(extensionLine("insert", Point(x: x0, y: top - 3), Point(x: x0, y: y - 8)))
        parts.append(extensionLine("insert", Point(x: x1, y: top - 3), Point(x: x1, y: y - 8)))
        parts += dimensionLine("insert", Point(x: x0, y: y), Point(x: x1, y: y))
        parts.append(dimensionText("insert", x1 + 12, y + 7, "\(value(v.insertThickness)) mm"))
        let labelX = view.x(crop.x.upper) + 14
        let jawY = view.y((layout.jawBottomZ + layout.jawTopZ) / 2)
        parts.append(leader(from: Point(x: labelX - 4, y: jawY), to: Point(x: view.x(p.backbone.center), y: jawY)))
        parts.append(label(.jaw, labelX, jawY + 7))
        let tabY = view.y(v.height - 1.2)
        parts.append(leader(from: Point(x: labelX - 4, y: tabY), to: Point(x: view.x(p.tab.center), y: tabY)))
        parts.append(label(.tab, labelX, tabY + 7))
        return parts
    }

    // MARK: Preload

    /// The section as printed, with both jaws drawn where they would sit in their slots: they
    /// overlap by the preload in the middle.
    static func preload(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = jawView(v, layout)
        let crop = jawCrop(v, layout)
        var parts = [note(.ghosts)] + jawSection(v, layout, view, .ghosts)
        let overlap = Interval(layout.faceY(of: .a), layout.faceY(of: .b))
        let x0 = view.x(overlap.lower), x1 = view.x(overlap.upper), top = view.y(layout.jawTopZ), y = top - 18
        parts.append(extensionLine("preload", Point(x: x0, y: top - 3), Point(x: x0, y: y - 8)))
        parts.append(extensionLine("preload", Point(x: x1, y: top - 3), Point(x: x1, y: y - 8)))
        parts += dimensionLine("preload", Point(x: x0, y: y), Point(x: x1, y: y))
        parts.append(dimensionText("preload", x1 + 30, y + 7, "\(value(v.preload)) mm"))
        let labelX = view.x(crop.x.lower) - 14
        let jawY = view.y((layout.jawBottomZ + layout.jawTopZ) / 2)
        let ghostB = jawParts(v, layout, .b, shift: 0)
        parts.append(leader(from: Point(x: labelX + 4, y: jawY), to: Point(x: view.x(ghostB.backbone.center), y: jawY)))
        parts.append(label(.jaw, labelX, jawY + 7, anchor: "end"))
        // The tab slot of half A, at its outer side, beside the tab drawn in it
        let rightX = view.x(crop.x.upper) + 14
        let slotY = view.y(v.height - 1.2)
        parts.append(leader(from: Point(x: rightX - 4, y: slotY), to: Point(x: view.x(layout.slotY(of: .a).upper) - 2, y: slotY)))
        parts.append(label(.tabSlot, rightX, slotY + 7))
        return parts
    }

    // MARK: Jaw height

    /// The installed section, with the height of the jaw of half A above the arm top marked at the
    /// right.
    static func jawHeight(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = jawView(v, layout)
        let crop = jawCrop(v, layout)
        let sA = shift(v, .a, .installed)
        var parts = [note(.installed)] + jawSection(v, layout, view, .installed)
        let back = view.x(layout.backY(of: .a) + sA), cropRight = view.x(crop.x.upper)
        let x = cropRight + 26
        let top = view.y(layout.jawTopZ), armTop = view.y(v.height)
        parts.append(extensionLine("jaw", Point(x: back + 3, y: top), Point(x: x + 8, y: top)))
        parts.append(extensionLine("jaw", Point(x: cropRight + 3, y: armTop), Point(x: x + 8, y: armTop)))
        parts += dimensionLine("jaw", Point(x: x, y: armTop), Point(x: x, y: top))
        parts.append(dimensionText("jaw", x + 12, (top + armTop) / 2 + 7, "\(value(v.jawHeight)) mm"))
        let labelX = view.x(crop.x.lower) - 14
        let jawY = view.y((layout.jawBottomZ + layout.jawTopZ) / 2)
        let jawB = jawParts(v, layout, .b, shift: shift(v, .b, .installed))
        parts.append(leader(from: Point(x: labelX + 4, y: jawY), to: Point(x: view.x(jawB.backbone.center), y: jawY)))
        parts.append(label(.jaw, labelX, jawY + 7, anchor: "end"))
        let armY = view.y(v.height - 1.5)
        parts.append(leader(from: Point(x: labelX + 4, y: armY), to: Point(x: view.x(crop.x.lower) + 34, y: armY)))
        parts.append(label(.arm, labelX, armY + 7, anchor: "end"))
        return parts
    }

    // MARK: Face layer thickness

    /// The installed section, with the face layer of the jaw of half A marked above it.
    static func faceLayer(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = jawView(v, layout)
        let crop = jawCrop(v, layout)
        let sA = shift(v, .a, .installed), sB = shift(v, .b, .installed)
        var parts = [note(.installed)] + jawSection(v, layout, view, .installed)
        let p = jawParts(v, layout, .a, shift: sA)
        let x0 = view.x(p.face.lower), x1 = view.x(p.face.upper), top = view.y(layout.jawTopZ), y = top - 18
        parts.append(extensionLine("face", Point(x: x0, y: top - 3), Point(x: x0, y: y - 8)))
        parts.append(extensionLine("face", Point(x: x1, y: top - 3), Point(x: x1, y: y - 8)))
        parts += dimensionLine("face", Point(x: x0, y: y), Point(x: x1, y: y))
        parts.append(dimensionText("face", x1 + 30, y + 7, "\(value(v.faceLayer)) mm"))
        // The face of half B from the left, the backbone of half A from the right
        let pb = jawParts(v, layout, .b, shift: sB)
        let leftX = view.x(crop.x.lower) - 14
        let faceY = view.y(layout.jawTopZ - 3)
        parts.append(leader(from: Point(x: leftX + 4, y: faceY), to: Point(x: view.x(pb.face.center), y: faceY)))
        parts.append(label(.face, leftX, faceY + 7, anchor: "end"))
        let rightX = view.x(crop.x.upper) + 14
        let jawY = view.y((layout.jawBottomZ + layout.jawTopZ) / 2)
        parts.append(leader(from: Point(x: rightX - 4, y: jawY), to: Point(x: view.x(p.backbone.center), y: jawY)))
        parts.append(label(.backbone, rightX, jawY + 7))
        return parts
    }

    // MARK: Jaw corner radius

    /// The scale of the corner close-up: smaller for a large radius, so the corner fits.
    static func jawCornerScale(_ v: SprueHolderInput) -> Double {
        min(22, 200 / (JawDesign(v).cornerRadius + 5))
    }

    /// The top right corner of the jaw of half A from the clamp gap, with the radius drawn from the
    /// center of the arc. The jaw uses at most the bar height.
    static func jawCornerRadius(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = jawCornerScale(v)
        let r = JawDesign(layout: layout).cornerRadius
        let size = r + 6, top = layout.jawTopZ
        let crop = Crop(x: Interval(v.width - size, v.width + 0.8), z: Interval(max(top - size, layout.jawBottomZ - 1), top + 0.8))
        let view = View(ox: 300 - crop.x.upper * s, oy: 92 + crop.z.upper * s, scale: s)
        var parts = [faceNote()] + jawFront(v, layout, view, crop)
        let left = view.x(crop.x.lower), bottom = view.y(crop.z.lower), topY = view.y(crop.z.upper)
        parts.append(fade(.left, x: left - 1, y: topY - 1, width: 30, height: bottom - topY + 2))
        parts.append(fade(.down, x: left - 1, y: bottom - 29, width: crop.x.length * s + 2, height: 30))
        let diagonal = 0.5.squareRoot()
        if r > 0 {
            let center = Point(x: view.x(v.width - r), y: view.y(top - r))
            let arc = Point(x: view.x(v.width - r + r * diagonal), y: view.y(top - r + r * diagonal))
            let end = Point(x: arc.x + 24, y: arc.y - 24)
            parts += radiusLine("jaw-corner", center: center, arc: arc, end: end)
            parts.append(dimensionText("jaw-corner", end.x + 4, end.y, "R \(value(r)) mm"))
        } else {
            parts.append(SVG.text(view.x(v.width) + 24, 130, size: textSize, "Square corners at 0 mm", fill: mid, [("class", "note")]))
        }
        // Labels at the right: a groove, then the face on a land
        let labelX = view.x(v.width) + 22
        let centers = grooveCenters(v, layout)
        let lands = landZs(v, layout)
        let lowest = crop.z.lower + 1.5
        var items: [(part: HolderPart, target: Point)] = []
        if let gz = centers.z.last(where: { $0 < top - r - 0.5 && $0 > lowest }) {
            items.append((.groove, Point(x: view.x(v.width - 1.2), y: view.y(gz))))
        } else if let gx = centers.x.last {
            items.append((.groove, Point(x: view.x(gx), y: view.y(max(top - r - 1.5, lowest)))))
        }
        if let land = lands.filter({ $0 > lowest && $0 < top - r - 0.5 }).first ?? lands.last {
            items.append((.face, Point(x: view.x(v.width - 0.6), y: min(view.y(land), bottom - 34))))
        }
        parts += labelColumn(items, x: labelX, lower: topY + 70, upper: bottom)
        return parts
    }
}
