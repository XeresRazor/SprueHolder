import Foundation

/// The diagrams of the pad parameters. The pad style shows a few pads of the face from the clamp
/// gap for each style, side by side, with the round ends of a rounded pad marked; the pad slope is
/// a section through the edge of a pad and the groove beside it, with the jaw face up as it prints,
/// and the walls of each slope choice drawn from the base corner of the pad. The pads have the size
/// of the pads `JawDesign` builds.
extension ParameterDiagrams {
    /// The width and height of each pad style's panel, and the left edges of the panels. The third
    /// column is free for another style.
    static let padPanel = (width: 160.0, height: 110.0, top: 110.0)
    static let padPanelLefts = [24.0, 207.0, 390.0]
    public static let padSlopeScale = 60.0

    static func padDiagram(_ id: String, _ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String]? {
        switch id {
        case "pad-style": return padStyle(v, layout)
        case "pad-slope": return padSlope(v, layout)
        default: return nil
        }
    }

    /// The pad the diagrams draw: the cell of the second column from the left (an inner one when
    /// there are vertical grooves) in the bottom row.
    static func shownPadCell(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> JawDesign.PadCell {
        let jaw = JawDesign(layout: layout)
        let cells = jaw.padCells
        let rows = jaw.horizontalGrooveZ.count + 1
        return cells.count > rows ? cells[rows] : cells[0]
    }

    // MARK: Pad style

    /// The scale of the pad style panels: two pads by two with a groove between them and half a
    /// groove around them fit the panel.
    static func padStyleScale(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> Double {
        let cell = shownPadCell(v, layout), g = v.grooveWidth
        return min(padPanel.width / (2 * cell.x.length + 2 * g), padPanel.height / (2 * cell.z.length + 2 * g))
    }

    /// The pads of one panel: two by two, with the face behind them drawn darker where the
    /// grooves are, and faded at the edges where the face goes on.
    static func padPanel(_ style: PadStyle, column: Int, _ v: SprueHolderInput, _ layout: SprueHolderLayout)
        -> (parts: [String], pads: [(x: Double, y: Double, width: Double, height: Double)]) {
        let cell = shownPadCell(v, layout), g = v.grooveWidth
        let w = cell.x.length, h = cell.z.length
        let s = padStyleScale(v, layout)
        let left = padPanelLefts[column] + (padPanel.width - (2 * w + 2 * g) * s) / 2
        let top = padPanel.top + (padPanel.height - (2 * h + 2 * g) * s) / 2
        let width = (2 * w + 2 * g) * s, height = (2 * h + 2 * g) * s
        var parts: [String] = [
            SVG.rect(left, top, width, height, [("fill", OverviewDiagram.red), ("data-role", "face"), ("data-style", style.rawValue)]),
            SVG.rect(left, top, width, height, [("fill", "#000000"), ("fill-opacity", "0.3"), ("data-role", "groove"), ("data-style", style.rawValue)]),
        ]
        var pads: [(x: Double, y: Double, width: Double, height: Double)] = []
        let r = style == .rounded ? min(w, h) / 2 * s : 0
        for j in 0..<2 {
            for i in 0..<2 {
                let x = left + (g / 2 + Double(i) * (w + g)) * s, y = top + (g / 2 + Double(j) * (h + g)) * s
                var attributes: [(String, String)] = [("fill", OverviewDiagram.red), ("stroke", mid), ("stroke-width", "0.8")]
                if r > 0 { attributes += [("rx", SVG.num(r)), ("ry", SVG.num(r))] }
                attributes += [("data-role", "pad"), ("data-style", style.rawValue)]
                parts.append(SVG.rect(x, y, w * s, h * s, attributes))
                pads.append((x, y, w * s, h * s))
            }
        }
        // The face goes on past the panel
        let fade = 12.0
        parts += [
            ParameterDiagrams.fade(.left, x: left - 1, y: top - 1, width: fade, height: height + 2),
            fadeRight(x: left + width - fade + 1, y: top - 1, width: fade, height: height + 2),
            ParameterDiagrams.fade(.up, x: left - 1, y: top - 1, width: width + 2, height: fade),
            ParameterDiagrams.fade(.down, x: left - 1, y: top + height - fade + 1, width: width + 2, height: fade),
        ]
        let center = padPanelLefts[column] + padPanel.width / 2
        parts.append(SVG.text(center, padPanel.top - 12, size: textSize, style.displayName, bold: true, anchor: "middle", fill: ink,
                              [("class", "style-name"), ("data-style", style.rawValue)]))
        return (parts, pads)
    }

    /// Square and Rounded pads side by side, with the radius of the round ends of a rounded pad
    /// marked.
    static func padStyle(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        var parts = [SVG.text(24, 62, size: textSize, "Pads seen from the clamp gap", fill: mid, [("class", "note")])]
        let square = padPanel(.square, column: 0, v, layout)
        let rounded = padPanel(.rounded, column: 1, v, layout)
        parts += square.parts + rounded.parts
        // The face on a lower pad of the square panel, from below
        let labelY = 258.0
        let squareCenter = padPanelLefts[0] + padPanel.width / 2
        let pad = square.pads[2]
        parts.append(leader(from: Point(x: squareCenter, y: labelY - 22), to: Point(x: pad.x + pad.width / 2, y: pad.y + pad.height / 2)))
        parts.append(label(.face, squareCenter, labelY, anchor: "middle"))
        // The groove between the upper pads of the rounded panel, from further below
        let upper = (rounded.pads[0], rounded.pads[1])
        let grooveX = (upper.0.x + upper.0.width + upper.1.x) / 2, grooveY = upper.0.y + upper.0.height / 2
        let grooveLabelY = labelY + 32
        parts.append(leader(from: Point(x: grooveX, y: grooveLabelY - 22), to: Point(x: grooveX, y: grooveY)))
        parts.append(label(.groove, grooveX, grooveLabelY, anchor: "middle"))
        // The radius of the round end at the lower right of the lower right rounded pad, out to its
        // value below
        let cell = shownPadCell(v, layout)
        let r = min(cell.x.length, cell.z.length) / 2
        let p = rounded.pads[3], rp = r * padStyleScale(v, layout)
        // The center of the round end at the right of a wide pad, or at the bottom of a tall one
        let center = Point(x: p.x + p.width - rp, y: p.y + p.height - rp)
        let arc = Point(x: center.x + rp / 2.0.squareRoot(), y: center.y + rp / 2.0.squareRoot())
        let textX = max(arc.x + 12, grooveX + SVG.estimatedWidth(of: "Groove (\(HolderPart.groove.number))", size: textSize) / 2 + 8)
        parts += radiusLine("pad-radius", center: center, arc: arc, end: Point(x: textX - 4, y: labelY - 6))
        parts.append(dimensionText("pad-radius", textX, labelY, "r = \(value(r)) mm"))
        return parts
    }

    // MARK: Pad slope

    /// The section through the right edge of a pad and the groove beside it, printed face up: the
    /// base corner of the pad at x 330 and y 250 on the sheet, the face plane up.
    static func padSlopeView(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> View {
        View(ox: 330, oy: 250, scale: padSlopeScale)
    }

    /// How far the walls of the slope choices are drawn above the base corner of the pad, in px.
    static let padSlopeRay = 130.0

    /// A section through a pad at the input's slope, with the wall of each slope choice drawn from
    /// the base corner of the pad and labelled with its angle from vertical.
    static func padSlope(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = padSlopeView(v, layout)
        let s = view.scale
        let jaw = JawDesign(layout: layout)
        let d = jaw.grooveDepth, g = v.grooveWidth, inset = v.padSlope.inset(depth: d)
        let cell = shownPadCell(v, layout)
        // Section coordinates: x across the face from the base corner of the pad, y up from the
        // top of the base layer
        let cropLeft = max(-cell.x.length, -(view.ox - 130) / s)
        let cropRight = min(g + cell.x.length, (545 - view.ox) / s)
        let layer = 1.0
        let outline = [("stroke", mid), ("stroke-width", "0.8")]
        var parts = [SVG.text(24, 62, size: textSize, "Section through a pad, printed face up", fill: mid, [("class", "note")])]
        // The base layer under the pads, going on below
        parts.append(box(view, Interval(cropLeft, cropRight), Interval(-layer, 0), [("fill", OverviewDiagram.red), ("data-role", "face")] + outline))
        // The pad and the next pad across the groove, both tapered by the slope
        let wall = inset
        parts.append(SVG.polygon([
            (view.x(cropLeft), view.y(0)), (view.x(0), view.y(0)), (view.x(-wall), view.y(d)), (view.x(cropLeft), view.y(d)),
        ], [("fill", OverviewDiagram.red), ("data-role", "pad"), ("data-slope", v.padSlope.rawValue)] + outline))
        parts.append(SVG.polygon([
            (view.x(g), view.y(0)), (view.x(cropRight), view.y(0)), (view.x(cropRight), view.y(d)), (view.x(g + wall), view.y(d)),
        ], [("fill", OverviewDiagram.red), ("data-role", "next-pad")] + outline))
        parts.append(fade(.left, x: view.x(cropLeft) - 1, y: view.y(d) - 2, width: 24, height: (d + layer) * s + 4))
        parts.append(fadeRight(x: view.x(cropRight) - 23, y: view.y(d) - 2, width: 24, height: (d + layer) * s + 4))
        parts.append(fade(.down, x: view.x(cropLeft) - 2, y: view.y(-layer) - 20, width: (cropRight - cropLeft) * s + 4, height: 21))
        // The walls of the slope choices, from the base corner of the pad up past the face plane
        let corner = Point(x: view.x(0), y: view.y(0))
        for slope in PadSlope.allCases {
            let t = tan(slope.degrees * Double.pi / 180)
            let end = Point(x: corner.x - padSlopeRay * t, y: corner.y - padSlopeRay)
            var attributes: [(String, String)] = [("stroke", slope == v.padSlope ? ink : mid), ("stroke-width", slope == v.padSlope ? "1.6" : "1.1")]
            if slope != v.padSlope { attributes.append(("stroke-dasharray", "5 4")) }
            parts.append(SVG.line(corner.x, corner.y, end.x, end.y, attributes + [("data-role", "slope"), ("data-slope", slope.rawValue)]))
            parts.append(SVG.text(end.x, end.y - 8, size: textSize, slope.displayName, bold: slope == v.padSlope, anchor: "middle", fill: ink,
                                  [("class", "slope-angle"), ("data-slope", slope.rawValue)]))
        }
        // The angle of the steepest choice from vertical
        let steepest = PadSlope.allCases.last!
        let radius = 56.0, a = steepest.degrees * Double.pi / 180
        let from = Point(x: corner.x, y: corner.y - radius), to = Point(x: corner.x - radius * sin(a), y: corner.y - radius * cos(a))
        parts.append(SVG.element("path", [
            ("d", "M \(SVG.num(from.x)) \(SVG.num(from.y)) A \(SVG.num(radius)) \(SVG.num(radius)) 0 0 0 \(SVG.num(to.x)) \(SVG.num(to.y))"),
            ("fill", "none"), ("stroke", ink), ("stroke-width", "1.2"), ("data-role", "angle"), ("data-slope", steepest.rawValue),
        ]))
        // Labels: the face at the left on the base layer, the groove at the right above it
        let faceY = view.y(-layer / 2)
        let faceText = "\(HolderPart.face.name) (\(HolderPart.face.number))"
        let faceEnd = 24 + SVG.estimatedWidth(of: faceText, size: textSize)
        parts.append(leader(from: Point(x: faceEnd + 4, y: faceY), to: Point(x: max(view.x(cropLeft) + 30, faceEnd + 30), y: faceY)))
        parts.append(label(.face, 24, faceY + 7))
        let grooveX = view.x(g / 2)
        let grooveLabelY = corner.y - padSlopeRay + 50
        parts.append(leader(from: Point(x: grooveX, y: grooveLabelY + 8), to: Point(x: grooveX, y: view.y(d / 2))))
        parts.append(label(.groove, grooveX + 6, grooveLabelY, anchor: "start"))
        return parts
    }
}
