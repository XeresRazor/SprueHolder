import Foundation

/// The diagrams of the groove parameters. The groove counts show the whole face of the
/// insert of half A seen from the clamp gap, standing in its jaw head, with the grooves drawn
/// darker; the groove width is a close-up of the top right corner of that face; the groove depth is
/// a close-up section across the face from above, between two horizontal grooves.
extension ParameterDiagrams {
    public static let grooveFaceScale = 8.0
    public static let grooveWidthScale = 24.0
    public static let grooveSectionScale = 30.0

    static func grooveDiagram(_ id: String, _ v: SprueHolderInput, _ layout: LegacyLayout) -> [String]? {
        switch id {
        case "vertical-grooves": return grooveCount(v, layout, vertical: true)
        case "horizontal-grooves": return grooveCount(v, layout, vertical: false)
        case "groove-width": return grooveWidth(v, layout)
        case "groove-depth": return grooveDepth(v, layout)
        default: return nil
        }
    }

    // MARK: The face from the clamp gap

    /// The X of each vertical groove's middle and the Z of each horizontal groove's middle, in world
    /// coordinates, as `the jaw insert face` places them.
    static func grooveCenters(_ v: SprueHolderInput, _ layout: LegacyLayout) -> (x: [Double], z: [Double]) {
        let height = v.legacy.pocketDepth + v.jawHeight
        let xs = (0..<v.verticalGrooves).map {
            layout.jawCenterX - v.legacy.faceWidth / 2 + Double($0 + 1) * v.legacy.faceWidth / Double(v.verticalGrooves + 1)
        }
        let zs = (0..<v.horizontalGrooves).map { layout.ledgeTopZ + Double($0 + 1) * height / Double(v.horizontalGrooves + 1) }
        return (xs, zs)
    }

    /// The view of the whole face: the middle of the face at x 160 and the insert top at y 100.
    static func faceView(_ v: SprueHolderInput, _ layout: LegacyLayout) -> View {
        let s = grooveFaceScale
        return View(ox: 160 - layout.jawCenterX * s, oy: 100 + layout.insertTopZ * s, scale: s)
    }

    /// The crop of the whole face: the head 13 mm each side of the middle, down to just below it.
    static func faceCrop(_ layout: LegacyLayout) -> Crop {
        Crop(x: Interval(center: layout.jawCenterX, length: 26), z: Interval(layout.headBottomZ - 0.4, layout.insertTopZ + 1))
    }

    /// The jaw head of half A from the front and the face of its insert with its grooves, cut to the
    /// crop. The pocket is open at the front, so its walls show beside the insert.
    static func faceFront(_ v: SprueHolderInput, _ layout: LegacyLayout, _ view: View, _ crop: Crop) -> [String] {
        let faceX = Interval(center: layout.jawCenterX, length: v.legacy.faceWidth)
        let faceZ = Interval(layout.ledgeTopZ, layout.insertTopZ)
        let purple = OverviewDiagram.purple
        var parts: [String] = []
        parts += [
            cropBox(view, layout.headX(of: .a), Interval(layout.headBottomZ, layout.headTopZ), crop, [
                ("fill", purple), ("fill-opacity", "0.38"), ("stroke", purple), ("stroke-width", "1.2"), ("data-role", "head-a"),
            ]),
            cropBox(view, layout.pocketX, Interval(layout.ledgeTopZ, layout.headTopZ), crop, [("fill", "#FFFFFF"), ("data-role", "pocket")]),
            cropBox(view, faceX, faceZ, crop, [("fill", OverviewDiagram.red), ("stroke", mid), ("stroke-width", "0.8"), ("data-role", "face")]),
        ].compactMap { $0 }
        let centers = grooveCenters(v, layout)
        let dark = [("fill", "#000000"), ("fill-opacity", "0.3")]
        for (index, x) in centers.x.enumerated() {
            parts += [cropBox(view, Interval(center: x, length: v.grooveWidth), faceZ, crop,
                              dark + [("data-role", "groove"), ("data-groove", "v\(index + 1)")])].compactMap { $0 }
        }
        for (index, z) in centers.z.enumerated() {
            parts += [cropBox(view, faceX, Interval(center: z, length: v.grooveWidth), crop,
                              dark + [("data-role", "groove"), ("data-groove", "h\(index + 1)")])].compactMap { $0 }
        }
        return parts
    }

    /// The whole face, with the head faded out at both sides and below.
    static func wholeFace(_ v: SprueHolderInput, _ layout: LegacyLayout, _ view: View) -> [String] {
        let crop = faceCrop(layout)
        var parts = faceFront(v, layout, view, crop)
        let top = view.y(layout.headTopZ) - 2, height = (layout.headTopZ - crop.z.lower) * view.scale + 4
        parts.append(fade(.left, x: view.x(crop.x.lower) - 1, y: top, width: 14, height: height))
        parts.append(fadeRight(x: view.x(crop.x.upper) - 13, y: top, width: 14, height: height))
        parts.append(fade(.down, x: view.x(crop.x.lower) - 2, y: view.y(crop.z.lower) - 12, width: crop.x.length * view.scale + 4, height: 14))
        return parts
    }

    static func faceNote() -> String {
        SVG.text(24, 62, size: textSize, "The face of half A, seen from the clamp gap", fill: mid, [("class", "note")])
    }

    /// The labels at the right of the whole face: a groove (a vertical one, or a horizontal one
    /// with `horizontal`), the face between the grooves, and the jaw head.
    static func faceLabels(_ v: SprueHolderInput, _ layout: LegacyLayout, _ view: View, horizontal: Bool) -> [String] {
        let x = 300.0
        var parts: [String] = []
        let centers = grooveCenters(v, layout)
        let faceRight = layout.jawCenterX + v.legacy.faceWidth / 2
        let height = v.legacy.pocketDepth + v.jawHeight
        func add(_ part: HolderPart, _ target: Point) {
            parts.append(leader(from: Point(x: x - 4, y: target.y), to: target))
            parts.append(label(part, x, target.y + 7))
        }
        // A land of the face away from the grooves: right of the last vertical groove
        let landX = ((centers.x.last.map { $0 + v.grooveWidth / 2 } ?? faceRight - 2) + faceRight) / 2
        let zs = [layout.ledgeTopZ] + centers.z + [layout.insertTopZ]
        let lands = zip(zs, zs.dropFirst()).map { ($0 + $1) / 2 }
        if horizontal, centers.z.count >= 2 {
            // The second horizontal groove from the top, and the face on the land above the top one
            let gz = centers.z[centers.z.count - 2]
            add(.groove, Point(x: view.x(faceRight) - 6, y: view.y(gz)))
            add(.face, Point(x: view.x(landX), y: view.y(lands[lands.count - 1])))
        } else if !horizontal, let gx = centers.x.last {
            add(.groove, Point(x: view.x(gx), y: view.y(layout.insertTopZ - min(3.2, height / 4))))
            add(.face, Point(x: view.x(landX), y: view.y(lands[max(lands.count - 2, 0)])))
        } else if let gz = centers.z.last {
            add(.groove, Point(x: view.x(faceRight) - 6, y: view.y(gz)))
            add(.face, Point(x: view.x(landX), y: view.y(lands[0])))
        } else {
            add(.face, Point(x: view.x(landX), y: view.y(layout.insertTopZ - 4)))
        }
        let headX = min(layout.headX(of: .a).upper, faceCrop(layout).x.upper) - 1.2
        let head = Point(x: view.x(headX), y: view.y((layout.headBottomZ + layout.ledgeTopZ) / 2))
        parts.append(leader(from: Point(x: x - 4, y: head.y), to: head))
        parts.append(label(LegacyPart.jawHead, x, head.y + 7))
        return parts
    }

    // MARK: Vertical and horizontal grooves

    /// The face with the vertical grooves numbered above it, or the horizontal ones at its left.
    static func grooveCount(_ v: SprueHolderInput, _ layout: LegacyLayout, vertical: Bool) -> [String] {
        let view = faceView(v, layout)
        var parts = [faceNote()] + wholeFace(v, layout, view)
        let centers = grooveCenters(v, layout)
        if vertical {
            for (index, x) in centers.x.enumerated() {
                parts.append(SVG.text(view.x(x), view.y(layout.insertTopZ) - 9, size: textSize, String(index + 1), bold: true,
                                      anchor: "middle", fill: ink, [("data-groove-number", "v\(index + 1)")]))
            }
        } else {
            let x = view.x(faceCrop(layout).x.lower) - 10
            for (index, z) in centers.z.enumerated() {
                parts.append(SVG.text(x, view.y(z) + 7, size: textSize, String(index + 1), bold: true,
                                      anchor: "end", fill: ink, [("data-groove-number", "h\(index + 1)")]))
            }
        }
        let count = vertical ? v.verticalGrooves : v.horizontalGrooves
        let kind = vertical ? "vertical" : "horizontal"
        parts.append(SVG.text(276, 236, size: 24, "\(count) \(kind) groove\(count == 1 ? "" : "s")", bold: true, fill: ink, [("class", "count")]))
        parts += faceLabels(v, layout, view, horizontal: !vertical)
        return parts
    }

    // MARK: Groove width

    /// The close-up of the face near its top right corner: the right side of the face at x 350 and
    /// the insert top at y 110.
    static func grooveWidthView(_ v: SprueHolderInput, _ layout: LegacyLayout) -> View {
        let s = grooveWidthScale
        return View(ox: 350 - (layout.jawCenterX + v.legacy.faceWidth / 2) * s, oy: 110 + layout.insertTopZ * s, scale: s)
    }

    /// A close-up of the top right corner of the face, with the width of the last vertical groove
    /// marked above the face. With no vertical grooves it shows the top horizontal groove and marks
    /// its width at the right of the face.
    static func grooveWidth(_ v: SprueHolderInput, _ layout: LegacyLayout) -> [String] {
        let view = grooveWidthView(v, layout)
        let s = grooveWidthScale
        let right = layout.jawCenterX + v.legacy.faceWidth / 2
        let centers = grooveCenters(v, layout)
        // Without vertical grooves the close-up moves down to the top horizontal groove
        let top = centers.x.isEmpty ? min(layout.insertTopZ, (centers.z.last ?? layout.insertTopZ) + 3.5) : layout.insertTopZ
        let shift = (layout.insertTopZ - top) * s
        let shown = View(ox: view.ox, oy: view.oy - shift, scale: s)
        let crop = Crop(x: Interval(right - 6.5, right + 1), z: Interval(top - 7.5, top + 0.8))
        var parts = [faceNote()] + faceFront(v, layout, shown, crop)
        let left = shown.x(crop.x.lower), bottom = shown.y(crop.z.lower)
        parts.append(fade(.left, x: left - 1, y: shown.y(top) - 1, width: 30, height: bottom - shown.y(top) + 2))
        parts.append(fade(.down, x: left - 1, y: bottom - 29, width: shown.x(right) - left + 2, height: 30))
        let text = "\(value(v.grooveWidth)) mm"
        let labelX = shown.x(right) + 30
        if let gx = centers.x.last {
            let x0 = shown.x(gx - v.grooveWidth / 2), x1 = shown.x(gx + v.grooveWidth / 2)
            let edge = shown.y(layout.insertTopZ), y = edge - 18
            parts.append(extensionLine("groove-width", Point(x: x0, y: edge - 3), Point(x: x0, y: y - 8)))
            parts.append(extensionLine("groove-width", Point(x: x1, y: edge - 3), Point(x: x1, y: y - 8)))
            parts += dimensionLine("groove-width", Point(x: x0, y: y), Point(x: x1, y: y))
            parts.append(dimensionText("groove-width", x1 + (x1 - x0 < 30 ? 30 : 12), y + 7, text))
            let grooveY = shown.y(layout.insertTopZ - 1.6)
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
            parts.append(leader(from: Point(x: left - 8, y: grooveY), to: Point(x: shown.x(right - 3), y: grooveY)))
            parts.append(label(.groove, left - 12, grooveY + 7, anchor: "end"))
        } else {
            parts.append(SVG.text(labelX, 160, size: textSize, "No grooves at these settings", fill: mid, [("class", "note")]))
        }
        // The face, on the land right of the last vertical groove and below the top horizontal one
        let landX = ((centers.x.last.map { $0 + v.grooveWidth / 2 } ?? right - 3) + right) / 2
        let landZ = centers.z.last.map { $0 - v.grooveWidth / 2 - 1.2 } ?? top - 4
        let faceY = shown.y(landZ)
        parts.append(leader(from: Point(x: labelX - 4, y: faceY), to: Point(x: shown.x(landX), y: faceY)))
        parts.append(label(.face, labelX, faceY + 7))
        return parts
    }

    // MARK: Groove depth

    /// The view of the section across the face: the face surface at y 230, world X to the right and
    /// world Y up, so the backbone is above the face and the clamp gap below it.
    static func grooveSectionView(_ v: SprueHolderInput, _ layout: LegacyLayout) -> View {
        let s = grooveSectionScale
        let left = layout.jawCenterX + v.legacy.faceWidth / 2 - 7.2
        return View(ox: 170 - left * s, oy: 230 + layout.faceY(of: .a) * s, scale: s)
    }

    /// A section across the insert of half A between two horizontal grooves, seen from above, near
    /// its right edge: the face layer with the vertical grooves cut into it and the backbone behind.
    /// The depth of the last groove is marked at the right of the insert.
    static func grooveDepth(_ v: SprueHolderInput, _ layout: LegacyLayout) -> [String] {
        let s = grooveSectionScale
        let view = grooveSectionView(v, layout)
        let faceY = layout.faceY(of: .a)
        let right = layout.jawCenterX + v.legacy.faceWidth / 2
        let crop = Interval(right - 7.2, right + 0.8)
        let top = faceY + v.faceLayer + 2.2
        let outline = [("stroke", mid), ("stroke-width", "0.8")]
        var parts = [SVG.text(24, 62, size: textSize, "Section across the face from above", fill: mid, [("class", "note")])]
        let insertX = Interval(crop.lower, right)
        parts.append(box(view, insertX, Interval(faceY + v.faceLayer, top), [("fill", OverviewDiagram.gray), ("data-role", "backbone")] + outline))
        parts.append(box(view, insertX, Interval(faceY, faceY + v.faceLayer), [("fill", OverviewDiagram.red), ("data-role", "face")] + outline))
        let grooves = grooveCenters(v, layout).x.filter { $0 + v.grooveWidth / 2 > crop.lower }
        for (index, x) in grooves.enumerated() {
            parts.append(box(view, Interval(center: x, length: v.grooveWidth), Interval(faceY, faceY + v.grooveDepth),
                             [("fill", "#FFFFFF"), ("data-role", "groove"), ("data-groove", String(index + 1))]))
        }
        parts.append(fade(.left, x: view.x(crop.lower) - 1, y: view.y(top) - 2, width: 24, height: (top - faceY) * s + 4))
        parts.append(fade(.up, x: view.x(crop.lower) - 2, y: view.y(top) - 1, width: (right - crop.lower) * s + 4, height: 30))
        guard let gx = grooves.last else {
            parts.append(SVG.text(300, 300, size: textSize, "No vertical grooves at these settings", fill: mid, [("class", "note")]))
            return parts
        }
        // The depth, carried out from the right side of the last groove past the edge of the insert
        let grooveRight = view.x(gx + v.grooveWidth / 2), edge = view.x(right), x = edge + 30
        let surface = view.y(faceY), floor = view.y(faceY + v.grooveDepth)
        parts.append(extensionLine("groove-depth", Point(x: grooveRight + 3, y: surface), Point(x: x + 8, y: surface)))
        parts.append(extensionLine("groove-depth", Point(x: grooveRight + 3, y: floor), Point(x: x + 8, y: floor)))
        parts += dimensionLine("groove-depth", Point(x: x, y: floor), Point(x: x, y: surface))
        parts.append(dimensionText("groove-depth", x + 12, (surface + floor) / 2 + 7, "\(value(v.grooveDepth)) mm"))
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
