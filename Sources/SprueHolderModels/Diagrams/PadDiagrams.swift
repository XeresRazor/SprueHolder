import Foundation

/// The diagrams of the pad parameters. The pad style shows a few pads of the face from the clamp
/// gap for each style, side by side, with the round ends of a rounded pad marked; the pad slope is
/// a section through the edge of a pad and the groove beside it, with the jaw face up as it prints,
/// and the walls of each slope choice drawn from the base corner of the pad; the pad diameter shows
/// the jaw of half A from the clamp gap with its round pads, and the pad arrangement a piece of the
/// face with the round pads of each arrangement and the grid lines through their centers. The pads
/// have the size and the places of the pads `JawDesign` builds.
extension ParameterDiagrams {
    /// The width and height of each pad style's panel, and the left edges of the panels, one
    /// column per style.
    static let padPanel = (width: 160.0, height: 110.0, top: 110.0)
    static let padPanelLefts = [24.0, 207.0, 390.0]
    public static let padSlopeScale = 60.0

    static func padDiagram(_ id: String, _ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String]? {
        switch id {
        case "pad-style": return padStyle(v, layout)
        case "pad-slope": return padSlope(v, layout)
        case "pad-diameter": return padDiameter(v, layout)
        case "pad-arrangement": return padArrangement(v, layout)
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

    /// The scale of the circular panel: two round pads by two with a groove width between them
    /// and half a groove width around them fit the panel, at most at the scale of the other panels.
    static func circularPanelScale(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> Double {
        let p = v.padDiameter + v.grooveWidth
        return min(padStyleScale(v, layout), padPanel.width / (2 * p), padPanel.height / (2 * p))
    }

    /// The round pads of the circular panel: two by two on a square grid, the groove width apart,
    /// with the face around them faded at the edges.
    static func circularPanel(column: Int, _ v: SprueHolderInput, _ layout: SprueHolderLayout)
        -> (parts: [String], pads: [(cx: Double, cy: Double, r: Double)]) {
        let s = circularPanelScale(v, layout), p = v.padDiameter + v.grooveWidth
        let size = 2 * p * s
        let left = padPanelLefts[column] + (padPanel.width - size) / 2
        let top = padPanel.top + (padPanel.height - size) / 2
        let style = PadStyle.circular.rawValue
        var parts: [String] = [
            SVG.rect(left, top, size, size, [("fill", OverviewDiagram.red), ("data-role", "face"), ("data-style", style)]),
            SVG.rect(left, top, size, size, [("fill", "#000000"), ("fill-opacity", "0.3"), ("data-role", "base"), ("data-style", style)]),
        ]
        var pads: [(cx: Double, cy: Double, r: Double)] = []
        for j in 0..<2 {
            for i in 0..<2 {
                let cx = left + (p / 2 + Double(i) * p) * s, cy = top + (p / 2 + Double(j) * p) * s, r = v.padDiameter / 2 * s
                parts.append(SVG.circle(cx, cy, r, [("fill", OverviewDiagram.red), ("stroke", mid), ("stroke-width", "0.8"),
                                                    ("data-role", "pad"), ("data-style", style)]))
                pads.append((cx, cy, r))
            }
        }
        let fade = 12.0
        parts += [
            ParameterDiagrams.fade(.left, x: left - 1, y: top - 1, width: fade, height: size + 2),
            fadeRight(x: left + size - fade + 1, y: top - 1, width: fade, height: size + 2),
            ParameterDiagrams.fade(.up, x: left - 1, y: top - 1, width: size + 2, height: fade),
            ParameterDiagrams.fade(.down, x: left - 1, y: top + size - fade + 1, width: size + 2, height: fade),
        ]
        parts.append(SVG.text(padPanelLefts[column] + padPanel.width / 2, padPanel.top - 12, size: textSize, PadStyle.circular.displayName,
                              bold: true, anchor: "middle", fill: ink, [("class", "style-name"), ("data-style", style)]))
        return (parts, pads)
    }

    /// Square, Rounded and Circular pads side by side, with the radius of the round ends of a
    /// rounded pad marked.
    static func padStyle(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        var parts = [SVG.text(24, 62, size: textSize, "Pads seen from the clamp gap", fill: mid, [("class", "note")])]
        let square = padPanel(.square, column: 0, v, layout)
        let rounded = padPanel(.rounded, column: 1, v, layout)
        let circular = circularPanel(column: 2, v, layout)
        parts += square.parts + rounded.parts + circular.parts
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
        // The radius of the round end at the lower left of the lower left rounded pad, out to its
        // value at the left of the groove label, so the third column stays with the circular pads
        let cell = shownPadCell(v, layout)
        let r = min(cell.x.length, cell.z.length) / 2
        let p = rounded.pads[2], rp = r * padStyleScale(v, layout)
        // The center of the round end at the left of a wide pad, or at the bottom of a tall one
        let center = Point(x: p.x + rp, y: p.y + p.height - rp)
        let arc = Point(x: center.x - rp / 2.0.squareRoot(), y: center.y + rp / 2.0.squareRoot())
        let grooveLeft = grooveX - SVG.estimatedWidth(of: "\(HolderPart.groove.name) (\(HolderPart.groove.number))", size: textSize) / 2
        let textRight = min(arc.x + 6, grooveLeft - 14)
        parts += radiusLine("pad-radius", center: center, arc: arc, end: Point(x: textRight - 2, y: grooveLabelY - 20))
        parts.append(dimensionText("pad-radius", textRight, grooveLabelY, "r = \(value(r)) mm", anchor: "end"))
        return parts
    }

    // MARK: Pad diameter

    /// The scale of the whole jaw with its round pads: as large as fits the sheet, at most 9 px per mm.
    static func padFaceScale(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> Double {
        min(9, 480 / v.width, 130 / (layout.jawTopZ - layout.jawBottomZ))
    }

    /// The input with the Circular pad style, as the pad diameter and arrangement diagrams draw it.
    static func circular(_ v: SprueHolderInput) -> SprueHolderInput {
        var c = v
        c.padStyle = .circular
        return c
    }

    /// The centers of the round pads of the jaw of half A in world X and Z, and their radius.
    static func padCircles(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> (centers: [Point], r: Double) {
        let jaw = JawDesign(layout: SprueHolderLayout(circular(v)))
        // Turned for half A, the jaw-local X runs from the right; the layout is centered, so the pads stay in place
        let centers = jaw.padCircleCenters.map { Point(x: v.width - $0.x, y: $0.y + layout.tabBottomZ) }
            .sorted { abs($0.y - $1.y) > 1e-9 ? $0.y < $1.y : $0.x < $1.x }
        return (centers, v.padDiameter / 2)
    }

    /// The jaw of half A from the clamp gap with the round pads of the Circular style at the input's
    /// diameter and arrangement, and the diameter of a pad of the bottom row near the middle marked
    /// below the jaw.
    static func padDiameter(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = padFaceScale(v, layout)
        let view = View(ox: 280 - v.width * s / 2, oy: 100 + layout.jawTopZ * s, scale: s)
        let crop = Crop(x: Interval(-1, v.width + 1), z: Interval(layout.jawBottomZ - 2, layout.jawTopZ + 1))
        var parts = [faceNote()]
        parts += padFront(v, layout, view, crop)
        let bottom = view.y(crop.z.lower)
        parts.append(fade(.down, x: view.x(0) - 1, y: bottom - 14, width: v.width * s + 2, height: 15))
        let (centers, r) = padCircles(v, layout)
        guard let lowest = centers.first?.y else { return parts }
        let row = centers.filter { abs($0.y - lowest) < 1e-9 }
        let pad = row.min { abs($0.x - v.width / 2) < abs($1.x - v.width / 2) }!
        // Extension lines from the sides of the pad down past the jaw, the dimension line under it
        let barBottom = view.y(layout.jawBottomZ)
        let lineY = barBottom + 26
        let ends = [view.x(pad.x - r), view.x(pad.x + r)]
        for x in ends {
            parts.append(extensionLine("pad-diameter", Point(x: x, y: view.y(pad.y)), Point(x: x, y: lineY + 6)))
        }
        parts += dimensionLine("pad-diameter", Point(x: ends[0], y: lineY), Point(x: ends[1], y: lineY))
        parts.append(dimensionText("pad-diameter", view.x(pad.x), lineY + 26, "\(value(v.padDiameter)) mm", anchor: "middle"))
        // The face, on a pad in the right part of the jaw, from below
        let labelY = 312.0
        let others = row.filter { $0.x > pad.x + 2 * r }
        if let target = others.min(by: { abs($0.x - v.width * 0.8) < abs($1.x - v.width * 0.8) }) {
            let anchor = Point(x: view.x(target.x), y: view.y(target.y))
            parts.append(leader(from: Point(x: anchor.x, y: labelY - 22), to: anchor))
            parts.append(label(.face, anchor.x, labelY, anchor: "middle"))
        }
        let count = centers.count
        parts.append(SVG.text(24, labelY, size: 24, "\(count) pad\(count == 1 ? "" : "s")", bold: true, fill: ink, [("class", "count")]))
        return parts
    }

    /// The jaw bar of half A from the clamp gap, cut to the crop, with its round pads on the base
    /// layer of the face, which is drawn darker.
    static func padFront(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ view: View, _ crop: Crop) -> [String] {
        var parts: [String] = []
        for (index, tab) in tabXs(v, layout).enumerated() {
            parts += [cropBox(view, tab, Interval(layout.tabBottomZ, layout.jawBottomZ), crop, [
                ("fill", OverviewDiagram.gray), ("stroke", mid), ("stroke-width", "0.8"), ("data-role", "tab"), ("data-tab", String(index + 1)),
            ])].compactMap { $0 }
        }
        let outline = barOutline(v, layout)
        parts += [cropPolygon(view, outline, crop, [("fill", OverviewDiagram.red), ("data-role", "face")])].compactMap { $0 }
        parts += [cropPolygon(view, outline, crop, [("fill", "#000000"), ("fill-opacity", "0.3"), ("stroke", mid), ("stroke-width", "0.8"),
                                                     ("data-role", "base")])].compactMap { $0 }
        let (centers, r) = padCircles(v, layout)
        for (index, c) in centers.enumerated() {
            parts.append(SVG.circle(view.x(c.x), view.y(c.y), r * view.scale, [
                ("fill", OverviewDiagram.red), ("stroke", mid), ("stroke-width", "0.8"), ("data-role", "pad"), ("data-pad", String(index + 1)),
            ]))
        }
        return parts
    }

    // MARK: Pad arrangement

    /// The panels of the arrangements: the left edges, and the top, width and height of each.
    static let arrangementPanel = (width: 236.0, height: 168.0, top: 104.0)
    static let arrangementPanelLefts = [24.0, 300.0]

    /// The places of the lattice each panel draws, in steps of the turned grid for the diamond:
    /// three columns by two rows of the square grid, and five places by two of the diamond, the
    /// two rows of 3 and 2 pads the page fits the jaw to (`SprueHolderInput.diamondJawHeight`). The
    /// diamond panel is as high as the least face that holds them.
    static func arrangementPlaces(_ arrangement: PadArrangement) -> (columns: Int, rows: Int) {
        arrangement == .square ? (3, 2) : (5, 2)
    }

    /// The scale of both panels: the diamond's piece of face, a pitch wider and taller than its
    /// outer centers, fits its panel.
    static func arrangementScale(_ v: SprueHolderInput) -> Double {
        let p = v.padDiameter + v.grooveWidth, q = p / 2.0.squareRoot()
        let places = arrangementPlaces(.diamond)
        return min(arrangementPanel.width / (Double(places.columns - 1) * q + p), arrangementPanel.height / (Double(places.rows - 1) * q + p))
    }

    /// A piece of the face with the round pads of one arrangement at the input's diameter and
    /// spacing, the grid lines through their centers dashed, and the face faded at the edges.
    static func arrangementPanel(_ arrangement: PadArrangement, column: Int, _ v: SprueHolderInput)
        -> (parts: [String], pads: [Point]) {
        let s = arrangementScale(v)
        let p = v.padDiameter + v.grooveWidth
        let step = arrangement == .square ? p : p / 2.0.squareRoot()
        let places = arrangementPlaces(arrangement)
        let width = (Double(places.columns - 1) * step + p) * s, height = (Double(places.rows - 1) * step + p) * s
        let left = arrangementPanelLefts[column] + (arrangementPanel.width - width) / 2
        let top = arrangementPanel.top + (arrangementPanel.height - height) / 2
        let name = arrangement.rawValue
        var parts: [String] = [
            SVG.rect(left, top, width, height, [("fill", OverviewDiagram.red), ("data-role", "face"), ("data-arrangement", name)]),
            SVG.rect(left, top, width, height, [("fill", "#000000"), ("fill-opacity", "0.3"), ("data-role", "base"), ("data-arrangement", name)]),
        ]
        var pads: [Point] = []
        for j in 0..<places.rows {
            for i in 0..<places.columns where arrangement == .square || (i + j) % 2 == 0 {
                pads.append(Point(x: left + (p / 2 + Double(i) * step) * s, y: top + height - (p / 2 + Double(j) * step) * s))
            }
        }
        // The grid lines through the centers: along the rows and columns of the square grid, along
        // the diagonals of the diamond
        let grid: [(String, String)] = [("stroke", "#FFFFFF"), ("stroke-width", "1.2"), ("stroke-dasharray", "4 4"), ("data-role", "grid"),
                                        ("data-arrangement", name)]
        var lines: [String] = []
        for a in pads {
            for b in pads where b.x > a.x + 1e-6 || (abs(b.x - a.x) < 1e-6 && b.y > a.y + 1e-6) {
                if abs(hypot(a, b) - p * s) < 1e-6 { lines.append(SVG.line(a.x, a.y, b.x, b.y, grid)) }
            }
        }
        for c in pads {
            parts.append(SVG.circle(c.x, c.y, v.padDiameter / 2 * s, [("fill", OverviewDiagram.red), ("stroke", mid), ("stroke-width", "0.8"),
                                                                      ("data-role", "pad"), ("data-arrangement", name)]))
        }
        parts += lines
        let fade = 12.0
        parts += [
            ParameterDiagrams.fade(.left, x: left - 1, y: top - 1, width: fade, height: height + 2),
            fadeRight(x: left + width - fade + 1, y: top - 1, width: fade, height: height + 2),
            ParameterDiagrams.fade(.up, x: left - 1, y: top - 1, width: width + 2, height: fade),
            ParameterDiagrams.fade(.down, x: left - 1, y: top + height - fade + 1, width: width + 2, height: fade),
        ]
        parts.append(SVG.text(arrangementPanelLefts[column] + arrangementPanel.width / 2, arrangementPanel.top - 12, size: textSize,
                              arrangement.displayName, bold: true, anchor: "middle", fill: ink,
                              [("class", "arrangement-name"), ("data-arrangement", name)]))
        return (parts, pads)
    }

    /// The square and the diamond arrangement side by side, each a piece of the face with its round
    /// pads and the grid lines through their centers, a pitch of the diameter plus the groove width
    /// long.
    static func padArrangement(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        var parts = [SVG.text(24, 62, size: textSize, "Round pads seen from the clamp gap", fill: mid, [("class", "note")])]
        let square = arrangementPanel(.square, column: 0, v)
        let diamond = arrangementPanel(.diamond, column: 1, v)
        parts += square.parts + diamond.parts
        // The face on the lower left pad of the square grid, from below
        let labelY = 306.0
        if let pad = square.pads.first {
            parts.append(leader(from: Point(x: pad.x, y: labelY - 22), to: pad))
            parts.append(label(.face, pad.x, labelY, anchor: "middle"))
        }
        let p = v.padDiameter + v.grooveWidth
        parts.append(SVG.text(arrangementPanelLefts[1] + arrangementPanel.width / 2, labelY, size: textSize,
                              "Centers \(value(p)) mm apart", bold: true, anchor: "middle", fill: ink, [("class", "pitch"), ("data-pitch", value(p))]))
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
