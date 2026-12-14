import Foundation

/// The diagrams of the groove parameters and the drawing of the jaw face they share with the pad
/// diagrams. The groove width is a close-up of the top right corner of the jaw of half A seen from
/// the clamp gap, with the grooves between the pads drawn darker; the pad height is a close-up
/// section across the face from above, between two horizontal grooves. The grooves and the pads
/// are where `JawDesign` puts them.
extension ParameterDiagrams {
    public static let grooveFaceScale = 6.0
    public static let grooveRowScale = 8.5
    public static let grooveWidthScale = 24.0

    static func grooveDiagram(_ id: String, _ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String]? {
        switch id {
        case "groove-width": return grooveWidth(v, layout)
        case "pad-height": return padHeight(v, layout)
        default: return nil
        }
    }

    // MARK: The jaw from the clamp gap

    /// The X of each vertical groove's middle and the Z of each horizontal groove's middle, in world
    /// coordinates of the installed jaw of half A, as `JawDesign` places them. The vertical grooves
    /// are spread symmetrically, so turning the jaw for half A leaves them in place.
    static func grooveCenters(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> (x: [Double], z: [Double]) {
        let jaw = JawDesign(layout: layout)
        return (jaw.verticalGrooveX.map { v.width - $0 }.sorted(), jaw.horizontalGrooveZ.map { $0 + layout.tabBottomZ })
    }

    /// The outline of the jaw bar seen from the front, with its rounded top corners, in world X and Z.
    static func barOutline(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [(Double, Double)] {
        OverviewDiagram.roundedOutline(Interval(0, v.width), Interval(layout.jawBottomZ, layout.jawTopZ),
                                       radius: JawDesign(layout: layout).cornerRadius, rounded: [false, false, true, true], steps: 12)
    }

    /// The X range of the bar at height `z`, narrowed by the rounded top corners.
    static func barSpan(_ v: SprueHolderInput, _ layout: SprueHolderLayout, atZ z: Double) -> Interval {
        let r = JawDesign(layout: layout).cornerRadius, top = layout.jawTopZ
        guard r > 0, z > top - r else { return Interval(0, v.width) }
        let dz = z - (top - r)
        let inset = r - (max(r * r - dz * dz, 0)).squareRoot()
        return Interval(inset, v.width - inset)
    }

    /// The top of a vertical groove at `x`: the bar top, or lower where it runs into a rounded corner.
    static func grooveTop(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ x: Double) -> Double {
        let r = JawDesign(layout: layout).cornerRadius, top = layout.jawTopZ, w = v.grooveWidth
        func height(_ edge: Double) -> Double {
            let fromSide = min(edge, v.width - edge)
            guard fromSide < r else { return top }
            let dx = r - max(fromSide, 0)
            return top - r + (max(r * r - dx * dx, 0)).squareRoot()
        }
        return min(height(x - w / 2), height(x + w / 2))
    }

    /// The X ranges of the tabs of half A's jaw, on the centers of half A's working arms.
    static func tabXs(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [Interval] {
        layout.workingSlots(of: .a).map { Interval(center: layout.slots[$0].center, length: v.tabWidth) }
    }

    /// The X and Z ranges of the margins of the face of half A's jaw in world coordinates: the
    /// strips of the bar outside the block of Square or Rounded pads, which are base layer like
    /// the grooves.
    static func faceMargins(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [(x: Interval, z: Interval)] {
        let jaw = JawDesign(layout: layout)
        guard let block = jaw.padBlock else { return [] }
        // Turned for half A, the jaw-local X runs from the right
        let x = Interval(v.width - block.x.upper, v.width - block.x.lower)
        let z = Interval(block.z.lower + layout.tabBottomZ, block.z.upper + layout.tabBottomZ)
        let bar = (x: Interval(0, v.width), z: Interval(layout.jawBottomZ, layout.jawTopZ))
        return [
            (Interval(bar.x.lower, x.lower), bar.z), (Interval(x.upper, bar.x.upper), bar.z),
            (x, Interval(bar.z.lower, z.lower)), (x, Interval(z.upper, bar.z.upper)),
        ].filter { $0.0.length > 1e-9 && $0.1.length > 1e-9 }
    }

    /// The jaw of half A from the clamp gap, cut to the crop: the face over the whole bar with the
    /// grooves between its Square pads and the margins around them darker, and the tabs below the
    /// bar.
    static func jawFront(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ view: View, _ crop: Crop) -> [String] {
        let barZ = Interval(layout.jawBottomZ, layout.jawTopZ)
        var parts: [String] = []
        for (index, tab) in tabXs(v, layout).enumerated() {
            parts += [cropBox(view, tab, Interval(layout.tabBottomZ, layout.jawBottomZ), crop, [
                ("fill", OverviewDiagram.gray), ("stroke", mid), ("stroke-width", "0.8"), ("data-role", "tab"), ("data-tab", String(index + 1)),
            ])].compactMap { $0 }
        }
        parts += [cropPolygon(view, barOutline(v, layout), crop, [
            ("fill", OverviewDiagram.red), ("stroke", mid), ("stroke-width", "0.8"), ("data-role", "face"),
        ])].compactMap { $0 }
        let centers = grooveCenters(v, layout)
        let dark = [("fill", "#000000"), ("fill-opacity", "0.3")]
        for (index, x) in centers.x.enumerated() {
            parts += [cropBox(view, Interval(center: x, length: v.grooveWidth), Interval(barZ.lower, grooveTop(v, layout, x)), crop,
                              dark + [("data-role", "groove"), ("data-groove", "v\(index + 1)")])].compactMap { $0 }
        }
        for (index, z) in centers.z.enumerated() {
            let span = barSpan(v, layout, atZ: z + v.grooveWidth / 2)
            parts += [cropBox(view, span, Interval(center: z, length: v.grooveWidth), crop,
                              dark + [("data-role", "groove"), ("data-groove", "h\(index + 1)")])].compactMap { $0 }
        }
        // The margins, cut to the rounded outline of the bar
        for margin in faceMargins(v, layout) {
            guard let x = margin.x.intersection(crop.x), let z = margin.z.intersection(crop.z) else { continue }
            parts += [cropPolygon(view, barOutline(v, layout), Crop(x: x, z: z), dark + [("data-role", "margin")])].compactMap { $0 }
        }
        return parts
    }

    static func faceNote() -> String {
        SVG.text(24, 62, size: textSize, "The jaw of half A, seen from the clamp gap", fill: mid, [("class", "note")])
    }

    /// The middles of the rows of Square pads in world Z, from the bottom: the lands of the face
    /// between the horizontal grooves.
    static func landZs(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [Double] {
        let zs = Set(JawDesign(layout: layout).padCells.map { $0.z.center + layout.tabBottomZ }).sorted()
        return zs.isEmpty ? [(layout.jawBottomZ + layout.jawTopZ) / 2] : zs
    }

    /// Whether a vertical line at `x` misses every tab by `margin`.
    static func clearOfTabs(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ x: Double, margin: Double) -> Bool {
        tabXs(v, layout).allSatisfy { x < $0.lower - margin || x > $0.upper + margin }
    }

    /// The view of the whole jaw: centered on the sheet, the top of the crop `top` at y 100.
    static func wholeJawView(_ v: SprueHolderInput, _ layout: SprueHolderLayout, scale s: Double, top: Double) -> View {
        View(ox: 280 - v.width * s / 2, oy: 100 + top * s, scale: s)
    }

    // MARK: The right end of the jaw

    /// How far the view of the right end of the jaw reaches left of the right edge, in mm.
    static let jawEndLength = 26.0

    /// The view of the right end of the jaw: the left of the crop at x 70 and the bar top at y 100.
    static func jawEndView(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> View {
        let s = grooveRowScale
        return View(ox: 70 - (v.width - jawEndLength) * s, oy: 100 + (layout.jawTopZ + 0.5) * s, scale: s)
    }

    static func jawEndCrop(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> Crop {
        Crop(x: Interval(v.width - jawEndLength, v.width + 0.5), z: Interval(layout.jawBottomZ - 2.5, layout.jawTopZ + 0.5))
    }

    // MARK: Groove width

    /// The close-up of the face near its top right corner: the right edge of the jaw at x 350 and the
    /// bar top at y 110.
    static func grooveWidthView(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> View {
        let s = grooveWidthScale
        return View(ox: 350 - v.width * s, oy: 110 + layout.jawTopZ * s, scale: s)
    }

    /// A close-up of the top right corner of the face, with the width of the last vertical groove
    /// marked above the face. With no vertical grooves it shows the top horizontal groove and marks
    /// its width at the right of the face.
    static func grooveWidth(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = grooveWidthView(v, layout)
        let s = grooveWidthScale
        let right = v.width
        let centers = grooveCenters(v, layout)
        // The last vertical groove, when it is near enough to the right edge for the close-up: at
        // most 13 mm of the face are shown
        let lastX = centers.x.last.flatMap { $0 - v.grooveWidth / 2 - 1.5 >= right - 13 ? $0 : nil }
        // Without such a vertical groove the close-up moves down to the top horizontal groove
        let top = lastX == nil ? min(layout.jawTopZ, (centers.z.last ?? layout.jawTopZ) + 3.5) : layout.jawTopZ
        let shift = (layout.jawTopZ - top) * s
        let shown = View(ox: view.ox, oy: view.oy - shift, scale: s)
        // Wide enough to show the last vertical groove with some face beside it
        let left = min(right - 6.5, lastX.map { $0 - v.grooveWidth / 2 - 1.5 } ?? right)
        let crop = Crop(x: Interval(left, right + 1), z: Interval(top - 7.5, top + 0.8))
        var parts = [faceNote()] + jawFront(v, layout, shown, crop)
        let leftX = shown.x(crop.x.lower), bottom = shown.y(crop.z.lower)
        parts.append(fade(.left, x: leftX - 1, y: shown.y(top) - 1, width: 30, height: bottom - shown.y(top) + 2))
        parts.append(fade(.down, x: leftX - 1, y: bottom - 29, width: shown.x(right) - leftX + 2, height: 30))
        let text = "\(value(v.grooveWidth)) mm"
        let labelX = shown.x(right) + 30
        if let gx = lastX {
            let x0 = shown.x(gx - v.grooveWidth / 2), x1 = shown.x(gx + v.grooveWidth / 2)
            let edge = shown.y(grooveTop(v, layout, gx)), y = shown.y(layout.jawTopZ) - 18
            parts.append(extensionLine("groove-width", Point(x: x0, y: edge - 3), Point(x: x0, y: y - 8)))
            parts.append(extensionLine("groove-width", Point(x: x1, y: edge - 3), Point(x: x1, y: y - 8)))
            parts += dimensionLine("groove-width", Point(x: x0, y: y), Point(x: x1, y: y))
            parts.append(dimensionText("groove-width", x1 + (x1 - x0 < 30 ? 30 : 12), y + 7, text))
            let grooveY = shown.y(layout.jawTopZ - 1.6)
            parts.append(leader(from: Point(x: labelX - 4, y: grooveY), to: Point(x: shown.x(gx), y: grooveY)))
            parts.append(label(.groove, labelX, grooveY + 7))
        } else if let gz = centers.z.last {
            let x = shown.x(right) + 30
            let y0 = shown.y(gz + v.grooveWidth / 2), y1 = shown.y(gz - v.grooveWidth / 2)
            parts.append(extensionLine("groove-width", Point(x: shown.x(right) + 3, y: y0), Point(x: x + 8, y: y0)))
            parts.append(extensionLine("groove-width", Point(x: shown.x(right) + 3, y: y1), Point(x: x + 8, y: y1)))
            parts += dimensionLine("groove-width", Point(x: x, y: y0), Point(x: x, y: y1))
            parts.append(dimensionText("groove-width", x + 12, (y0 + y1) / 2 + 7, text))
            let grooveY = (y0 + y1) / 2
            parts.append(leader(from: Point(x: leftX - 8, y: grooveY), to: Point(x: shown.x(right - 3), y: grooveY)))
            parts.append(label(.groove, leftX - 12, grooveY + 7, anchor: "end"))
        } else {
            parts.append(SVG.text(labelX, 160, size: textSize, "No grooves at these settings", fill: mid, [("class", "note")]))
        }
        // The face, on the land right of the last vertical groove: below the top horizontal groove,
        // or low on the land above it when that land is tall and the land below is out of view
        let landX = ((lastX.map { $0 + v.grooveWidth / 2 } ?? right - 3) + right) / 2
        let landZ = centers.z.last.map { gz in
            let below = gz - v.grooveWidth / 2 - 1.2, aboveLand = layout.jawTopZ - (gz + v.grooveWidth / 2)
            return below < crop.z.lower + 1 && aboveLand >= 3 ? gz + v.grooveWidth / 2 + 0.8 : below
        } ?? top - 4
        let faceY = shown.y(landZ)
        parts.append(leader(from: Point(x: labelX - 4, y: faceY), to: Point(x: shown.x(min(landX, right - 0.6)), y: faceY)))
        parts.append(label(.face, labelX, faceY + 7))
        return parts
    }

    // MARK: Pad height

    /// The scale of the section up the face across it, in px per mm: the pad heights. Up the face
    /// the bar of the rows fits 180 px, at most 10 px per mm, so the steps of a few tenths of a
    /// millimetre show.
    public static let padHeightScale = 55.0

    /// The scale of the section up the face along it, in px per mm, for a bar `length` mm high.
    public static func padHeightUpScale(barLength length: Double) -> Double { min(10, 180 / max(length, 1)) }

    /// The rows the pad height diagram shows.
    public static let padHeightRows = 3

    /// The input of the pad height diagram: the input with `padHeightRows` rows of pads, validated.
    public static func padHeightInput(_ v: SprueHolderInput) -> SprueHolderInput {
        var shown = v
        shown.padRows = padHeightRows
        return shown.validated()
    }

    /// Where the section up the face is drawn: the sheet x of a depth into the face (jaw-local Y),
    /// with the top of the base layer at x 340, and the sheet y of a jaw-local Z, with the top of
    /// the bar at y 104.
    struct PadHeightView {
        let jaw: JawDesign
        var up: Double { ParameterDiagrams.padHeightUpScale(barLength: jaw.barZ.length) }
        func x(_ y: Double) -> Double { 340 + (y + jaw.padHeight) * ParameterDiagrams.padHeightScale }
        func y(_ z: Double) -> Double { 104 + (jaw.barZ.upper - z) * up }
    }

    /// A section up the face of the jaw of half A through a middle column of pads, the tabs below,
    /// with three rows: the backbone at the left, the base layer of the face and on it the pads
    /// of each row, stepping down toward the tabs. The height of each row's pads above the base
    /// layer is marked above the pad, from the layout of the jaw (`JawDesign.rowHeight(_:)`).
    static func padHeight(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let shown = padHeightInput(v)
        let jaw = JawDesign(shown)
        let view = PadHeightView(jaw: jaw)
        let bar = jaw.barZ, top = jaw.padHeight
        let outline = [("stroke", mid), ("stroke-width", "0.8")]
        var parts = [SVG.text(24, 62, size: textSize, "Section up the face, the heights drawn larger", fill: mid, [("class", "note")])]
        // The pads of the middle column, from the top row down
        let columns = Set(jaw.padCells.map(\.x.center)).sorted()
        let middle = columns.isEmpty ? shown.width / 2 : columns[(columns.count - 1) / 2]
        let rows = shown.padStyle == .circular ? jaw.rowZ : jaw.padCells.filter { abs($0.x.center - middle) < 1e-9 }
            .sorted { $0.z.center > $1.z.center }.map(\.z)
        // The backbone, going on to the left
        let back = -shown.faceLayer - 1.6
        parts.append(SVG.rect(view.x(back), view.y(bar.upper), view.x(-shown.faceLayer) - view.x(back), view.y(bar.lower) - view.y(bar.upper),
                              [("fill", OverviewDiagram.gray), ("data-role", "backbone")] + outline))
        // The base layer of the face over the whole bar
        parts.append(SVG.rect(view.x(-shown.faceLayer), view.y(bar.upper), view.x(-top) - view.x(-shown.faceLayer), view.y(bar.lower) - view.y(bar.upper),
                              [("fill", OverviewDiagram.red), ("data-role", "face")] + outline))
        // The pads, each as high as its row and tapered by the slope
        let su = view.up
        for (row, z) in rows.enumerated() {
            let h = jaw.rowHeight(row), inset = jaw.inset(height: h)
            let x0 = view.x(-top), x1 = view.x(-top + h)
            parts.append(SVG.polygon([
                (x0, view.y(z.upper)), (x1, view.y(z.upper) + inset * su), (x1, view.y(z.lower) - inset * su), (x0, view.y(z.lower)),
            ], [("fill", OverviewDiagram.red), ("data-role", "pad"), ("data-row", String(row + 1)), ("data-height", value(h))] + outline))
        }
        // A fade where the backbone goes on
        let left = view.x(back)
        parts.append(fade(.left, x: left - 1, y: view.y(bar.upper) - 1, width: 40, height: view.y(bar.lower) - view.y(bar.upper) + 2))
        // The face plane, which the top row reaches
        let plane = view.x(0)
        parts.append(SVG.line(plane, view.y(bar.upper) - 26, plane, view.y(bar.lower) + 8,
                              [("stroke", mid), ("stroke-width", "1.1"), ("stroke-dasharray", "5 4"), ("data-role", "face-plane")]))
        // The height of each row, marked just above its pad, the value right of the face plane
        for (row, z) in rows.enumerated() {
            let h = jaw.rowHeight(row)
            let id = row == 0 ? "pad-height" : "pad-height-row-\(row + 1)"
            let x0 = view.x(-top), x1 = view.x(-top + h), padTop = view.y(z.upper), lineY = padTop - 9
            parts.append(extensionLine(id, Point(x: x0, y: padTop - 2), Point(x: x0, y: lineY - 6)))
            parts.append(extensionLine(id, Point(x: x1, y: padTop - 2), Point(x: x1, y: lineY - 6)))
            parts += dimensionLine(id, Point(x: x0, y: lineY), Point(x: x1, y: lineY))
            parts.append(dimensionText(id, plane + 16, lineY + 7, "\(value(h)) mm"))
        }
        // Which row is the top one, and where the tabs are
        if let first = rows.first {
            parts.append(SVG.text(plane + 16, view.y(first.center) + 7, size: textSize, "Top row", fill: mid, [("class", "note")]))
        }
        if let last = rows.last, rows.count > 1 {
            parts.append(SVG.text(plane + 16, view.y(last.center) + 7, size: textSize, "By the tabs", fill: mid, [("class", "note")]))
        }
        // Labels at the left: the backbone, a groove and the face
        func add(_ part: HolderPart, _ y: Double, _ target: Double) {
            let end = 24 + SVG.estimatedWidth(of: "\(part.name) (\(part.number))", size: textSize)
            parts.append(leader(from: Point(x: end + 4, y: y), to: Point(x: max(target, end + 24), y: y)))
            parts.append(label(part, 24, y + 7))
        }
        if let first = rows.first {
            add(.backbone, view.y(first.center), view.x(back + 0.9))
        }
        if rows.count > 1 {
            // High in the groove under the top row, clear of the dimension of the second row
            add(.groove, view.y(rows[0].lower) + 5, view.x(-top + jaw.rowHeight(1) / 2))
        }
        if let last = rows.last {
            add(.face, view.y(last.center), view.x(-top - 0.6))
        }
        return parts
    }
}

/// The crop rectangle of a close-up view and the drawing helpers that cut to it.
extension ParameterDiagrams {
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

}
