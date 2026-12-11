import Foundation

/// The diagrams of the Jaw connection parameters, all at the first working arm of half A and its
/// tab: the tab edge in its slot seen along Y in both retention modes; sections from above through
/// the tab edge at the rib and at the bump; a section from above through the tab in its slot for
/// the tab thickness and width; a close-up of a tab corner for the slot clearance; and sections
/// along the arm for the tab recess and the slot wall. They draw `SprueHolderLayout` and
/// `JawDesign`.
extension ParameterDiagrams {
    public static let tabPlanScale = 20.0
    public static let recessScale = 20.0
    public static let slotClearanceScale = 200.0
    public static let slotWallScale = 18.0

    static func connectionDiagram(_ id: String, _ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String]? {
        switch id {
        case "retention": return retention(v, layout)
        case "retention-depth": return retentionDepth(v, layout)
        case "tab-thickness": return tabPlan(v, layout, thickness: true)
        case "tab-width": return tabPlan(v, layout, thickness: false)
        case "tab-recess": return tabRecess(v, layout)
        case "slot-clearance": return slotClearance(v, layout)
        case "slot-wall": return slotWall(v, layout)
        default: return nil
        }
    }

    /// The working arm the diagrams show: the first of half A.
    static func connectionSlot(_ layout: SprueHolderLayout) -> Int { layout.workingSlots(of: .a)[0] }

    /// The X of the right edge of the tab in the first working arm of half A.
    static func tabEdge(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> Double {
        layout.slots[connectionSlot(layout)].center + v.tabWidth / 2
    }

    /// Labels in a column at `x` that end there, with leaders to the right; see `labelColumn`.
    static func leftLabelColumn(_ items: [(part: HolderPart, target: Point)], x: Double, lower: Double, upper: Double) -> [String] {
        let sorted = items.sorted { $0.target.y < $1.target.y }
        let ys = OverviewDiagram.spread(sorted.map(\.target.y), spacing: 30, lower: lower, upper: upper)
        var parts: [String] = []
        for (item, y) in zip(sorted, ys) {
            parts.append(leader(from: Point(x: x + 4, y: y), to: item.target))
            parts.append(label(item.part, x, y + 7, anchor: "end"))
        }
        return parts
    }

    // MARK: Retention

    /// The top of the window of the retention close-up: above the rib and the dimple.
    static func retentionTop(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> Double {
        let jaw = JawDesign(layout: layout)
        return max(layout.tabBottomZ + jaw.ribZ.upper, layout.tabBottomZ + jaw.bumpCenterZ + jaw.dimpleRadius) + 0.7
    }

    /// The scale of the retention close-up: smaller for a long tab, so the rib fits.
    static func retentionScale(_ v: SprueHolderInput) -> Double {
        min(43, 186 / (retentionTop(v, SprueHolderLayout(v)) + 0.4))
    }

    /// The right edge of a tab of half A in its slot, seen along Y as a section through the tab, in
    /// both modes side by side: the crush rib of Friction, and the bump of Detent in its dimple.
    static func retention(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = retentionScale(v), jaw = JawDesign(layout: layout)
        let k = connectionSlot(layout), arm = layout.slots[k], slot = layout.slotX(slot: k)
        let c = arm.center, edge = tabEdge(v, layout), d = v.retentionDepth
        let crop = Crop(x: Interval(edge - 1.7, min(edge + 1.3, arm.upper)), z: Interval(-0.4, retentionTop(v, layout)))
        var parts = [SVG.text(24, 62, size: textSize, "A tab edge in its slot, seen along Y", fill: mid, [("class", "note")])]
        var targets: [Point] = []
        var tabTarget = Point(x: 0, y: 0), armTarget = Point(x: 0, y: 0)
        for (index, mode) in [Retention.friction, Retention.detent].enumerated() {
            let name = mode.rawValue, left = index == 0 ? 130.0 : 330.0
            let view = View(ox: left - crop.x.lower * s, oy: 300 + crop.z.lower * s, scale: s)
            let tag = [("data-mode", name)]
            parts.append(SVG.text(left, 96, size: textSize, mode.displayName, bold: true, fill: ink, [("class", "note")]))
            parts += [
                cropBox(view, arm, Interval(0, v.height), crop, [("fill", OverviewDiagram.blue), ("data-role", "arm")] + tag),
                cropBox(view, slot, Interval(0, v.height), crop,
                        [("fill", "#FFFFFF"), ("stroke", ink), ("stroke-width", "0.8"), ("data-role", "tab-slot")] + tag),
            ].compactMap { $0 }
            let bumpCenter = Point(x: view.x(edge - jaw.bumpInset), y: view.y(layout.tabBottomZ + jaw.bumpCenterZ))
            if mode == .detent {
                parts.append(SVG.circle(bumpCenter.x, bumpCenter.y, jaw.dimpleRadius * s,
                                        [("fill", "#FFFFFF"), ("stroke", ink), ("stroke-width", "0.8"), ("data-role", "dimple")] + tag))
            }
            parts += [cropBox(view, Interval(c - v.tabWidth / 2, edge), Interval(layout.tabBottomZ, layout.jawBottomZ), crop,
                              [("fill", OverviewDiagram.gray), ("stroke", mid), ("stroke-width", "1"), ("data-role", "tab")] + tag)].compactMap { $0 }
            switch mode {
            case .friction:
                let rib = Interval(layout.tabBottomZ + jaw.ribZ.lower, layout.tabBottomZ + jaw.ribZ.upper)
                parts.append(box(view, Interval(edge, edge + d), rib, [("fill", ink), ("data-role", "rib")] + tag))
                targets.append(Point(x: view.x(edge + d / 2), y: view.y(rib.center)))
            case .detent:
                let r = jaw.bumpRadius, half = acos(min(jaw.bumpInset / r, 1))
                let points = (0...16).map { n -> (Double, Double) in
                    let a = -half + 2 * half * Double(n) / 16
                    return (bumpCenter.x + r * s * cos(a), bumpCenter.y - r * s * sin(a))
                }
                parts.append(SVG.polygon(points, [("fill", ink), ("data-role", "bump")] + tag))
                targets.append(Point(x: view.x(edge + d / 2), y: bumpCenter.y))
            }
            let bed = view.y(0)
            parts.append(SVG.line(view.x(crop.x.lower), bed, view.x(crop.x.upper), bed, [("stroke", OverviewDiagram.light), ("stroke-width", "1")]))
            let top = view.y(crop.z.upper), bottom = view.y(crop.z.lower), w = crop.x.length * s
            parts.append(fade(.up, x: view.x(crop.x.lower) - 1, y: top - 1, width: w + 2, height: 26))
            parts.append(fade(.left, x: view.x(crop.x.lower) - 1, y: top - 1, width: 26, height: bottom - top + 2))
            let middle = view.y((retentionTop(v, layout) + layout.tabBottomZ) / 2 + 0.3)
            if index == 0 { tabTarget = Point(x: view.x(edge - 0.7), y: middle) }
            else { armTarget = Point(x: view.x(min(edge + 0.85, crop.x.upper - 0.2)), y: middle) }
        }
        parts.append(leader(from: Point(x: 122, y: tabTarget.y), to: tabTarget))
        parts.append(label(.tab, 118, tabTarget.y + 7, anchor: "end"))
        let rightX = 330 + crop.x.length * s + 14
        parts.append(leader(from: Point(x: rightX - 4, y: armTarget.y), to: armTarget))
        parts.append(label(.arm, rightX, armTarget.y + 7))
        // One label for the rib and the bump, below the two close-ups
        parts.append(label(.retentionFeature, 280, 314, anchor: "middle"))
        parts.append(leader(from: Point(x: 200, y: 292), to: targets[0]))
        parts.append(leader(from: Point(x: 360, y: 292), to: targets[1]))
        return parts
    }

    // MARK: Retention depth

    /// The scale of the close-ups from above at a tab edge: smaller for a deep rib, so it fits.
    static func retentionDepthScale(_ v: SprueHolderInput) -> Double { min(150, 150 / (v.retentionDepth + 0.85)) }

    /// Two sections from above through the right edge of a tab of half A in its slot: through the
    /// crush rib of Friction, which presses into the slot wall, and through the bump of Detent,
    /// which sits in its dimple. The depth is marked from the tab edge in both.
    static func retentionDepth(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = retentionDepthScale(v), jaw = JawDesign(layout: layout)
        let k = connectionSlot(layout), arm = layout.slots[k], slot = layout.slotX(slot: k)
        let edge = tabEdge(v, layout), d = v.retentionDepth
        let tabY = layout.tabY(of: .a), slotY = layout.slotY(of: .a)
        let crop = Crop(x: Interval(edge - 0.45, edge + d + 0.4), z: Interval(tabY.center - 0.45, tabY.center + 0.45))
        var parts = [SVG.text(24, 62, size: textSize, "Sections from above at a tab edge", fill: mid, [("class", "note")])]
        var targets: [Point] = []
        var tabTarget = Point(x: 0, y: 0), armTarget = Point(x: 0, y: 0)
        for (index, mode) in [Retention.friction, Retention.detent].enumerated() {
            let name = mode.rawValue, left = index == 0 ? 110.0 : 320.0
            let view = View(ox: left - crop.x.lower * s, oy: 152 + crop.z.upper * s, scale: s)
            let tag = [("data-mode", name)]
            parts.append(SVG.text(left, 96, size: textSize, mode == .friction ? "Friction: rib" : "Detent: bump", bold: true, fill: ink, [("class", "note")]))
            parts += [
                cropBox(view, arm, layout.armY(of: .a), crop, [("fill", OverviewDiagram.blue), ("data-role", "arm")] + tag),
                cropBox(view, slot, slotY, crop, [("fill", "#FFFFFF"), ("stroke", ink), ("stroke-width", "0.8"), ("data-role", "tab-slot")] + tag),
            ].compactMap { $0 }
            if mode == .detent {
                let reach = edge - jaw.bumpInset + jaw.dimpleRadius
                parts += [cropBox(view, Interval(slot.upper, reach), slotY, crop,
                                  [("fill", "#FFFFFF"), ("stroke", ink), ("stroke-width", "0.8"), ("data-role", "dimple")] + tag)].compactMap { $0 }
            }
            parts += [cropBox(view, Interval(slot.lower + v.slotClearance / 2, edge), tabY, crop,
                              [("fill", OverviewDiagram.gray), ("stroke", mid), ("stroke-width", "1"), ("data-role", "tab")] + tag)].compactMap { $0 }
            parts += [cropBox(view, Interval(edge, edge + d), tabY, crop,
                              [("fill", ink), ("data-role", mode == .friction ? "rib" : "bump")] + tag)].compactMap { $0 }
            let top = view.y(crop.z.upper), bottom = view.y(crop.z.lower), w = crop.x.length * s
            parts += [fade(.up, x: view.x(crop.x.lower) - 1, y: top - 1, width: w + 2, height: 22),
                      fade(.down, x: view.x(crop.x.lower) - 1, y: bottom - 21, width: w + 2, height: 22)]
            // The depth, carried up from the tab edge and the face of the rib or bump
            let id = "retention-\(name)", x0 = view.x(edge), x1 = view.x(edge + d), y = top - 14
            parts.append(extensionLine(id, Point(x: x0, y: top + 2), Point(x: x0, y: y - 8)))
            parts.append(extensionLine(id, Point(x: x1, y: top + 2), Point(x: x1, y: y - 8)))
            parts += dimensionLine(id, Point(x: x0, y: y), Point(x: x1, y: y))
            parts.append(dimensionText(id, (x0 + x1) / 2, y - 12, "\(value(d)) mm", anchor: "middle"))
            let middle = view.y(tabY.center)
            targets.append(Point(x: (x0 + x1) / 2, y: view.y(tabY.center - 0.2)))
            if index == 0 { tabTarget = Point(x: view.x(edge - 0.25), y: middle) }
            else { armTarget = Point(x: view.x(crop.x.upper - 0.12), y: middle) }
        }
        parts.append(leader(from: Point(x: 104, y: tabTarget.y), to: tabTarget))
        parts.append(label(.tab, 100, tabTarget.y + 7, anchor: "end"))
        let rightX = 320 + crop.x.length * s + 12
        parts.append(leader(from: Point(x: rightX - 4, y: armTarget.y), to: armTarget))
        parts.append(label(.arm, rightX, armTarget.y + 7))
        parts.append(label(.retentionFeature, 280, 314, anchor: "middle"))
        parts.append(leader(from: Point(x: 200, y: 292), to: targets[0]))
        parts.append(leader(from: Point(x: 360, y: 292), to: targets[1]))
        return parts
    }

    // MARK: Tab thickness and tab width

    /// The height of the section from above through the tabs: three quarters of the base height,
    /// clear of the ribs and the bumps.
    static func tabSectionZ(_ v: SprueHolderInput) -> Double { v.height * 0.75 }

    /// A section from above through the first working arm of half A with the tab of the jaw in its
    /// slot, below the pads, and the tab thickness marked at the right or the tab width below.
    static func tabPlan(_ v: SprueHolderInput, _ layout: SprueHolderLayout, thickness: Bool) -> [String] {
        let s = tabPlanScale
        let k = connectionSlot(layout), arm = layout.slots[k], c = arm.center
        let tabX = Interval(center: c, length: v.tabWidth), tabY = layout.tabY(of: .a), slotY = layout.slotY(of: .a)
        let crop = Crop(x: Interval(arm.lower - 1.2, arm.upper + 1.2), z: Interval(slotY.lower - 1.6, slotY.upper + 1.8))
        let left = thickness ? 180.0 : 60.0
        let view = View(ox: left - crop.x.lower * s, oy: 90 + crop.z.upper * s, scale: s)
        var parts = [SVG.text(24, 62, size: textSize, "Section from above, \(value(tabSectionZ(v))) mm over the bed", fill: mid, [("class", "note")])]
        parts += planClose(v, layout, view, crop, pads: false) + cropFades(view, crop)
        parts.append(box(view, tabX, tabY, [("fill", OverviewDiagram.gray), ("stroke", mid), ("stroke-width", "1"),
                                           ("data-role", "tab"), ("data-slot", String(k))]))
        let top = view.y(crop.z.upper), bottom = view.y(crop.z.lower), right = view.x(crop.x.upper)
        let tabTarget = Point(x: view.x(c - v.tabWidth / 4), y: view.y(tabY.center + 0.6))
        let slotTarget = Point(x: view.x(c + v.tabWidth / 4), y: view.y(slotY.lower))
        if thickness {
            let x = right + 18, y0 = view.y(tabY.upper), y1 = view.y(tabY.lower)
            parts.append(extensionLine("tab-thickness", Point(x: view.x(tabX.upper) + 2, y: y0), Point(x: x + 8, y: y0)))
            parts.append(extensionLine("tab-thickness", Point(x: view.x(tabX.upper) + 2, y: y1), Point(x: x + 8, y: y1)))
            parts += dimensionLine("tab-thickness", Point(x: x, y: y0), Point(x: x, y: y1))
            parts.append(dimensionText("tab-thickness", x + 12, (y0 + y1) / 2 + 7, "\(value(v.tabThickness)) mm"))
            let armTarget = Point(x: view.x(arm.lower + (layout.slotX(slot: k).lower - arm.lower) / 2), y: view.y(slotY.upper + 0.9))
            parts += leftLabelColumn([(.tab, tabTarget), (.tabSlot, slotTarget), (.arm, armTarget)],
                                     x: view.x(crop.x.lower) - 14, lower: top + 8, upper: bottom - 4)
        } else {
            let y = bottom + 18, x0 = view.x(tabX.lower), x1 = view.x(tabX.upper), from = view.y(tabY.lower) + 2
            parts.append(extensionLine("tab-width", Point(x: x0, y: from), Point(x: x0, y: y + 8)))
            parts.append(extensionLine("tab-width", Point(x: x1, y: from), Point(x: x1, y: y + 8)))
            parts += dimensionLine("tab-width", Point(x: x0, y: y), Point(x: x1, y: y))
            parts.append(dimensionText("tab-width", (x0 + x1) / 2, y + 28, "\(value(v.tabWidth)) mm", anchor: "middle"))
            let armTarget = Point(x: view.x(arm.upper - (arm.upper - layout.slotX(slot: k).upper) / 2), y: view.y(slotY.upper + 0.9))
            parts += labelColumn([(.tab, tabTarget), (.tabSlot, slotTarget), (.arm, armTarget)],
                                 x: right + 20, lower: top + 8, upper: bottom - 4)
        }
        return parts
    }

    // MARK: Slot clearance

    /// A close-up from above of the back right corner of the tab of half A in its slot, with the gap
    /// to the slot wall marked below and the gap to the slot end at the right. Each is half the
    /// clearance.
    static func slotClearance(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = slotClearanceScale
        let k = connectionSlot(layout), arm = layout.slots[k], slot = layout.slotX(slot: k)
        let edge = tabEdge(v, layout), back = layout.tabY(of: .a).upper, gap = v.slotClearance / 2
        let tabX = Interval(center: arm.center, length: v.tabWidth), tabY = layout.tabY(of: .a), slotY = layout.slotY(of: .a)
        // A window of a fixed size, so a large clearance shows less of the tab
        let crop = Crop(x: Interval(edge + gap - 0.775, edge + gap + 0.4), z: Interval(back + gap - 0.575, back + gap + 0.35))
        let view = View(ox: 60 - crop.x.lower * s, oy: 84 + crop.z.upper * s, scale: s)
        var parts = [SVG.text(24, 62, size: textSize, "A corner of the tab in its slot, from above", fill: mid, [("class", "note")])]
        parts += [
            cropBox(view, arm, layout.armY(of: .a), crop, [("fill", OverviewDiagram.blue), ("data-role", "arm")]),
            cropBox(view, slot, slotY, crop, [("fill", "#FFFFFF"), ("stroke", ink), ("stroke-width", "0.8"), ("data-role", "tab-slot")]),
            cropBox(view, tabX, tabY, crop, [("fill", OverviewDiagram.gray), ("stroke", mid), ("stroke-width", "1"), ("data-role", "tab")]),
        ].compactMap { $0 }
        parts += cropFades(view, crop)
        let text = "Half of \(value(v.slotClearance)) mm"
        let top = view.y(crop.z.upper), bottom = view.y(crop.z.lower), right = view.x(crop.x.upper)
        // Along X, carried down below the close-up
        let x0 = view.x(edge), x1 = view.x(edge + gap), y = bottom + 16
        parts.append(extensionLine("slot-clearance-x", Point(x: x0, y: bottom - 2), Point(x: x0, y: y + 8)))
        parts.append(extensionLine("slot-clearance-x", Point(x: x1, y: bottom - 2), Point(x: x1, y: y + 8)))
        parts += dimensionLine("slot-clearance-x", Point(x: x0, y: y), Point(x: x1, y: y))
        parts.append(dimensionText("slot-clearance-x", (x0 + x1) / 2, y + 28, text, anchor: "middle"))
        // Along Y, carried out to the right
        let ya = view.y(back + gap), yb = view.y(back), x = right + 18
        parts.append(extensionLine("slot-clearance-y", Point(x: right - 2, y: ya), Point(x: x + 8, y: ya)))
        parts.append(extensionLine("slot-clearance-y", Point(x: right - 2, y: yb), Point(x: x + 8, y: yb)))
        parts += dimensionLine("slot-clearance-y", Point(x: x, y: ya), Point(x: x, y: yb))
        parts.append(dimensionText("slot-clearance-y", x + 12, (ya + yb) / 2 + 7, text))
        // Labels at the right, below the value: the arm, the gap of the slot, the tab
        let items: [(part: HolderPart, target: Point)] = [
            (.arm, Point(x: view.x(edge + gap + 0.2), y: view.y(back - 0.15))),
            (.tabSlot, Point(x: view.x(edge + gap / 2), y: view.y(back - 0.3))),
            (.tab, Point(x: view.x(edge - 0.35), y: view.y(max(back - 0.42, crop.z.lower + 0.04)))),
        ]
        parts += labelColumn(items, x: x + 12, lower: max(yb + 40, top + 60), upper: bottom)
        return parts
    }

    // MARK: Tab recess

    /// The section along the first working arm of half A with the jaws in, around the tab: the tab
    /// down its slot, and the gap from the tab end to the bed marked at the right.
    static func tabRecess(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = recessScale, sA = shift(v, .a, .installed)
        let slotY = layout.slotY(of: .a)
        let barVisible = layout.jawBottomZ + 1 <= 10.4
        let crop = Crop(x: Interval(slotY.lower + sA - 2.5, slotY.upper + sA + 2.5), z: Interval(-0.8, min(layout.jawBottomZ + 1, 10.4)))
        let view = View(ox: 200 - crop.x.lower * s, oy: 300 + crop.z.lower * s, scale: s)
        var parts = [note(.installed)] + ySection(v, layout, view, crop, .installed)
        let top = view.y(crop.z.upper), left = view.x(crop.x.lower), right = view.x(crop.x.upper)
        parts.append(fade(.left, x: left - 1, y: top - 1, width: 24, height: view.y(0) - top + 2))
        parts.append(fadeRight(x: right - 23, y: top - 1, width: 24, height: view.y(0) - top + 2))
        if !barVisible { parts.append(fade(.up, x: left - 1, y: top - 1, width: right - left + 2, height: 22)) }
        let p = jawParts(v, layout, .a, shift: sA)
        let x = right + 18, bed = view.y(0), end = view.y(layout.tabBottomZ)
        if v.tabRecess > 0 {
            parts.append(extensionLine("tab-recess", Point(x: view.x(p.tab.upper) + 2, y: end), Point(x: x + 8, y: end)))
            parts.append(extensionLine("tab-recess", Point(x: right + 2, y: bed), Point(x: x + 8, y: bed)))
            parts += dimensionLine("tab-recess", Point(x: x, y: end), Point(x: x, y: bed))
            parts.append(dimensionText("tab-recess", x + 12, (end + bed) / 2 + 7, "\(value(v.tabRecess)) mm"))
        } else {
            parts.append(SVG.text(right + 12, bed - 4, size: textSize, "Tab end flush", fill: mid, [("class", "note")]))
        }
        // Labels at the left: the jaw bar, the tab, the arm
        var items: [(part: HolderPart, target: Point)] = [
            (.tab, Point(x: view.x(p.tab.center), y: view.y((layout.tabBottomZ + v.height) / 2))),
            (.arm, Point(x: view.x(crop.x.lower + 1), y: view.y(v.height * 0.25))),
        ]
        if barVisible {
            items.append((.jawBar, Point(x: view.x(p.backbone.center), y: view.y(layout.jawBottomZ + 0.5))))
        }
        parts += leftLabelColumn(items, x: left - 14, lower: top + 8, upper: bed)
        return parts
    }

    // MARK: Slot wall

    /// The section along the first working arm of half A as printed, from before the tab slot to
    /// past the arm tip, with the arm between the slot and the tip marked above the arm.
    static func slotWall(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = slotWallScale
        let slotY = layout.slotY(of: .a), tip = layout.armY(of: .a).upper
        let crop = Crop(x: Interval(slotY.lower - 1.5, tip + 4.2), z: Interval(max(-0.6, v.height - 8.6), v.height + 1.4))
        let view = View(ox: 50 - crop.x.lower * s, oy: 128 + crop.z.upper * s, scale: s)
        var parts = [SVG.text(24, 62, size: textSize, "Section along a working arm of half A", fill: mid, [("class", "note")])]
        parts += ySection(v, layout, view, crop, .empty)
        let top = view.y(crop.z.upper), bottom = view.y(crop.z.lower), left = view.x(crop.x.lower), right = view.x(crop.x.upper)
        parts.append(fade(.left, x: left - 1, y: top - 1, width: 24, height: bottom - top + 2))
        parts.append(fadeRight(x: right - 23, y: top - 1, width: 24, height: bottom - top + 2))
        if crop.z.lower > 0 { parts.append(fade(.down, x: left - 1, y: bottom - 21, width: right - left + 2, height: 22)) }
        let armTop = view.y(v.height), x0 = view.x(slotY.upper), x1 = view.x(tip), y = top - 16
        parts.append(extensionLine("slot-wall", Point(x: x0, y: armTop - 2), Point(x: x0, y: y - 8)))
        parts.append(extensionLine("slot-wall", Point(x: x1, y: armTop - 2), Point(x: x1, y: y - 8)))
        parts += dimensionLine("slot-wall", Point(x: x0, y: y), Point(x: x1, y: y))
        parts.append(dimensionText("slot-wall", (x0 + x1) / 2, y - 12, "At least \(value(v.slotWall)) mm", anchor: "middle"))
        // Labels at the right, each with a level leader: the slot, the wall, a run of the spring
        let low = max(crop.z.lower, 0)
        let springStart = layout.springY(of: .a).lower
        let spring = SpringDesign(thickness: v.beamThickness, length: v.springLength, width: layout.armWidth - 2 * v.springMargin,
                                  folds: v.folds, height: v.height)
        let run = springStart + spring.runCenterY(min(1, spring.folds - 1))
        let rows = [low + (v.height - low) * 0.78, low + (v.height - low) * 0.5, low + (v.height - low) * 0.22].map { view.y($0) }
        let labelX = right + 16
        for (part, targetX, y) in [(HolderPart.tabSlot, view.x(slotY.center), rows[0]), (.arm, view.x((slotY.upper + tip) / 2), rows[1]),
                                   (.spring, view.x(run), rows[2])] {
            parts.append(leader(from: Point(x: labelX - 4, y: y), to: Point(x: targetX, y: y)))
            parts.append(label(part, labelX, y + 7))
        }
        return parts
    }
}
