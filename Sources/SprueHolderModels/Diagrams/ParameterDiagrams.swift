import Foundation

/// The diagrams behind the `?` button of the parameters: one SVG per parameter, 560 by 360 px, drawn
/// from `SprueHolderLayout`, `SpringDesign` and the input like the overview sheet. Each shows one
/// dimension with a dimension line, extension lines and the value from the input. This file has the
/// frame, the shared drawing helpers and the Springs diagrams; `BaseFrameDiagrams.swift`,
/// `JawDiagrams.swift`, `GrooveDiagrams.swift` and `SnapFitDiagrams.swift` have the Base frame, the
/// Jaw head and insert, the Jaw face grooves and the Snap fit diagrams.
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
    public static let lengthScale = 11.0
    public static let foldsScale = 14.0
    public static let marginScale = 22.0
    public static let travelScale = 7.0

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
                ?? grooveDiagram(id, v, layout) ?? snapFitDiagram(id, v, layout) else { return nil }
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

    /// A label with a leader line that ends in a dot on the part.
    static func leader(from a: Point, to b: Point) -> String {
        SVG.line(a.x, a.y, b.x, b.y, [("stroke", ink), ("stroke-width", "1.2")])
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

    /// The arm and its spring in the top view, with the margin between the edge of the arm and the
    /// ends of the runs marked on both sides, and the guide gap beside the arm as a thin line.
    private static func springEdgeMargin(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let spring = springOf(v, layout)
        let s = marginScale
        let view = View(ox: 280, oy: 226, scale: s)
        let armWidth = layout.armWidth * s
        let armLeft = view.x(0) - armWidth / 2, armRight = armLeft + armWidth
        let guide = v.guideClearance * s
        let bottom = view.y(0) + 26
        var parts: [String] = []
        // The neighbouring arm of the other half, beside the guide gap
        parts.append(SVG.rect(armLeft - guide - 40, 90, 40, bottom - 90, [("fill", OverviewDiagram.orange), ("fill-opacity", "0.3")]))
        parts.append(SVG.rect(armLeft - guide, 90, guide, bottom - 90, [("fill", "#7A808B"), ("data-role", "guide-gap")]))
        parts.append(SVG.rect(armLeft, view.y(0), armWidth, bottom - view.y(0), [("fill", OverviewDiagram.blue), ("data-role", "arm")]))
        parts += drawSpring(spring, view, color: OverviewDiagram.blue, runs: 0..<2, turns: 0..<2)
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

    /// The top view around the jaw heads in the installed state, with the two faces touching: the
    /// pad of half A, the back wall of the head of half B and the opening travel between them.
    private static func openingTravel(_ v: SprueHolderInput, _ layout: SprueHolderLayout) -> [String] {
        let s = travelScale
        // The installed state: squeezed by the preload, so the faces touch
        let squeeze = v.preload
        let shiftA = squeeze / 2, shiftB = -squeeze / 2
        let x0 = layout.slots[1].lower
        func px(_ worldX: Double) -> Double { 30 + (worldX - x0) * s }
        func py(_ worldY: Double) -> Double { 280 - (worldY - 8) * s }
        func box(_ xs: Interval, _ ys: Interval, _ attributes: [(String, String)]) -> String {
            SVG.rect(px(xs.lower), py(ys.upper), xs.length * s, ys.length * s, attributes)
        }
        func shifted(_ i: Interval, _ d: Double) -> Interval { Interval(i.lower + d, i.upper + d) }
        let purple = OverviewDiagram.purple
        let headA = shifted(layout.headY(of: .a), shiftA), headB = shifted(layout.headY(of: .b), shiftB)
        let pad = shifted(layout.padY(of: .a), shiftA)
        var parts: [String] = []
        parts.append(SVG.text(24, 62, size: textSize, "Installed position: the jaws touch", fill: mid, [("class", "note")]))
        parts.append(box(layout.headX(of: .a), headA, [("fill", purple), ("fill-opacity", "0.38"), ("stroke", purple), ("stroke-width", "1.2"), ("data-role", "head-a")]))
        parts.append(box(layout.headX(of: .b), headB, [("fill", purple), ("fill-opacity", "0.38"), ("stroke", purple), ("stroke-width", "1.2"), ("data-role", "head-b")]))
        let padBox = Interval(max(pad.lower, 8), pad.upper)
        parts.append(box(layout.padX(of: .a), padBox, [("fill", OverviewDiagram.blue), ("data-role", "pad")]))
        parts.append(fade(.down, x: px(layout.padX(of: .a).lower) - 1, y: py(8) - 24, width: layout.padX(of: .a).length * s + 2, height: 25))
        // The inserts, face to face
        let faceX = Interval(center: layout.jawCenterX, length: v.faceWidth)
        let backboneA = Interval(layout.faceY(of: .a) + shiftA + v.faceLayer, layout.backY(of: .a) + shiftA)
        let faceA = Interval(layout.faceY(of: .a) + shiftA, layout.faceY(of: .a) + shiftA + v.faceLayer)
        let backboneB = Interval(layout.backY(of: .b) + shiftB, layout.faceY(of: .b) + shiftB - v.faceLayer)
        let faceB = Interval(layout.faceY(of: .b) + shiftB - v.faceLayer, layout.faceY(of: .b) + shiftB)
        let outline = [("stroke", mid), ("stroke-width", "0.8")]
        parts.append(box(faceX, backboneA, [("fill", OverviewDiagram.gray)] + outline))
        parts.append(box(faceX, backboneB, [("fill", OverviewDiagram.gray)] + outline))
        parts.append(box(faceX, faceA, [("fill", OverviewDiagram.red), ("data-role", "face-a")] + outline))
        parts.append(box(faceX, faceB, [("fill", OverviewDiagram.red), ("data-role", "face-b")] + outline))
        // The travel: extension lines carry the pad top and the back wall to a dimension line
        let padTop = py(pad.upper), wallBottom = py(headB.lower)
        let padRight = px(layout.padX(of: .a).upper), headRight = px(layout.headX(of: .b).upper)
        let x = 300.0
        parts.append(extensionLine("travel", Point(x: padRight + 4, y: padTop), Point(x: x + 8, y: padTop)))
        parts.append(extensionLine("travel", Point(x: headRight + 4, y: wallBottom), Point(x: x + 8, y: wallBottom)))
        parts += dimensionLine("travel", Point(x: x, y: wallBottom), Point(x: x, y: padTop))
        parts.append(dimensionText("travel", x + 14, (padTop + wallBottom) / 2 + 7, "Opening travel = \(value(v.openingTravel)) mm"))
        // Labels
        let clampY = py(layout.faceY(of: .a) + shiftA)
        parts.append(leader(from: Point(x: 368, y: clampY), to: Point(x: px(faceX.upper), y: clampY)))
        parts.append(label(.clampGap, 374, clampY + 6))
        parts.append(leader(from: Point(x: 296, y: wallBottom - 14), to: Point(x: px(layout.headX(of: .b).upper) - 14, y: wallBottom)))
        parts.append(label(.backWall, 300, wallBottom - 20))
        let padMid = (padTop + py(8)) / 2
        parts.append(leader(from: Point(x: px(layout.padX(of: .a).lower) - 10, y: padMid), to: Point(x: px(layout.padX(of: .a).lower) + 14, y: padMid)))
        parts.append(label(.pad, px(layout.padX(of: .a).lower) - 14, padMid + 7, anchor: "end"))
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
