import Foundation

/// The diagrams of the Rear skin parameters, each a section along Y through the pad of half A at a
/// working arm, as printed: the whole pad with its skin keys numbered along the rear curve, a
/// close-up of the skin between two keys with its thickness marked square to the curve, and a
/// close-up of one key with its depth marked along the key. They draw `RearProfile` through the
/// shared section along a working arm (`ySection`).
extension ParameterDiagrams {
    public static let skinScale = 28.0
    public static let keyDepthScale = 40.0

    static func skinDiagram(_ id: String, _ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String]? {
        switch id {
        case "skin-thickness": return skinThickness(v, layout)
        case "skin-keys": return skinKeys(v, layout)
        case "key-depth": return keyDepth(v, layout)
        default: return nil
        }
    }

    static func padNote() -> String {
        SVG.text(24, 62, size: textSize, "Section through the pad of half A, as printed", fill: mid, [("class", "note")])
    }

    /// A unit vector in sheet space for a world direction in the YZ plane (world Y to the right,
    /// world Z up).
    static func sheetDirection(_ y: Double, _ z: Double) -> (x: Double, y: Double) {
        let n = max((y * y + z * z).squareRoot(), 1e-12)
        return (y / n, -z / n)
    }

    /// Labels in a column at `x`, each with a leader to its target, spread so they do not overlap
    /// and kept in the order of their targets, so the leaders do not cross.
    static func labelColumn(_ items: [(part: HolderPart, target: Point)], x: Double, lower: Double, upper: Double) -> [String] {
        let sorted = items.sorted { $0.target.y < $1.target.y }
        let ys = OverviewDiagram.spread(sorted.map(\.target.y), spacing: 30, lower: lower, upper: upper)
        var parts: [String] = []
        for (item, y) in zip(sorted, ys) {
            parts.append(leader(from: Point(x: x - 4, y: y), to: item.target))
            parts.append(label(item.part, x, y + 7))
        }
        return parts
    }

    // MARK: Skin keys

    /// The scale of the whole pad: at most 14 px per mm, smaller for a tall or long pad.
    static func keysScale(_ layout: SprueHolderLayout) -> Double {
        min(14, 212 / (layout.crestZ + 1.4), 270 / (layout.padFront(of: .a) + 3.5))
    }

    /// The whole pad of half A in section, with each skin key numbered outside the rear curve and
    /// the count at the right.
    static func skinKeys(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = keysScale(layout)
        let front = layout.padFront(of: .a), crest = layout.crestZ
        let crop = Crop(x: Interval(-1, front + 2.5), z: Interval(-0.6, crest + 0.8))
        let view = View(ox: 54 - crop.x.lower * s, oy: 300 + crop.z.lower * s, scale: s)
        var parts = [padNote()] + ySection(v, layout, view, crop, .empty)
        parts.append(fadeRight(x: view.x(crop.x.upper) - 24, y: view.y(v.height) - 1, width: 26, height: v.height * s + 2))
        let profile = RearProfile(layout)
        for (index, tooth) in profile.teeth.enumerated() {
            // The neck middle on the inner edge of the skin, and the outward normal there
            let neck = ProfilePoint(y: (tooth[0].y + tooth[3].y) / 2, z: (tooth[0].z + tooth[3].z) / 2)
            let inner = ProfilePoint(y: (tooth[1].y + tooth[2].y) / 2, z: (tooth[1].z + tooth[2].z) / 2)
            let out = sheetDirection(neck.y - inner.y, neck.z - inner.z)
            let surface = Point(x: view.x(neck.y), y: view.y(neck.z))
            let reach = v.skinThickness * s + 15
            parts.append(SVG.text(surface.x + out.x * reach, surface.y + out.y * reach + 7, size: textSize, String(index + 1),
                                  bold: true, anchor: "middle", fill: ink, [("data-key-number", String(index + 1))]))
        }
        let right = view.x(crop.x.upper) + 22
        parts.append(SVG.text(right, 300, size: 24, "\(profile.skinKeys) skin keys", bold: true, fill: ink, [("class", "count")]))
        // Labels at the right: the skin near the crest, the first key, the core
        let first = profile.teeth[0]
        let skinTarget = Point(x: view.x(front - 0.8), y: view.y(crest - v.skinThickness / 2))
        let keyTarget = Point(x: view.x((first[1].y + first[2].y) / 2), y: view.y((first[1].z + first[2].z) / 2))
        let padTarget = Point(x: view.x(front - 2), y: view.y(min(v.height, crest - v.skinThickness - 2)))
        parts += labelColumn([(.rearSkin, skinTarget), (.skinKey, keyTarget), (.pad, padTarget)],
                             x: right, lower: view.y(crest) + 4, upper: 262)
        return parts
    }

    // MARK: Skin thickness

    /// The point of the rear curve where the skin thickness is marked, between the second and the
    /// third key (or after the second key when there are two), with the point of the offset curve
    /// square below it.
    static func skinMark(_ layout: SprueHolderLayout) -> (curve: ProfilePoint, offset: ProfilePoint) {
        let profile = RearProfile(layout)
        let samples = 400
        let curve = profile.curve(samples: samples), offset = profile.offsetCurve(samples: samples)
        let goal = profile.arcLength / Double(profile.skinKeys + 1) * 2.5
        var length = 0.0, index = 0
        for i in 1...samples {
            let a = curve[i - 1], b = curve[i]
            length += ((b.y - a.y) * (b.y - a.y) + (b.z - a.z) * (b.z - a.z)).squareRoot()
            index = i
            if length >= goal { break }
        }
        return (curve[index], offset[index])
    }

    /// A close-up of the skin between two keys, with its thickness marked from the core surface to
    /// the rear curve, square to the curve.
    static func skinThickness(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = skinScale
        let mark = skinMark(layout)
        let middle = ProfilePoint(y: (mark.curve.y + mark.offset.y) / 2, z: (mark.curve.z + mark.offset.z) / 2)
        let crop = Crop(x: Interval(middle.y - 4.5, middle.y + 4.5), z: Interval(middle.z - 4, middle.z + 4))
        let view = View(ox: 40 - crop.x.lower * s, oy: 86 + crop.z.upper * s, scale: s)
        var parts = [padNote()] + ySection(v, layout, view, crop, .empty) + cropFades(view, crop)
        let inner = Point(x: view.x(mark.offset.y), y: view.y(mark.offset.z))
        let outer = Point(x: view.x(mark.curve.y), y: view.y(mark.curve.z))
        parts += dimensionLine("skin", inner, outer)
        // The value outside the skin, along the normal
        let out = sheetDirection(mark.curve.y - mark.offset.y, mark.curve.z - mark.offset.z)
        let end = Point(x: outer.x + out.x * 34, y: outer.y + out.y * 34)
        parts.append(SVG.line(outer.x + out.x * 10, outer.y + out.y * 10, end.x, end.y, [("stroke", ink), ("stroke-width", "1.2")]))
        parts.append(dimensionText("skin", end.x - 4, end.y - 4, "\(value(v.skinThickness)) mm", anchor: "end"))
        // Labels at the right: the skin a little toward the crest, the core below the mark
        let profile = RearProfile(layout)
        let curve = profile.curve(samples: 400), offset = profile.offsetCurve(samples: 400)
        // The middle of the skin along the curve, and along a flat crest, which has no samples
        // between its two ends
        let flat = profile.hasFlatCrest && profile.padFront > middle.y + 2.6
            ? [ProfilePoint(y: max(profile.curveFront, middle.y + 2.6), z: profile.crestZ - v.skinThickness / 2)] : []
        let skinPoint = (zip(curve, offset).map { ProfilePoint(y: ($0.y + $1.y) / 2, z: ($0.z + $1.z) / 2) } + flat)
            .filter { $0.y > middle.y + 1.5 && $0.y < crop.x.upper - 1 && $0.z < crop.z.upper - 0.8 }
            .min { abs($0.y - middle.y - 2.6) < abs($1.y - middle.y - 2.6) }
        let right = view.x(crop.x.upper) + 22
        var items: [(part: HolderPart, target: Point)] = []
        if let p = skinPoint { items.append((.rearSkin, Point(x: view.x(p.y), y: view.y(p.z)))) }
        items.append((.pad, Point(x: view.x(middle.y + 2.2), y: view.y(crop.z.lower + 1.4))))
        parts += labelColumn(items, x: right, lower: view.y(crop.z.upper) + 10, upper: view.y(crop.z.lower) - 6)
        return parts
    }

    // MARK: Key depth

    /// The key the depth close-up shows: the middle one.
    static func keyDepthTooth(_ v: SprueHolderInput) -> Int { (v.skinKeys - 1) / 2 }

    /// A close-up of the middle key, with its depth marked beside it along the key, from the inner
    /// edge of the skin to the inner end of the key.
    static func keyDepth(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = keyDepthScale
        let tooth = RearProfile(layout).teeth[keyDepthTooth(v)]
        let neck = ProfilePoint(y: (tooth[0].y + tooth[3].y) / 2, z: (tooth[0].z + tooth[3].z) / 2)
        let inner = ProfilePoint(y: (tooth[1].y + tooth[2].y) / 2, z: (tooth[1].z + tooth[2].z) / 2)
        let k = v.keyDepth
        // Unit vectors: along the key (inward) and along the curve toward the crest
        let inward = ProfilePoint(y: (inner.y - neck.y) / k, z: (inner.z - neck.z) / k)
        let length = ((tooth[0].y - tooth[3].y) * (tooth[0].y - tooth[3].y) + (tooth[0].z - tooth[3].z) * (tooth[0].z - tooth[3].z)).squareRoot()
        let crestward = ProfilePoint(y: (tooth[0].y - tooth[3].y) / length, z: (tooth[0].z - tooth[3].z) / length)
        let center = ProfilePoint(y: (neck.y + inner.y) / 2, z: (neck.z + inner.z) / 2)
        let crop = Crop(x: Interval(center.y - 3.2, center.y + 3.2), z: Interval(center.z - 2.8, center.z + 2.8))
        let view = View(ox: 40 - crop.x.lower * s, oy: 86 + crop.z.upper * s, scale: s)
        var parts = [padNote()] + ySection(v, layout, view, crop, .empty) + cropFades(view, crop)
        func sheet(_ p: ProfilePoint) -> Point { Point(x: view.x(p.y), y: view.y(p.z)) }
        func moved(_ p: ProfilePoint, _ d: ProfilePoint, _ by: Double) -> ProfilePoint { ProfilePoint(y: p.y + d.y * by, z: p.z + d.z * by) }
        // The dimension on the crest side of the key, carried out from the key's corners
        let side = RearProfile.innerFactor * k / 2 + 0.45
        let a = moved(neck, crestward, side), b = moved(inner, crestward, side)
        parts.append(extensionLine("key-depth", sheet(moved(tooth[0], crestward, 0.08)), sheet(moved(a, crestward, 0.2))))
        parts.append(extensionLine("key-depth", sheet(moved(tooth[1], crestward, 0.08)), sheet(moved(b, crestward, 0.2))))
        parts += dimensionLine("key-depth", sheet(a), sheet(b))
        // The value at the right, carried out from the middle of the dimension
        let right = view.x(crop.x.upper) + 22
        let middle = sheet(ProfilePoint(y: (a.y + b.y) / 2, z: (a.z + b.z) / 2))
        parts.append(SVG.line(middle.x + 6, middle.y, right - 6, middle.y, [("stroke", ink), ("stroke-width", "1.2")]))
        parts.append(dimensionText("key-depth", right, middle.y + 7, "\(value(k)) mm"))
        // Labels at the right: the skin on the crest side of the key above the value, the key and
        // the core below it
        let skinPoint = sheet(moved(moved(neck, inward, -min(v.skinThickness / 2, 0.5)), crestward, 0.7 * k + 0.5))
        let skin = Point(x: min(max(skinPoint.x, view.x(crop.x.lower) + 8), view.x(crop.x.upper) - 8),
                         y: min(max(skinPoint.y, view.y(crop.z.upper) + 8), view.y(crop.z.lower) - 8))
        let key = sheet(moved(neck, inward, k * 0.75))
        let core = sheet(moved(moved(inner, inward, 0.7), crestward, -1.4))
        let top = view.y(crop.z.upper) + 10, bottom = view.y(crop.z.lower) - 6
        parts += labelColumn([(.rearSkin, skin)], x: right, lower: top, upper: middle.y - 34)
        parts += labelColumn([(.skinKey, key), (.pad, core)], x: right, lower: middle.y + 34, upper: bottom)
        return parts
    }
}
