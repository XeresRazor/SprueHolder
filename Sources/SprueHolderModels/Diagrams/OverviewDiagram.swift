import Foundation

/// The overview sheet: one SVG that labels every part of the holder with the numbers of the
/// glossary (`HolderPart`). Every dimension is computed from `SprueHolderLayout`, `RearProfile`,
/// `JawDesign` and the input; only the callout positions and margins are chosen here. The main
/// views are drawn at 8 px per mm, the two details larger.
///
/// The sheet has six views:
/// 1. The top view of the base with both jaws seated, squeezed open by half the opening travel, so
///    the clamp gap and the springs are both easy to read. The tab slots lie under the jaw bars and
///    are drawn dashed.
/// 2. A section along Y through the first working arm of half A: the rear curves, the skins and
///    their keys, both jaw bars, the tab of half A through its slot, the clamp gap, the opening
///    travel and the stop.
/// 3. The jaw of half A seen from its face side, with the face cut away at the left.
/// 4. A skin key and its key slot, with the skin lifted off the core.
/// 5. A plain tab in its tab slot, seen along Y, with the slot clearance beside it.
/// 6. The middle label slot of half A with a label seated, in the raised form: a section through
///    the slot center and a plan section at the detent, with the label drawn out of its slot.
public struct OverviewDiagram: Sendable {
    public static let scale = 8.0
    /// The top view shows the base squeezed open by the preload plus this fraction of the opening travel.
    /// At the printed position the two jaws would overlap by the preload, and a fully squeezed
    /// base closes the fold gaps of the springs.
    public static let openFraction = SprueHolderDesign.defaultPreviewOpening
    /// The scale of View 4, the skin key.
    static let keyScale = 32.0
    /// The scale of View 5, the tab.
    static let tabScale = 24.0
    /// How far View 5 shows the bar above its bottom, in mm.
    static let tabDetailWindowAbove = 1.4

    static let canvasWidth = 1400.0
    static let calloutRadius = 11.0
    static let calloutSpacing = 28.0
    /// The squeeze axis arrows at the left of the top view.
    static let arrowX = 24.0
    static let arrowLength = 110.0

    public let input: SprueHolderInput
    let layout: SprueHolderLayout
    let jaw: JawDesign
    let profile: RearProfile
    /// The share of the opening travel the top view is open by, 0...1.
    public let opening: Double
    /// How far the base is squeezed in the top view and the section.
    public let squeeze: Double

    public init(input: SprueHolderInput = .defaults, opening: Double = SprueHolderDesign.defaultPreviewOpening) {
        let valid = input.validated()
        self.input = valid
        layout = SprueHolderLayout(valid)
        jaw = JawDesign(layout: layout)
        profile = RearProfile(layout)
        let clamped = min(max(opening, 0), 1)
        self.opening = clamped
        squeeze = SprueHolderDesign(layout: layout).assemblySqueeze(opening: clamped)
    }

    // MARK: Colors

    static let blue = "#4C78C8"
    static let orange = "#E08A2E"
    static let gray = "#C9CED6"
    static let red = "#D1495B"
    static let skin = "#3B3B42"
    static let ink = "#222222"
    static let mid = "#555555"
    static let light = "#999999"
    /// The label plate and its tail in View 6, and the text hull under the raised text.
    static let plate = "#DCDFE4"
    static let hull = "#9AA1AC"

    static func color(of half: Half) -> String { half == .a ? blue : orange }
    static func name(of half: Half) -> String { half == .a ? "a" : "b" }

    // MARK: Geometry of the sheet

    struct Point { var x: Double; var y: Double }

    enum Side { case left, right, top, bottom }

    struct Request {
        let part: HolderPart
        let anchor: Point
        /// A different place along the column than the anchor's, when the leader should be steered.
        var along: Double?
    }

    struct Callout {
        let part: HolderPart
        let anchor: Point
        let center: Point
    }

    /// Positions `values` along a column so that neighbours are at least `spacing` apart, keeping
    /// them as close to their wish as possible and inside the bounds.
    static func spread(_ wish: [Double], spacing: Double, lower: Double, upper: Double) -> [Double] {
        var p = wish
        guard !p.isEmpty else { return p }
        p[0] = max(p[0], lower)
        for i in 1..<p.count { p[i] = max(p[i], p[i - 1] + spacing) }
        if p[p.count - 1] > upper {
            p[p.count - 1] = upper
            for i in stride(from: p.count - 2, through: 0, by: -1) { p[i] = min(p[i], p[i + 1] - spacing) }
        }
        return p
    }

    /// Callouts in a row or column: circles on the line `line`, spread along it.
    static func place(_ requests: [Request], side: Side, line: Double, lower: Double, upper: Double,
                      avoiding forbidden: ClosedRange<Double>? = nil) -> [Callout] {
        let vertical = side == .left || side == .right
        let sorted = requests.sorted {
            ($0.along ?? (vertical ? $0.anchor.y : $0.anchor.x)) < ($1.along ?? (vertical ? $1.anchor.y : $1.anchor.x))
        }
        let wish = sorted.map { $0.along ?? (vertical ? $0.anchor.y : $0.anchor.x) }
        var positions = spread(wish, spacing: calloutSpacing, lower: lower, upper: upper)
        // Keep a stretch of the column free, for a marker that sits there: push circles past it
        if let forbidden {
            for _ in 0...positions.count {
                var moved = false
                for i in positions.indices where positions[i] > forbidden.lowerBound && positions[i] < forbidden.upperBound {
                    positions[i] = forbidden.upperBound
                    moved = true
                }
                if !moved { break }
                positions = spread(positions, spacing: calloutSpacing, lower: lower, upper: upper)
            }
        }
        return zip(sorted, positions).map { request, position in
            Callout(part: request.part, anchor: request.anchor,
                    center: vertical ? Point(x: line, y: position) : Point(x: position, y: line))
        }
    }

    static func render(_ callout: Callout) -> String {
        let c = callout.center, a = callout.anchor
        let dx = a.x - c.x, dy = a.y - c.y
        let length = max((dx * dx + dy * dy).squareRoot(), 0.001)
        let start = Point(x: c.x + dx / length * calloutRadius, y: c.y + dy / length * calloutRadius)
        let number = String(callout.part.number)
        let inner = [
            SVG.element("title", [], SVG.escape(callout.part.name)),
            SVG.line(start.x, start.y, a.x, a.y, [("stroke", "#FFFFFF"), ("stroke-width", "3.6"), ("stroke-opacity", "0.85")]),
            SVG.line(start.x, start.y, a.x, a.y, [("stroke", ink), ("stroke-width", "1.2")]),
            SVG.circle(a.x, a.y, 2.6, [("fill", ink), ("stroke", "#FFFFFF"), ("stroke-width", "1")]),
            SVG.circle(c.x, c.y, calloutRadius, [("class", "callout-circle"), ("fill", "#FFFFFF"), ("stroke", ink), ("stroke-width", "1.4")]),
            SVG.text(c.x, c.y + 4.6, size: 13, number, bold: true, anchor: "middle", [("class", "callout-number")]),
        ].joined(separator: "\n")
        return SVG.element("g", [
            ("class", "callout"), ("data-part", number),
            ("data-anchor-x", SVG.num(a.x)), ("data-anchor-y", SVG.num(a.y)),
        ], "\n" + inner + "\n")
    }

    /// A line with an arrowhead at its end.
    static func arrow(from a: Point, to b: Point, width: Double = 2.2, role: String? = nil) -> String {
        let dx = b.x - a.x, dy = b.y - a.y
        let length = max((dx * dx + dy * dy).squareRoot(), 0.001)
        let ux = dx / length, uy = dy / length
        let head = min(10.0, length), half = 4.5
        let base = Point(x: b.x - ux * head, y: b.y - uy * head)
        let roleAttribute: [(String, String)] = role.map { [("data-role", $0)] } ?? []
        return SVG.line(a.x, a.y, base.x, base.y, [("stroke", ink), ("stroke-width", SVG.num(width))] + roleAttribute)
            + "\n" + SVG.polygon([
                (b.x, b.y),
                (base.x - uy * half, base.y + ux * half),
                (base.x + uy * half, base.y - ux * half),
            ], [("fill", ink)])
    }

    /// A double arrow between two points, pointing at both ends.
    static func doubleArrow(_ a: Point, _ b: Point, role: String) -> String {
        let mid = Point(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        return arrow(from: mid, to: a, width: 1.6, role: role) + "\n" + arrow(from: mid, to: b, width: 1.6, role: role)
    }

    /// A rectangle over `x` and `y` with quarter-circle corners of `radius` where `rounded` is
    /// true, in the order lower left, lower right, upper right, upper left (in the drawing's own
    /// coordinates, before any flip). The arcs have `steps` segments.
    static func roundedOutline(_ x: Interval, _ y: Interval, radius: Double, rounded: [Bool], steps: Int = 8) -> [(Double, Double)] {
        let r = max(0, min(radius, x.length / 2, y.length))
        let corners: [(cx: Double, cy: Double, x: Double, y: Double, start: Double)] = [
            (x.lower + r, y.lower + r, x.lower, y.lower, Double.pi),
            (x.upper - r, y.lower + r, x.upper, y.lower, 1.5 * Double.pi),
            (x.upper - r, y.upper - r, x.upper, y.upper, 0),
            (x.lower + r, y.upper - r, x.lower, y.upper, 0.5 * Double.pi),
        ]
        var points: [(Double, Double)] = []
        for (corner, round) in zip(corners, rounded) {
            if round && r > 0 {
                for k in 0...steps {
                    let a = corner.start + 0.5 * Double.pi * Double(k) / Double(steps)
                    points.append((corner.cx + r * cos(a), corner.cy + r * sin(a)))
                }
            } else {
                points.append((corner.x, corner.y))
            }
        }
        return points
    }

    /// The rounded rear corners of `half` in plan, in the order of `roundedOutline`.
    static func rearCorners(of half: Half) -> [Bool] { half == .a ? [true, true, false, false] : [false, false, true, true] }

    /// A convex outline of a part of `half` in plan, cut by the half's rounded rear corners as
    /// `BaseDesign` cuts them: a quarter circle of `SprueHolderLayout.rearCornerRadius` in each rear
    /// corner of the base, through whatever of the half lies there. `shift` moves the base along Y
    /// (the top view draws the halves squeezed). An outline clear of the corners comes back as given.
    static func cutByRearCorners(_ points: [(Double, Double)], _ layout: SprueHolderLayout, _ half: Half,
                                 shift: Double = 0, steps: Int = 16) -> [(Double, Double)] {
        let depth = layout.input.depth
        let ys = half == .a ? Interval(shift, shift + 2 * depth) : Interval(shift - depth, shift + depth)
        let clip = roundedOutline(Interval(0, layout.input.width), ys, radius: layout.rearCornerRadius,
                                  rounded: rearCorners(of: half), steps: steps)
        func side(_ a: (Double, Double), _ b: (Double, Double), _ p: (Double, Double)) -> Double {
            (b.0 - a.0) * (p.1 - a.1) - (b.1 - a.1) * (p.0 - a.0)
        }
        // Sutherland and Hodgman against each edge of the convex, counterclockwise outline
        var shape = points
        for (index, a) in clip.enumerated() {
            guard !shape.isEmpty else { break }
            let b = clip[(index + 1) % clip.count]
            guard hypot(b.0 - a.0, b.1 - a.1) > 1e-12 else { continue }
            var next: [(Double, Double)] = []
            for (k, current) in shape.enumerated() {
                let previous = shape[(k + shape.count - 1) % shape.count]
                let sp = side(a, b, previous), sc = side(a, b, current)
                let inPrevious = sp >= -1e-9, inCurrent = sc >= -1e-9
                if inPrevious != inCurrent {
                    let t = sp / (sp - sc)
                    next.append((previous.0 + t * (current.0 - previous.0), previous.1 + t * (current.1 - previous.1)))
                }
                if inCurrent { next.append(current) }
            }
            shape = next
        }
        // Drop repeated points
        return shape.enumerated().compactMap { k, p in
            let q = shape[(k + shape.count - 1) % shape.count]
            return shape.count > 1 && hypot(p.0 - q.0, p.1 - q.1) < 1e-9 ? nil : p
        }
    }

    /// The four corners of a rectangle, counterclockwise from the lower left.
    static func rectangle(_ x: Interval, _ y: Interval) -> [(Double, Double)] {
        [(x.lower, y.lower), (x.upper, y.lower), (x.upper, y.upper), (x.lower, y.upper)]
    }

    // MARK: Plan view geometry

    struct Plan {
        let diagram: OverviewDiagram
        let left = 110.0
        let top = 160.0

        var scale: Double { OverviewDiagram.scale }
        var layout: SprueHolderLayout { diagram.layout }
        var input: SprueHolderInput { diagram.input }
        var squeeze: Double { diagram.squeeze }
        /// The Y of the top edge of the squeezed base.
        var yMax: Double { input.depth - squeeze / 2 }
        var right: Double { left + input.width * scale }
        var bottom: Double { top + (input.depth - squeeze) * scale }

        func x(_ value: Double) -> Double { left + value * scale }
        func y(_ value: Double) -> Double { top + (yMax - value) * scale }

        /// How far a half has moved when the base is squeezed.
        func shift(_ half: Half) -> Double { (half == .a ? 1 : -1) * squeeze / 2 }

        func shifted(_ interval: Interval, _ half: Half) -> Interval {
            Interval(interval.lower + shift(half), interval.upper + shift(half))
        }

        func point(_ worldX: Double, _ worldY: Double) -> Point { Point(x: x(worldX), y: y(worldY)) }

        func rect(_ xs: Interval, _ ys: Interval, _ attributes: [(String, String)] = []) -> String {
            SVG.rect(x(xs.lower), y(ys.upper), xs.length * scale, ys.length * scale, attributes)
        }

        /// A polygon of world points.
        func polygon(_ points: [(Double, Double)], _ attributes: [(String, String)]) -> String {
            SVG.polygon(points.map { (x($0.0), y($0.1)) }, attributes)
        }

        /// The spring of every working arm at this squeeze.
        var spring: SpringDesign {
            SpringDesign(thickness: input.beamThickness, length: input.springLength - squeeze,
                         width: layout.armWidth - 2 * input.springMargin, folds: input.folds, height: input.height)
        }

        /// A point in the local frame of the spring of an arm in `slot` (x from the arm's center line,
        /// y from the spring's lower end), in sheet coordinates.
        func springPoint(of half: Half, slot: Int, _ local: (x: Double, y: Double)) -> Point {
            point(layout.slots[slot].center + local.x, layout.springY(of: half).lower + squeeze / 2 + local.y)
        }

        /// The centerline of the serpentine spring of an arm in `slot`, in sheet coordinates.
        func springPoints(of half: Half, slot: Int) -> [Point] {
            spring.centerline(arcSteps: 14).map { springPoint(of: half, slot: slot, $0) }
        }

        /// The world Y band between the back of half A's jaw bar and the front of half B's pad,
        /// where only the arms show.
        var bandBehindJawA: Interval {
            Interval(layout.backY(of: .a) + shift(.a), layout.padFront(of: .b) + shift(.b))
        }

        /// The world Y band between the back of half B's jaw bar and the front of half A's pad.
        var bandBehindJawB: Interval {
            Interval(layout.padFront(of: .a) + shift(.a), layout.backY(of: .b) + shift(.b))
        }

        /// The world Y band of the clamp gap, between the two faces.
        var clampBand: Interval {
            Interval(layout.faceY(of: .b) + shift(.b), layout.faceY(of: .a) + shift(.a))
        }
    }

    // MARK: Section geometry

    /// View 2: the section along Y through the first working arm of half A. The depth runs to the
    /// right (half A at the left), the height up. Every Y is a world Y of the squeezed base.
    struct Section {
        let diagram: OverviewDiagram
        let left = 110.0
        /// The sheet Y of the bed.
        let bed: Double

        var scale: Double { OverviewDiagram.scale }
        var layout: SprueHolderLayout { diagram.layout }
        var input: SprueHolderInput { diagram.input }
        var squeeze: Double { diagram.squeeze }

        var right: Double { x(input.depth - squeeze / 2) }
        var top: Double { z(layout.jawTopZ) }

        func shift(_ half: Half) -> Double { (half == .a ? 1 : -1) * squeeze / 2 }
        func x(_ worldY: Double) -> Double { left + (worldY - squeeze / 2) * scale }
        func z(_ value: Double) -> Double { bed - value * scale }

        /// A point of half `half` at a Y of the base at rest.
        func point(_ y: Double, _ zValue: Double, _ half: Half) -> Point { Point(x: x(y + shift(half)), y: z(zValue)) }

        /// A point of a profile of half A's frame, placed for `half`: half B's is the same profile
        /// turned 180 degrees about Z, which in this section is a mirror in Y.
        func point(_ p: ProfilePoint, _ half: Half) -> Point {
            point(half == .a ? p.y : input.depth - p.y, p.z, half)
        }

        func polygon(_ points: [ProfilePoint], _ half: Half, _ attributes: [(String, String)]) -> String {
            SVG.polygon(points.map { let q = point($0, half); return (q.x, q.y) }, attributes)
        }

        func rect(_ ys: Interval, _ zs: Interval, _ half: Half, _ attributes: [(String, String)]) -> String {
            SVG.rect(x(ys.lower + shift(half)), z(zs.upper), ys.length * scale, zs.length * scale, attributes)
        }
    }

    // MARK: The sheet

    var plan: Plan { Plan(diagram: self) }
    var sectionCaptionY: Double { plan.bottom + 84 }
    /// The room the section row needs above its bed: the tallest jaw, or the note beside it, so a
    /// wide section's callouts never run into the note on a short jaw.
    var sectionRowHeight: Double { layout.jawTopZ * Self.scale }
    var section: Section {
        Section(diagram: self, bed: sectionCaptionY + 66 + sectionRowHeight)
    }
    /// Below View 2 and below View 6 beside it.
    var jawCaptionY: Double { max(section.bed + 92, labelView.bottom + 34) }
    /// The sheet Y of z = 0 in View 3.
    /// The room View 3 and View 5 need above their bed: View 3 the jaw, View 5 the bar bottom with
    /// the caption above it, so a short jaw still leaves View 5 its caption.
    var jawRowHeight: Double {
        max(layout.jawTopZ * Self.scale, (layout.jawBottomZ + Self.tabDetailWindowAbove) * Self.tabScale - 30)
    }
    var jawBed: Double { jawCaptionY + 66 + jawRowHeight }

    public var canvasHeight: Double { jawBed + 72 }

    public var svg: String {
        let height = canvasHeight
        var out: [String] = []
        out.append(#"<?xml version="1.0" encoding="UTF-8"?>"#)
        out.append(SVG.element("svg", [
            ("xmlns", "http://www.w3.org/2000/svg"),
            ("width", SVG.num(Self.canvasWidth)), ("height", SVG.num(height)),
            ("viewBox", "0 0 \(SVG.num(Self.canvasWidth)) \(SVG.num(height))"),
            ("font-family", "Helvetica, Arial, sans-serif"),
        ], "\n" + body(height: height) + "\n"))
        return out.joined(separator: "\n") + "\n"
    }

    func body(height: Double) -> String {
        var parts: [String] = []
        parts.append(SVG.rect(0, 0, Self.canvasWidth, height, [("fill", "#FFFFFF")]))
        parts.append(SVG.text(40, 42, size: 28, "SprueHolder: parts of the holder", bold: true))
        parts.append(SVG.text(40, 66, size: 14,
                              "Default settings, drawn to scale at \(SVG.num(Self.scale)) px per mm, the details larger. The numbers match the parts glossary (docs/glossary.md).",
                              fill: Self.mid))
        parts.append(topView(plan))
        parts.append(sectionView(section))
        parts.append(jawView())
        parts.append(keyDetail())
        parts.append(tabDetail())
        parts.append(labelSlotView())
        parts.append(key())
        parts.append(note())
        parts.append(legend())
        return parts.joined(separator: "\n")
    }

    // MARK: View 1, the top view

    func topView(_ plan: Plan) -> String {
        let l = layout, s = Self.scale
        var shapes: [String] = []
        shapes.append(SVG.text(40, 96, size: 16, "View 1: top view of the base, drawn partly squeezed open", bold: true))

        for half in Half.allCases {
            let fill = Self.color(of: half), name = Self.name(of: half)
            // The arms from the inner edge of the spine to the tip, so the rounded rear corners of the
            // spine stay round
            let armY = plan.shifted(half == .a ? Interval(input.spineThickness, l.armY(of: .a).upper)
                                               : Interval(l.armY(of: .b).lower, input.depth - input.spineThickness), half)
            // The rear corners cut everything of the half that lies in them, as `BaseDesign` does
            let shift = plan.shift(half)
            func cut(_ points: [(Double, Double)]) -> [(Double, Double)] { Self.cutByRearCorners(points, l, half, shift: shift, steps: 8) }
            // Working arms
            for k in l.workingSlots(of: half) {
                let attributes = [("fill", fill), ("data-role", "arm"), ("data-half", name), ("data-slot", String(k))]
                let outline = Self.rectangle(l.slots[k], armY), shape = cut(outline)
                shapes.append(shape.count == 4 && zip(shape, outline).allSatisfy { $0 == $1 }
                              ? plan.rect(l.slots[k], armY, attributes) : plan.polygon(shape, attributes))
            }
            // The end arm, its tip rounded in plan
            let e = l.endSlot(of: half)
            let end = l.endArmY(of: half)
            let endY = plan.shifted(half == .a ? Interval(input.spineThickness, end.upper)
                                               : Interval(end.lower, input.depth - input.spineThickness), half)
            let tip = half == .a ? [false, false, true, true] : [true, true, false, false]
            shapes.append(plan.polygon(cut(Self.roundedOutline(l.slots[e], endY, radius: l.endArmTipRadius, rounded: tip)),
                                       [("fill", fill), ("data-role", "end-arm"), ("data-half", name), ("data-slot", String(e))]))
            // The spine, its rear corners rounded in plan
            shapes.append(plan.polygon(cut(Self.rectangle(Interval(0, input.width), plan.shifted(l.spineY(of: half), half))),
                                       [("fill", fill), ("data-role", "spine"), ("data-half", name)]))
        }
        // Springs: the true serpentine, drawn as wide as the beam
        for half in Half.allCases {
            for k in l.workingSlots(of: half) {
                let points = plan.springPoints(of: half, slot: k)
                let d = points.enumerated().map { "\($0.offset == 0 ? "M" : "L") \(SVG.num($0.element.x)) \(SVG.num($0.element.y))" }
                    .joined(separator: " ")
                shapes.append(SVG.element("path", [
                    ("d", d), ("fill", "none"), ("stroke", Self.color(of: half)),
                    ("stroke-width", SVG.num(input.beamThickness * s)), ("stroke-linejoin", "round"),
                    ("stroke-linecap", "butt"), ("data-role", "spring"), ("data-half", Self.name(of: half)),
                ]))
            }
        }
        // Pads: the skin seen from above, drawn see-through so the arm tips and springs below show
        for half in Half.allCases {
            let padY = plan.shifted(l.padY(of: half), half)
            shapes.append(plan.polygon(Self.cutByRearCorners(Self.rectangle(Interval(0, input.width), padY), l, half,
                                                             shift: plan.shift(half), steps: 8),
                                       [("fill", Self.skin), ("fill-opacity", "0.3"), ("stroke", Self.skin), ("stroke-width", "2"),
                                        ("data-role", "pad"), ("data-half", Self.name(of: half))]))
        }
        // The jaws: the backbone behind, the face toward the clamp gap
        for half in Half.allCases {
            let name = Self.name(of: half)
            let backbone = plan.shifted(l.backboneY(of: half), half)
            let face = plan.shifted(half == .a ? Interval(l.faceY(of: .a), l.backboneY(of: .a).lower)
                                               : Interval(l.backboneY(of: .b).upper, l.faceY(of: .b)), half)
            shapes.append(plan.rect(Interval(0, input.width), backbone,
                                    [("fill", Self.gray), ("stroke", Self.mid), ("stroke-width", "0.8"),
                                     ("data-role", "backbone-plan"), ("data-half", name)]))
            shapes.append(plan.rect(Interval(0, input.width), face, [("fill", Self.red), ("data-role", "face-plan"), ("data-half", name)]))
        }
        // The tab slots under the jaw bars, dashed
        for half in Half.allCases {
            for k in l.workingSlots(of: half) {
                shapes.append(plan.rect(l.slotX(slot: k), plan.shifted(l.slotY(of: half), half),
                                        [("fill", "none"), ("stroke", Self.ink), ("stroke-width", "1.3"), ("stroke-dasharray", "4 2.5"),
                                         ("data-role", "tab-slot"), ("data-half", Self.name(of: half)), ("data-slot", String(k))]))
            }
        }
        // The clamp gap: a double arrow between the two faces, over the middle working arm of half A
        let gap = plan.clampBand
        let gapX = plan.x(clampArrowX)
        if gap.length > 0 {
            shapes.append(Self.doubleArrow(Point(x: gapX, y: plan.y(gap.upper) + 1), Point(x: gapX, y: plan.y(gap.lower) - 1), role: "clamp-arrow"))
        }

        // The base bracket
        let pad = 12.0
        shapes.append(SVG.rect(plan.left - pad, plan.top - pad, input.width * s + 2 * pad, plan.bottom - plan.top + 2 * pad,
                               [("fill", "none"), ("stroke", Self.mid), ("stroke-width", "1.4"), ("stroke-dasharray", "7 4"),
                                ("data-role", "base-bracket")]))
        // The section line, along Y through the first working arm of half A
        let cutX = plan.x(sectionX)
        shapes.append(SVG.line(cutX, plan.top - 22, cutX, plan.bottom + 22,
                               [("stroke", Self.ink), ("stroke-width", "1.2"), ("stroke-dasharray", "12 4 2 4"), ("data-role", "section-line")]))
        shapes.append(SVG.text(cutX, plan.top - 26, size: 16, "A", bold: true, anchor: "middle"))
        shapes.append(SVG.text(cutX, plan.bottom + 40, size: 16, "A", bold: true, anchor: "middle"))

        // The squeeze axis: two arrows toward each other
        let arrowX = Self.arrowX, arrowLength = Self.arrowLength
        shapes.append(Self.arrow(from: Point(x: arrowX, y: plan.top), to: Point(x: arrowX, y: plan.top + arrowLength), width: 3, role: "squeeze-arrow"))
        shapes.append(Self.arrow(from: Point(x: arrowX, y: plan.bottom), to: Point(x: arrowX, y: plan.bottom - arrowLength), width: 3, role: "squeeze-arrow"))

        return SVG.element("g", [("id", "view-top")], "\n" + (shapes + topCallouts(plan)).joined(separator: "\n") + "\n")
    }

    /// The X of section A-A: the center of the first working arm of half A.
    var sectionX: Double { layout.slots[layout.workingSlots(of: .a)[0]].center }

    /// The X of the clamp gap arrow in the top view: over the first working arm of half A, left of
    /// the section line, where the clamp gap callout ends.
    var clampArrowX: Double {
        let first = layout.slots[layout.workingSlots(of: .a)[0]]
        return first.lower + first.length * 0.25
    }

    func topCallouts(_ plan: Plan) -> [String] {
        let l = layout
        var callouts: [Callout] = []
        let leftLine = plan.left - 58, rightLine = plan.right + 56
        let topLine = plan.top - 46, bottomLine = plan.bottom + 42
        let slotsA = l.workingSlots(of: .a), slotsB = l.workingSlots(of: .b)
        let behindA = plan.bandBehindJawA, behindB = plan.bandBehindJawB, clamp = plan.clampBand

        // The first spring of half A, with anchors from its centerline
        let sd = plan.spring
        func onSpring(_ local: (x: Double, y: Double)) -> Point { plan.springPoint(of: .a, slot: slotsA[0], local) }
        let lastRun = sd.runCenterline(sd.folds - 1)
        let turnIndex = sd.folds >= 3 ? 1 : 0
        let turn = sd.turnCenter(turnIndex)
        // With 2 folds the turn and the fold gap callouts are on the same turn: the turn anchor moves
        // along the arc toward the first run, so the two leaders end at different heights
        let turnAngle = sd.folds >= 3 ? 0.0 : 50.0 * Double.pi / 180
        let turnSide = sd.turnIsRight(turnIndex) ? 1.0 : -1.0
        let turnPoint = (x: turn.x + turnSide * sd.turnRadius * cos(turnAngle), y: turn.y - sd.turnRadius * sin(turnAngle))

        // Left column
        var left: [Request] = []
        left.append(Request(part: .run, anchor: onSpring(((lastRun.x0 + lastRun.x1) / 2, lastRun.y))))
        left.append(Request(part: .turn, anchor: onSpring(turnPoint)))
        // A fold gap that is open to the left (gaps closed by a right turn: 0, 2, ...), halfway between the
        // left run end and the turn
        let gapIndex = sd.folds >= 4 ? 2 : 0
        let gapTurn = sd.turnCenter(gapIndex)
        left.append(Request(part: .foldGap, anchor: onSpring(((-sd.width / 2 + gapTurn.x) / 2, gapTurn.y))))
        // Half A and the clamp gap on the first working arm of half A, left of the section line
        let besideCut = clampArrowX
        left.append(Request(part: .clampGap, anchor: plan.point(besideCut, clamp.center)))
        left.append(Request(part: .halfA, anchor: plan.point(besideCut, behindB.center)))
        left.append(Request(part: .squeezeAxis, anchor: Point(x: Self.arrowX, y: plan.bottom - Self.arrowLength / 2)))
        callouts += Self.place(left, side: .left, line: leftLine, lower: plan.top + 6, upper: plan.bottom)

        // Right column
        var right: [Request] = []
        let lastB = l.slots[slotsB.last!]
        right.append(Request(part: .halfB, anchor: plan.point(lastB.center, behindA.center)))
        // The tab slot and the arm on the last working arm of half B, so their leaders stay short
        let slotX = l.slotX(slot: slotsB.last!)
        right.append(Request(part: .tabSlot, anchor: plan.point(slotX.upper - slotX.length * 0.2, plan.shifted(l.slotY(of: .b), .b).center)))
        right.append(Request(part: .arm, anchor: plan.point(lastB.center, clamp.center)))
        let endA = l.slots[l.endSlot(of: .a)]
        right.append(Request(part: .endArm, anchor: plan.point(endA.center, behindB.center)))
        // The spring: the outer arc of the first turn of the last spring of half B, which is a right
        // turn at the right of its arm. It is reached from the right column across the end arm of
        // half A only, and away from the arm tip and the spine the spring joins.
        let firstTurn = sd.turnCenter(0)
        let springAnchor = plan.springPoint(of: .b, slot: slotsB.last!,
                                            (firstTurn.x + (sd.turnIsRight(0) ? sd.turnRadius : -sd.turnRadius), firstTurn.y))
        right.append(Request(part: .spring, anchor: springAnchor))
        callouts += Self.place(right, side: .right, line: rightLine, lower: plan.top, upper: plan.bottom)

        // Top row: the spine, and the gaps seen behind the jaw bar of half A
        var top: [Request] = []
        let spineB = plan.shifted(l.spineY(of: .b), .b)
        top.append(Request(part: .spine, anchor: plan.point(input.width * 0.62, spineB.center)))
        let guideX = (l.slots[1].upper + l.slots[2].lower) / 2
        top.append(Request(part: .guideGap, anchor: plan.point(guideX, behindA.center)))
        top.append(Request(part: .reliefGap, anchor: plan.point(reliefGapX, behindA.center)))
        callouts += Self.place(top, side: .top, line: topLine, lower: plan.left + 40, upper: plan.right)
        // The base callout sits at the corner of its bracket
        callouts.append(Callout(part: .base, anchor: Point(x: plan.left - 12, y: plan.top - 12),
                                center: Point(x: plan.left - 44, y: plan.top - 44)))

        // Bottom row: the pad of half A, near its back edge, where it lies over the spine
        var bottom: [Request] = []
        let padBack = plan.shifted(l.padY(of: .a), .a).lower
        bottom.append(Request(part: .pad, anchor: plan.point(input.width * 0.62, padBack + min(1.5, input.spineThickness / 2))))
        callouts += Self.place(bottom, side: .bottom, line: bottomLine, lower: plan.left, upper: plan.right)
        return callouts.map(Self.render)
    }

    /// The X of the relief gap the top view calls out: the relief gap between two working arms
    /// nearest the middle, or the last gap when every inner gap is a guide gap.
    var reliefGapX: Double {
        let l = layout
        let relief = (1..<(l.slotCount - 2)).filter { abs(l.gaps[$0] - input.reliefClearance) < 1e-9 }
        let middle = Double(l.slotCount - 2) / 2
        let k = relief.min { abs(Double($0) - middle) < abs(Double($1) - middle) } ?? (l.slotCount - 2)
        return (l.slots[k].upper + l.slots[k + 1].lower) / 2
    }

    // MARK: View 2, the section along Y

    func sectionView(_ v: Section) -> String {
        let l = layout, s = Self.scale
        var shapes: [String] = []
        shapes.append(SVG.text(40, sectionCaptionY, size: 16,
                               "View 2: section A-A along Y through a working arm of half A, half A at the left", bold: true))
        // The bed
        shapes.append(SVG.line(v.left - 20, v.bed, v.right + 20, v.bed,
                               [("stroke", Self.light), ("stroke-width", "1"), ("data-role", "section-bed")]))

        let core: [(String, String)] = []
        // Half A: the arm in front of the pad with its tab slot, and the pad core over the spine and
        // the arm root, which the rear curve shapes at the back
        shapes.append(v.rect(Interval(profile.padFront, l.armY(of: .a).upper), Interval(0, input.height), .a,
                             [("fill", Self.blue), ("data-role", "section-arm"), ("data-half", "a")]))
        shapes.append(v.polygon(profile.coreOutline, .a, [("fill", Self.blue)] + core + [("data-role", "section-core"), ("data-half", "a")]))
        shapes.append(v.rect(l.slotY(of: .a), Interval(0, input.height), .a,
                             [("fill", "#FFFFFF"), ("stroke", Self.ink), ("stroke-width", "0.8"), ("data-role", "section-slot")]))
        // Half B: the spine and the pad core, which bridges the lane of half A's arm above the
        // jaw bar bottom
        var outline = [ProfilePoint(y: 0, z: 0), ProfilePoint(y: input.spineThickness, z: 0),
                       ProfilePoint(y: input.spineThickness, z: l.jawBottomZ), ProfilePoint(y: profile.padFront, z: l.jawBottomZ)]
        outline += profile.coreSurface.dropLast().map { p in
            p.y > input.spineThickness ? ProfilePoint(y: p.y, z: max(p.z, l.jawBottomZ)) : p
        }
        shapes.append(v.polygon(outline, .b, [("fill", Self.orange)] + core + [("data-role", "section-core"), ("data-half", "b")]))

        // The spring of half A between its arm tip and the spine of half B: the cut crosses every run
        let spring = Plan(diagram: self).spring
        let springStart = l.springY(of: .a).lower + squeeze / 2
        for i in 0..<spring.folds {
            let y = springStart + spring.runCenterY(i)
            shapes.append(SVG.rect(v.x(y - input.beamThickness / 2), v.z(input.height), input.beamThickness * s, input.height * s,
                                   [("fill", Self.blue), ("data-role", "section-run")]))
        }

        // The skins with their keys, and the rear curves
        for half in Half.allCases {
            let name = Self.name(of: half)
            shapes.append(v.polygon(profile.plainRibbon, half, [("fill", Self.skin), ("data-role", "section-skin"), ("data-half", name)]))
            for tooth in profile.teeth {
                shapes.append(v.polygon(tooth, half, [("fill", Self.skin), ("data-role", "section-key"), ("data-half", name)]))
            }
            let curve = profile.curve().map { v.point($0, half) }
            shapes.append(SVG.element("polyline", [
                ("points", curve.map { "\(SVG.num($0.x)),\(SVG.num($0.y))" }.joined(separator: " ")),
                ("fill", "none"), ("stroke", Self.ink), ("stroke-width", "1.4"),
                ("data-role", "section-rear-curve"), ("data-half", name),
            ]))
        }

        // The jaws: half A's bar with its tab down its slot, half B's bar over half A's arm
        let barZ = Interval(l.jawBottomZ, l.jawTopZ)
        let outlined = [("stroke", Self.mid), ("stroke-width", "1")]
        for half in Half.allCases {
            let name = Self.name(of: half)
            shapes.append(v.rect(l.backboneY(of: half), barZ, half, [("fill", Self.gray)] + outlined + [("data-role", "section-bar"), ("data-half", name)]))
            if half == .a {
                shapes.append(v.rect(l.tabY(of: .a), Interval(l.tabBottomZ, l.jawBottomZ), .a,
                                     [("fill", Self.gray)] + outlined + [("data-role", "section-tab"), ("data-half", "a")]))
            }
            let faceY = half == .a ? Interval(l.faceY(of: .a), l.backboneY(of: .a).lower)
                                   : Interval(l.backboneY(of: .b).upper, l.faceY(of: .b))
            shapes.append(v.rect(faceY, barZ, half, [("fill", Self.red)] + outlined + [("data-role", "section-face"), ("data-half", name)]))
            // The horizontal grooves cut into the face from the face plane
            let depth = jaw.padHeight
            let grooveY = half == .a ? Interval(l.faceY(of: .a), l.faceY(of: .a) + depth) : Interval(l.faceY(of: .b) - depth, l.faceY(of: .b))
            for gz in jaw.horizontalGrooveZ {
                let zc = gz + l.tabBottomZ
                shapes.append(v.rect(grooveY, Interval(center: zc, length: input.grooveWidth), half,
                                     [("fill", "#FFFFFF"), ("data-role", "section-groove"), ("data-half", name)]))
            }
            // The lower rows of pads stop short of the face plane by the steps of the pad height
            for (row, z) in jaw.rowZ.enumerated() where input.padStyle != .circular && depth - jaw.rowHeight(row) > 1e-9 {
                let drop = depth - jaw.rowHeight(row)
                let dropY = half == .a ? Interval(l.faceY(of: .a), l.faceY(of: .a) + drop) : Interval(l.faceY(of: .b) - drop, l.faceY(of: .b))
                shapes.append(v.rect(dropY, Interval(z.lower + l.tabBottomZ, z.upper + l.tabBottomZ), half,
                                     [("fill", "#FFFFFF"), ("data-role", "section-row-step"), ("data-half", name), ("data-row", String(row + 1))]))
            }
        }

        // The stop: the front face of half A's pad, which meets the back of half B's bar
        let stopX = v.x(l.padFront(of: .a) + v.shift(.a))
        shapes.append(SVG.line(stopX, v.z(l.jawBottomZ), stopX, v.z(l.crestZ),
                               [("stroke", Self.ink), ("stroke-width", "3.2"), ("data-role", "stop-face")]))
        // The opening travel left at this squeeze, and the clamp gap
        let travelZ = (l.jawBottomZ + l.crestZ - input.skinThickness) / 2
        let backB = l.backY(of: .b) + v.shift(.b)
        if v.x(backB) - stopX > 4 {
            shapes.append(Self.doubleArrow(Point(x: stopX + 2, y: v.z(travelZ)), Point(x: v.x(backB) - 1, y: v.z(travelZ)), role: "travel-arrow"))
        }
        let clampZ = l.jawTopZ - 2
        let faceB = l.faceY(of: .b) + v.shift(.b), faceA = l.faceY(of: .a) + v.shift(.a)
        if v.x(faceA) - v.x(faceB) > 4 {
            shapes.append(Self.doubleArrow(Point(x: v.x(faceB) + 1, y: v.z(clampZ)), Point(x: v.x(faceA) - 1, y: v.z(clampZ)), role: "clamp-arrow"))
        }

        // Callouts
        var callouts: [Callout] = []
        let leftLine = v.left - 58, rightLine = v.right + 56
        let topLine = v.top - 32, bottomLine = v.bed + 38
        let a = Half.a, b = Half.b

        var left: [Request] = []
        let curve = profile.curve()
        left.append(Request(part: .rearCurve, anchor: v.point(curve[curve.count * 3 / 4], a)))
        // The key nearest the crest, so its leader passes above the rear curve's
        let tooth = profile.teeth[0]
        let toothCenter = ProfilePoint(y: tooth.map(\.y).reduce(0, +) / 4, z: tooth.map(\.z).reduce(0, +) / 4)
        left.append(Request(part: .skinKey, anchor: v.point(toothCenter, a)))
        left.append(Request(part: .pad, anchor: v.point(profile.padFront * 0.6, input.height + 1, a)))
        callouts += Self.place(left, side: .left, line: leftLine, lower: v.top, upper: v.bed + 10)

        var right: [Request] = []
        let offset = profile.offsetCurve()
        // Three quarters down the curve, or higher where the skin starts above that
        let skinEnd = offset.lastIndex { $0.z > l.skinStartZ + input.skinThickness } ?? 0
        let ribbonIndex = min(curve.count * 3 / 4, skinEnd)
        let ribbonMid = ProfilePoint(y: (curve[ribbonIndex].y + offset[ribbonIndex].y) / 2, z: (curve[ribbonIndex].z + offset[ribbonIndex].z) / 2)
        right.append(Request(part: .rearSkin, anchor: v.point(ribbonMid, b)))
        callouts += Self.place(right, side: .right, line: rightLine, lower: v.top, upper: v.bed + 10)

        var top: [Request] = []
        top.append(Request(part: .crest, anchor: v.point(profile.padFront - 0.4, l.crestZ - 0.4, a)))
        top.append(Request(part: .backbone, anchor: v.point(l.backboneY(of: .b).center, l.jawTopZ - 3, b)))
        top.append(Request(part: .clampGap, anchor: Point(x: (v.x(faceA) + v.x(faceB)) / 2, y: v.z(clampZ))))
        let faceAY = Interval(l.faceY(of: .a), l.backboneY(of: .a).lower)
        top.append(Request(part: .face, anchor: v.point(faceAY.center, l.jawTopZ - 4.5, a)))
        callouts += Self.place(top, side: .top, line: topLine, lower: v.left, upper: v.right)

        var bottom: [Request] = []
        bottom.append(Request(part: .openingTravel, anchor: Point(x: (stopX + v.x(backB)) / 2, y: v.z(travelZ))))
        bottom.append(Request(part: .tab, anchor: v.point(l.tabY(of: .a).center, (l.tabBottomZ + input.height) / 2, a)))
        callouts += Self.place(bottom, side: .bottom, line: bottomLine, lower: v.left, upper: v.right)

        return SVG.element("g", [("id", "view-section")], "\n" + (shapes + callouts.map(Self.render)).joined(separator: "\n") + "\n")
    }

    // MARK: View 3, the jaw from the face side

    /// Where the face of View 3 starts: the face is cut away left of it to show the bar.
    var faceCutX: Double { layout.slots[1].upper }

    /// The X range of the bar outline at height `z` (installed), narrowed by the rounded top
    /// corners.
    func barSpan(atZ z: Double) -> Interval {
        let r = jaw.cornerRadius, top = layout.jawTopZ
        guard r > 0, z > top - r else { return Interval(0, input.width) }
        let dz = z - (top - r)
        let inset = r - (max(r * r - dz * dz, 0)).squareRoot()
        return Interval(inset, input.width - inset)
    }

    func jawView() -> String {
        let l = layout, s = Self.scale, p = plan
        func fx(_ x: Double) -> Double { p.x(x) }
        func fz(_ z: Double) -> Double { jawBed - z * s }
        var shapes: [String] = []
        shapes.append(SVG.text(40, jawCaptionY, size: 16,
                               "View 3: the jaw of half A from its face side, the face cut away at the left", bold: true))
        let barZ = Interval(l.jawBottomZ, l.jawTopZ)
        // The bar outline with its rounded top corners
        let bar = Self.roundedOutline(Interval(0, input.width), barZ, radius: jaw.cornerRadius, rounded: [false, false, true, true])
        shapes.append(SVG.polygon(bar.map { (fx($0.0), fz($0.1)) },
                                  [("fill", Self.gray), ("stroke", Self.mid), ("stroke-width", "1.2"), ("data-role", "jaw-bar")]))
        // The face over the bar, right of the cut
        let cut = faceCutX
        let face = [(cut, barZ.lower)] + bar.filter { $0.0 > cut } + [(cut, barZ.upper)]
        shapes.append(SVG.polygon(face.map { (fx($0.0), fz($0.1)) },
                                  [("fill", Self.red), ("stroke", Self.ink), ("stroke-width", "1.2"), ("data-role", "jaw-face")]))
        shapes.append(SVG.line(fx(cut), fz(barZ.lower), fx(cut), fz(barZ.upper),
                               [("stroke", Self.ink), ("stroke-width", "1.2"), ("stroke-dasharray", "4 2.5"), ("data-role", "cutaway")]))
        // The grooves, in the face only. Half A's jaw is turned, so its local X runs from the right.
        let grooveFill: [(String, String)] = [("fill", "#000000"), ("fill-opacity", "0.35")]
        let w = input.grooveWidth
        for xLocal in jaw.verticalGrooveX {
            let x = input.width - xLocal
            guard x - w / 2 > cut else { continue }
            let topZ = grooveTop(x, w)
            shapes.append(SVG.rect(fx(x - w / 2), fz(topZ), w * s, (topZ - barZ.lower) * s,
                                   grooveFill + [("data-role", "jaw-groove-vertical")]))
        }
        for zLocal in jaw.horizontalGrooveZ {
            let z = zLocal + l.tabBottomZ
            let span = barSpan(atZ: z + w / 2)
            shapes.append(SVG.rect(fx(cut), fz(z + w / 2), (span.upper - cut) * s, w * s,
                                   grooveFill + [("data-role", "jaw-groove-horizontal")]))
        }
        // The tabs, one per working arm of half A, plain blocks
        let tw = input.tabWidth
        for k in l.workingSlots(of: .a) {
            let c = l.slots[k].center
            shapes.append(SVG.rect(fx(c - tw / 2), fz(l.jawBottomZ), tw * s, (l.jawBottomZ - l.tabBottomZ) * s,
                                   [("fill", Self.gray), ("stroke", Self.mid), ("stroke-width", "1"), ("data-role", "jaw-tab")]))
        }
        // The bracket around the jaw
        let pad = 6.0
        shapes.append(SVG.rect(fx(0) - pad, fz(l.jawTopZ) - pad, input.width * s + 2 * pad, (l.jawTopZ - l.tabBottomZ) * s + 2 * pad,
                               [("fill", "none"), ("stroke", Self.mid), ("stroke-width", "1.2"), ("stroke-dasharray", "5 3"), ("data-role", "jaw-bracket")]))

        // Callouts
        var callouts: [Callout] = []
        let leftLine = p.left - 58, rightLine = p.right + 56
        let topLine = fz(l.jawTopZ) - 40, bottomLine = jawBed + 34
        callouts.append(Callout(part: .jaw, anchor: Point(x: fx(0) - pad, y: fz(l.jawTopZ) - pad),
                                center: Point(x: fx(0) - pad - 32, y: fz(l.jawTopZ) - pad - 28)))
        var left: [Request] = []
        left.append(Request(part: .jawBar, anchor: Point(x: fx(cut * 0.4), y: fz(barZ.center))))
        callouts += Self.place(left, side: .left, line: leftLine, lower: fz(l.jawTopZ), upper: jawBed)

        var right: [Request] = []
        // A land of the face between the last two vertical grooves, between two horizontal ones
        let grooves = jaw.verticalGrooveX.map { input.width - $0 }.filter { $0 - w / 2 > cut }.sorted()
        let landX = grooves.count >= 2 ? (grooves[grooves.count - 2] + grooves[grooves.count - 1]) / 2 : (cut + input.width) / 2
        let zs = [barZ.lower] + jaw.horizontalGrooveZ.map { $0 + l.tabBottomZ } + [barZ.upper]
        let lands = zip(zs, zs.dropFirst()).map { ($0 + $1) / 2 }
        right.append(Request(part: .face, anchor: Point(x: fx(landX), y: fz(lands[lands.count / 2]))))
        callouts += Self.place(right, side: .right, line: rightLine, lower: fz(l.jawTopZ), upper: jawBed + 10)

        var bottom: [Request] = []
        let lastTab = l.slots[l.workingSlots(of: .a).last!].center
        bottom.append(Request(part: .tab, anchor: Point(x: fx(lastTab), y: fz((l.tabBottomZ + l.jawBottomZ) / 2))))
        callouts += Self.place(bottom, side: .bottom, line: bottomLine, lower: p.left, upper: p.right)

        var top: [Request] = []
        if let g = grooves.first {
            top.append(Request(part: .groove, anchor: Point(x: fx(g), y: fz(lands.last!))))
        }
        callouts += Self.place(top, side: .top, line: topLine, lower: p.left + 40, upper: p.right)

        return SVG.element("g", [("id", "view-jaw")], "\n" + (shapes + callouts.map(Self.render)).joined(separator: "\n") + "\n")
    }

    /// The top of a vertical groove at `x` that runs into a rounded corner: the lower of the two
    /// edges' outline heights.
    func grooveTop(_ x: Double, _ w: Double) -> Double {
        let r = jaw.cornerRadius, top = layout.jawTopZ
        func height(_ edge: Double) -> Double {
            let fromSide = min(edge, input.width - edge)
            guard fromSide < r else { return top }
            let dx = r - max(fromSide, 0)
            return top - r + (max(r * r - dx * dx, 0)).squareRoot()
        }
        return min(height(x - w / 2), height(x + w / 2))
    }

    // MARK: View 4, a skin key

    /// How far View 4 lifts the skin off the core, in mm: the key is clear of the core.
    var keyLift: Double { input.keyDepth + 0.8 }

    /// The sheet point of View 4 where the core surface meets the middle of the key slot.
    var keyDetailOrigin: Point { Point(x: 880, y: 125 + (keyLift + input.skinThickness) * Self.keyScale) }

    func keyDetail() -> String {
        let s = Self.keyScale, o = keyDetailOrigin
        let k = input.keyDepth, skinT = input.skinThickness, lift = keyLift
        // Local frame: u along the curve, v outward from the core surface (up on the sheet)
        func pt(_ u: Double, _ v: Double) -> (Double, Double) { (o.x + u * s, o.y - v * s) }
        let halfLength = 2.4, coreDepth = k + 0.9
        var shapes: [String] = []
        shapes.append(SVG.text(800, 96, size: 16, "View 4: skin key, skin lifted, 4x", bold: true))
        shapes.append(SVG.polygon([pt(-halfLength, -coreDepth), pt(halfLength, -coreDepth), pt(halfLength, 0), pt(-halfLength, 0)],
                                  [("fill", Self.blue), ("stroke", Self.ink), ("stroke-width", "0.8"), ("data-role", "detail-core")]))
        let slot = RearProfile.tooth(center: ProfilePoint(y: 0, z: 0), along: ProfilePoint(y: 1, z: 0),
                                     inward: ProfilePoint(y: 0, z: -1), keyDepth: k)
        shapes.append(SVG.polygon(slot.map { pt($0.y, $0.z) },
                                  [("fill", "#FFFFFF"), ("stroke", Self.ink), ("stroke-width", "1"), ("data-role", "detail-key-slot")]))
        shapes.append(SVG.polygon([pt(-halfLength, lift), pt(halfLength, lift), pt(halfLength, lift + skinT), pt(-halfLength, lift + skinT)],
                                  [("fill", Self.skin), ("data-role", "detail-skin")]))
        shapes.append(SVG.polygon(slot.map { pt($0.y, $0.z + lift) }, [("fill", Self.skin), ("data-role", "detail-key")]))
        // The key goes into the slot
        let arrowX = o.x - (halfLength + 0.5) * s
        shapes.append(Self.arrow(from: Point(x: arrowX, y: pt(0, lift + skinT).1), to: Point(x: arrowX, y: pt(0, -k).1), width: 1.4))

        var callouts: [Callout] = []
        let rightLine = o.x + halfLength * s + 44
        var right: [Request] = []
        right.append(Request(part: .rearSkin, anchor: Point(x: pt(halfLength * 0.6, 0).0, y: pt(0, lift + skinT / 2).1)))
        right.append(Request(part: .skinKey, anchor: Point(x: pt(0.2, 0).0, y: pt(0, lift - k / 2).1)))
        right.append(Request(part: .keySlot, anchor: Point(x: pt(0.2, 0).0, y: pt(0, -k / 2).1)))
        callouts += Self.place(right, side: .right, line: rightLine, lower: pt(0, lift + skinT).1 - 10, upper: pt(0, -coreDepth).1 + 14)
        return SVG.element("g", [("id", "view-key-detail")], "\n" + (shapes + callouts.map(Self.render)).joined(separator: "\n") + "\n")
    }

    // MARK: View 5, a tab in its slot

    var tabDetailCaptionY: Double { jawCaptionY }

    func tabDetail() -> String {
        let l = layout, s = Self.tabScale
        let k = l.workingSlots(of: .a)[0]
        let arm = l.slots[k], slot = l.slotX(slot: k), c = arm.center
        // The slot with the arm walls beside it, and the gaps and neighbours when the arm is narrow
        let window = Interval(slot.lower - 2.0, slot.upper + 2.0)
        let windowTop = l.jawBottomZ + Self.tabDetailWindowAbove
        let left = 1180.0 - window.length * s - 40, bed = jawBed
        func x(_ value: Double) -> Double { left + (value - window.lower) * s }
        func z(_ value: Double) -> Double { bed - value * s }
        var shapes: [String] = []
        shapes.append(SVG.text(left - 40, tabDetailCaptionY, size: 16, "View 5: tab in its slot, 3x", bold: true))
        // The arm of half A with its slot, and the neighbouring arms inside the window
        for n in [k - 1, k, k + 1] {
            guard let xs = l.slots[n].intersection(window) else { continue }
            let half = l.owner(of: n)
            shapes.append(SVG.rect(x(xs.lower), z(input.height), xs.length * s, input.height * s,
                                   [("fill", Self.color(of: half))] + (n == k ? [("data-role", "detail-arm")] : [])))
        }
        shapes.append(SVG.rect(x(slot.lower), z(input.height), slot.length * s, input.height * s,
                               [("fill", "#FFFFFF"), ("stroke", Self.ink), ("stroke-width", "0.8"), ("data-role", "detail-slot")]))
        // The tab and the bottom of the bar
        let tw = input.tabWidth
        shapes.append(SVG.rect(x(window.lower), z(windowTop), window.length * s, (windowTop - l.jawBottomZ) * s,
                               [("fill", Self.gray), ("stroke", Self.mid), ("stroke-width", "1"), ("data-role", "detail-bar")]))
        shapes.append(SVG.rect(x(c - tw / 2), z(l.jawBottomZ), tw * s, (l.jawBottomZ - l.tabBottomZ) * s,
                               [("fill", Self.gray), ("stroke", Self.mid), ("stroke-width", "1"), ("data-role", "detail-tab")]))
        shapes.append(SVG.line(x(window.lower) - 10, bed, x(window.upper) + 10, bed, [("stroke", Self.light), ("stroke-width", "1")]))

        var callouts: [Callout] = []
        let rightLine = x(window.upper) + 40, leftLine = x(window.lower) - 40
        var right: [Request] = []
        right.append(Request(part: .tabSlot, anchor: Point(x: x(c + tw / 4), y: z(l.tabBottomZ / 2))))
        callouts += Self.place(right, side: .right, line: rightLine, lower: z(windowTop), upper: bed + 20)
        var leftRequests: [Request] = []
        leftRequests.append(Request(part: .tab, anchor: Point(x: x(c - tw / 4), y: z((l.tabBottomZ + input.height) / 2 + 1))))
        callouts += Self.place(leftRequests, side: .left, line: leftLine, lower: z(windowTop), upper: bed + 20)
        return SVG.element("g", [("id", "view-tab-detail")], "\n" + (shapes + callouts.map(Self.render)).joined(separator: "\n") + "\n")
    }

    // MARK: View 6, a label slot and a seated label

    /// The geometry of View 6: the middle label slot of half A at the page's Label clearance, with a
    /// label seated in it in the raised form, from `LabelSlots` and `LabelDesign`. The label is an
    /// I, whose section through the slot center cuts it along its whole height, on a hull of the same outline,
    /// so the section shows the text, the hull and the border as they are. With Label slots off the
    /// view draws the slot the base would have.
    struct LabelView {
        let diagram: OverviewDiagram
        /// The scale of View 6.
        static let scale = 12.0
        /// The character of the label.
        static let character = "I"
        /// The width of the I of the label font at the cap height, as `LabelDesignTests` measures it.
        static let characterWidth = 2.0
        /// How far the plan section draws the label out of its slot, toward the back, so the
        /// label groove and its dimples show.
        static let lift = 3.0
        /// The window of the section along Y: behind the back of the raised face, and into the pad.
        static let behind = 6.8
        static let intoPad = 3.0
        /// The half window of the plan section along X, from the slot center.
        static let halfWidth = 8.0
        /// The plan section reaches into the pad this far past the spine.
        static let planInto = 1.5

        var profile: RearProfile { diagram.profile }
        var layout: SprueHolderLayout { diagram.layout }
        var input: SprueHolderInput { diagram.input }
        var slot: LabelSlots { LabelSlots(profile: profile, clearance: input.labelClearance) }
        var label: LabelDesign { LabelDesign(profile: profile, text: Self.character, style: .raised) }
        /// The X of the slot: the middle one of half A.
        var slotX: Double { input.width / 2 }
        /// The height of the plan section: the center of the label detent bumps.
        var planZ: Double { SprueHolderLimits.labelLedgeZ + SprueHolderLimits.labelBumpAboveLedge }
        /// The far end of the section window, into the pad.
        var windowY: Double { input.spineThickness + Self.intoPad }

        // Placement on the sheet: below the key, right of View 2 and its caption
        let left = 800.0
        let captionY = 628.0
        var captionX: Double { left - 44 }
        var sectionBed: Double { captionY + 40 + layout.crestZ * Self.scale }
        var planCaptionY: Double { sectionBed + 32 }
        var planTop: Double { planCaptionY + 22 }
        var planBottom: Double { planTop + (planYMax + Self.behind) * Self.scale }
        var bottom: Double { planBottom }
        var planYMax: Double { input.spineThickness + Self.planInto }
        var planCenterX: Double { left + (Self.behind + windowY) * Self.scale / 2 }

        /// A point of the section, world (y, z) of half A.
        func section(_ p: ProfilePoint) -> (Double, Double) {
            (left + (p.y + Self.behind) * Self.scale, sectionBed - p.z * Self.scale)
        }

        /// A point of the plan section, x from the slot center and the world y of half A.
        func plan(_ x: Double, _ y: Double) -> (Double, Double) {
            (planCenterX + x * Self.scale, planTop + (planYMax - y) * Self.scale)
        }

        // The rear curve and the plate back

        /// The rear curve from the crest to the bed, in the samples the label back follows.
        var curve: [ProfilePoint] { profile.curve(samples: LabelDesign.curveSamples) }

        /// The plate back from the bed to the crest: the rear curve moved out by the back gap along
        /// its normal.
        var back: [ProfilePoint] {
            let c = curve, g = SprueHolderLimits.labelBackGap
            return c.indices.map { i -> ProfilePoint in
                let a = c[max(i - 1, 0)], b = c[min(i + 1, c.count - 1)]
                let dy = b.y - a.y, dz = b.z - a.z, n = max((dy * dy + dz * dz).squareRoot(), 1e-12)
                // The tangent runs from the crest to the bed; the outward normal is (t.z, -t.y)
                return ProfilePoint(y: c[i].y + g * dz / n, z: c[i].z - g * dy / n)
            }.reversed()
        }

        /// Where a polyline first crosses a line `f(p) = 0`, from `f < 0` to `f >= 0` or back.
        static func crossing(_ line: [ProfilePoint], _ f: (ProfilePoint) -> Double) -> (index: Int, point: ProfilePoint)? {
            for i in 0..<(line.count - 1) {
                let a = f(line[i]), b = f(line[i + 1])
                if (a < 0) != (b < 0) {
                    let t = a / (a - b)
                    return (i, ProfilePoint(y: line[i].y + t * (line[i + 1].y - line[i].y), z: line[i].z + t * (line[i + 1].z - line[i].z)))
                }
            }
            return nil
        }

        /// The part of a closed polygon where `f >= 0`, by Sutherland and Hodgman.
        static func clipped(_ polygon: [ProfilePoint], _ f: (ProfilePoint) -> Double) -> [ProfilePoint] {
            var result: [ProfilePoint] = []
            for (k, current) in polygon.enumerated() {
                let previous = polygon[(k + polygon.count - 1) % polygon.count]
                let a = f(previous), b = f(current)
                if (a >= 0) != (b >= 0) {
                    let t = a / (a - b)
                    result.append(ProfilePoint(y: previous.y + t * (current.y - previous.y), z: previous.z + t * (current.z - previous.z)))
                }
                if b >= 0 { result.append(current) }
            }
            return result
        }

        /// How far a point lies on the bed side of the skin's end face at the strip top.
        func stripSide(_ p: ProfilePoint) -> Double {
            let s = profile.section(atY: profile.spineThickness)
            return (p.y - s.point.y) * s.tangent.y + (p.z - s.point.z) * s.tangent.z
        }

        // The label in the section

        var lean: Double { SprueHolderLimits.labelLean * .pi / 180 }
        /// Up the face, and out of it.
        var up: ProfilePoint { ProfilePoint(y: sin(lean), z: cos(lean)) }
        var out: ProfilePoint { ProfilePoint(y: -cos(lean), z: sin(lean)) }

        func move(_ p: ProfilePoint, _ alongUp: Double, _ alongOut: Double) -> ProfilePoint {
            ProfilePoint(y: p.y + alongUp * up.y + alongOut * out.y, z: p.z + alongUp * up.z + alongOut * out.z)
        }

        /// The bottom and the top of the face, and its center.
        var faceBottom: ProfilePoint { label.faceBottom }
        var faceTop: ProfilePoint { move(faceBottom, label.plateHeight, 0) }
        var faceCenter: ProfilePoint { move(faceBottom, label.plateHeight / 2, 0) }

        /// The plate in the section: the face, the bottom at the bed margin to the back, the back up
        /// to the top edge, square to the face, and the top edge back to the face.
        var plateSection: [ProfilePoint] {
            let b = back, bed = SprueHolderLimits.labelBedMargin
            guard let low = Self.crossing(b, { $0.z - bed }) else { return [] }
            let top = faceTop
            // The top edge runs from the face top into the label, square to the face
            guard let high = Self.crossing(b, { ($0.y - top.y) * up.y + ($0.z - top.z) * up.z }) else { return [] }
            return [faceBottom, low.point] + Array(b[(low.index + 1)...high.index]) + [high.point, top]
        }

        /// The tail in the section: the wedge between the plate back and the tip plane, from the slot
        /// ledge to where the back reaches the tip plane.
        var tailSection: [ProfilePoint] {
            let b = back, ledge = SprueHolderLimits.labelLedgeZ, tip = SprueHolderLimits.labelTipY
            guard let low = Self.crossing(b, { $0.z - ledge }), let high = Self.crossing(b, { $0.y - tip }) else { return [] }
            return [low.point, ProfilePoint(y: tip, z: ledge), high.point] + Array(b[(low.index + 1)...high.index]).reversed()
        }

        /// A band on the face along `range` up the face (from its center), from `from` to `to` out
        /// of it.
        func band(_ range: Interval, out from: Double, _ to: Double) -> [ProfilePoint] {
            let c = faceCenter
            return [move(c, range.lower, from), move(c, range.upper, from), move(c, range.upper, to), move(c, range.lower, to)]
        }

        var textRange: Interval { Interval(center: 0, length: LabelText.capHeight) }
        var hullSection: [ProfilePoint] { band(textRange, out: 0, label.hullHeight) }
        var textSection: [ProfilePoint] { band(textRange, out: label.hullHeight, label.hullHeight + label.raisedHeight) }
        var borderSections: [[ProfilePoint]] {
            let h = label.plateHeight / 2, w = label.borderWidth, t = label.hullHeight + label.raisedHeight
            return [band(Interval(-h, -h + w), out: 0, t), band(Interval(h - w, h), out: 0, t)]
        }

        // The base in the section

        /// The core of half A in the window: its outline with the strip, which reaches out to the
        /// rear curve below the strip top.
        var coreSection: [ProfilePoint] { Self.clipped(profile.coreOutline) { windowY - $0.y } }
        var stripSection: [ProfilePoint] { Self.clipped(Self.clipped(profile.plainRibbon, stripSide)) { windowY - $0.y } }
        var skinSection: [ProfilePoint] { Self.clipped(Self.clipped(profile.plainRibbon) { -stripSide($0) }) { windowY - $0.y } }
        var keySections: [[ProfilePoint]] {
            profile.teeth.map { Self.clipped($0) { -stripSide($0) } }.filter { $0.count >= 3 }
        }
        /// The groove at the slot center: in front of the floor, from the ledge to the runout.
        var grooveSection: [ProfilePoint] {
            let ledge = SprueHolderLimits.labelLedgeZ
            return [ProfilePoint(y: -1, z: ledge), ProfilePoint(y: slot.floorY, z: ledge),
                    ProfilePoint(y: slot.floorY, z: slot.runoutZ), ProfilePoint(y: -1, z: slot.runoutZ)]
        }
        /// The slot ledge: the core under the groove.
        var ledgeSection: [ProfilePoint] {
            Self.clipped(Self.clipped(profile.coreOutline) { SprueHolderLimits.labelLedgeZ - $0.z }) { slot.floorY - $0.y }
        }
        /// The cut under the pad at the slot, if the slot lies over the lane of one of half B's arms
        /// or over the relief over its end arm.
        var cutUnderPad: [ProfilePoint]? {
            let l = layout, x = slotX
            for k in l.workingSlots(of: .b) where l.slots[k - 1].upper < x && x < l.slots[k + 1].lower {
                return Self.clipped(profile.lane) { windowY - $0.y }
            }
            let e = l.endSlot(of: .b)
            let end = e == 0 ? Interval(0, l.slots[1].lower) : Interval(l.slots[e - 1].upper, input.width)
            if end.lower < x && x < end.upper { return Self.clipped(profile.endRelief) { windowY - $0.y } }
            return nil
        }

        // The plan section

        /// The rear curve and the core surface under the skin at the height of the plan section.
        var planCurveY: Double { Self.crossing(profile.curve(), { $0.z - planZ })?.point.y ?? 0 }
        var planCoreY: Double {
            planZ > profile.skinStartZ ? (Self.crossing(profile.offsetCurve(), { $0.z - planZ })?.point.y ?? planCurveY) : planCurveY
        }
        /// The plate back and the face at that height, before the lift.
        var planBackY: Double { Self.crossing(back, { $0.z - planZ })?.point.y ?? 0 }
        var planFaceY: Double { (label.front.offset - planZ * out.z) / out.y }

        /// The part of the circle of `radius` about `center` beyond the line `distance` from the
        /// center along `normal`, as a polygon.
        static func segment(center: (x: Double, y: Double), radius: Double, normal: (x: Double, y: Double), distance: Double) -> [(Double, Double)] {
            let half = acos(min(1, distance / radius)), axis = Foundation.atan2(normal.y, normal.x)
            return (0...24).map { k -> (Double, Double) in
                let a = axis - half + 2 * half * Double(k) / 24
                return (center.x + radius * cos(a), center.y + radius * sin(a))
            }
        }
    }

    var labelView: LabelView { LabelView(diagram: self) }

    func labelSlotView() -> String {
        let v = labelView, l = layout, L = SprueHolderLimits.self
        let lift = LabelView.lift
        func poly(_ points: [ProfilePoint], _ attributes: [(String, String)]) -> String {
            SVG.polygon(points.map(v.section), attributes)
        }
        func planPoly(_ points: [(Double, Double)], _ attributes: [(String, String)]) -> String {
            SVG.polygon(points.map { v.plan($0.0, $0.1) }, attributes)
        }
        func planRect(_ x: Interval, _ y: Interval) -> [(Double, Double)] { Self.rectangle(x, y) }
        let edge = [("stroke", Self.ink), ("stroke-width", "0.8")]
        var shapes: [String] = []
        shapes.append(SVG.text(v.captionX, v.captionY, size: 16, "View 6: label slot, label seated, \(SVG.num(LabelView.scale / Self.scale))x", bold: true))
        shapes.append(SVG.text(v.captionX, v.captionY + 19, size: 13, "Raised form, section through the middle slot of half A", fill: Self.mid))

        // The section through the slot center
        let bed = v.sectionBed
        shapes.append(SVG.line(v.section(ProfilePoint(y: -LabelView.behind, z: 0)).0, bed, v.section(ProfilePoint(y: v.windowY, z: 0)).0 + 6, bed,
                               [("stroke", Self.light), ("stroke-width", "1")]))
        shapes.append(poly(v.coreSection, [("fill", Self.blue), ("data-role", "label-section-core")]))
        shapes.append(poly(v.stripSection, [("fill", Self.blue), ("data-role", "label-section-strip")]))
        shapes.append(poly(v.ledgeSection, [("fill", Self.blue), ("data-role", "label-ledge")]))
        if let cut = v.cutUnderPad {
            shapes.append(poly(cut, [("fill", "#FFFFFF"), ("data-role", "label-section-lane")]))
        }
        shapes.append(poly(v.skinSection, [("fill", Self.skin), ("data-role", "label-section-skin")]))
        for key in v.keySections {
            shapes.append(poly(key, [("fill", Self.skin), ("data-role", "label-section-key")]))
        }
        shapes.append(poly(v.grooveSection, [("fill", "#FFFFFF"), ("data-role", "label-section-groove")]))
        shapes.append(poly(v.tailSection, [("fill", Self.plate)] + edge + [("data-role", "label-section-tail")]))
        shapes.append(poly(v.plateSection, [("fill", Self.plate)] + edge + [("data-role", "label-section-plate")]))
        for border in v.borderSections {
            shapes.append(poly(border, [("fill", Self.plate)] + edge + [("data-role", "label-section-border")]))
        }
        shapes.append(poly(v.hullSection, [("fill", Self.hull)] + edge + [("data-role", "label-section-hull")]))
        shapes.append(poly(v.textSection, [("fill", Self.red)] + edge + [("data-role", "label-section-text")]))
        // The bracket around the label
        let labelPoints = (v.plateSection + v.tailSection + v.borderSections.flatMap { $0 }).map(v.section)
        let pad = 5.0
        let bx0 = labelPoints.map(\.0).min()! - pad, bx1 = labelPoints.map(\.0).max()! + pad
        let by0 = labelPoints.map(\.1).min()! - pad, by1 = labelPoints.map(\.1).max()! + pad
        shapes.append(SVG.rect(bx0, by0, bx1 - bx0, by1 - by0,
                               [("fill", "none"), ("stroke", Self.mid), ("stroke-width", "1.1"), ("stroke-dasharray", "5 3"), ("data-role", "label-bracket")]))

        // The plan section at the detent, the label drawn out of its slot
        // Right of the callouts of the section, which may reach down beside it
        shapes.append(SVG.text(v.left - 10, v.planCaptionY, size: 13,
                               "Plan section at the detent, z \(SVG.num(v.planZ)), label \(SVG.num(lift)) mm out", fill: Self.mid))
        let w = LabelView.halfWidth, strip = L.labelStripWidth / 2
        let yc = v.planCurveY, yo = v.planCoreY, yTop = v.planYMax
        shapes.append(planPoly(planRect(Interval(-w, w), Interval(yo, yTop)), [("fill", Self.blue), ("data-role", "label-plan-core")]))
        shapes.append(planPoly(planRect(Interval(-strip, strip), Interval(yc, yo)), [("fill", Self.blue), ("data-role", "label-plan-strip")]))
        if yo - yc > 1e-6 {
            for side in [Interval(-w, -strip), Interval(strip, w)] {
                shapes.append(planPoly(planRect(side, Interval(yc, yo)), [("fill", Self.skin), ("data-role", "label-plan-skin")]))
            }
        }
        let s = v.slot
        let groove = [(-s.grooveHalfWidth(atY: yc), yc), (s.grooveHalfWidth(atY: yc), yc),
                      (s.floorWidth / 2, s.floorY), (-s.floorWidth / 2, s.floorY)]
        shapes.append(planPoly(groove, [("fill", "#FFFFFF"), ("data-role", "label-plan-groove")]))
        let flank = L.labelBumpRadius - L.labelBumpHeight
        for side in [-1.0, 1.0] {
            let c = LabelSlots.bumpCenter(side: side), n = LabelSlots.flankNormal(side: side)
            let dimple = LabelView.segment(center: (c.x, c.y), radius: s.dimpleRadius, normal: (n.x, n.y), distance: flank + s.clearance / 2)
            shapes.append(planPoly(dimple, [("fill", "#FFFFFF"), ("data-role", "label-plan-dimple")]))
        }
        // The label, moved back by the lift: the plate, the border and the I, the tail and its bumps
        let yb = v.planBackY - lift, yf = v.planFaceY - lift
        let raised = v.label.hullHeight + v.label.raisedHeight
        let half = L.labelPlateWidth / 2, border = v.label.borderWidth
        let tail = [(-LabelSlots.tailHalfWidth(atY: v.planBackY), yb), (LabelSlots.tailHalfWidth(atY: v.planBackY), yb),
                    (L.labelTipWidth / 2, L.labelTipY - lift), (-L.labelTipWidth / 2, L.labelTipY - lift)]
        shapes.append(planPoly(tail, [("fill", Self.plate)] + edge + [("data-role", "label-plan-tail")]))
        for side in [-1.0, 1.0] {
            let c = LabelSlots.bumpCenter(side: side), n = LabelSlots.flankNormal(side: side)
            let bump = LabelView.segment(center: (c.x, c.y - lift), radius: L.labelBumpRadius, normal: (n.x, n.y), distance: flank)
            shapes.append(planPoly(bump, [("fill", Self.plate)] + edge + [("data-role", "label-plan-bump")]))
        }
        shapes.append(planPoly(planRect(Interval(-half, half), Interval(yf, yb)), [("fill", Self.plate)] + edge + [("data-role", "label-plan-plate")]))
        for side in [Interval(-half, -half + border), Interval(half - border, half)] {
            shapes.append(planPoly(planRect(side, Interval(yf - raised, yf)), [("fill", Self.plate)] + edge + [("data-role", "label-plan-border")]))
        }
        let iw = LabelView.characterWidth / 2
        shapes.append(planPoly(planRect(Interval(-iw, iw), Interval(yf - v.label.hullHeight, yf)), [("fill", Self.hull)] + edge + [("data-role", "label-plan-hull")]))
        shapes.append(planPoly(planRect(Interval(-iw, iw), Interval(yf - raised, yf - v.label.hullHeight)), [("fill", Self.red)] + edge + [("data-role", "label-plan-text")]))

        // Callouts
        func at(_ p: ProfilePoint) -> Point { let q = v.section(p); return Point(x: q.0, y: q.1) }
        func atPlan(_ x: Double, _ y: Double) -> Point { let q = v.plan(x, y); return Point(x: q.0, y: q.1) }
        var callouts: [Callout] = []
        let sectionLeft = v.section(ProfilePoint(y: -LabelView.behind, z: 0)).0
        let sectionRight = v.section(ProfilePoint(y: v.windowY, z: 0)).0
        let top = v.sectionBed - l.crestZ * LabelView.scale
        let leftLine = sectionLeft - 40
        var left: [Request] = []
        left.append(Request(part: .label, anchor: Point(x: bx0, y: by0), along: by0 + 4))
        left.append(Request(part: .border, anchor: at(v.move(v.faceBottom, border / 2, raised * 0.6))))
        left.append(Request(part: .labelText, anchor: at(v.move(v.faceCenter, -2, v.label.hullHeight + v.label.raisedHeight / 2))))
        left.append(Request(part: .textHull, anchor: at(v.move(v.faceCenter, 2.5, v.label.hullHeight / 2))))
        left.append(Request(part: .labelPlate, anchor: at(v.move(v.faceCenter, 1, -0.9))))
        // Clear of the caption of View 2, which reaches under this column
        let caption = (sectionCaptionY - 16 - Self.calloutRadius)...(sectionCaptionY + 4 + Self.calloutRadius)
        callouts += Self.place(left, side: .left, line: leftLine, lower: by0 + 4, upper: bed + 30, avoiding: caption)
        var right: [Request] = []
        right.append(Request(part: .tail, anchor: at(ProfilePoint(y: (L.labelTipY + 1.2) / 2, z: 3.5))))
        right.append(Request(part: .slotLedge, anchor: at(ProfilePoint(y: s.floorY - 0.6, z: L.labelLedgeZ / 2))))
        callouts += Self.place(right, side: .right, line: sectionRight + 40, lower: top, upper: bed + 6)

        var planLeft: [Request] = []
        // The label groove below the dimples, so the dimple's callout sits above it
        planLeft.append(Request(part: .labelSlot, anchor: atPlan(0, yc + 0.3 * (s.floorY - yc))))
        let dimpleCenter = LabelSlots.bumpCenter(side: -1)
        planLeft.append(Request(part: .detentDimple, anchor: atPlan(dimpleCenter.x - flank - s.clearance / 2 - 0.12, dimpleCenter.y)))
        callouts += Self.place(planLeft, side: .left, line: v.plan(-w, 0).0 - 40, lower: v.planTop, upper: v.planBottom)
        var planRight: [Request] = []
        planRight.append(Request(part: .labelStrip, anchor: atPlan(strip - 0.6, (yc + yo) / 2)))
        let bumpCenter = LabelSlots.bumpCenter(side: 1)
        planRight.append(Request(part: .detentBump, anchor: atPlan(bumpCenter.x + flank + 0.12, bumpCenter.y - lift)))
        planRight.append(Request(part: .tail, anchor: atPlan(0.8, (yb + L.labelTipY - lift) / 2)))
        callouts += Self.place(planRight, side: .right, line: v.plan(w, 0).0 + 40, lower: v.planTop, upper: v.planBottom)

        return SVG.element("g", [("id", "view-label")], "\n" + (shapes + callouts.map(Self.render)).joined(separator: "\n") + "\n")
    }

    // MARK: Key and legend

    /// Formats a length with one decimal at most, without trailing zeros: 4.5, 3, 1.5.
    static func mm(_ value: Double) -> String {
        var text = String(format: "%.1f", value)
        if text.hasSuffix(".0") { text.removeLast(2) }
        return text
    }

    /// What the top view and the section show, with the numbers from the input.
    public var stateNote: String {
        let percent = Int((opening * 100).rounded())
        let left = input.openingTravel + input.preload - squeeze
        return "Drawn partly squeezed open (\(percent) percent of the opening travel, \(Self.mm(squeeze)) mm of squeeze): "
            + "this is not the printed rest position. At rest the jaw faces overlap by the \(Self.mm(input.preload)) mm preload. "
            + "The jaws are open by \(Self.mm(squeeze - input.preload)) mm, and the pads stop against the jaw bars after \(Self.mm(left)) mm more."
    }

    /// Breaks text into lines no wider than `width` by the width estimate.
    static func wrap(_ text: String, width: Double, size: Double) -> [String] {
        var lines: [String] = []
        var current = ""
        for word in text.split(separator: " ") {
            let candidate = current.isEmpty ? String(word) : current + " " + word
            if SVG.estimatedWidth(of: candidate, size: size) > width, !current.isEmpty {
                lines.append(current)
                current = String(word)
            } else {
                current = candidate
            }
        }
        if !current.isEmpty { lines.append(current) }
        return lines
    }

    func key() -> String {
        let x0 = 800.0
        var y = 330.0
        var parts: [String] = []
        parts.append(SVG.text(x0, y, size: 16, "Colors and lines", bold: true))
        y += 26
        let swatches: [(String, Double, String)] = [
            (Self.blue, 1, HolderPart.halfA.name), (Self.orange, 1, HolderPart.halfB.name),
            (Self.skin, 1, HolderPart.rearSkin.name), (Self.skin, 0.3, "\(HolderPart.pad.name), seen through"),
            (Self.gray, 1, HolderPart.backbone.name), (Self.red, 1, HolderPart.face.name),
            (Self.plate, 1, "\(HolderPart.labelPlate.name) and \(HolderPart.tail.name.lowercased()) (View 6)"),
            (Self.hull, 1, "\(HolderPart.textHull.name) (View 6)"),
            (Self.red, 1, "\(HolderPart.labelText.name) (View 6)"),
        ]
        for swatch in swatches {
            parts.append(SVG.rect(x0, y - 12, 26, 16, [("fill", swatch.0), ("fill-opacity", SVG.num(swatch.1)), ("stroke", Self.mid), ("stroke-width", "0.8")]))
            parts.append(SVG.text(x0 + 38, y, size: 14, swatch.2))
            y += 24
        }
        parts.append(SVG.line(x0, y - 4, x0 + 26, y - 4, [("stroke", Self.ink), ("stroke-width", "1.3"), ("stroke-dasharray", "4 2.5")]))
        parts.append(SVG.text(x0 + 38, y, size: 14, "\(HolderPart.tabSlot.name), under the jaw bar"))
        y += 24
        parts.append(SVG.line(x0, y - 4, x0 + 26, y - 4, [("stroke", Self.ink), ("stroke-width", "3.2")]))
        parts.append(SVG.text(x0 + 38, y, size: 14, "Stop face of the pad (View 2)"))
        return SVG.element("g", [("id", "key")], "\n" + parts.joined(separator: "\n") + "\n")
    }

    static let sectionNote = "Section A-A is the line A in View 1. The opening travel is the room between the stop face and the other jaw bar at rest."

    /// The width of the note's lines: the legend column right of View 5's callouts.
    static let noteWidth = 186.0
    /// The left edge of the note, clear of View 5's callouts.
    static let noteX = 1200.0

    /// The note, in the legend column below the legend.
    func note() -> String {
        let x0 = Self.noteX
        var y = legendBottom + 34
        var parts: [String] = []
        for line in Self.wrap(stateNote, width: Self.noteWidth, size: 13) {
            parts.append(SVG.text(x0, y, size: 13, line, fill: Self.mid, [("class", "key-note")]))
            y += 18
        }
        y += 6
        for line in Self.wrap(Self.sectionNote, width: Self.noteWidth, size: 13) {
            parts.append(SVG.text(x0, y, size: 13, line, fill: Self.mid))
            y += 18
        }
        return SVG.element("g", [("id", "note")], "\n" + parts.joined(separator: "\n") + "\n")
    }

    /// The spacing of the legend: before a group heading and between two entries.
    static let legendGroupSpacing = 23.0
    static let legendLineSpacing = 19.0

    /// The baseline of the last legend entry.
    var legendBottom: Double {
        96 + 12 + Double(HolderPart.Group.allCases.count) * Self.legendGroupSpacing
            + Double(HolderPart.allCases.count) * Self.legendLineSpacing
    }

    func legend() -> String {
        let x0 = 1170.0
        var y = 96.0
        var parts: [String] = []
        parts.append(SVG.text(x0, y, size: 16, "Parts", bold: true))
        y += 12
        for group in HolderPart.Group.allCases {
            y += Self.legendGroupSpacing
            parts.append(SVG.text(x0, y, size: 13, group.title, bold: true, [("class", "legend-group")]))
            for part in HolderPart.parts(in: group) {
                y += Self.legendLineSpacing
                parts.append(SVG.element("text", [
                    ("x", SVG.num(x0 + 8)), ("y", SVG.num(y)), ("font-size", "13"), ("fill", Self.ink),
                    ("data-legend", String(part.number)),
                ], "<tspan font-weight=\"bold\">\(part.number)</tspan> \(SVG.escape(part.name))"))
            }
        }
        return SVG.element("g", [("id", "legend")], "\n" + parts.joined(separator: "\n") + "\n")
    }
}

/// Writes the generated documents.
public enum DiagramFiles {
    /// Writes `diagrams/overview.svg` and `glossary.md` under `directory`, and returns the files.
    @discardableResult
    public static func write(to directory: URL) throws -> [URL] {
        let diagrams = directory.appendingPathComponent("diagrams")
        try FileManager.default.createDirectory(at: diagrams, withIntermediateDirectories: true)
        let overview = diagrams.appendingPathComponent("overview.svg")
        let glossary = directory.appendingPathComponent("glossary.md")
        try OverviewDiagram(input: .defaults).svg.write(to: overview, atomically: true, encoding: .utf8)
        try Glossary.markdown().write(to: glossary, atomically: true, encoding: .utf8)
        return [overview, glossary]
    }
}
