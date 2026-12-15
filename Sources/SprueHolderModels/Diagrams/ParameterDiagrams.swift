import Foundation

/// The diagrams behind the `?` button of the parameters: one SVG per parameter, 560 by 360 px, drawn
/// from `SprueHolderLayout`, `RearProfile`, `JawDesign`, `SpringDesign` and the input like the
/// overview sheet. Each shows one
/// dimension with a dimension line, extension lines and the value from the input. This file has the
/// frame, the shared drawing helpers and the Springs diagrams; `BaseFrameDiagrams.swift`,
/// `SkinDiagrams.swift`, `JawDiagrams.swift`, `GrooveDiagrams.swift`, `PadDiagrams.swift` and
/// `ConnectionDiagrams.swift` have the Base frame, the Rear skin, the jaw, the face groove, the jaw
/// pad and the Jaw connection diagrams, and
/// `FilletDiagrams.swift` the diagrams of the plan fillets.
///
/// The page shows a diagram in a popover about 360 px wide, so the sheet is scaled by 360 / 560.
/// Every text is at least 19 px, which is at least 12 px after scaling.
///
/// A diagram has its own scale in px per mm, chosen so the marked dimension is easy to read:
/// the beam thickness is a close-up and the opening travel a wide view.
public enum ParameterDiagrams {
    public static let width = 560.0
    public static let height = 360.0

    public static let beamScale = 24.0
    public static let lengthScale = 7.7
    public static let foldsScale = 9.8
    public static let marginScale = 22.0
    public static let travelScale = 5.7

    /// The smallest text on the sheet. At 360 / 560 of this size the text is 12.2 px.
    static let textSize = 19.0

    /// The diagram with this id (see `HelpCatalog.Entry.diagram`) drawn for `input`, or nil.
    public static func svg(for id: String, input: SprueHolderInput) -> String? {
        guard let entry = HelpCatalog.entries.first(where: { $0.diagram == id }), let caption = entry.caption else { return nil }
        let v = input.validated()
        let layout = SprueHolderLayout(v)
        let parts: [String]
        switch id {
        case "beam-lines": parts = beamThickness(v, layout)
        case "spring-length": parts = springLength(v, layout)
        case "folds": parts = folds(v, layout)
        case "spring-edge-margin": parts = springEdgeMargin(v, layout)
        case "opening-travel": parts = openingTravel(v, layout)
        default:
            guard let other = baseFrameDiagram(id, v, layout) ?? jawDiagram(id, v, layout)
                ?? grooveDiagram(id, v, layout) ?? padDiagram(id, v, layout) ?? skinDiagram(id, v, layout)
                ?? connectionDiagram(id, v, layout) ?? filletDiagram(id, v, layout) else { return nil }
            parts = other
        }
        return frame(title: entry.label, caption: caption, parts)
    }

    // MARK: Frame

    typealias Point = OverviewDiagram.Point
    static let ink = OverviewDiagram.ink
    static let mid = OverviewDiagram.mid

    static func frame(title: String, caption: String, _ parts: [String]) -> String {
        var out: [String] = []
        out.append(#"<?xml version="1.0" encoding="UTF-8"?>"#)
        var body: [String] = []
        body.append(SVG.element("title", [], SVG.escape(title)))
        body.append(defs())
        body.append(SVG.rect(0, 0, width, height, [("fill", "#FFFFFF")]))
        body.append(SVG.text(24, 34, size: 24, title, bold: true, [("class", "title")]))
        body += parts
        let lines = OverviewDiagram.wrap(caption, width: width - 48, size: textSize)
        for (index, line) in lines.enumerated() {
            let y = height - 20 - Double(lines.count - 1 - index) * 26
            body.append(SVG.text(24, y, size: textSize, line, fill: mid, [("class", "caption")]))
        }
        out.append(SVG.element("svg", [
            ("xmlns", "http://www.w3.org/2000/svg"),
            ("width", SVG.num(width)), ("height", SVG.num(height)),
            ("viewBox", "0 0 \(SVG.num(width)) \(SVG.num(height))"),
            ("font-family", "Helvetica, Arial, sans-serif"),
        ], "\n" + body.joined(separator: "\n") + "\n"))
        return out.joined(separator: "\n") + "\n"
    }

    /// Gradients from clear to white, to fade out a piece of a drawing that continues past the sheet.
    static func defs() -> String {
        func gradient(_ id: String, _ x1: String, _ y1: String, _ x2: String, _ y2: String) -> String {
            SVG.element("linearGradient", [("id", id), ("x1", x1), ("y1", y1), ("x2", x2), ("y2", y2)], "\n"
                + SVG.element("stop", [("offset", "0"), ("stop-color", "#FFFFFF"), ("stop-opacity", "0")]) + "\n"
                + SVG.element("stop", [("offset", "1"), ("stop-color", "#FFFFFF"), ("stop-opacity", "1")]) + "\n")
        }
        return SVG.element("defs", [], "\n" + [
            gradient("fade-up", "0", "1", "0", "0"),
            gradient("fade-down", "0", "0", "0", "1"),
            gradient("fade-left", "1", "0", "0", "0"),
        ].joined(separator: "\n") + "\n")
    }

    enum Fade: String { case up = "fade-up", down = "fade-down", left = "fade-left" }

    /// A white rectangle that is clear at one side and opaque at the other.
    static func fade(_ direction: Fade, x: Double, y: Double, width w: Double, height h: Double) -> String {
        SVG.rect(x, y, w, h, [("fill", "url(#\(direction.rawValue))"), ("class", "fade")])
    }

    // MARK: Drawing helpers

    /// Maps millimeters to sheet pixels: `x` to the right, `y` up.
    struct View {
        let ox: Double, oy: Double, scale: Double
        func x(_ value: Double) -> Double { ox + value * scale }
        func y(_ value: Double) -> Double { oy - value * scale }
    }

    static func springOf(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> SpringDesign {
        SpringDesign(thickness: v.beamThickness, length: v.springLength,
                     width: layout.armWidth - 2 * v.springMargin, folds: v.folds, height: v.height)
    }

    /// The runs `runs` of the spring as rectangles (`data-run` is the number from 1, counted from the
    /// arm tip) and the turns `turns` as half rings, drawn as thick lines as wide as the wall.
    static func drawSpring(_ spring: SpringDesign, _ view: View, color: String,
                                   runs: Range<Int>, turns: Range<Int>) -> [String] {
        var parts: [String] = []
        let t = spring.thickness
        for i in runs {
            let c = spring.runCenterline(i)
            let x0 = min(c.x0, c.x1), x1 = max(c.x0, c.x1)
            parts.append(SVG.rect(view.x(x0), view.y(c.y + t / 2), (x1 - x0) * view.scale, t * view.scale,
                                  [("fill", color), ("data-role", "wall"), ("data-run", String(i + 1))]))
        }
        let r = spring.turnRadius * view.scale
        for i in turns {
            let center = spring.turnCenter(i)
            let right = spring.turnIsRight(i)
            let start = Point(x: view.x(center.x), y: view.y(center.y - spring.turnRadius))
            let end = Point(x: view.x(center.x), y: view.y(center.y + spring.turnRadius))
            let d = "M \(SVG.num(start.x)) \(SVG.num(start.y)) A \(SVG.num(r)) \(SVG.num(r)) 0 0 \(right ? 0 : 1) \(SVG.num(end.x)) \(SVG.num(end.y))"
            parts.append(SVG.element("path", [
                ("d", d), ("fill", "none"), ("stroke", color), ("stroke-width", SVG.num(t * view.scale)),
                ("data-role", "turn"), ("data-turn", String(i + 1)),
            ]))
        }
        return parts
    }

    static func hypot(_ a: Point, _ b: Point) -> Double {
        ((b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y)).squareRoot()
    }

    /// A dimension line from `a` to `b` with an arrowhead at each end. Arrowheads sit inside a long
    /// dimension and outside a short one, with a tail to carry them. The line and the heads carry
    /// `data-dimension`.
    static func dimensionLine(_ id: String, _ a: Point, _ b: Point) -> [String] {
        let length = max(hypot(a, b), 0.001)
        let ux = (b.x - a.x) / length, uy = (b.y - a.y) / length
        let outside = length < 30
        let head = 9.0, half = 3.8, tail = 13.0
        func arrow(at tip: Point, toward d: (Double, Double)) -> String {
            let base = Point(x: tip.x + d.0 * head, y: tip.y + d.1 * head)
            return SVG.polygon([
                (tip.x, tip.y), (base.x - d.1 * half, base.y + d.0 * half), (base.x + d.1 * half, base.y - d.0 * half),
            ], [("fill", ink), ("data-dimension", id)])
        }
        var parts = [SVG.line(a.x, a.y, b.x, b.y, [("stroke", ink), ("stroke-width", "1.6"), ("data-dimension", id)])]
        if outside {
            parts.append(arrow(at: a, toward: (-ux, -uy)))
            parts.append(arrow(at: b, toward: (ux, uy)))
            parts.append(SVG.line(a.x - ux * head, a.y - uy * head, a.x - ux * (head + tail), a.y - uy * (head + tail),
                                  [("stroke", ink), ("stroke-width", "1.6")]))
            parts.append(SVG.line(b.x + ux * head, b.y + uy * head, b.x + ux * (head + tail), b.y + uy * (head + tail),
                                  [("stroke", ink), ("stroke-width", "1.6")]))
        } else {
            parts.append(arrow(at: a, toward: (ux, uy)))
            parts.append(arrow(at: b, toward: (-ux, -uy)))
        }
        return parts
    }

    /// A thin line that carries an edge out to a dimension line.
    static func extensionLine(_ id: String, _ a: Point, _ b: Point) -> String {
        SVG.line(a.x, a.y, b.x, b.y, [("stroke", mid), ("stroke-width", "1.1"), ("data-extension", id)])
    }

    /// The value of a dimension, next to its line.
    static func dimensionText(_ id: String, _ x: Double, _ y: Double, _ content: String,
                                      anchor: String = "start") -> String {
        SVG.text(x, y, size: textSize, content, bold: true, anchor: anchor, fill: ink,
                 [("class", "dimension-text"), ("data-dimension", id)])
    }

    /// A radius: a line from the center of an arc to the arc with one arrowhead on the arc, a dot at
    /// the center, and a thin line on from the arc toward the value at `end`. The line from the
    /// center to the arc and the arrowhead carry `data-dimension`.
    static func radiusLine(_ id: String, center: Point, arc: Point, end: Point) -> [String] {
        let length = max(hypot(center, arc), 0.001)
        let ux = (arc.x - center.x) / length, uy = (arc.y - center.y) / length
        let head = 9.0, half = 3.8
        let base = Point(x: arc.x - ux * head, y: arc.y - uy * head)
        return [
            SVG.line(center.x, center.y, arc.x, arc.y, [("stroke", ink), ("stroke-width", "1.6"), ("data-dimension", id)]),
            SVG.polygon([(arc.x, arc.y), (base.x - uy * half, base.y + ux * half), (base.x + uy * half, base.y - ux * half)],
                        [("fill", ink), ("data-dimension", id)]),
            SVG.circle(center.x, center.y, 2.4, [("fill", ink)]),
            SVG.line(arc.x, arc.y, end.x, end.y, [("stroke", ink), ("stroke-width", "1.2")]),
        ]
    }

    /// A label with a leader line that ends in a dot on the part.
    static func leader(from a: Point, to b: Point) -> String {
        SVG.line(a.x, a.y, b.x, b.y, [("stroke", ink), ("stroke-width", "1.2"), ("class", "leader")])
            + "\n" + SVG.circle(b.x, b.y, 2.6, [("fill", ink), ("stroke", "#FFFFFF"), ("stroke-width", "1")])
    }

    static func label(_ part: HolderPart, _ x: Double, _ y: Double, anchor: String = "start") -> String {
        SVG.text(x, y, size: textSize, "\(part.name) (\(part.number))", anchor: anchor, fill: ink, [("class", "label")])
    }

    static func value(_ x: Double) -> String { SVG.num(x) }

    // MARK: 1. Beam lines

    /// A close-up of two runs and the turn between them, with the wall of the lower run marked.
    private static func beamThickness(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let spring = springOf(v, layout)
        let s = beamScale
        let view = View(ox: 176 + spring.width / 2 * s, oy: 222, scale: s)
        let t = v.beamThickness
        var parts = drawSpring(spring, view, color: OverviewDiagram.orange, runs: 0..<1, turns: 0..<1)
        // The second run goes on to the left past the sheet, and fades out
        let second = spring.runCenterline(1)
        parts.append(SVG.rect(view.x(-spring.width / 2), view.y(second.y + t / 2), (second.x0 + spring.width / 2) * s, t * s,
                              [("fill", OverviewDiagram.orange), ("data-role", "wall"), ("data-run", "2")]))
        parts.append(fade(.left, x: view.x(-spring.width / 2) - 1, y: view.y(second.y + t / 2) - 2, width: 80, height: t * s + 4))
        // The printed lines of the lower wall
        let lines = t / v.effectiveLineWidth
        let whole = abs(lines - lines.rounded()) < 0.05
        let count = Int(lines.rounded())
        if whole, count > 1 {
            for k in 1..<count {
                let y = view.y(t * Double(k) / Double(count))
                parts.append(SVG.line(view.x(-spring.width / 2) + 4, y, view.x(spring.turnCenter(0).x) - 4, y,
                                      [("stroke", "#FFFFFF"), ("stroke-width", "1.4"), ("stroke-dasharray", "5 4")]))
            }
        }
        // The wall marked across the lower run, left of its end
        let left = view.x(-spring.width / 2)
        let top = Point(x: left - 26, y: view.y(t)), bottom = Point(x: left - 26, y: view.y(0))
        parts.append(extensionLine("wall", Point(x: left - 4, y: top.y), Point(x: left - 36, y: top.y)))
        parts.append(extensionLine("wall", Point(x: left - 4, y: bottom.y), Point(x: left - 36, y: bottom.y)))
        parts += dimensionLine("wall", bottom, top)
        parts.append(dimensionText("wall", left - 40, (top.y + bottom.y) / 2 + 7, "t = \(value(t)) mm", anchor: "end"))
        // The note on printed lines
        let note = whole
            ? "\(count) printed line\(count == 1 ? "" : "s") of \(value(v.effectiveLineWidth)) mm"
            : "\(SVG.num((lines * 10).rounded() / 10)) printed lines of \(value(v.effectiveLineWidth)) mm"
        parts.append(SVG.text(view.x(0), view.y(0) + 52, size: textSize, note, anchor: "middle", fill: ink, [("class", "note")]))
        // Labels
        let upper = view.y(second.y + t / 2)
        parts.append(leader(from: Point(x: view.x(0.5), y: upper - 26), to: Point(x: view.x(0.5), y: upper)))
        parts.append(label(.run, view.x(0.5), upper - 32, anchor: "middle"))
        let turn = spring.turnCenter(0)
        let edge = Point(x: view.x(turn.x + spring.turnRadius + t / 2), y: view.y(turn.y))
        parts.append(leader(from: Point(x: edge.x + 22, y: edge.y), to: edge))
        parts.append(label(.turn, edge.x + 28, edge.y + 7))
        return parts
    }

    // MARK: 2. Spring length

    /// The end of an arm, the spring and the opposite spine, with the length between the arm tip and
    /// the spine marked.
    private static func springLength(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let spring = springOf(v, layout)
        let s = lengthScale
        let view = View(ox: 240, oy: 248, scale: s)
        let armWidth = layout.armWidth * s
        let armLeft = view.x(0) - armWidth / 2, armRight = armLeft + armWidth
        let cut = 34.0
        let tip = view.y(0), face = view.y(v.springLength)
        let spineLeft = armLeft - 20, spineRight = armRight + 20
        var parts: [String] = []
        parts.append(SVG.rect(armLeft, tip, armWidth, cut, [("fill", OverviewDiagram.blue), ("data-role", "arm")]))
        parts.append(SVG.rect(spineLeft, face - cut, spineRight - spineLeft, cut, [("fill", OverviewDiagram.orange), ("data-role", "spine")]))
        parts += drawSpring(spring, view, color: OverviewDiagram.blue, runs: 0..<spring.folds, turns: 0..<(spring.folds - 1))
        parts.append(fade(.down, x: armLeft - 1, y: tip + cut - 16, width: armWidth + 2, height: 17))
        parts.append(fade(.up, x: spineLeft - 1, y: face - cut - 1, width: spineRight - spineLeft + 2, height: 17))
        // The length, to the right
        let x = spineRight + 38
        parts.append(extensionLine("length", Point(x: armRight + 4, y: tip), Point(x: x + 8, y: tip)))
        parts.append(extensionLine("length", Point(x: spineRight + 4, y: face), Point(x: x + 8, y: face)))
        parts += dimensionLine("length", Point(x: x, y: tip), Point(x: x, y: face))
        parts.append(dimensionText("length", x + 12, (tip + face) / 2 + 7, "L = \(value(v.springLength)) mm"))
        // Labels, to the left
        let labelX = spineLeft - 12
        parts.append(label(.arm, labelX, tip + 24, anchor: "end"))
        parts.append(leader(from: Point(x: labelX + 4, y: tip + 18), to: Point(x: armLeft + 8, y: tip + 18)))
        let turn = spring.turnCenter(1)
        let onSpring = Point(x: view.x(turn.x - spring.turnRadius - spring.thickness / 2), y: view.y(turn.y))
        parts.append(label(.spring, labelX, onSpring.y + 7, anchor: "end"))
        parts.append(leader(from: Point(x: labelX + 4, y: onSpring.y), to: onSpring))
        parts.append(label(.spine, labelX, face - cut / 2 + 7, anchor: "end"))
        parts.append(leader(from: Point(x: labelX + 4, y: face - cut / 2), to: Point(x: spineLeft + 8, y: face - cut / 2)))
        return parts
    }

    // MARK: 3. Folds

    /// The whole serpentine with its runs numbered from the arm tip, the fold count, and one fold gap
    /// marked with its width. The gap is one that is open at the right.
    private static func folds(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let spring = springOf(v, layout)
        let s = foldsScale
        let view = View(ox: 190, oy: 278, scale: s)
        var parts = drawSpring(spring, view, color: OverviewDiagram.orange, runs: 0..<spring.folds, turns: 0..<(spring.folds - 1))
        let leftEdge = view.x(-spring.width / 2)
        for i in 0..<spring.folds {
            parts.append(SVG.text(leftEdge - 12, view.y(spring.runCenterY(i)) + 7, size: textSize, String(i + 1),
                                  bold: true, anchor: "end", fill: ink, [("data-run-number", String(i + 1))]))
        }
        // A gap that is open at the right is the odd ones, whose turn is on the left
        let wish = Double(spring.folds - 2) / 2
        let odd = (0..<(spring.folds - 1)).filter { !spring.turnIsRight($0) }
        let k = odd.min { abs(Double($0) - wish) < abs(Double($1) - wish) } ?? 0
        let upper = view.y(spring.runY(k).upper), lower = view.y(spring.runY(k + 1).lower)
        let rightEdge = view.x(spring.width / 2)
        let x = rightEdge + 30
        let runEnd = view.x(max(spring.runCenterline(k).x0, spring.runCenterline(k).x1))
        parts.append(extensionLine("fold-gap", Point(x: runEnd + 4, y: upper), Point(x: x + 8, y: upper)))
        parts.append(extensionLine("fold-gap", Point(x: runEnd + 4, y: lower), Point(x: x + 8, y: lower)))
        parts += dimensionLine("fold-gap", Point(x: x, y: upper), Point(x: x, y: lower))
        parts.append(SVG.text(x + 14, (upper + lower) / 2 - 6, size: textSize, "Fold gap (\(HolderPart.foldGap.number))",
                              fill: ink, [("class", "label")]))
        parts.append(dimensionText("fold-gap", x + 14, (upper + lower) / 2 + 20, "g = \(value(spring.gap)) mm"))
        parts.append(SVG.text(x + 14, 120, size: 24, "\(v.folds) folds", bold: true, fill: ink, [("class", "count")]))
        return parts
    }

    // MARK: 4. Spring edge margin

    /// The working arm the margin diagram shows: the first one, from the left, with a guide gap at
    /// its left side.
    static func marginSlot(_ layout: SprueHolderLayout) -> Int {
        let g = layout.input.guideClearance
        return (layout.workingSlots(of: .a) + layout.workingSlots(of: .b)).sorted()
            .first { abs(layout.gaps[$0 - 1] - g) < 1e-9 } ?? layout.workingSlots(of: .a)[0]
    }

    /// A working arm and its spring in the top view, with the margin between the edge of the arm and
    /// the ends of the runs marked on both sides, and the guide gap beside the arm as a thin line.
    private static func springEdgeMargin(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let spring = springOf(v, layout)
        let s = marginScale
        let view = View(ox: 280, oy: 226, scale: s)
        let k = marginSlot(layout)
        let half = layout.owner(of: k), neighbour = layout.owner(of: k - 1)
        let armWidth = layout.armWidth * s
        let armLeft = view.x(0) - armWidth / 2, armRight = armLeft + armWidth
        let guide = layout.gaps[k - 1] * s
        let bottom = view.y(0) + 26
        let fill = OverviewDiagram.color(of: half)
        var parts: [String] = []
        // The neighbouring arm of the other half, beside the guide gap
        parts.append(SVG.rect(armLeft - guide - 40, 90, 40, bottom - 90, [("fill", OverviewDiagram.color(of: neighbour)), ("fill-opacity", "0.3")]))
        parts.append(SVG.rect(armLeft - guide, 90, guide, bottom - 90, [("fill", "#7A808B"), ("data-role", "guide-gap")]))
        parts.append(SVG.rect(armLeft, view.y(0), armWidth, bottom - view.y(0), [("fill", fill), ("data-role", "arm")]))
        parts += drawSpring(spring, view, color: fill, runs: 0..<2, turns: 0..<2)
        parts.append(fade(.down, x: armLeft - guide - 41, y: bottom - 22, width: armWidth + guide + 42, height: 23))
        // The second turn goes on past the sheet: fade it out from its middle
        let turnY = view.y(spring.turnCenter(1).y), topY = view.y(spring.runCenterY(2)) - 4
        parts.append(fade(.up, x: armLeft + 1, y: topY, width: armWidth - 2, height: turnY - topY))
        // The margins, above
        let rowY = 84.0
        let runLeft = view.x(-spring.width / 2), runRight = view.x(spring.width / 2)
        for (id, edgeX, endX, endY) in [
            ("margin-left", armLeft, runLeft, view.y(spring.turnCenter(1).y)),
            ("margin-right", armRight, runRight, view.y(spring.turnCenter(0).y)),
        ] as [(String, Double, Double, Double)] {
            let side = id == "margin-left" ? "left" : "right"
            parts.append(SVG.line(edgeX, bottom, edgeX, rowY - 6, [
                ("stroke", mid), ("stroke-width", "1.1"), ("stroke-dasharray", "5 3"),
                ("data-arm-edge", side), ("data-extension", id),
            ]))
            parts.append(extensionLine(id, Point(x: endX, y: endY), Point(x: endX, y: rowY - 6)))
            parts += dimensionLine(id, Point(x: edgeX, y: rowY), Point(x: endX, y: rowY))
            parts.append(dimensionText(id, (edgeX + endX) / 2, rowY - 12, "\(value(v.springMargin)) mm", anchor: "middle"))
        }
        // The guide gap
        let gapTop = Point(x: armLeft - guide / 2, y: bottom - 6)
        parts.append(leader(from: Point(x: gapTop.x, y: bottom + 12), to: gapTop))
        parts.append(label(.guideGap, 40, bottom + 30))
        return parts
    }

    // MARK: 5. Opening travel

    /// The section along the first working arm of half A in the installed position, with the two
    /// faces touching: the pad of half A, the jaw bar of half B floating over the arm, and the
    /// opening travel between the front face of the pad and the back of that bar.
    private static func openingTravel(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = travelScale
        let sA = shift(v, .a, .installed), sB = shift(v, .b, .installed)
        let crop = Crop(x: Interval(-0.5, layout.backY(of: .a) + sA + 2.5), z: Interval(-0.5, layout.jawTopZ + 0.5))
        let view = View(ox: 40, oy: 252, scale: s)
        var parts = [note(.installed)] + ySection(v, layout, view, crop, .installed)
        parts.append(fadeRight(x: view.x(crop.x.upper) - 24, y: view.y(v.height) - 1, width: 26, height: v.height * s + 2))
        // The stop face: the front of the pad, which meets the back of the other bar
        let front = view.x(layout.padFront(of: .a) + sA), back = view.x(layout.backY(of: .b) + sB)
        parts.append(SVG.line(front, view.y(layout.jawBottomZ), front, view.y(layout.crestZ),
                              [("stroke", ink), ("stroke-width", "3"), ("data-role", "stop-face")]))
        // The travel: extension lines carry the pad front and the bar back up to a dimension line
        let top = view.y(layout.jawTopZ), y = top - 18
        parts.append(extensionLine("travel", Point(x: front, y: view.y(layout.crestZ) - 3), Point(x: front, y: y - 8)))
        parts.append(extensionLine("travel", Point(x: back, y: top - 3), Point(x: back, y: y - 8)))
        parts += dimensionLine("travel", Point(x: front, y: y), Point(x: back, y: y))
        // A short dimension carries its arrowheads outside, on tails that reach 22 units past the end
        let textX = back + (back - front < 30 ? 28 : 14)
        parts.append(dimensionText("travel", textX, y + 7, "Opening travel = \(value(v.openingTravel)) mm"))
        // Labels: the clamp gap at the right, the pad and the jaw bar from below
        let clampY = view.y(layout.jawTopZ - 4)
        let clampX = view.x(layout.faceY(of: .a) + sA)
        let rightX = view.x(crop.x.upper) + 16
        parts.append(leader(from: Point(x: rightX - 4, y: clampY), to: Point(x: clampX, y: clampY)))
        parts.append(label(.clampGap, rightX, clampY + 6))
        let labelY = view.y(0) + 36
        let padX = view.x(layout.padFront(of: .a) * 0.3 + sA)
        parts.append(leader(from: Point(x: padX, y: labelY - 22), to: Point(x: padX, y: view.y(v.height * 0.6))))
        parts.append(label(.pad, padX, labelY, anchor: "middle"))
        let barX = view.x(layout.backboneY(of: .b).center + sB)
        parts.append(leader(from: Point(x: barX, y: labelY - 22), to: Point(x: barX, y: view.y(layout.jawBottomZ + 1.5))))
        parts.append(label(.jawBar, barX, labelY, anchor: "middle"))
        return parts
    }
}

extension DiagramFiles {
    /// Writes the help diagrams at the default input into `directory`, one `help-<id>.svg` each, and
    /// returns the files in the order of `HelpCatalog.entries` (text-only entries have none). The files are package resources, so the
    /// directory is the root of the `SprueHolderModels` target.
    @discardableResult
    public static func writeHelp(to directory: URL) throws -> [URL] {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return try HelpCatalog.entries.compactMap { entry in
            guard let file = entry.file, let diagram = entry.diagram else { return nil }
            let url = directory.appendingPathComponent(file)
            try ParameterDiagrams.svg(for: diagram, input: .defaults)!.write(to: url, atomically: true, encoding: .utf8)
            return url
        }
    }
}
