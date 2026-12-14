import Foundation

/// The diagrams of the Base frame parameters: the base from above for the overall sizes, the arms
/// and the spines, and side by side at every spring section count; a close-up of three arms for the two clearances; a section across the arms for
/// the base height and the Z clearance; a section along a working arm of half A through its pad
/// for the thumbrest height; and close-ups from above of the right edge of the base for the end arm
/// width and the rear radius. Everything is drawn from `SprueHolderLayout` and `RearProfile`, as
/// printed unless a diagram says otherwise.
extension ParameterDiagrams {
    public static let planScale = 3.0
    public static let gapScale = 20.0
    public static let heightScale = 9.0
    public static let padSectionScale = 7.0
    public static let barScale = 18.0
    public static let endArmScale = 12.0

    static func baseFrameDiagram(_ id: String, _ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String]? {
        switch id {
        case "width": return baseWidth(v, layout)
        case "depth": return baseDepth(v, layout)
        case "arms-per-half": return armsPerHalf(v, layout)
        case "spring-sections": return springSections(v)
        case "spine-thickness": return spineThickness(v, layout)
        case "guide-clearance": return clearance(v, layout, guide: true)
        case "relief-clearance": return clearance(v, layout, guide: false)
        case "height": return baseHeight(v, layout)
        case "thumbrest-height": return thumbrestHeight(v, layout)
        case "z-clearance": return zClearance(v, layout)
        case "end-arm-width": return endArmWidth(v, layout)
        case "rear-radius": return rearRadius(v, layout)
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

    /// A polygon of world points in a view.
    static func polygon(_ view: View, _ points: [(Double, Double)], _ attributes: [(String, String)]) -> String {
        SVG.polygon(points.map { (view.x($0.0), view.y($0.1)) }, attributes)
    }

    /// The rounded corners of a spine in plan: the rear corners, at the outer edge of the base.
    static func rearCorners(_ half: Half) -> [Bool] { OverviewDiagram.rearCorners(of: half) }

    /// A part of `half` in plan as a polygon, cut by the rounded rear corners as `BaseDesign` cuts it.
    static func planOutline(_ points: [(Double, Double)], _ layout: SprueHolderLayout, _ half: Half, steps: Int = 8) -> [(Double, Double)] {
        OverviewDiagram.cutByRearCorners(points, layout, half, steps: steps)
    }

    /// Whether a rectangle of `half` lies clear of the rounded rear corners, so it can be drawn as a rectangle.
    static func clearOfCorners(_ x: Interval, _ y: Interval, _ layout: SprueHolderLayout, _ half: Half) -> Bool {
        let outline = OverviewDiagram.rectangle(x, y), shape = planOutline(outline, layout, half)
        return shape.count == 4 && zip(shape, outline).allSatisfy { $0 == $1 }
    }

    /// The Y range of a working arm in plan: from the inner edge of its spine to its tip.
    static func planArmY(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ half: Half) -> Interval {
        half == .a ? Interval(v.spineThickness, layout.armY(of: .a).upper)
                   : Interval(layout.armY(of: .b).lower, v.depth - v.spineThickness)
    }

    /// The Y range of an end arm in plan: from the inner edge of its spine to its tip.
    static func planEndArmY(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ half: Half) -> Interval {
        let end = layout.endArmY(of: half)
        return half == .a ? Interval(v.spineThickness, end.upper) : Interval(end.lower, v.depth - v.spineThickness)
    }

    /// The base from above as printed, with world (0, 0) at the view's origin: the spines with their
    /// rounded rear corners, the working arms with their tab slots, the end arms with their rounded
    /// tips, the springs, and the pads, drawn see-through so the arms and springs below show.
    static func plan(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ view: View) -> [String] {
        var parts: [String] = []
        for half in Half.allCases {
            let fill = OverviewDiagram.color(of: half), name = OverviewDiagram.name(of: half)
            let armY = planArmY(v, layout, half)
            for k in layout.workingSlots(of: half) {
                let attributes = [("fill", fill), ("data-role", "arm"), ("data-half", name), ("data-slot", String(k))]
                parts.append(clearOfCorners(layout.slots[k], armY, layout, half)
                             ? box(view, layout.slots[k], armY, attributes)
                             : polygon(view, planOutline(OverviewDiagram.rectangle(layout.slots[k], armY), layout, half), attributes))
            }
            let e = layout.endSlot(of: half)
            let tip = half == .a ? [false, false, true, true] : [true, true, false, false]
            parts.append(polygon(view, planOutline(OverviewDiagram.roundedOutline(layout.slots[e], planEndArmY(v, layout, half), radius: layout.endArmTipRadius, rounded: tip), layout, half),
                                 [("fill", fill), ("data-role", "end-arm"), ("data-half", name), ("data-slot", String(e))]))
            parts.append(polygon(view, planOutline(OverviewDiagram.rectangle(Interval(0, v.width), layout.spineY(of: half)), layout, half),
                                 [("fill", fill), ("data-role", "spine"), ("data-half", name)]))
        }
        let points = springOf(v, layout).centerline(arcSteps: 10)
        for half in Half.allCases {
            for k in layout.workingSlots(of: half) {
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
            for k in layout.workingSlots(of: half) {
                parts.append(box(view, layout.slotX(slot: k), layout.slotY(of: half),
                                 [("fill", "#FFFFFF"), ("stroke", ink), ("stroke-width", "0.8"),
                                  ("data-role", "tab-slot"), ("data-half", OverviewDiagram.name(of: half)), ("data-slot", String(k))]))
            }
        }
        for half in Half.allCases {
            let padY = layout.padY(of: half)
            parts.append(polygon(view, planOutline(OverviewDiagram.rectangle(Interval(0, v.width), padY), layout, half),
                                 [("fill", OverviewDiagram.skin), ("fill-opacity", "0.3"), ("stroke", OverviewDiagram.skin), ("stroke-width", "1.4"),
                                  ("data-role", "pad"), ("data-half", OverviewDiagram.name(of: half))]))
        }
        return parts
    }

    /// The view of the plan with its left edge at `left` and its top edge at `top`.
    static func planView(_ v: SprueHolderInput, left: Double, top: Double) -> View {
        View(ox: left, oy: top + v.depth * planScale, scale: planScale)
    }

    /// A point of the plan, between the back of the other half's pad and this half's tab slots, on
    /// a working arm: there the arm shows clear of the pads.
    static func clearArmY(_ layout: SprueHolderLayout, _ half: Half) -> Double {
        half == .a ? (layout.padFront(of: .a) + layout.slotY(of: .a).lower) / 2
                   : (layout.slotY(of: .b).upper + layout.padFront(of: .b)) / 2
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
        // The end arm of half A at the right edge, and the last working arm of half B beside it
        let endY = view.y(clearArmY(layout, .a))
        let end = layout.slots[layout.endSlot(of: .a)]
        parts.append(leader(from: Point(x: right + 10, y: endY), to: Point(x: view.x(end.center), y: endY)))
        parts.append(label(.endArm, right + 14, endY + 7))
        let armY = view.y(clearArmY(layout, .b))
        let arm = layout.slots[layout.workingSlots(of: .b).last!]
        parts.append(leader(from: Point(x: right + 10, y: armY), to: Point(x: view.x(arm.center), y: armY)))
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
        // The spine of half A and a tab slot of half A, from below. On a narrow base the labels
        // move apart from the middle, so they do not overlap
        let labelY = bottom + 32
        let spineX = view.x(layout.slots[layout.workingSlots(of: .a)[0]].center)
        let slot = layout.workingSlots(of: .a).last!
        let slotX = view.x(layout.slotX(slot: slot).center)
        let middle = (spineX + slotX) / 2, apart = 60.0
        let spineLabelX = min(spineX, middle - apart), slotLabelX = max(slotX, middle + apart)
        parts.append(leader(from: Point(x: spineLabelX, y: bottom + 12), to: Point(x: spineX, y: view.y(layout.spineY(of: .a).center))))
        parts.append(label(.spine, spineLabelX, labelY, anchor: "middle"))
        parts.append(leader(from: Point(x: slotLabelX, y: bottom + 12), to: Point(x: slotX, y: view.y(layout.slotY(of: .a).center))))
        parts.append(label(.tabSlot, slotLabelX, labelY, anchor: "middle"))
        return parts
    }

    // MARK: Arms per half

    /// The base from above with the working arms of half A numbered below and those of half B above.
    static func armsPerHalf(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let view = planView(v, left: 40, top: 92)
        var parts = plan(v, layout, view)
        let top = view.y(v.depth), bottom = view.y(0), right = view.x(v.width)
        for half in Half.allCases {
            for (index, k) in layout.workingSlots(of: half).enumerated() {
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
        // The end arm of half A, which is not counted
        let endY = view.y(clearArmY(layout, .a))
        let end = layout.slots[layout.endSlot(of: .a)]
        parts.append(leader(from: Point(x: right + 18, y: endY), to: Point(x: view.x(end.center), y: endY)))
        parts.append(label(.endArm, right + 22, endY + 7))
        return parts
    }

    // MARK: Spring sections

    /// The scale of the three plans of the spring sections diagram, small enough that the base at
    /// every section count fits the sheet side by side.
    public static let sectionsScale = 1.7

    /// The input of the plan with `n` spring sections: `v` with the arms per half and the width the
    /// release page sets for that count.
    static func sectionsInput(_ v: SprueHolderInput, _ n: Int) -> SprueHolderInput {
        var input = v
        input.armsPerHalf = n
        input.width = SprueHolderInput.width(forSections: n)
        return input.validated()
    }

    /// The base from above at every section count side by side, each with its sections numbered
    /// above it, a bracket over the two working arms of each section, and its width below it. The
    /// working arm and its spring are named on the first plan.
    static func springSections(_ v: SprueHolderInput) -> [String] {
        let counts = Array(SprueHolderLimits.springSections)
        let inputs = counts.map { sectionsInput(v, $0) }
        let s = sectionsScale, spacing = 22.0, left = 160.0, top = 128.0
        var parts: [String] = []
        var x = left
        for (n, input) in zip(counts, inputs) {
            let layout = SprueHolderLayout(input)
            let view = View(ox: x, oy: top + input.depth * s, scale: s)
            var plan = Self.plan(input, layout, view)
            let l = view.x(0), r = view.x(input.width), bottom = view.y(0)
            plan.append(SVG.text((l + r) / 2, top - 36, size: textSize, "\(n) sections", bold: true, anchor: "middle", fill: ink,
                                 [("class", "count")]))
            for k in 1...n {
                let a = layout.slots[2 * k - 1], b = layout.slots[2 * k]
                let x0 = view.x(a.lower), x1 = view.x(b.upper), y = top - 6
                plan.append(SVG.element("path", [
                    ("d", "M \(SVG.num(x0)) \(SVG.num(y + 3)) L \(SVG.num(x0)) \(SVG.num(y)) L \(SVG.num(x1)) \(SVG.num(y)) L \(SVG.num(x1)) \(SVG.num(y + 3))"),
                    ("fill", "none"), ("stroke", ink), ("stroke-width", "1.2"), ("data-section", String(k)),
                ]))
                plan.append(SVG.text((x0 + x1) / 2, y - 6, size: textSize, String(k), bold: true, anchor: "middle", fill: ink,
                                     [("data-section-number", String(k))]))
            }
            let id = "width-\(n)", y = bottom + 18
            plan.append(extensionLine(id, Point(x: l, y: bottom + 3), Point(x: l, y: y + 8)))
            plan.append(extensionLine(id, Point(x: r, y: bottom + 3), Point(x: r, y: y + 8)))
            plan += dimensionLine(id, Point(x: l, y: y), Point(x: r, y: y))
            plan.append(dimensionText(id, (l + r) / 2, y + 26, "\(value(input.width)) mm", anchor: "middle"))
            parts.append(SVG.element("g", [("data-sections", String(n))], "\n" + plan.joined(separator: "\n") + "\n"))
            x = r + spacing
        }
        // The first working arm of half A on the first plan, and its spring
        let first = inputs[0], layout = SprueHolderLayout(first)
        let view = View(ox: left, oy: top + first.depth * s, scale: s)
        let k = layout.workingSlots(of: .a)[0], armX = view.x(layout.slots[k].center)
        let armY = view.y(clearArmY(layout, .a)), springY = view.y(layout.springY(of: .a).center)
        parts.append(leader(from: Point(x: left - 10, y: armY), to: Point(x: armX, y: armY)))
        parts.append(label(.arm, left - 14, armY + 7, anchor: "end"))
        parts.append(leader(from: Point(x: left - 10, y: springY), to: Point(x: armX, y: springY)))
        parts.append(label(.spring, left - 14, springY + 7, anchor: "end"))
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
        parts.append(extensionLine("spine", Point(x: left + 3, y: outer), Point(x: x - 8, y: outer)))
        parts.append(extensionLine("spine", Point(x: left - 3, y: inner), Point(x: x - 8, y: inner)))
        parts += dimensionLine("spine", Point(x: x, y: outer), Point(x: x, y: inner))
        parts.append(dimensionText("spine", x - 12, (outer + inner) / 2 + 7, "\(value(v.spineThickness)) mm", anchor: "end"))
        let middle = (outer + inner) / 2
        let end = layout.slots[layout.endSlot(of: .a)]
        parts.append(leader(from: Point(x: right + 10, y: middle), to: Point(x: view.x(end.lower) - 6, y: middle)))
        parts.append(label(.spine, right + 14, middle + 7))
        let armY = view.y(clearArmY(layout, .b))
        let arm = layout.slots[layout.workingSlots(of: .b).last!]
        parts.append(leader(from: Point(x: right + 10, y: armY), to: Point(x: view.x(arm.center), y: armY)))
        parts.append(label(.arm, right + 14, armY + 7))
        return parts
    }

    // MARK: Guide and relief clearance

    /// The first arm, counted from the left, with a guide gap at its left and a relief gap at its
    /// right. With the symmetric gap pattern there is one for every arm count.
    static func clearanceSlot(_ layout: SprueHolderLayout) -> Int {
        let g = layout.input.guideClearance, r = layout.input.reliefClearance
        return (1..<(layout.slotCount - 1)).first { abs(layout.gaps[$0 - 1] - g) < 1e-9 && abs(layout.gaps[$0] - r) < 1e-9 }
            ?? 1
    }

    /// A close-up from above of an arm with the guide gap at its left and the relief gap at its
    /// right, and the arms of the other half on each side. One of the two gaps is marked.
    static func clearance(_ v: SprueHolderInput, _ layout: SprueHolderLayout, guide: Bool) -> [String] {
        let k = clearanceSlot(layout)
        let s = gapScale
        let view = View(ox: 280 - layout.slots[k].center * s, oy: 0, scale: s)
        let top = 112.0, bottom = 290.0
        var parts: [String] = []
        for slot in (k - 1)...(k + 1) {
            let xs = layout.slots[slot]
            parts.append(SVG.rect(view.x(xs.lower), top, xs.length * s, bottom - top, [
                ("fill", OverviewDiagram.color(of: layout.owner(of: slot))),
                ("data-role", layout.isEndArm(slot) ? "end-arm" : "arm"), ("data-slot", String(slot)),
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
            let xs = layout.slots[slot]
            let x = min(max(view.x(xs.center), 82), width - 82)
            parts.append(leader(from: Point(x: x, y: bottom + 4), to: Point(x: x, y: bottom - 30)))
            parts.append(label(layout.owner(of: slot) == .a ? .halfA : .halfB, x, bottom + 24, anchor: "middle"))
        }
        return parts
    }

    // MARK: The section across the arms

    /// The section along X at the world Y `y`, in `state`: every arm cut there (with its tab slot,
    /// and the tab in it when the jaws are in), and the jaw bar whose backbone the cut crosses. World
    /// X runs to the right and Z up, cut to `crop`.
    static func xSection(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ view: View, _ crop: Crop,
                         y: Double, _ state: JawState) -> [String] {
        func moved(_ i: Interval, _ half: Half) -> Interval { Interval(i.lower + shift(v, half, state), i.upper + shift(v, half, state)) }
        var parts: [String] = []
        for k in 0..<layout.slotCount {
            let half = layout.owner(of: k), name = OverviewDiagram.name(of: half)
            guard contains(moved(layout.armY(of: half), half), y) else { continue }
            parts += [cropBox(view, layout.slots[k], Interval(0, v.height), crop, [
                ("fill", OverviewDiagram.color(of: half)), ("data-role", layout.isEndArm(k) ? "end-arm" : "arm"),
                ("data-half", name), ("data-slot", String(k)),
            ])].compactMap { $0 }
            guard !layout.isEndArm(k), contains(moved(layout.slotY(of: half), half), y) else { continue }
            parts += [cropBox(view, layout.slotX(slot: k), Interval(0, v.height), crop, [
                ("fill", "#FFFFFF"), ("stroke", ink), ("stroke-width", "0.8"), ("data-role", "tab-slot"), ("data-slot", String(k)),
            ])].compactMap { $0 }
            if state == .installed, contains(moved(layout.tabY(of: half), half), y) {
                parts += [cropBox(view, Interval(center: layout.slots[k].center, length: v.tabWidth), Interval(layout.tabBottomZ, layout.jawBottomZ), crop, [
                    ("fill", OverviewDiagram.gray), ("stroke", mid), ("stroke-width", "0.8"), ("data-role", "tab"), ("data-slot", String(k)),
                ])].compactMap { $0 }
            }
        }
        if state == .installed {
            for half in Half.allCases where contains(moved(layout.backboneY(of: half), half), y) {
                parts += [cropBox(view, Interval(0, v.width), Interval(layout.jawBottomZ, layout.jawTopZ), crop, [
                    ("fill", OverviewDiagram.gray), ("stroke", mid), ("stroke-width", "0.8"),
                    ("data-role", "bar"), ("data-half", OverviewDiagram.name(of: half)),
                ])].compactMap { $0 }
            }
        }
        return parts
    }

    // MARK: Height

    /// A section across the arms at the middle of the base as printed, toward the right edge: the
    /// arms of both halves and the end arm of half A, with the base height marked at the right.
    static func baseHeight(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = heightScale
        let crop = Crop(x: Interval(max(0, v.width - 38), v.width), z: Interval(0, v.height))
        let view = View(ox: 400 - v.width * s, oy: 236, scale: s)
        var parts: [String] = [SVG.text(24, 62, size: textSize, "Section across the arms, midway along Y", fill: mid, [("class", "note")])]
        parts.append(SVG.line(view.x(crop.x.lower) - 10, view.y(0), view.x(v.width) + 16, view.y(0), [("stroke", OverviewDiagram.light), ("stroke-width", "1")]))
        parts += xSection(v, layout, view, crop, y: layout.centerY, .empty)
        parts.append(fade(.left, x: view.x(crop.x.lower) - 1, y: view.y(v.height) - 2, width: 60, height: v.height * s + 4))
        let right = view.x(v.width), x = right + 26
        let bottom = view.y(0), top = view.y(v.height)
        parts.append(extensionLine("height", Point(x: right + 3, y: bottom), Point(x: x + 8, y: bottom)))
        parts.append(extensionLine("height", Point(x: right + 3, y: top), Point(x: x + 8, y: top)))
        parts += dimensionLine("height", Point(x: x, y: bottom), Point(x: x, y: top))
        parts.append(dimensionText("height", x + 12, (top + bottom) / 2 + 7, "H = \(value(v.height)) mm"))
        // Labels below the bed: the end arm of half A and the working arm of half B beside it
        let labelY = bottom + 34
        let end = layout.slots[layout.endSlot(of: .a)]
        let endX = view.x(end.center)
        parts.append(leader(from: Point(x: endX, y: bottom + 12), to: Point(x: endX, y: view.y(v.height / 2))))
        parts.append(label(.endArm, endX - 10, labelY))
        let arm = layout.slots[layout.workingSlots(of: .b).last!]
        let armX = view.x(arm.center)
        parts.append(leader(from: Point(x: armX, y: bottom + 12), to: Point(x: armX, y: view.y(v.height / 2))))
        parts.append(label(.arm, armX + 10, labelY, anchor: "end"))
        return parts
    }

    // MARK: The section along a working arm of half A

    /// The section along Y through the first working arm of half A in `state`, cut to `crop`: the
    /// arm with its tab slot, the cut runs of its spring, the pad core of half A and the spine and
    /// pad core of half B (which bridges this arm's lane above the jaw bar bottom), both rear skins
    /// with their keys and rear curves, each skin from the crest down to half the base height with
    /// the core forming the rear curve below it, and the jaws as `state` has them. World Y runs to
    /// the right and Z up.
    static func ySection(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ view: View, _ crop: Crop, _ state: JawState) -> [String] {
        let sA = shift(v, .a, state), sB = shift(v, .b, state)
        let profile = RearProfile(layout)
        let blue = OverviewDiagram.blue, orange = OverviewDiagram.orange, skin = OverviewDiagram.skin
        func moved(_ i: Interval, _ half: Half) -> Interval { Interval(i.lower + shift(v, half, state), i.upper + shift(v, half, state)) }
        func placed(_ points: [ProfilePoint], _ half: Half) -> [(Double, Double)] {
            points.map { (half == .a ? $0.y + sA : v.depth - $0.y + sB, $0.z) }
        }
        var parts: [String] = []
        if crop.z.lower <= 0 {
            parts.append(SVG.line(view.x(crop.x.lower), view.y(0), view.x(crop.x.upper), view.y(0),
                                  [("stroke", OverviewDiagram.light), ("stroke-width", "1"), ("data-role", "bed")]))
        }
        // Half A: the arm in front of its pad, the pad core, the tab slot
        parts += [
            cropBox(view, moved(Interval(profile.padFront, layout.armY(of: .a).upper), .a), Interval(0, v.height), crop,
                    [("fill", blue), ("data-role", "arm")]),
            cropPolygon(view, placed(profile.coreOutline, .a), crop, [("fill", blue), ("data-role", "core-a")]),
            cropBox(view, moved(layout.slotY(of: .a), .a), Interval(0, v.height), crop,
                    [("fill", "#FFFFFF"), ("stroke", ink), ("stroke-width", "0.8"), ("data-role", "slot")]),
        ].compactMap { $0 }
        // The cut runs of half A's spring
        let squeeze = sA - sB
        let spring = SpringDesign(thickness: v.beamThickness, length: v.springLength - squeeze,
                                  width: layout.armWidth - 2 * v.springMargin, folds: v.folds, height: v.height)
        let start = layout.springY(of: .a).lower + sA
        for i in 0..<spring.folds {
            parts += [cropBox(view, Interval(center: start + spring.runCenterY(i), length: v.beamThickness), Interval(0, v.height), crop,
                              [("fill", blue), ("data-role", "run"), ("data-run", String(i + 1))])].compactMap { $0 }
        }
        // Half B: the spine, and the pad core over this lane above the jaw bar bottom
        var outline = [ProfilePoint(y: 0, z: 0), ProfilePoint(y: v.spineThickness, z: 0),
                       ProfilePoint(y: v.spineThickness, z: layout.jawBottomZ), ProfilePoint(y: profile.padFront, z: layout.jawBottomZ)]
        outline += profile.coreSurface.dropLast().map { p in
            p.y > v.spineThickness ? ProfilePoint(y: p.y, z: max(p.z, layout.jawBottomZ)) : p
        }
        parts += [cropPolygon(view, placed(outline, .b), crop, [("fill", orange), ("data-role", "core-b")])].compactMap { $0 }
        // The skins with their keys, and the rear curves
        for half in Half.allCases {
            let name = OverviewDiagram.name(of: half)
            parts += [cropPolygon(view, placed(profile.plainRibbon, half), crop, [("fill", skin), ("data-role", "skin-\(name)")])].compactMap { $0 }
            for tooth in profile.teeth {
                parts += [cropPolygon(view, placed(tooth, half), crop, [("fill", skin), ("data-role", "key")])].compactMap { $0 }
            }
            parts += clippedPolyline(view, placed(profile.curve(), half), crop, [("stroke", ink), ("stroke-width", "1.2"), ("data-role", "rear-curve")])
        }
        // The jaws
        let barZ = Interval(layout.jawBottomZ, layout.jawTopZ)
        let outlined = [("stroke", mid), ("stroke-width", "0.8")]
        switch state {
        case .installed:
            for half in Half.allCases {
                let p = jawParts(v, layout, half, shift: shift(v, half, state))
                let name = OverviewDiagram.name(of: half)
                parts += [cropBox(view, p.backbone, barZ, crop, [("fill", OverviewDiagram.gray), ("data-role", "backbone-\(name)")] + outlined)].compactMap { $0 }
                if half == .a {
                    parts += [cropBox(view, p.tab, Interval(layout.tabBottomZ, layout.jawBottomZ), crop,
                                      [("fill", OverviewDiagram.gray), ("data-role", "tab-a")] + outlined)].compactMap { $0 }
                }
                parts += [cropBox(view, p.face, barZ, crop, [("fill", OverviewDiagram.red), ("data-role", "face-\(name)")] + outlined)].compactMap { $0 }
                // The horizontal grooves, cut into the face from the face plane
                let jaw = JawDesign(layout: layout)
                let depth = jaw.padHeight
                let grooveY = half == .a ? Interval(p.face.lower, p.face.lower + depth) : Interval(p.face.upper - depth, p.face.upper)
                for gz in jaw.horizontalGrooveZ {
                    parts += [cropBox(view, grooveY, Interval(center: gz + layout.tabBottomZ, length: v.grooveWidth), crop,
                                      [("fill", "#FFFFFF"), ("data-role", "groove-cut")])].compactMap { $0 }
                }
                // The lower rows of pads stop short of the face plane by the steps of the pad height
                for (row, z) in jaw.rowZ.enumerated() where v.padStyle != .circular && depth - jaw.rowHeight(row) > 1e-9 {
                    let drop = depth - jaw.rowHeight(row)
                    let dropY = half == .a ? Interval(p.face.lower, p.face.lower + drop) : Interval(p.face.upper - drop, p.face.upper)
                    parts += [cropBox(view, dropY, Interval(z.lower + layout.tabBottomZ, z.upper + layout.tabBottomZ), crop,
                                      [("fill", "#FFFFFF"), ("data-role", "row-step"), ("data-row", String(row + 1))])].compactMap { $0 }
                }
            }
        case .ghosts:
            for half in Half.allCases {
                let p = jawParts(v, layout, half, shift: 0)
                let name = OverviewDiagram.name(of: half)
                let ghost: [(String, String)] = [("fill", OverviewDiagram.gray), ("fill-opacity", "0.45"), ("stroke", ink),
                                                 ("stroke-width", "1.2"), ("stroke-dasharray", "5 3")]
                let whole = Interval(min(p.backbone.lower, p.face.lower), max(p.backbone.upper, p.face.upper))
                parts += [cropBox(view, whole, barZ, crop, ghost + [("data-role", "ghost-\(name)")])].compactMap { $0 }
                if half == .a {
                    parts += [cropBox(view, p.tab, Interval(layout.tabBottomZ, layout.jawBottomZ), crop,
                                      ghost + [("data-role", "ghost-tab-a")])].compactMap { $0 }
                }
            }
        case .empty:
            break
        }
        return parts
    }

    /// An open polyline in world points, cut to the crop: one path with a new start wherever the line
    /// comes back into the crop.
    static func clippedPolyline(_ view: View, _ points: [(Double, Double)], _ crop: Crop, _ attributes: [(String, String)]) -> [String] {
        var commands: [String] = []
        var drawing = false
        for (a, b) in zip(points, points.dropFirst()) {
            // Liang and Barsky: the part of the segment inside the rectangle
            var t0 = 0.0, t1 = 1.0
            let dx = b.0 - a.0, dz = b.1 - a.1
            var inside = true
            for (p, q) in [(-dx, a.0 - crop.x.lower), (dx, crop.x.upper - a.0), (-dz, a.1 - crop.z.lower), (dz, crop.z.upper - a.1)] {
                if p == 0 {
                    if q < 0 { inside = false }
                } else {
                    let r = q / p
                    if p < 0 { t0 = max(t0, r) } else { t1 = min(t1, r) }
                }
            }
            guard inside, t0 < t1 else { drawing = false; continue }
            let start = (a.0 + t0 * dx, a.1 + t0 * dz), end = (a.0 + t1 * dx, a.1 + t1 * dz)
            if !drawing || t0 > 0 {
                commands.append("M \(SVG.num(view.x(start.0))) \(SVG.num(view.y(start.1)))")
            }
            commands.append("L \(SVG.num(view.x(end.0))) \(SVG.num(view.y(end.1)))")
            drawing = t1 >= 1
        }
        guard !commands.isEmpty else { return [] }
        return [SVG.element("path", [("d", commands.joined(separator: " ")), ("fill", "none")] + attributes)]
    }

    // MARK: Thumbrest height

    /// The section along the first working arm of half A as printed, from the back of the base to
    /// past the arm tip, with the crest height marked in front of the pad, from the arm top plus the
    /// Z clearance.
    static func thumbrestHeight(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = padSectionScale
        let view = View(ox: 60, oy: 270, scale: s)
        let crop = Crop(x: Interval(-0.5, min(layout.armY(of: .a).upper + 4, v.depth)), z: Interval(-0.5, layout.crestZ + 1))
        var parts: [String] = [SVG.text(24, 62, size: textSize, "Section along a working arm of half A", fill: mid, [("class", "note")])]
        parts += ySection(v, layout, view, crop, .empty)
        parts.append(fadeRight(x: view.x(crop.x.upper) - 24, y: view.y(crop.z.upper), width: 26, height: (crop.z.length) * s))
        let front = view.x(layout.padFront(of: .a)), x = front + 30
        let base = view.y(layout.jawBottomZ), top = view.y(layout.crestZ)
        // The line the height is counted from: the arm top plus the Z clearance, along the pad front
        parts.append(SVG.line(front - 50, base, x + 8, base, [
            ("stroke", mid), ("stroke-width", "1.1"), ("stroke-dasharray", "5 3"), ("data-extension", "thumbrest"),
        ]))
        parts.append(extensionLine("thumbrest", Point(x: front + 3, y: top), Point(x: x + 8, y: top)))
        parts += dimensionLine("thumbrest", Point(x: x, y: base), Point(x: x, y: top))
        parts.append(dimensionText("thumbrest", x + 12, (top + base) / 2 + 7, "\(value(v.thumbrestHeight)) mm"))
        // The crest from above, the pad from below
        let crestX = view.x(layout.padFront(of: .a) - 1.2)
        parts.append(leader(from: Point(x: crestX, y: top - 30), to: Point(x: crestX, y: top + 2)))
        parts.append(label(.crest, crestX + 6, top - 36, anchor: "end"))
        let padX = view.x(layout.padFront(of: .a) * 0.55)
        let bed = view.y(0)
        parts.append(leader(from: Point(x: padX, y: bed + 14), to: Point(x: padX, y: view.y(v.height * 0.6))))
        parts.append(label(.pad, padX, bed + 34, anchor: "middle"))
        let armX = view.x((layout.padFront(of: .a) + layout.slotY(of: .a).lower) / 2)
        parts.append(leader(from: Point(x: armX, y: bed + 14), to: Point(x: armX, y: view.y(v.height / 2))))
        parts.append(label(.arm, armX, bed + 34, anchor: "middle"))
        return parts
    }

    // MARK: Z clearance

    /// The section across the arms through the tabs of half A's jaw, with both jaws installed: the
    /// jaw bar floats over every arm, and the tabs reach down through the slots of half A's arms. The
    /// gap is marked over the arm of half B between two arms of half A.
    static func zClearance(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = barScale
        let first = layout.slots[1], span = layout.slots[2], third = layout.slots[3]
        let crop = Crop(x: Interval(first.lower + 1, third.center), z: Interval(v.height - 3, layout.jawBottomZ + 3))
        let view = View(ox: 44 - crop.x.lower * s, oy: 280 + crop.z.lower * s, scale: s)
        let y = layout.tabY(of: .a).center + shift(v, .a, .installed)
        var parts: [String] = [SVG.text(24, 62, size: textSize, "Section across the arms at the tabs of half A", fill: mid, [("class", "note")])]
        parts += xSection(v, layout, view, crop, y: y, .installed)
        let left = view.x(crop.x.lower), right = view.x(crop.x.upper), w = right - left
        parts.append(fade(.down, x: left - 1, y: view.y(crop.z.lower) - 30, width: w + 2, height: 31))
        parts.append(fade(.up, x: left - 1, y: view.y(crop.z.upper) - 1, width: w + 2, height: 26))
        parts.append(fade(.left, x: left - 1, y: view.y(crop.z.upper) - 1, width: 30, height: crop.z.length * s + 2))
        parts.append(fadeRight(x: right - 29, y: view.y(crop.z.upper) - 1, width: 30, height: crop.z.length * s + 2))
        // The clearance, at the middle of the arm of half B; its value sits above the bar
        let x = view.x(span.center)
        let armTop = view.y(v.height), underside = view.y(layout.jawBottomZ)
        parts += dimensionLine("z-clearance", Point(x: x, y: armTop), Point(x: x, y: underside))
        let textY = view.y(crop.z.upper) - 14
        parts.append(SVG.line(x, underside - 9, x, textY + 6, [("stroke", ink), ("stroke-width", "1.2")]))
        parts.append(dimensionText("z-clearance", x, textY, "\(value(v.zClearance)) mm", anchor: "middle"))
        // Labels: the arm of half B and the tab of half A below, the bar at the top left
        let labelY = view.y(crop.z.lower) + 26
        let armX = view.x(span.lower + span.length * 0.25)
        parts.append(leader(from: Point(x: armX, y: labelY - 20), to: Point(x: armX, y: armTop + 16)))
        parts.append(label(.arm, armX, labelY, anchor: "middle"))
        let tabX = view.x(first.center)
        parts.append(leader(from: Point(x: tabX, y: labelY - 20), to: Point(x: tabX, y: armTop + 20)))
        parts.append(label(.tab, tabX, labelY, anchor: "middle"))
        let barLabelX = view.x(span.center) + 60
        parts.append(leader(from: Point(x: barLabelX + 40, y: textY + 8), to: Point(x: barLabelX + 40, y: underside - 18)))
        parts.append(label(.jawBar, barLabelX, textY))
        return parts
    }

    // MARK: Close-ups from above

    /// The base from above as printed, like `plan`, cut to `crop` (its `z` is world Y). Each shape
    /// carries `data-panel` when `panel` is given, so two close-ups on one sheet can be told apart.
    /// Without `pads` it is a section across the base below the pads.
    static func planClose(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ view: View, _ crop: Crop,
                          panel: String? = nil, pads: Bool = true) -> [String] {
        let tag: [(String, String)] = panel.map { [("data-panel", $0)] } ?? []
        var parts: [String] = []
        for half in Half.allCases {
            let fill = OverviewDiagram.color(of: half), name = OverviewDiagram.name(of: half)
            let armY = planArmY(v, layout, half)
            for k in layout.workingSlots(of: half) {
                let attributes = [("fill", fill), ("data-role", "arm"), ("data-half", name), ("data-slot", String(k))] + tag
                parts += [clearOfCorners(layout.slots[k], armY, layout, half)
                          ? cropBox(view, layout.slots[k], armY, crop, attributes)
                          : cropPolygon(view, planOutline(OverviewDiagram.rectangle(layout.slots[k], armY), layout, half, steps: 16), crop, attributes)].compactMap { $0 }
            }
            let e = layout.endSlot(of: half)
            let tip = half == .a ? [false, false, true, true] : [true, true, false, false]
            parts += [cropPolygon(view, planOutline(OverviewDiagram.roundedOutline(layout.slots[e], planEndArmY(v, layout, half), radius: layout.endArmTipRadius, rounded: tip, steps: 16), layout, half, steps: 16),
                                  crop, [("fill", fill), ("data-role", "end-arm"), ("data-half", name), ("data-slot", String(e))] + tag)].compactMap { $0 }
            parts += [cropPolygon(view, planOutline(OverviewDiagram.rectangle(Interval(0, v.width), layout.spineY(of: half)), layout, half, steps: 16),
                                  crop, [("fill", fill), ("data-role", "spine"), ("data-half", name)] + tag)].compactMap { $0 }
        }
        let points = springOf(v, layout).centerline(arcSteps: 10)
        for half in Half.allCases {
            for k in layout.workingSlots(of: half) {
                let world = points.map { (layout.slots[k].center + $0.x, layout.springY(of: half).lower + $0.y) }
                parts += clippedPolyline(view, world, crop, [
                    ("stroke", OverviewDiagram.color(of: half)), ("stroke-width", SVG.num(v.beamThickness * view.scale)),
                    ("stroke-linejoin", "round"), ("data-role", "spring"), ("data-half", OverviewDiagram.name(of: half)),
                ] + tag)
            }
        }
        for half in Half.allCases {
            for k in layout.workingSlots(of: half) {
                parts += [cropBox(view, layout.slotX(slot: k), layout.slotY(of: half), crop,
                                  [("fill", "#FFFFFF"), ("stroke", ink), ("stroke-width", "0.8"),
                                   ("data-role", "tab-slot"), ("data-half", OverviewDiagram.name(of: half)), ("data-slot", String(k))] + tag)].compactMap { $0 }
            }
        }
        for half in Half.allCases where pads {
            let padY = layout.padY(of: half)
            parts += [cropPolygon(view, planOutline(OverviewDiagram.rectangle(Interval(0, v.width), padY), layout, half, steps: 16),
                                  crop, [("fill", OverviewDiagram.skin), ("fill-opacity", "0.3"), ("data-role", "pad"), ("data-half", OverviewDiagram.name(of: half))] + tag)].compactMap { $0 }
        }
        return parts
    }

    // MARK: End arm width

    /// The tip of half A's end arm at the right edge of the base from above, with the last working
    /// arm of half B beside it, and the end arm width marked above the tip.
    static func endArmWidth(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = endArmScale
        let tip = layout.endArmY(of: .a).upper
        let end = layout.slots[layout.endSlot(of: .a)]
        let neighbour = layout.slots[layout.workingSlots(of: .b).last!]
        let crop = Crop(x: Interval(neighbour.lower + 1, v.width + 0.8), z: Interval(tip - 9, tip + 2.2))
        let view = View(ox: 330 - crop.x.upper * s, oy: 128 + crop.z.upper * s, scale: s)
        var parts = [SVG.text(24, 62, size: textSize, "The end arm of half A, at the right edge", fill: mid, [("class", "note")])]
        parts += planClose(v, layout, view, crop)
        let left = view.x(crop.x.lower), top = view.y(crop.z.upper), bottom = view.y(crop.z.lower)
        parts.append(fade(.left, x: left - 1, y: top - 1, width: 40, height: bottom - top + 2))
        parts.append(fade(.down, x: left - 1, y: bottom - 24, width: (crop.x.length) * s + 2, height: 25))
        // The width, above the tip, carried up from the straight sides below the rounding
        let r = layout.endArmTipRadius
        let x0 = view.x(end.lower), x1 = view.x(end.upper), from = view.y(tip - r) - 2, y = top - 16
        parts.append(extensionLine("end-arm", Point(x: x0, y: from), Point(x: x0, y: y - 8)))
        parts.append(extensionLine("end-arm", Point(x: x1, y: from), Point(x: x1, y: y - 8)))
        parts += dimensionLine("end-arm", Point(x: x0, y: y), Point(x: x1, y: y))
        parts.append(dimensionText("end-arm", (x0 + x1) / 2, y - 12, "\(value(v.endArmWidth)) mm", anchor: "middle"))
        // Labels at the right: the working arm of half B beside the end arm, then the end arm
        let labelX = view.x(v.width) + 22
        let armY = view.y(tip - 3)
        parts.append(leader(from: Point(x: labelX - 4, y: armY), to: Point(x: view.x(neighbour.center), y: armY)))
        parts.append(label(.arm, labelX, armY + 7))
        let endY = view.y(tip - 6)
        parts.append(leader(from: Point(x: labelX - 4, y: endY), to: Point(x: view.x(end.center), y: endY)))
        parts.append(label(.endArm, labelX, endY + 7))
        return parts
    }

    // MARK: Rear radius

    /// The scale of the rear corner close-up: smaller for a large radius, so the corner fits.
    static func rearRadiusScale(_ v: SprueHolderInput) -> Double { min(18, 150 / max(v.rearRadius + 4, 8)) }

    /// The scale of the end arm tip close-up: no larger than the corner's, smaller for a wide end arm.
    static func rearTipScale(_ v: SprueHolderInput) -> Double { min(rearRadiusScale(v), 150 / (v.endArmWidth + 3)) }

    /// Two close-ups of half A from above at the right edge of the base: the rear corner of the
    /// spine at the left, and the tip of the end arm at the right, each with its radius drawn from
    /// the center of the arc. The tip takes at most half the end arm width.
    static func rearRadius(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let r = layout.rearCornerRadius, tipRadius = layout.endArmTipRadius
        let note = r > 0 ? "Half A from above, at the right edge" : "Square corners at 0 mm: half A from above"
        var parts = [SVG.text(24, 62, size: textSize, note, fill: mid, [("class", "note")])]
        // The rear corner
        let s = rearRadiusScale(v), size = max(r + 3, 7)
        let corner = Crop(x: Interval(v.width - size, v.width + 1), z: Interval(-1, max(min(size, v.spineThickness + 0.3), r + 1.5)))
        let cv = View(ox: 50 - corner.x.lower * s, oy: 116 + corner.z.upper * s, scale: s)
        parts.append(SVG.text(50, 100, size: textSize, "Rear corner", bold: true, fill: ink, [("class", "note")]))
        // The rounding cuts everything in the corner, also past the spine when the radius is larger
        parts += planClose(v, layout, cv, corner, panel: "corner")
        let cLeft = cv.x(corner.x.lower), cTop = cv.y(corner.z.upper), cBottom = cv.y(corner.z.lower)
        parts.append(fade(.up, x: cLeft - 1, y: cTop - 1, width: corner.x.length * s + 2, height: 24))
        parts.append(fade(.left, x: cLeft - 1, y: cTop - 1, width: 24, height: cBottom - cTop + 2))
        // The end arm tip
        let st = rearTipScale(v), tip = layout.endArmY(of: .a).upper
        let tipCrop = Crop(x: Interval(v.width - v.endArmWidth - 2, v.width + 1), z: Interval(tip - tipRadius - 4.5, tip + 1.5))
        let tv = View(ox: 300 - tipCrop.x.lower * st, oy: 116 + tipCrop.z.upper * st, scale: st)
        parts.append(SVG.text(300, 100, size: textSize, "End arm tip", bold: true, fill: ink, [("class", "note")]))
        parts += planClose(v, layout, tv, tipCrop, panel: "tip")
        let tLeft = tv.x(tipCrop.x.lower), tTop = tv.y(tipCrop.z.upper), tBottom = tv.y(tipCrop.z.lower)
        parts.append(fade(.down, x: tLeft - 1, y: tBottom - 24, width: tipCrop.x.length * st + 2, height: 25))
        parts.append(fade(.left, x: tLeft - 1, y: tTop - 1, width: 24, height: tBottom - tTop + 2))
        let diagonal = 0.5.squareRoot()
        if r > 0 {
            // Down and to the right from the corner's center, out past the corner
            let center = Point(x: cv.x(v.width - r), y: cv.y(r))
            let arc = Point(x: cv.x(v.width - r + r * diagonal), y: cv.y(r - r * diagonal))
            let end = Point(x: arc.x + 22, y: arc.y + 22)
            parts += radiusLine("rear-radius-corner", center: center, arc: arc, end: end)
            parts.append(dimensionText("rear-radius-corner", end.x + 4, end.y + 7, "R \(value(r)) mm"))
            // Up and to the right from the tip's center
            let tipCenter = Point(x: tv.x(v.width - tipRadius), y: tv.y(tip - tipRadius))
            let tipArc = Point(x: tv.x(v.width - tipRadius + tipRadius * diagonal), y: tv.y(tip - tipRadius + tipRadius * diagonal))
            let tipEnd = Point(x: tipArc.x + 20, y: tipArc.y - 20)
            parts += radiusLine("rear-radius-tip", center: tipCenter, arc: tipArc, end: tipEnd)
            parts.append(dimensionText("rear-radius-tip", tipEnd.x + 4, tipEnd.y, "R \(value(tipRadius)) mm"))
        } else {
        }
        // Labels below the close-ups
        let labelY = 316.0
        let spineX = cv.x(v.width - size + 2.2)
        parts.append(leader(from: Point(x: spineX, y: labelY - 20), to: Point(x: spineX, y: cv.y(v.spineThickness / 2))))
        parts.append(label(.spine, spineX, labelY, anchor: "middle"))
        let endX = tv.x(v.width - v.endArmWidth * 0.75)
        parts.append(leader(from: Point(x: endX, y: labelY - 20), to: Point(x: endX, y: tv.y(tip - tipRadius - 2))))
        parts.append(label(.endArm, endX, labelY, anchor: "middle"))
        return parts
    }
}
