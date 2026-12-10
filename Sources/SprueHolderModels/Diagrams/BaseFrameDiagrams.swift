import Foundation

/// The diagrams of the Base frame parameters: the base from above for the overall sizes, the arms
/// and the spines; a close-up of three arms for the two clearances; a section along the pad arm for
/// the base height and the thumbrest height; and a section of the guides test piece for the Z
/// clearance. Everything is drawn at rest, as printed.
extension ParameterDiagrams {
    public static let planScale = 3.4
    public static let gapScale = 20.0
    public static let armSectionScale = 6.5
    public static let padSectionScale = 7.0
    public static let bridgeScale = 18.0

    static func baseFrameDiagram(_ id: String, _ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String]? {
        switch id {
        case "width": return baseWidth(v, layout)
        case "depth": return baseDepth(v, layout)
        case "arms-per-half": return armsPerHalf(v, layout)
        case "spine-thickness": return spineThickness(v, layout)
        case "guide-clearance": return clearance(v, layout, guide: true)
        case "relief-clearance": return clearance(v, layout, guide: false)
        case "height": return baseHeight(v, layout)
        case "thumbrest-height": return thumbrestHeight(v, layout)
        case "z-clearance": return zClearance(v)
        default: return nil
        }
    }

    // MARK: Shared pieces

    /// A white rectangle that is clear at its left side and opaque at its right: the left fade turned
    /// half a turn about its center.
    static func fadeRight(x: Double, y: Double, width w: Double, height h: Double) -> String {
        SVG.rect(x, y, w, h, [
            ("fill", "url(#\(Fade.left.rawValue))"), ("class", "fade"),
            ("transform", "rotate(180 \(SVG.num(x + w / 2)) \(SVG.num(y + h / 2)))"),
        ])
    }

    /// A rectangle over a range of X and a range of Y of a view.
    static func box(_ view: View, _ xs: Interval, _ ys: Interval, _ attributes: [(String, String)]) -> String {
        SVG.rect(view.x(xs.lower), view.y(ys.upper), xs.length * view.scale, ys.length * view.scale, attributes)
    }

    /// The base from above at rest: spines, arms, springs, pads and jaw heads with their empty
    /// pockets, with world (0, 0) at the view's origin.
    static func plan(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ view: View) -> [String] {
        var parts: [String] = []
        for half in Half.allCases {
            let fill = OverviewDiagram.color(of: half), name = OverviewDiagram.name(of: half)
            parts.append(box(view, Interval(0, v.width), layout.spineY(of: half),
                             [("fill", fill), ("data-role", "spine"), ("data-half", name)]))
            for k in layout.slotIndices(of: half) {
                parts.append(box(view, layout.slots[k], layout.armY(of: half),
                                 [("fill", fill), ("data-role", "arm"), ("data-half", name), ("data-slot", String(k))]))
            }
        }
        let points = springOf(v, layout).centerline(arcSteps: 10)
        for half in Half.allCases {
            for k in layout.slotIndices(of: half) {
                let d = points.enumerated().map { index, p in
                    "\(index == 0 ? "M" : "L") \(SVG.num(view.x(layout.slots[k].center + p.x))) \(SVG.num(view.y(layout.springY(of: half).lower + p.y)))"
                }.joined(separator: " ")
                parts.append(SVG.element("path", [
                    ("d", d), ("fill", "none"), ("stroke", OverviewDiagram.color(of: half)),
                    ("stroke-width", SVG.num(v.beamThickness * view.scale)), ("stroke-linejoin", "round"),
                    ("data-role", "spring"), ("data-half", OverviewDiagram.name(of: half)),
                ]))
            }
        }
        for half in Half.allCases {
            parts.append(box(view, layout.padX(of: half), layout.padY(of: half),
                             [("fill", OverviewDiagram.color(of: half)), ("stroke", ink), ("stroke-width", "1.2"), ("data-role", "pad")]))
            parts.append(box(view, layout.padX(of: half), layout.padY(of: half), [("fill", "#000000"), ("fill-opacity", "0.22")]))
        }
        let purple = OverviewDiagram.purple
        for half in Half.allCases {
            parts.append(box(view, layout.headX(of: half), layout.headY(of: half),
                             [("fill", purple), ("fill-opacity", "0.38"), ("stroke", purple), ("stroke-width", "1.2"), ("data-role", "head")]))
            parts.append(box(view, layout.pocketX, layout.pocketY(of: half), [("fill", "#FFFFFF"), ("fill-opacity", "0.9")]))
        }
        return parts
    }

    /// The view of the plan with its left edge at `left` and its top edge at `top`.
    static func planView(_ v: SprueHolderInput, left: Double, top: Double) -> View {
        View(ox: left, oy: top + v.depth * planScale, scale: planScale)
    }

    // MARK: Width

    /// The base from above with its width marked above it.
    static func baseWidth(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = planView(v, left: 280 - v.width * planScale / 2, top: 92)
        var parts = plan(v, layout, view)
        let left = view.x(0), right = view.x(v.width), top = view.y(v.depth), y = top - 18
        parts.append(extensionLine("width", Point(x: left, y: top - 3), Point(x: left, y: y - 8)))
        parts.append(extensionLine("width", Point(x: right, y: top - 3), Point(x: right, y: y - 8)))
        parts += dimensionLine("width", Point(x: left, y: y), Point(x: right, y: y))
        parts.append(dimensionText("width", (left + right) / 2, y - 10, "Width = \(value(v.width)) mm", anchor: "middle"))
        for half in Half.allCases {
            let spine = view.y(layout.spineY(of: half).center)
            parts.append(leader(from: Point(x: left - 10, y: spine), to: Point(x: left + 8, y: spine)))
            parts.append(label(half == .a ? .halfA : .halfB, left - 14, spine + 7, anchor: "end"))
        }
        let armY = view.y(layout.armY(of: .b).lower + layout.armLength * 0.6)
        parts.append(leader(from: Point(x: right + 10, y: armY), to: Point(x: right - 8, y: armY)))
        parts.append(label(.arm, right + 14, armY + 7))
        return parts
    }

    // MARK: Depth

    /// The base from above with its depth marked at the right.
    static func baseDepth(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = planView(v, left: 110, top: 80)
        var parts = plan(v, layout, view)
        let right = view.x(v.width), top = view.y(v.depth), bottom = view.y(0), x = right + 30
        parts.append(extensionLine("depth", Point(x: right + 3, y: top), Point(x: x + 8, y: top)))
        parts.append(extensionLine("depth", Point(x: right + 3, y: bottom), Point(x: x + 8, y: bottom)))
        parts += dimensionLine("depth", Point(x: x, y: bottom), Point(x: x, y: top))
        parts.append(dimensionText("depth", x + 12, (top + bottom) / 2 + 7, "Depth = \(value(v.depth)) mm"))
        // The spine of half A, from below
        let spineX = view.x(layout.slots[0].center)
        parts.append(leader(from: Point(x: spineX, y: bottom + 12), to: Point(x: spineX, y: view.y(layout.spineY(of: .a).center))))
        parts.append(label(.spine, spineX, bottom + 32, anchor: "middle"))
        return parts
    }

    // MARK: Arms per half

    /// The base from above with the arms of half A numbered below and those of half B above.
    static func armsPerHalf(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = planView(v, left: 40, top: 92)
        var parts = plan(v, layout, view)
        let top = view.y(v.depth), bottom = view.y(0), right = view.x(v.width)
        for half in Half.allCases {
            for (index, k) in layout.slotIndices(of: half).enumerated() {
                let y = half == .a ? bottom + 24 : top - 8
                parts.append(SVG.text(view.x(layout.slots[k].center), y, size: textSize, String(index + 1), bold: true,
                                      anchor: "middle", fill: ink,
                                      [("data-arm-number", "\(OverviewDiagram.name(of: half))\(index + 1)")]))
            }
        }
        parts.append(SVG.text(right + 22, 160, size: 24, "\(v.armsPerHalf) arms per half", bold: true, fill: ink, [("class", "count")]))
        for half in Half.allCases {
            let spine = view.y(layout.spineY(of: half).center)
            parts.append(leader(from: Point(x: right + 18, y: spine), to: Point(x: right - 8, y: spine)))
            parts.append(label(half == .a ? .halfA : .halfB, right + 22, spine + 7))
        }
        return parts
    }

    // MARK: Spine thickness

    /// The base from above with the spine of half A marked at the left.
    static func spineThickness(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = planView(v, left: 175, top: 80)
        var parts = plan(v, layout, view)
        let left = view.x(0), right = view.x(v.width)
        let spine = layout.spineY(of: .a)
        let outer = view.y(spine.lower), inner = view.y(spine.upper), x = left - 26
        parts.append(extensionLine("spine", Point(x: left - 3, y: outer), Point(x: x - 8, y: outer)))
        parts.append(extensionLine("spine", Point(x: left - 3, y: inner), Point(x: x - 8, y: inner)))
        parts += dimensionLine("spine", Point(x: x, y: outer), Point(x: x, y: inner))
        parts.append(dimensionText("spine", x - 12, (outer + inner) / 2 + 7, "\(value(v.spineThickness)) mm", anchor: "end"))
        let middle = (outer + inner) / 2
        parts.append(leader(from: Point(x: right + 10, y: middle), to: Point(x: right - 8, y: middle)))
        parts.append(label(.spine, right + 14, middle + 7))
        let armY = view.y(layout.armY(of: .b).lower + layout.armLength * 0.6)
        parts.append(leader(from: Point(x: right + 10, y: armY), to: Point(x: right - 8, y: armY)))
        parts.append(label(.arm, right + 14, armY + 7))
        return parts
    }

    // MARK: Guide and relief clearance

    /// A close-up from above of an arm of half A and the arms of half B on each side of it: the
    /// guide gap at its left and the relief gap at its right. One of the two gaps is marked.
    static func clearance(_ v: SprueHolderInput, _ layout: SprueHolderLayout, guide: Bool) -> [String] {
        // Slot 2 is an arm of half A with a guide gap at its left and a relief gap at its right
        let k = 2
        let s = gapScale
        let view = View(ox: 280 - layout.slots[k].center * s, oy: 0, scale: s)
        let top = 112.0, bottom = 290.0
        var parts: [String] = []
        for slot in (k - 1)...(k + 1) {
            let half: Half = slot % 2 == 0 ? .a : .b
            let xs = layout.slots[slot]
            parts.append(SVG.rect(view.x(xs.lower), top, xs.length * s, bottom - top, [
                ("fill", OverviewDiagram.color(of: half)), ("data-role", "arm"), ("data-slot", String(slot)),
            ]))
        }
        let guideGap = Interval(layout.slots[k - 1].upper, layout.slots[k].lower)
        let reliefGap = Interval(layout.slots[k].upper, layout.slots[k + 1].lower)
        for (role, gap) in [("guide-gap", guideGap), ("relief-gap", reliefGap)] {
            parts.append(SVG.rect(view.x(gap.lower), top, gap.length * s, bottom - top, [("fill", "#E6E8EC"), ("data-role", role)]))
        }
        parts.append(fade(.up, x: -1, y: top - 1, width: width + 2, height: 34))
        parts.append(fade(.down, x: -1, y: bottom - 34, width: width + 2, height: 35))
        parts.append(fade(.left, x: -1, y: top - 2, width: 70, height: bottom - top + 4))
        parts.append(fadeRight(x: width - 69, y: top - 2, width: 70, height: bottom - top + 4))
        // The gap labels above, and the marked gap's dimension below its label
        let labelY = 66.0, rowY = 100.0
        for (part, gap, marked) in [(HolderPart.guideGap, guideGap, guide), (HolderPart.reliefGap, reliefGap, !guide)] {
            let x0 = view.x(gap.lower), x1 = view.x(gap.upper), center = (x0 + x1) / 2
            parts.append(label(part, center, labelY, anchor: "middle"))
            if marked {
                let id = guide ? "guide" : "relief"
                parts.append(extensionLine(id, Point(x: x0, y: top - 2), Point(x: x0, y: rowY - 8)))
                parts.append(extensionLine(id, Point(x: x1, y: top - 2), Point(x: x1, y: rowY - 8)))
                parts += dimensionLine(id, Point(x: x0, y: rowY), Point(x: x1, y: rowY))
                let text = "\(value(guide ? v.guideClearance : v.reliefClearance)) mm"
                parts.append(guide
                    ? dimensionText(id, x0 - 28, rowY + 7, text, anchor: "end")
                    : dimensionText(id, x1 + 28, rowY + 7, text))
            } else {
                parts.append(leader(from: Point(x: center, y: labelY + 6), to: Point(x: center, y: top + 44)))
            }
        }
        // The halves, below the arms
        for slot in (k - 1)...(k + 1) {
            let half: Half = slot % 2 == 0 ? .a : .b
            let xs = layout.slots[slot]
            let x = min(max(view.x(xs.center), 82), width - 82)
            parts.append(leader(from: Point(x: x, y: bottom + 4), to: Point(x: x, y: bottom - 30)))
            parts.append(label(half == .a ? .halfA : .halfB, x, bottom + 24, anchor: "middle"))
        }
        return parts
    }

    // MARK: The section along the pad arm

    /// The section along Y through the central arm of half A, the arm under its pad, at rest and with
    /// the pockets empty: the arm with its pad and its spring, the jaw head of half B bridging over
    /// the arm, and the jaw head of half A standing on it. World Y runs to the right from the view's
    /// origin and Z up. The drawing ends at `end` along Y, faded out unless it reaches the far spine.
    static func armSection(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ view: View, end: Double) -> [String] {
        let purple = OverviewDiagram.purple, blue = OverviewDiagram.blue
        var parts: [String] = []
        parts.append(SVG.line(view.x(0) - 16, view.y(0), view.x(end) + 16, view.y(0), [("stroke", OverviewDiagram.light), ("stroke-width", "1")]))
        // The arm with its spine, then the cut runs of its spring, then the far spine
        let arm = layout.armY(of: .a)
        parts.append(box(view, Interval(0, min(arm.upper, end)), Interval(0, v.height), [("fill", blue), ("data-role", "arm")]))
        let spring = springOf(v, layout)
        let localX = sectionX(v, layout) - layout.slots[layout.padSlot(of: .a)].center
        for i in 0..<spring.folds {
            let run = spring.runCenterline(i)
            guard localX >= min(run.x0, run.x1), localX <= max(run.x0, run.x1) else { continue }
            let ys = Interval(arm.upper + spring.runY(i).lower, arm.upper + spring.runY(i).upper)
            guard ys.lower < end else { continue }
            parts.append(box(view, Interval(ys.lower, min(ys.upper, end)), Interval(0, v.height),
                             [("fill", blue), ("data-role", "run"), ("data-run", String(i + 1))]))
        }
        let farSpine = layout.spineY(of: .b)
        if end >= farSpine.upper {
            parts.append(box(view, farSpine, Interval(0, v.height), [("fill", OverviewDiagram.orange), ("data-role", "spine-b")]))
        }
        // The pad on the arm
        parts.append(box(view, layout.padY(of: .a), Interval(0, layout.raisedTopZ),
                         [("fill", blue), ("stroke", ink), ("stroke-width", "1.2"), ("data-role", "pad")]))
        parts.append(box(view, layout.padY(of: .a), Interval(0, layout.raisedTopZ), [("fill", "#000000"), ("fill-opacity", "0.22")]))
        // The heads: half A's stands on this arm on its leg, half B's bridges over it
        if let leg = arm.intersection(layout.headY(of: .a)) {
            parts.append(box(view, leg, Interval(v.height, layout.headBottomZ),
                             [("fill", purple), ("fill-opacity", "0.55"), ("data-role", "leg")]))
        }
        for half in Half.allCases {
            parts.append(headSection(layout, view, half: half, shift: 0))
        }
        if end < farSpine.upper {
            parts.append(fadeRight(x: view.x(end) - 20, y: view.y(v.height) - 2, width: 22, height: v.height * view.scale + 4))
        }
        return parts
    }

    /// The X of the sections along Y: on the central arm of half A, inside the pocket and clear of
    /// the plug and its slot, halfway between the plug's reach and the edge of the face.
    static func sectionX(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> Double {
        layout.jawCenterX - (BaseDesign(layout: layout).plugReach.x + v.faceWidth / 2) / 2
    }

    /// The bracket of a jaw head in the section along Y, moved by `shift` along Y: the ledge over the
    /// whole head and the back wall behind the pocket, which is open at the top and the front.
    static func headSection(_ layout: SprueHolderLayout, _ view: View, half: Half, shift: Double) -> String {
        let head = layout.headY(of: half), back = layout.backY(of: half)
        let bottom = layout.headBottomZ, ledge = layout.ledgeTopZ, top = layout.headTopZ
        let points: [(Double, Double)] = half == .a
            ? [(head.lower, bottom), (head.upper, bottom), (head.upper, top), (back, top), (back, ledge), (head.lower, ledge)]
            : [(head.lower, bottom), (head.upper, bottom), (head.upper, ledge), (back, ledge), (back, top), (head.lower, top)]
        let purple = OverviewDiagram.purple
        return SVG.polygon(points.map { (view.x($0.0 + shift), view.y($0.1)) }, [
            ("fill", purple), ("fill-opacity", "0.38"), ("stroke", purple), ("stroke-width", "1.4"),
            ("data-role", "head-\(OverviewDiagram.name(of: half))"),
        ])
    }

    // MARK: Height

    /// The whole section along the pad arm, with the base height marked at the far spine.
    static func baseHeight(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = armSectionScale
        let view = View(ox: 60, oy: 290, scale: s)
        var parts: [String] = [SVG.text(24, 62, size: textSize, "Section along the pad arm of half A", fill: mid, [("class", "note")])]
        parts += armSection(v, layout, view, end: v.depth)
        let right = view.x(v.depth), x = right + 26
        let bottom = view.y(0), top = view.y(v.height)
        parts.append(extensionLine("height", Point(x: right + 3, y: bottom), Point(x: x + 8, y: bottom)))
        parts.append(extensionLine("height", Point(x: right + 3, y: top), Point(x: x + 8, y: top)))
        parts += dimensionLine("height", Point(x: x, y: bottom), Point(x: x, y: top))
        parts.append(dimensionText("height", x + 12, (top + bottom) / 2 + 7, "H = \(value(v.height)) mm"))
        // Labels below the bed
        let labelY = bottom + 26
        let armX = view.x((layout.padFront + layout.headY(of: .b).lower) / 2)
        parts.append(leader(from: Point(x: armX, y: bottom + 8), to: Point(x: armX, y: view.y(v.height / 2))))
        parts.append(label(.arm, armX, labelY, anchor: "middle"))
        let spring = springOf(v, layout)
        let middle = spring.folds / 2
        let runX = view.x(layout.armY(of: .a).upper + spring.runCenterY(middle))
        parts.append(leader(from: Point(x: runX, y: bottom + 8), to: Point(x: runX, y: view.y(v.height / 2))))
        parts.append(label(.spring, runX, labelY, anchor: "middle"))
        let padX = view.x(layout.padY(of: .a).center)
        parts.append(leader(from: Point(x: padX, y: view.y(layout.raisedTopZ) - 20), to: Point(x: padX, y: view.y(layout.raisedTopZ) + 6)))
        parts.append(label(.pad, padX, view.y(layout.raisedTopZ) - 26, anchor: "middle"))
        return parts
    }

    // MARK: Thumbrest height

    /// The section along the pad arm up to the arm tip, with the pad height marked at its outer end,
    /// from the arm top plus the Z clearance.
    static func thumbrestHeight(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = padSectionScale
        let view = View(ox: 150, oy: 290, scale: s)
        var parts: [String] = [SVG.text(24, 62, size: textSize, "Section along the pad arm of half A", fill: mid, [("class", "note")])]
        parts += armSection(v, layout, view, end: layout.armY(of: .a).upper + 6)
        let left = view.x(0), x = left - 26
        let base = view.y(layout.raisedBottomZ), top = view.y(layout.raisedTopZ)
        // The line the height is counted from: the arm top plus the Z clearance, across the pad
        parts.append(SVG.line(x - 8, base, view.x(layout.padFront), base, [
            ("stroke", mid), ("stroke-width", "1.1"), ("stroke-dasharray", "5 3"), ("data-extension", "thumbrest"),
        ]))
        parts.append(extensionLine("thumbrest", Point(x: left - 3, y: top), Point(x: x - 8, y: top)))
        parts += dimensionLine("thumbrest", Point(x: x, y: base), Point(x: x, y: top))
        parts.append(dimensionText("thumbrest", x - 12, (top + base) / 2 + 7, "\(value(v.thumbrestHeight)) mm", anchor: "end"))
        let padX = view.x(layout.padY(of: .a).center)
        parts.append(leader(from: Point(x: padX, y: top - 20), to: Point(x: padX, y: top + 6)))
        parts.append(label(.pad, padX, top - 26, anchor: "middle"))
        // The jaw head of half B, on its back wall
        let wallX = view.x((layout.headY(of: .b).lower + layout.backY(of: .b)) / 2)
        parts.append(leader(from: Point(x: wallX, y: view.y(layout.headTopZ) - 20), to: Point(x: wallX, y: view.y(layout.headTopZ) + 6)))
        parts.append(label(.jawHead, wallX, view.y(layout.headTopZ) - 26, anchor: "middle"))
        return parts
    }

    // MARK: Z clearance

    /// The guides test piece in a section across the arms through the bridge of half A: the bridge
    /// rests on two arms of its half and passes over the arm of half B between them.
    static func zClearance(_ v: SprueHolderInput) -> [String] {
        let pieces = TestPieceDesign(v)
        let gi = pieces.guideInput
        let layout = SprueHolderLayout(gi)
        let s = bridgeScale
        let zFrom = v.height - 3
        let view = View(ox: 44, oy: 280 + zFrom * s, scale: s)
        let first = layout.slots[0], span = layout.slots[1], second = layout.slots[2]
        let bridge = Interval(first.center, second.center)
        let bottom = v.height + v.zClearance, top = SprueHolderLayout(gi).raisedTopZ
        let blue = OverviewDiagram.blue
        var parts: [String] = [SVG.text(24, 62, size: textSize, "Guides test piece, section across the arms", fill: mid, [("class", "note")])]
        for k in 0..<layout.slotCount {
            let half: Half = k % 2 == 0 ? .a : .b
            parts.append(box(view, layout.slots[k], Interval(zFrom, v.height),
                             [("fill", OverviewDiagram.color(of: half)), ("data-role", "arm"), ("data-slot", String(k))]))
        }
        parts.append(box(view, bridge, Interval(bottom, top), [("fill", blue), ("data-role", "bridge")]))
        parts.append(box(view, Interval(first.center, first.upper), Interval(v.height, top), [("fill", blue), ("data-role", "bridge-leg")]))
        parts.append(box(view, Interval(second.lower, second.center), Interval(v.height, top), [("fill", blue), ("data-role", "bridge-leg")]))
        parts.append(fade(.down, x: -1, y: view.y(zFrom) - 30, width: width + 2, height: 31))
        parts.append(fadeRight(x: width - 50, y: view.y(v.height) - 2, width: 51, height: 3 * s + 4))
        // The clearance, at the middle of the arm under the bridge; its value sits above the bridge
        let x = view.x(span.center)
        let armTop = view.y(v.height), underside = view.y(bottom)
        parts += dimensionLine("z-clearance", Point(x: x, y: armTop), Point(x: x, y: underside))
        let textY = view.y(top) - 14
        parts.append(SVG.line(x, underside - 9, x, textY + 6, [("stroke", ink), ("stroke-width", "1.2")]))
        parts.append(dimensionText("z-clearance", x, textY, "\(value(v.zClearance)) mm", anchor: "middle"))
        let armX = view.x(span.lower + span.length * 0.2)
        parts.append(leader(from: Point(x: armX, y: view.y(zFrom) + 4), to: Point(x: armX, y: armTop + 16)))
        parts.append(label(.arm, armX, view.y(zFrom) + 24, anchor: "middle"))
        // The bridge belongs to half A, like the arms its legs stand on
        let legX = view.x((second.lower + second.center) / 2)
        let labelY = view.y(top) - 14
        parts.append(leader(from: Point(x: legX + 30, y: labelY - 6), to: Point(x: legX, y: view.y(top) + 14)))
        parts.append(label(.halfA, legX + 34, labelY))
        return parts
    }
}
