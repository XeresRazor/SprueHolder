import Foundation

/// The diagrams of the groove parameters and the drawing of the jaw face they share with the pad
/// diagrams. The groove width is a close-up of the top right corner of the jaw of half A seen from
/// the clamp gap, with the grooves between the pads drawn darker; the groove depth is a close-up
/// section across the face from above, between two horizontal grooves. The grooves and the pads
/// are where `JawDesign` puts them.
extension ParameterDiagrams {
    public static let grooveFaceScale = 6.0
    public static let grooveRowScale = 8.5
    public static let grooveWidthScale = 24.0
    public static let grooveSectionScale = 30.0

    static func grooveDiagram(_ id: String, _ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String]? {
        switch id {
        case "groove-width": return grooveWidth(v, layout)
        case "groove-depth": return grooveDepth(v, layout)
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

    // MARK: Groove depth

    /// The view of the section across the face: the face surface at y 230, world X to the right and
    /// world Y up, so the backbone is above the face and the clamp gap below it.
    static func grooveSectionView(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> View {
        let s = grooveSectionScale
        return View(ox: 165 - grooveSectionCrop(v, layout).lower * s, oy: 230 + layout.faceY(of: .a) * s, scale: s)
    }

    /// The X range of the section: from 7.2 mm left of the right end of the jaw, or from 1.2 mm
    /// left of the last vertical groove when that is further, at most 9.6 mm.
    static func grooveSectionCrop(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> Interval {
        let right = v.width
        let groove = grooveCenters(v, layout).x.last.map { $0 - v.grooveWidth / 2 - 1.2 } ?? right
        return Interval(max(right - 9.6, min(right - 7.2, groove)), right + 0.8)
    }

    /// A section across the jaw of half A between two horizontal grooves, seen from above, near its
    /// right end: the face layer with the vertical grooves cut into it and the backbone behind. The
    /// depth of the last groove is marked at the right of the jaw.
    static func grooveDepth(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = grooveSectionScale
        let view = grooveSectionView(v, layout)
        let faceY = layout.faceY(of: .a)
        let right = v.width
        let depth = JawDesign(layout: layout).grooveDepth
        let crop = grooveSectionCrop(v, layout)
        let top = faceY + v.faceLayer + 2.2
        let outline = [("stroke", mid), ("stroke-width", "0.8")]
        var parts = [SVG.text(24, 62, size: textSize, "Section across the face from above", fill: mid, [("class", "note")])]
        let jawX = Interval(crop.lower, right)
        parts.append(box(view, jawX, Interval(faceY + v.faceLayer, top), [("fill", OverviewDiagram.gray), ("data-role", "backbone")] + outline))
        parts.append(box(view, jawX, Interval(faceY, faceY + v.faceLayer), [("fill", OverviewDiagram.red), ("data-role", "face")] + outline))
        let grooves = grooveCenters(v, layout).x.filter { $0 - v.grooveWidth / 2 > crop.lower }
        for (index, x) in grooves.enumerated() {
            parts.append(box(view, Interval(center: x, length: v.grooveWidth), Interval(faceY, faceY + depth),
                             [("fill", "#FFFFFF"), ("data-role", "groove"), ("data-groove", String(index + 1))]))
        }
        parts.append(fade(.left, x: view.x(crop.lower) - 1, y: view.y(top) - 2, width: 24, height: (top - faceY) * s + 4))
        parts.append(fade(.up, x: view.x(crop.lower) - 2, y: view.y(top) - 1, width: (right - crop.lower) * s + 4, height: 30))
        guard let gx = grooves.last else {
            parts.append(SVG.text(300, 300, size: textSize, "No vertical grooves at these settings", fill: mid, [("class", "note")]))
            return parts
        }
        // The depth, carried out from the right side of the last groove past the end of the jaw
        let grooveRight = view.x(gx + v.grooveWidth / 2), edge = view.x(right), x = edge + 30
        let surface = view.y(faceY), floor = view.y(faceY + depth)
        parts.append(extensionLine("groove-depth", Point(x: grooveRight + 3, y: surface), Point(x: x + 8, y: surface)))
        parts.append(extensionLine("groove-depth", Point(x: grooveRight + 3, y: floor), Point(x: x + 8, y: floor)))
        parts += dimensionLine("groove-depth", Point(x: x, y: floor), Point(x: x, y: surface))
        parts.append(dimensionText("groove-depth", x + 12, (surface + floor) / 2 + 7, "\(value(depth)) mm"))
        // Labels: the groove below, the face and the backbone at the left
        let grooveX = view.x(gx)
        parts.append(leader(from: Point(x: grooveX, y: surface + 40), to: Point(x: grooveX, y: surface - 4)))
        parts.append(label(.groove, grooveX, surface + 60, anchor: "middle"))
        let labelX = view.x(crop.lower) - 12
        let landX = view.x(crop.lower) + 34
        let faceMid = view.y(faceY + v.faceLayer * 0.7)
        parts.append(leader(from: Point(x: labelX + 4, y: faceMid), to: Point(x: landX, y: faceMid)))
        parts.append(label(.face, labelX, faceMid + 7, anchor: "end"))
        let backboneMid = view.y(faceY + v.faceLayer + 1.3)
        parts.append(leader(from: Point(x: labelX + 4, y: backboneMid), to: Point(x: landX, y: backboneMid)))
        parts.append(label(.backbone, labelX, backboneMid + 7, anchor: "end"))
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
