import Foundation

/// The diagrams of the plan fillets: close-ups from above, below the pads, of an arm root at the
/// spine of half A with the spring of half B beside it (`Pocket corner radius`), of a corner of a
/// working arm tip of half A next to the free end of its spring (`Arm tip radius`), and of the
/// fillets where the end runs of a spring meet the spine and the arm tip (`Spring root fillet`).
/// Everything is drawn from `SprueHolderLayout` and `SpringDesign` with the shapes `BaseDesign`
/// builds: the arm root fillets at `SprueHolderLayout.pocketCorners(of:)`, the rounded tip corners,
/// and the spring root fillets of `SpringDesign.rootFillets(start:end:)`.
extension ParameterDiagrams {
    public static let armRootScale = 42.0
    public static let armTipScale = 50.0
    public static let springRootScale = 50.0

    static func filletDiagram(_ id: String, _ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String]? {
        switch id {
        case "arm-root-radius": return armRootRadius(v, layout)
        case "arm-tip-radius": return armTipRadius(v, layout)
        case "spring-root-fillet": return springRootFillet(v, layout)
        default: return nil
        }
    }

    // MARK: Plan geometry

    typealias XY = (Double, Double)

    /// The angle of the direction from `a` to `b`, in radians.
    static func direction(_ a: XY, _ b: XY) -> Double { atan2(b.1 - a.1, b.0 - a.0) }

    /// `steps + 1` points of the arc of `radius` about `center` from the angle `a0` to `a1`, the
    /// short way round.
    static func arcPoints(_ center: XY, _ radius: Double, from a0: Double, to a1: Double, steps: Int = 12) -> [XY] {
        var d = a1 - a0
        while d > .pi { d -= 2 * .pi }
        while d < -.pi { d += 2 * .pi }
        return (0...steps).map { k in
            let a = a0 + d * Double(k) / Double(steps)
            return (center.0 + radius * cos(a), center.1 + radius * sin(a))
        }
    }

    /// The arm root fillet at `corner` of `half`, as `BaseDesign.pocketFillets(of:)` builds it: the
    /// inside corner, the foot of the fillet on the spine face, the arc, and its end on the side of
    /// the arm.
    static func armRootFillet(_ corner: SprueHolderLayout.PocketCorner, _ layout: SprueHolderLayout, _ half: Half) -> [XY] {
        let r = layout.pocketCornerRadius, y = layout.spineFaceY(of: half), into = half == .a ? 1.0 : -1.0
        let center = (corner.x + corner.toward * r, y + into * r)
        let foot = (corner.x + corner.toward * r, y), side = (corner.x, y + into * r)
        return [(corner.x, y)] + arcPoints(center, r, from: direction(center, foot), to: direction(center, side))
    }

    /// A working arm of `half` from its spine face to its tip, with the tip corners rounded with the
    /// arm tip radius.
    static func armOutline(_ k: Int, _ v: SprueHolderInput, _ layout: SprueHolderLayout, _ half: Half) -> [XY] {
        let tip = half == .a ? [false, false, true, true] : [true, true, false, false]
        return OverviewDiagram.roundedOutline(layout.slots[k], planArmY(v, layout, half), radius: layout.armTipRadius,
                                              rounded: tip, steps: 16)
    }

    /// The spring of the working arm in `slot`, in its own frame (`SpringDesign`), at rest.
    static func restSpring(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> SpringDesign {
        SpringDesign(thickness: v.beamThickness, length: v.springLength, width: layout.springSpan, folds: v.folds, height: v.height)
    }

    /// The runs and the turns of a spring in its own frame, each a polygon.
    static func springOutlines(_ spring: SpringDesign) -> [[XY]] {
        var shapes: [[XY]] = []
        for i in 0..<spring.folds {
            let c = spring.runCenterline(i), y = spring.runY(i)
            shapes.append(OverviewDiagram.rectangle(Interval(min(c.x0, c.x1), max(c.x0, c.x1)), y))
        }
        let inner = spring.gap / 2, outer = spring.gap / 2 + spring.thickness, steps = 24
        for i in 0..<(spring.folds - 1) {
            let center = spring.turnCenter(i), sign = spring.turnIsRight(i) ? 1.0 : -1.0
            // From the bottom of the circle round the outside of the turn to its top, then back inside
            let angles = (0...steps).map { -Double.pi / 2 + sign * Double.pi * Double($0) / Double(steps) }
            let out = angles.map { (center.x + outer * cos($0), center.y + outer * sin($0)) }
            let back = angles.reversed().map { (center.x + inner * cos($0), center.y + inner * sin($0)) }
            shapes.append(out + back)
        }
        return shapes
    }

    /// The fillet between the free end of an end run at `butt` and the face, in the frame of the
    /// start of the spring (`SpringDesign.buttFillet(at:outward:radius:corner:)`): the end of the run
    /// where the fillet meets it, the corner at the face, then the face and the arcs back.
    static func buttFilletOutline(butt: Double, outward s: Double, radius f: Double, corner: SpringDesign.Root.Corner?) -> [XY] {
        if let corner, corner.radius > 0, f > corner.margin - corner.radius {
            let r = corner.radius
            let arc = (butt + s * (corner.margin - r), -r)
            let apart = f + r - corner.margin
            let height = -r + ((r + f) * (r + f) - apart * apart).squareRoot()
            let center = (butt + s * f, height)
            let top = (arc.0, 0.0)
            var points: [XY] = [(butt, height), (butt, 0)]
            if abs(top.0 - butt) > 1e-9 { points.append(top) }
            // Round the rounded tip corner to where it touches the fillet circle, then the fillet
            // circle back to the end of the run
            points += arcPoints(arc, r, from: .pi / 2, to: direction(arc, center)).dropFirst()
            points += arcPoints(center, f, from: direction(center, arc), to: direction(center, (butt, height))).dropFirst().dropLast()
            return points
        }
        let center = (butt + s * f, f)
        return [(butt, f), (butt, 0)] + arcPoints(center, f, from: -.pi / 2, to: direction(center, (butt, f))).dropLast()
    }

    /// The fillet in the wedge between the outer curve of the turn that leaves the face and the
    /// face, in the frame of the start of the spring: the point under the turn, the foot of the
    /// fillet on the face, then the two arcs back.
    static func liftFilletOutline(turn: Double, side: Double, outer: Double, radius f: Double) -> [XY] {
        let reach = turn + side * 2 * (outer * f).squareRoot()
        let c1 = (turn, outer), c2 = (reach, f)
        return [(turn, 0), (reach, 0)]
            + arcPoints(c2, f, from: -.pi / 2, to: direction(c2, c1)).dropFirst()
            + arcPoints(c1, outer, from: direction(c1, c2), to: -.pi / 2).dropFirst().dropLast()
    }

    /// One root fillet of a spring in plan, in world coordinates.
    struct SpringFillet {
        /// `spring-root-fillet` at the free end of a run, `spring-lift-fillet` under a turn.
        let role: String
        /// True at the spring's start (y = 0 in its frame), false at its end.
        let start: Bool
        let points: [XY]
    }

    /// The root fillets of the spring of the working arm in `k` of `half`, as `BaseDesign.springs()`
    /// adds them: a spring of half A starts on its arm tip and ends on half B's spine, a spring of
    /// half B starts on half A's spine and ends on its arm tip.
    static func springFillets(_ k: Int, _ v: SprueHolderInput, _ layout: SprueHolderLayout, _ half: Half) -> [SpringFillet] {
        guard layout.springRootFillet > 0 else { return [] }
        let spring = restSpring(v, layout), w = spring.width, n = spring.folds
        let tip = SpringDesign.Root(radius: layout.springTipRootFillet, liftRadius: layout.springLiftFillet,
                                    corner: .init(margin: v.springMargin, radius: layout.armTipRadius))
        let spine = SpringDesign.Root(radius: layout.springRootFillet, liftRadius: layout.springLiftFillet)
        let lastRight = (n - 1) % 2 == 0
        let ends: [(start: Bool, butt: Double, outward: Double, turn: Double, side: Double, root: SpringDesign.Root)] = [
            (true, -w / 2, -1, spring.turnCenter(0).x, spring.turnIsRight(0) ? 1 : -1, half == .a ? tip : spine),
            (false, lastRight ? w / 2 : -w / 2, lastRight ? 1 : -1, spring.turnCenter(n - 2).x,
             spring.turnIsRight(n - 2) ? 1 : -1, half == .a ? spine : tip),
        ]
        let x0 = layout.slots[k].center, y0 = layout.springY(of: half).lower
        func world(_ p: XY, start: Bool) -> XY { (x0 + p.0, start ? y0 + p.1 : y0 + v.springLength - p.1) }
        var fillets: [SpringFillet] = []
        for end in ends {
            if end.root.radius > 0 {
                let points = buttFilletOutline(butt: end.butt, outward: end.outward, radius: end.root.radius, corner: end.root.corner)
                fillets.append(SpringFillet(role: "spring-root-fillet", start: end.start, points: points.map { world($0, start: end.start) }))
            }
            if end.root.liftRadius > 0 {
                let points = liftFilletOutline(turn: end.turn, side: end.side, outer: spring.gap / 2 + spring.thickness, radius: end.root.liftRadius)
                fillets.append(SpringFillet(role: "spring-lift-fillet", start: end.start, points: points.map { world($0, start: end.start) }))
            }
        }
        return fillets
    }

    /// What a fillet close-up marks with `data-marked`: the working arm in `arm`, the arm root
    /// fillet at the X `root`, and the spring fillet of `role` at the start or end of the spring in
    /// `spring`.
    struct FilletMarks {
        var arm: Int? = nil
        var root: Double? = nil
        var spring: (slot: Int, start: Bool, role: String)? = nil
    }

    /// The lighter color the fillet close-ups draw the springs of `half` in, so a spring shows on
    /// the arm tip or the spine it stands on: the half's color mixed with 45 percent white.
    static func springColor(of half: Half) -> String { half == .a ? "#9DB5E1" : "#EEBF8C" }

    /// The fill of a core shape, with an outline of the same color so neighbouring shapes show no seam.
    static func solid(_ color: String) -> [(String, String)] {
        [("fill", color), ("stroke", color), ("stroke-width", "0.6"), ("stroke-linejoin", "round")]
    }

    /// The base from above as printed, below the pads, cut to `crop`, with the plan fillets: the
    /// spines, the working arms with their rounded tips, the end arms, the arm root fillets, the tab
    /// slots, the springs and their root fillets, the springs lighter. Each shape carries
    /// `data-panel` when `panel` is given, and the marked ones `data-marked`.
    static func filletPlan(_ v: SprueHolderInput, _ layout: SprueHolderLayout, _ view: View, _ crop: Crop,
                           panel: String? = nil, marks: FilletMarks = FilletMarks()) -> [String] {
        let tag: [(String, String)] = panel.map { [("data-panel", $0)] } ?? []
        let marked: [(String, String)] = [("data-marked", "true")]
        var parts: [String] = []
        for half in Half.allCases {
            let fill = OverviewDiagram.color(of: half), name = OverviewDiagram.name(of: half)
            parts += [cropPolygon(view, planOutline(OverviewDiagram.rectangle(Interval(0, v.width), layout.spineY(of: half)), layout, half, steps: 16),
                                  crop, solid(fill) + [("data-role", "spine"), ("data-half", name)] + tag)].compactMap { $0 }
            for k in layout.workingSlots(of: half) {
                let attributes = solid(fill) + [("data-role", "arm"), ("data-half", name), ("data-slot", String(k))] + tag
                    + (marks.arm == k ? marked : [])
                parts += [cropPolygon(view, armOutline(k, v, layout, half), crop, attributes)].compactMap { $0 }
            }
            let e = layout.endSlot(of: half)
            let tip = half == .a ? [false, false, true, true] : [true, true, false, false]
            parts += [cropPolygon(view, planOutline(OverviewDiagram.roundedOutline(layout.slots[e], planEndArmY(v, layout, half), radius: layout.endArmTipRadius, rounded: tip, steps: 16), layout, half, steps: 16),
                                  crop, solid(fill) + [("data-role", "end-arm"), ("data-half", name), ("data-slot", String(e))] + tag)].compactMap { $0 }
            if layout.pocketCornerRadius > 0 {
                for corner in layout.pocketCorners(of: half) {
                    let isMarked = marks.root.map { abs($0 - corner.x) < 1e-9 } ?? false
                    parts += [cropPolygon(view, armRootFillet(corner, layout, half), crop,
                                          solid(fill) + [("data-role", "arm-root-fillet"), ("data-half", name)] + tag + (isMarked ? marked : []))].compactMap { $0 }
                }
            }
            for k in layout.workingSlots(of: half) {
                parts += [cropBox(view, layout.slotX(slot: k), layout.slotY(of: half), crop,
                                  [("fill", "#FFFFFF"), ("stroke", ink), ("stroke-width", "0.8"),
                                   ("data-role", "tab-slot"), ("data-half", name), ("data-slot", String(k))] + tag)].compactMap { $0 }
            }
        }
        let spring = restSpring(v, layout), outlines = springOutlines(spring)
        for half in Half.allCases {
            let fill = springColor(of: half), name = OverviewDiagram.name(of: half)
            for k in layout.workingSlots(of: half) {
                let x0 = layout.slots[k].center, y0 = layout.springY(of: half).lower
                for outline in outlines {
                    parts += [cropPolygon(view, outline.map { (x0 + $0.0, y0 + $0.1) }, crop,
                                          solid(fill) + [("data-role", "spring"), ("data-half", name), ("data-slot", String(k))] + tag)].compactMap { $0 }
                }
                for fillet in springFillets(k, v, layout, half) {
                    let isMarked = marks.spring.map { $0.slot == k && $0.start == fillet.start && $0.role == fillet.role } ?? false
                    parts += [cropPolygon(view, fillet.points, crop,
                                          solid(fill) + [("data-role", fillet.role), ("data-half", name), ("data-slot", String(k))]
                                          + tag + (isMarked ? marked : []))].compactMap { $0 }
                }
            }
        }
        return parts
    }

    /// The view of a close-up with the crop's left edge at `left` and its top edge at `top`.
    static func closeView(_ crop: Crop, left: Double, top: Double, scale s: Double) -> View {
        View(ox: left - crop.x.lower * s, oy: top + crop.z.upper * s, scale: s)
    }

    /// The point of a ray from `from` in the direction `angle` (world, radians) where it reaches the X `x`.
    static func ray(_ from: XY, angle: Double, toX x: Double) -> XY {
        let t = (x - from.0) / cos(angle)
        return (x, from.1 + t * sin(angle))
    }

    // MARK: Pocket corner radius

    /// The working arm of half A whose root the diagram shows: the first with a working arm of half
    /// B at its left across a guide gap, so the spring of half B stands on the spine beside it.
    static func armRootSlot(_ layout: SprueHolderLayout) -> Int {
        let a = layout.workingSlots(of: .a), b = Set(layout.workingSlots(of: .b)), g = layout.input.guideClearance
        return a.first { b.contains($0 - 1) && abs(layout.gaps[$0 - 1] - g) < 1e-9 } ?? a.first { b.contains($0 - 1) } ?? a[0]
    }

    /// A close-up from above, below the pad, of the left root corner of a working arm of half A at
    /// its spine, with the turn of the spring of half B beside it across the guide gap. The radius is
    /// drawn from the center of the fillet, and the gap between the fillet and the edge of the spring
    /// is marked above.
    static func armRootRadius(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = armRootScale, r = layout.pocketCornerRadius
        let k = armRootSlot(layout), lane = k - 1
        let corner = layout.slots[k].lower, face = layout.spineFaceY(of: .a)
        let crop = Crop(x: Interval(corner - 3.6, corner + 2.0), z: Interval(face - 0.7, face + 3.6))
        let view = closeView(crop, left: 150, top: 106, scale: s)
        let note = r > 0 ? "Half A from above, at its spine, below the pad" : "Square corners at 0 mm: half A from above"
        var parts = [SVG.text(24, 62, size: textSize, note, fill: mid, [("class", "note")])]
        parts += filletPlan(v, layout, view, crop, marks: FilletMarks(root: corner, spring: (lane, true, "spring-lift-fillet")))
        parts += cropFades(view, crop)
        let left = view.x(crop.x.lower), right = view.x(crop.x.upper)
        let top = view.y(crop.z.upper), bottom = view.y(crop.z.lower)
        // The side of the other half's arm, carried down from past the sheet, so the guide gap shows
        let otherSide = view.x(layout.slots[lane].upper)
        parts.append(SVG.line(otherSide, top + 4, otherSide, view.y(face + max(r, 0.2) + 0.3), [
            ("stroke", mid), ("stroke-width", "1.1"), ("stroke-dasharray", "5 3"), ("data-role", "guide-gap-edge"),
        ]))
        if r > 0 {
            // The radius, from the center of the fillet down to the right through the arc
            let center = (corner - r, face + r), angle = -20.0 * .pi / 180
            let arc = (center.0 + r * cos(angle), center.1 + r * sin(angle))
            let end = ray(center, angle: angle, toX: crop.x.upper + 0.3)
            parts += radiusLine("arm-root-radius", center: Point(x: view.x(center.0), y: view.y(center.1)),
                                arc: Point(x: view.x(arc.0), y: view.y(arc.1)), end: Point(x: view.x(end.0), y: view.y(end.1)))
            parts.append(dimensionText("arm-root-radius", view.x(end.0) + 4, view.y(end.1) + 7, "R \(value(r)) mm"))
            // The gap from the edge of the spring to the foot of the fillet, above
            let edge = layout.springX(slot: lane).upper, foot = corner - r
            let gap = edge < foot ? foot - edge : 0
            let x0 = view.x(edge), x1 = view.x(foot), y = top - 16
            parts.append(extensionLine("arm-root-clearance", Point(x: x0, y: view.y(face) - 2), Point(x: x0, y: y - 8)))
            parts.append(extensionLine("arm-root-clearance", Point(x: x1, y: view.y(face) - 2), Point(x: x1, y: y - 8)))
            parts += dimensionLine("arm-root-clearance", Point(x: x0, y: y), Point(x: x1, y: y))
            parts.append(dimensionText("arm-root-clearance", x0 - 28, y + 7, "\(value(gap)) mm", anchor: "end"))
        }
        // Labels: the spring and the spine at the left, the guide gap and the arm at the right
        let turn = restSpring(v, layout).turnCenter(0), pitch = restSpring(v, layout).pitch
        let springTarget = Point(x: view.x(layout.slots[lane].center + turn.x + pitch / 2), y: view.y(layout.springY(of: .b).lower + turn.y))
        let spineTarget = Point(x: view.x(crop.x.lower + 0.8), y: view.y(face - 0.35))
        parts += leftLabelColumn([(.spring, springTarget), (.spine, spineTarget)], x: left - 14, lower: top + 8, upper: bottom - 2)
        let gapTarget = Point(x: (otherSide + view.x(corner)) / 2, y: top + 30)
        let armTarget = Point(x: view.x(corner + 1.2), y: view.y(face + 1.9))
        parts += labelColumn([(.guideGap, gapTarget), (.arm, armTarget)], x: right + 22, lower: top + 2, upper: bottom - 60)
        return parts
    }

    // MARK: Arm tip radius

    /// A close-up from above of the left tip corner of a working arm of half A, with the free end of
    /// the first run of its spring beside the corner and the arm of half B across the guide gap. The
    /// radius is drawn from the center of the rounded corner, and the spring edge margin is marked
    /// above, from the side of the arm to the end of the run.
    static func armTipRadius(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = armTipScale, r = layout.armTipRadius
        let k = armRootSlot(layout), arm = layout.slots[k], tip = layout.armTipY(of: .a)
        let crop = Crop(x: Interval(arm.lower - 1.4, arm.lower + 2.6), z: Interval(tip - 2.0, tip + 1.9))
        let view = closeView(crop, left: 196, top: 112, scale: s)
        let note = r > 0 ? "Half A from above, at an arm tip" : "Square corners at 0 mm: half A from above"
        var parts = [SVG.text(24, 62, size: textSize, note, fill: mid, [("class", "note")])]
        parts += filletPlan(v, layout, view, crop, marks: FilletMarks(arm: k))
        parts += cropFades(view, crop)
        let left = view.x(crop.x.lower), right = view.x(crop.x.upper)
        let top = view.y(crop.z.upper), bottom = view.y(crop.z.lower)
        if r > 0 {
            // The radius, from the center of the corner up to the left through the arc, on past the arm of half B
            let center = (arm.lower + r, tip - r), angle = 160.0 * .pi / 180
            let arc = (center.0 + r * cos(angle), center.1 + r * sin(angle))
            let end = ray(center, angle: angle, toX: crop.x.lower - 0.2)
            parts += radiusLine("arm-tip-radius", center: Point(x: view.x(center.0), y: view.y(center.1)),
                                arc: Point(x: view.x(arc.0), y: view.y(arc.1)), end: Point(x: view.x(end.0), y: view.y(end.1)))
            parts.append(dimensionText("arm-tip-radius", view.x(end.0) - 4, view.y(end.1) + 7, "R \(value(r)) mm", anchor: "end"))
        }
        // The margin, above: from the straight side of the arm below the rounding to the end of the run
        let x0 = view.x(arm.lower), x1 = view.x(arm.lower + v.springMargin), y = top - 16
        parts.append(extensionLine("arm-tip-margin", Point(x: x0, y: view.y(tip - r) - 2), Point(x: x0, y: y - 8)))
        parts.append(extensionLine("arm-tip-margin", Point(x: x1, y: view.y(tip + v.beamThickness) - 2), Point(x: x1, y: y - 8)))
        parts += dimensionLine("arm-tip-margin", Point(x: x0, y: y), Point(x: x1, y: y))
        parts.append(dimensionText("arm-tip-margin", x1 + 28, y + 7, "Margin = \(value(v.springMargin)) mm"))
        // Labels: the run and the arm at the right, the guide gap at the left, below the radius
        let runTarget = Point(x: view.x(arm.lower + v.springMargin + 1.4), y: view.y(tip + v.beamThickness / 2))
        let armTarget = Point(x: view.x(arm.lower + 1.4), y: view.y(tip - 1.2))
        parts += labelColumn([(.run, runTarget), (.arm, armTarget)], x: right + 22, lower: top + 8, upper: bottom - 4)
        let gapTarget = Point(x: view.x(arm.lower - v.guideClearance / 2), y: view.y(tip - 1.4))
        parts += leftLabelColumn([(.guideGap, gapTarget)], x: left - 14, lower: top + 8, upper: bottom - 4)
        return parts
    }

    // MARK: Spring root fillet

    /// The working arm of half B whose spring the spine close-up shows: the first with the widest gap
    /// at its left, so the free end of its first run stands clear of the arm of half A beside it.
    static func springRootSlot(_ layout: SprueHolderLayout) -> Int {
        let b = layout.workingSlots(of: .b)
        let widest = b.map { layout.gaps[$0 - 1] }.max() ?? 0
        return b.first { abs(layout.gaps[$0 - 1] - widest) < 1e-9 } ?? b[0]
    }

    /// Two close-ups from above: at the left the free end of the first run of a spring of half B on
    /// the spine of half A, with its fillet; at the right the turn of a spring of half A leaving its
    /// arm tip, with the fillet under the turn. Each radius is drawn from the center of its fillet.
    static func springRootFillet(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = springRootScale, f = layout.springRootFillet, lift = layout.springLiftFillet
        let note = f > 0 ? "Springs from above, where they meet the base" : "Square corners at 0 mm: springs from above"
        var parts = [SVG.text(24, 62, size: textSize, note, fill: mid, [("class", "note")])]
        let spring = restSpring(v, layout)
        // On the spine: the free end of the first run of the spring of half B
        let j = springRootSlot(layout), face = layout.spineFaceY(of: .a)
        let butt = layout.springX(slot: j).lower
        let spineCrop = Crop(x: Interval(butt - 2.0, butt + 1.2), z: Interval(face - 0.8, face + 2.0))
        let sv = closeView(spineCrop, left: 24, top: 118, scale: s)
        parts.append(SVG.text(24, 100, size: textSize, "On the spine", bold: true, fill: ink, [("class", "note")]))
        parts += filletPlan(v, layout, sv, spineCrop, panel: "spine", marks: FilletMarks(spring: (j, true, "spring-root-fillet")))
        parts += cropFades(sv, spineCrop)
        // On the arm tip: the first turn of the spring of half A leaving the tip, from the point
        // under the turn where its fillet starts (further in for a large turn) to past the run end
        let k = armRootSlot(layout), tip = layout.armTipY(of: .a), edge = layout.springX(slot: k).upper
        let under = layout.slots[k].center + spring.turnCenter(0).x
        let tipLeft = min(edge - 2.2, under - 0.3)
        let tipCrop = Crop(x: Interval(tipLeft, tipLeft + 3.2), z: Interval(tip - 0.8, tip + 2.0))
        let tv = closeView(tipCrop, left: 280, top: 118, scale: s)
        parts.append(SVG.text(280, 100, size: textSize, "On the arm tip", bold: true, fill: ink, [("class", "note")]))
        parts += filletPlan(v, layout, tv, tipCrop, panel: "tip", marks: FilletMarks(spring: (k, true, "spring-lift-fillet")))
        parts += cropFades(tv, tipCrop)
        if f > 0 {
            // The fillet at the free end: from its center down to the right through the arc, out
            // between the close-ups
            let center = (butt - f, face + f), angle = -25.0 * .pi / 180
            let arc = (center.0 + f * cos(angle), center.1 + f * sin(angle))
            let end = ray(center, angle: angle, toX: spineCrop.x.upper + 0.15)
            parts += radiusLine("spring-root-spine", center: Point(x: sv.x(center.0), y: sv.y(center.1)),
                                arc: Point(x: sv.x(arc.0), y: sv.y(arc.1)), end: Point(x: sv.x(end.0), y: sv.y(end.1)))
            parts.append(dimensionText("spring-root-spine", sv.x(end.0) + 4, sv.y(end.1) + 7, "R \(value(f)) mm"))
            // The fillet under the turn: from its center down through the arc and the arm tip, out
            // below the close-up
            let reach = layout.slots[k].center + spring.turnCenter(0).x + 2 * ((spring.gap / 2 + spring.thickness) * lift).squareRoot()
            let lc = (reach, tip + lift), la = -115.0 * .pi / 180
            let larc = (lc.0 + lift * cos(la), lc.1 + lift * sin(la))
            let reachDown = (lc.1 - (tipCrop.z.lower - 0.3)) / -sin(la)
            let lend = (lc.0 + reachDown * cos(la), lc.1 + reachDown * sin(la))
            parts += radiusLine("spring-root-lift", center: Point(x: tv.x(lc.0), y: tv.y(lc.1)),
                                arc: Point(x: tv.x(larc.0), y: tv.y(larc.1)), end: Point(x: tv.x(lend.0), y: tv.y(lend.1)))
            parts.append(dimensionText("spring-root-lift", tv.x(lend.0) + 4, tv.y(lend.1) + 14, "R \(value(lift)) mm"))
        }
        // Labels: the arm and the spine below the spine close-up, the run at the left of the arm
        // tip close-up, and the turn and the arm at its right
        let labelY = sv.y(spineCrop.z.lower) + 30
        let armX = sv.x(spineCrop.x.lower) + 16, spineX = armX + 90
        parts.append(leader(from: Point(x: armX, y: labelY - 20), to: Point(x: armX, y: sv.y(face + 1.2))))
        parts.append(label(.arm, armX, labelY, anchor: "middle"))
        parts.append(leader(from: Point(x: spineX, y: labelY - 20), to: Point(x: spineX, y: sv.y(face - 0.4))))
        parts.append(label(.spine, spineX, labelY, anchor: "middle"))
        let runY = tv.y(tip + v.beamThickness / 2), runX = tv.x(tipCrop.x.lower) - 10
        parts.append(leader(from: Point(x: runX, y: runY), to: Point(x: tv.x(tipCrop.x.lower + 0.3), y: runY)))
        parts.append(label(.run, runX - 4, runY + 7, anchor: "end"))
        let turn = spring.turnCenter(0), cx = layout.slots[k].center
        // On the centerline of the turn, at its middle or lower down where a large turn reaches
        // past the top of the close-up
        let turnZ = min(turn.y, tipCrop.z.upper - tip - 0.6), dz = turn.y - turnZ
        let turnDX = (max(spring.turnRadius * spring.turnRadius - dz * dz, 0)).squareRoot()
        let turnTarget = Point(x: tv.x(cx + turn.x + turnDX), y: tv.y(tip + turnZ))
        let armTarget = Point(x: tv.x(edge + 0.2), y: tv.y(tip - 0.45))
        parts += labelColumn([(.turn, turnTarget), (.arm, armTarget)],
                             x: tv.x(tipCrop.x.upper) + 18, lower: tv.y(tipCrop.z.upper) + 4, upper: tv.y(tipCrop.z.lower) + 20)
        return parts
    }
}
