import Foundation

/// The overview sheet: one SVG that labels every part of the holder with the numbers of the
/// glossary (`HolderPart`). Every dimension is computed from `LegacyLayout` and the input at a
/// fixed scale of 8 px per mm; only the callout positions and margins are chosen here.
///
/// The sheet has three views:
/// 1. The top view of the base, with both jaw inserts seated and the base squeezed open by half the
///    opening travel, so the clamp gap and the springs are both easy to read.
/// 2. A section along X through the plug of half A.
/// 3. The jaw insert from the front (the face) and from the side.
public struct OverviewDiagram: Sendable {
    public static let scale = 8.0
    /// The top view shows the base squeezed open by the preload plus this fraction of the opening travel.
    /// At the printed position the two inserts would overlap by the preload, and a fully squeezed
    /// base closes the fold gaps of the springs.
    public static let openFraction = SprueHolderDesign.defaultPreviewOpening

    static let canvasWidth = 1400.0
    static let calloutRadius = 11.0
    static let calloutSpacing = 28.0
    /// The squeeze axis arrows at the left of the top view.
    static let arrowX = 24.0
    static let arrowLength = 110.0

    public let input: SprueHolderInput
    let layout: LegacyLayout
    /// The share of the opening travel the top view is open by, 0...1.
    public let opening: Double
    /// How far the base is squeezed in the top view.
    public let squeeze: Double

    public init(input: SprueHolderInput = .defaults, opening: Double = SprueHolderDesign.defaultPreviewOpening) {
        let valid = input.validated()
        self.input = valid
        layout = LegacyLayout(valid)
        let clamped = min(max(opening, 0), 1)
        self.opening = clamped
        squeeze = SprueHolderDesign(valid).assemblySqueeze(opening: clamped)
    }

    // MARK: Colors

    static let blue = "#4C78C8"
    static let orange = "#E08A2E"
    static let purple = "#8E5CC8"
    static let gray = "#C9CED6"
    static let red = "#D1495B"
    static let ink = "#222222"
    static let mid = "#555555"
    static let light = "#999999"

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
    static func arrow(from a: Point, to b: Point, width: Double = 2.2) -> String {
        let dx = b.x - a.x, dy = b.y - a.y
        let length = max((dx * dx + dy * dy).squareRoot(), 0.001)
        let ux = dx / length, uy = dy / length
        let head = 10.0, half = 4.5
        let base = Point(x: b.x - ux * head, y: b.y - uy * head)
        return SVG.line(a.x, a.y, base.x, base.y, [("stroke", ink), ("stroke-width", SVG.num(width))])
            + "\n" + SVG.polygon([
                (b.x, b.y),
                (base.x - uy * half, base.y + ux * half),
                (base.x + uy * half, base.y - ux * half),
            ], [("fill", ink)])
    }

    // MARK: Plan view geometry

    struct Plan {
        let diagram: OverviewDiagram
        let left = 110.0
        let top = 160.0

        var scale: Double { OverviewDiagram.scale }
        var layout: LegacyLayout { diagram.layout }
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

        /// The spring of every arm at this squeeze.
        var spring: SpringDesign {
            SpringDesign(thickness: input.beamThickness, length: input.springLength - squeeze,
                         width: layout.armWidth - 2 * input.springMargin, folds: input.folds, height: input.height)
        }

        /// A point in the local frame of the spring of an arm in `slot` (x from the arm's center line,
        /// y from the arm tip), in sheet coordinates.
        func springPoint(of half: Half, slot: Int, _ local: (x: Double, y: Double)) -> Point {
            point(layout.slots[slot].center + local.x, layout.springY(of: half).lower + squeeze / 2 + local.y)
        }

        /// The centerline of the serpentine spring of an arm in `slot`, in sheet coordinates.
        func springPoints(of half: Half, slot: Int) -> [Point] {
            spring.centerline(arcSteps: 14).map { springPoint(of: half, slot: slot, $0) }
        }
    }

    // MARK: The sheet

    public var canvasHeight: Double {
        let plan = Plan(diagram: self)
        return section.baseY(plan) + 64
    }

    struct SectionLayout {
        func captionY(_ plan: Plan) -> Double { plan.bottom + 84 }
        func topY(_ plan: Plan, _ layout: LegacyLayout) -> Double { captionY(plan) + 62 }
        func baseY(_ plan: Plan) -> Double {
            topY(plan, plan.layout) + plan.layout.insertTopZ * plan.scale
        }
    }
    var section: SectionLayout { SectionLayout() }

    public var svg: String {
        let plan = Plan(diagram: self)
        let height = canvasHeight
        var out: [String] = []
        out.append(#"<?xml version="1.0" encoding="UTF-8"?>"#)
        out.append(SVG.element("svg", [
            ("xmlns", "http://www.w3.org/2000/svg"),
            ("width", SVG.num(Self.canvasWidth)), ("height", SVG.num(height)),
            ("viewBox", "0 0 \(SVG.num(Self.canvasWidth)) \(SVG.num(height))"),
            ("font-family", "Helvetica, Arial, sans-serif"),
        ], "\n" + body(plan, height: height) + "\n"))
        return out.joined(separator: "\n") + "\n"
    }

    func body(_ plan: Plan, height: Double) -> String {
        var parts: [String] = []
        parts.append(SVG.rect(0, 0, Self.canvasWidth, height, [("fill", "#FFFFFF")]))
        parts.append(SVG.text(40, 42, size: 28, "SprueHolder: parts of the holder", bold: true))
        parts.append(SVG.text(40, 66, size: 14,
                              "Default settings, drawn to scale at \(SVG.num(Self.scale)) px per mm. The numbers match the parts glossary (docs/glossary.md).",
                              fill: Self.mid))
        parts.append(topView(plan))
        parts.append(sectionView(plan))
        parts.append(insertViews(plan))
        parts.append(key(plan))
        parts.append(legend())
        return parts.joined(separator: "\n")
    }

    // MARK: View 1, the top view

    func topView(_ plan: Plan) -> String {
        let l = layout, s = Self.scale
        var shapes: [String] = []
        shapes.append(SVG.text(40, 96, size: 16, "View 1: top view of the base, drawn partly squeezed open", bold: true))

        // Arms and spines
        for half in Half.allCases {
            let fill = Self.color(of: half)
            let name = Self.name(of: half)
            shapes.append(plan.rect(Interval(0, input.width), plan.shifted(l.spineY(of: half), half),
                                    [("fill", fill), ("data-role", "spine"), ("data-half", name)]))
            for k in l.slotIndices(of: half) {
                shapes.append(plan.rect(l.slots[k], plan.shifted(l.armY(of: half), half),
                                        [("fill", fill), ("data-role", "arm"), ("data-half", name)]))
            }
        }
        // Springs: the true serpentine, stroked as wide as the beam
        for half in Half.allCases {
            for k in l.slotIndices(of: half) {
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
        // Pads
        for half in Half.allCases {
            let name = Self.name(of: half)
            shapes.append(plan.rect(l.padX(of: half), plan.shifted(l.padY(of: half), half),
                                    [("fill", Self.color(of: half)), ("data-role", "pad"), ("data-half", name),
                                     ("stroke", Self.ink), ("stroke-width", "1.4")]))
            shapes.append(plan.rect(l.padX(of: half), plan.shifted(l.padY(of: half), half),
                                    [("fill", "#000000"), ("fill-opacity", "0.22")]))
        }
        // Heads, legs, pockets and inserts
        for half in Half.allCases {
            let name = Self.name(of: half)
            let headX = l.headX(of: half), headY = plan.shifted(l.headY(of: half), half)
            shapes.append(plan.rect(headX, headY, [("fill", Self.purple), ("fill-opacity", "0.35"),
                                                   ("stroke", Self.purple), ("stroke-width", "1.6"),
                                                   ("data-role", "head"), ("data-half", name)]))
            for slot in l.legSlots(of: half) {
                let legX = l.slots[slot].intersection(headX)!
                let legY = plan.shifted(l.armY(of: half).intersection(l.headY(of: half))!, half)
                shapes.append(plan.rect(legX, legY, [("fill", Self.purple), ("fill-opacity", "0.55"),
                                                     ("data-role", "leg"), ("data-half", name)]))
            }
            let pocketY = plan.shifted(l.pocketY(of: half), half)
            shapes.append(plan.rect(l.pocketX, pocketY, [("fill", "#FFFFFF"), ("fill-opacity", "0.9"),
                                                         ("data-role", "pocket"), ("data-half", name)]))
            // The pocket is open at the front: only the sides and the back have a wall line
            let wallLine: [(String, String)] = [("stroke", Self.purple), ("stroke-width", "1.6")]
            let frontY = half == .a ? pocketY.lower : pocketY.upper
            let backY = half == .a ? pocketY.upper : pocketY.lower
            shapes.append(SVG.line(plan.x(l.pocketX.lower), plan.y(frontY), plan.x(l.pocketX.lower), plan.y(backY), wallLine))
            shapes.append(SVG.line(plan.x(l.pocketX.upper), plan.y(frontY), plan.x(l.pocketX.upper), plan.y(backY), wallLine))
            shapes.append(SVG.line(plan.x(l.pocketX.lower), plan.y(backY), plan.x(l.pocketX.upper), plan.y(backY), wallLine))

            // The insert: the backbone behind, the face toward the other half
            let faceX = Interval(center: l.jawCenterX, length: input.legacy.faceWidth)
            let faceY = l.faceY(of: half) + plan.shift(half)
            let backboneY = l.backY(of: half) + plan.shift(half)
            let faceRange = half == .a ? Interval(faceY, faceY + input.faceLayer) : Interval(faceY - input.faceLayer, faceY)
            let backboneRange = half == .a ? Interval(faceRange.upper, backboneY) : Interval(backboneY, faceRange.lower)
            shapes.append(plan.rect(faceX, backboneRange, [("fill", Self.gray), ("stroke", Self.mid), ("stroke-width", "0.8"),
                                                           ("data-role", "backbone-plan"), ("data-half", name)]))
            shapes.append(plan.rect(faceX, faceRange, [("fill", Self.red), ("data-role", "face-plan"), ("data-half", name)]))
        }
        // Exit shaft footprints
        let reach = l.plugReach
        for half in Half.allCases {
            let x = Interval(center: l.jawCenterX, length: 2 * reach.x)
            let y = Interval(center: l.plugCenterY(of: half) + plan.shift(half), length: 2 * reach.y)
            shapes.append(plan.rect(x, y, [("fill", "none"), ("stroke", Self.ink), ("stroke-width", "1.6"),
                                           ("stroke-dasharray", "4 2.5"), ("data-role", "exit-shaft"),
                                           ("data-half", Self.name(of: half))]))
        }
        // The clamp gap: a double arrow between the two faces
        let aEdge = l.faceY(of: .a) + plan.shift(.a)
        let bEdge = l.faceY(of: .b) + plan.shift(.b)
        let gapX = plan.x(l.jawCenterX)
        let gapMid = (plan.y(aEdge) + plan.y(bEdge)) / 2
        shapes.append(Self.arrow(from: Point(x: gapX, y: gapMid), to: Point(x: gapX, y: plan.y(aEdge) + 1), width: 1.6))
        shapes.append(Self.arrow(from: Point(x: gapX, y: gapMid), to: Point(x: gapX, y: plan.y(bEdge) - 1), width: 1.6))

        // The base bracket
        let pad = 12.0
        shapes.append(SVG.rect(plan.left - pad, plan.top - pad, input.width * s + 2 * pad, plan.bottom - plan.top + 2 * pad,
                               [("fill", "none"), ("stroke", Self.mid), ("stroke-width", "1.4"), ("stroke-dasharray", "7 4"),
                                ("data-role", "base-bracket")]))
        // The section line
        let cutY = plan.y(l.plugCenterY(of: .a) + plan.shift(.a))
        shapes.append(SVG.line(plan.left - 22, cutY, plan.right + 22, cutY,
                               [("stroke", Self.ink), ("stroke-width", "1.2"), ("stroke-dasharray", "12 4 2 4")]))
        shapes.append(SVG.text(plan.left - 30, cutY + 6, size: 16, "A", bold: true, anchor: "middle"))
        shapes.append(SVG.text(plan.right + 30, cutY + 6, size: 16, "A", bold: true, anchor: "middle"))

        // The squeeze axis: two arrows toward each other
        let arrowX = Self.arrowX, arrowLength = Self.arrowLength
        shapes.append(Self.arrow(from: Point(x: arrowX, y: plan.top), to: Point(x: arrowX, y: plan.top + arrowLength), width: 3))
        shapes.append(Self.arrow(from: Point(x: arrowX, y: plan.bottom), to: Point(x: arrowX, y: plan.bottom - arrowLength), width: 3))

        return SVG.element("g", [("id", "view-top")], "\n" + (shapes + topCallouts(plan)).joined(separator: "\n") + "\n")
    }

    func topCallouts(_ plan: Plan) -> [String] {
        let l = layout
        var callouts: [Callout] = []
        let leftLine = plan.left - 58, rightLine = plan.right + 56
        let topLine = plan.top - 46, bottomLine = plan.bottom + 42
        let slotA = l.slotIndices(of: .a), slotB = l.slotIndices(of: .b)
        let headA = l.headX(of: .a), headB = l.headX(of: .b)
        let headAY = plan.shifted(l.headY(of: .a), .a), headBY = plan.shifted(l.headY(of: .b), .b)
        let cutY = plan.y(l.plugCenterY(of: .a) + plan.shift(.a))

        // The first spring of half A, with anchors from its centerline
        let sd = plan.spring
        let springSlot = slotA[0]
        func onSpring(_ local: (x: Double, y: Double)) -> Point { plan.springPoint(of: .a, slot: springSlot, local) }
        let lastRun = sd.runCenterline(sd.folds - 1)
        let turnIndex = sd.folds >= 3 ? 1 : 0
        let turn = sd.turnCenter(turnIndex)
        let turnOuter = turn.x + (sd.turnIsRight(turnIndex) ? sd.turnRadius : -sd.turnRadius)

        // Left column
        var left: [Request] = []
        left.append(Request(part: .run, anchor: onSpring(((lastRun.x0 + lastRun.x1) / 2, lastRun.y))))
        left.append(Request(part: .turn, anchor: onSpring((turnOuter, turn.y))))
        // A fold gap that is open to the left (gaps closed by a right turn: 0, 2, ...), halfway between the
        // left run end and the turn
        let gapIndex = sd.folds >= 4 ? 2 : 0
        let gapTurn = sd.turnCenter(gapIndex)
        left.append(Request(part: .foldGap, anchor: onSpring(((-sd.width / 2 + gapTurn.x) / 2, gapTurn.y))))
        let betweenSpineAndHeadB = (plan.shifted(l.spineY(of: .a), .a).upper + headBY.lower) / 2
        left.append(Request(part: .halfA, anchor: plan.point(l.slots[slotA[0]].center, betweenSpineAndHeadB)))
        // The jaw head: the wall of head B beside its pocket, which is purple
        left.append(Request(part: .jawHead, anchor: plan.point((headB.lower + l.pocketX.lower) / 2, headBY.center)))
        let reach = l.plugReach
        left.append(Request(part: .exitShaft, anchor: plan.point(l.jawCenterX - reach.x, l.plugCenterY(of: .b) + plan.shift(.b))))
        let aEdge = l.faceY(of: .a) + plan.shift(.a), bEdge = l.faceY(of: .b) + plan.shift(.b)
        // The clamp gap sits between the jaws in the middle of the plan, so no circle outside the jaw area
        // can have a short leader: the circle goes to the left column and the leader runs along the gap.
        left.append(Request(part: .clampGap, anchor: plan.point(l.jawCenterX, (aEdge + bEdge) / 2)))
        left.append(Request(part: .squeezeAxis, anchor: Point(x: Self.arrowX, y: plan.bottom - Self.arrowLength / 2)))
        callouts += Self.place(left, side: .left, line: leftLine, lower: plan.top + 6, upper: plan.bottom)

        // The spring: the outer arc of the first turn of the last spring of half B, which is a right
        // turn at the right edge of the base. It is reached from the right column without crossing
        // anything, and away from the arm tip and the spine the spring joins. The fold gap and the
        // run and turn callouts are on the first spring of half A, at the other side of the sheet, so
        // their leaders cannot cross it.
        let springSlotB = slotB.last!
        let firstTurn = sd.turnCenter(0)
        let springAnchor = plan.springPoint(of: .b, slot: springSlotB, (firstTurn.x + (sd.turnIsRight(0) ? sd.turnRadius : -sd.turnRadius), firstTurn.y))

        // Right column. The section marker sits at the cut line, so the column stays clear of it.
        var right: [Request] = []
        let rightArm = l.slots[slotB.last!].center
        let spineBLower = plan.shifted(l.spineY(of: .b), .b).lower
        right.append(Request(part: .halfB, anchor: plan.point(rightArm, (headAY.upper + spineBLower) / 2)))
        right.append(Request(part: .arm, anchor: plan.point(rightArm, (plan.shifted(l.armY(of: .b), .b).lower + headAY.lower) / 2)))
        let legSlot = l.legSlots(of: .a)[1]
        let legX = l.slots[legSlot].intersection(headA)!
        right.append(Request(part: .leg, anchor: plan.point(legX.center, headAY.center)))
        let pocketAY = plan.shifted(l.pocketY(of: .a), .a)
        right.append(Request(part: .backWall, anchor: plan.point((l.pocketX.upper + headA.upper) / 2, (pocketAY.upper + headAY.upper) / 2)))
        right.append(Request(part: .spring, anchor: springAnchor))
        callouts += Self.place(right, side: .right, line: rightLine, lower: plan.top, upper: plan.bottom,
                               avoiding: (cutY - 2 * Self.calloutRadius)...(cutY + 2 * Self.calloutRadius))

        // Top row
        var top: [Request] = []
        top.append(Request(part: .spine, anchor: plan.point(l.slots[1].center, plan.shifted(l.spineY(of: .b), .b).center)))
        // The bridge of head A, reached down the relief gap beside the leg, so no arm or pad is crossed
        let bridgeGapX = (l.slots[legSlot - 1].upper + l.slots[legSlot].lower) / 2
        top.append(Request(part: .bridge, anchor: plan.point(bridgeGapX, headAY.center)))
        // The guide gap beside the last arm, reached through the white around the spring of half A
        let lastGapX = (l.slots[l.slotCount - 2].upper + l.slots[l.slotCount - 1].lower) / 2
        let springA = plan.shifted(l.springY(of: .a), .a)
        top.append(Request(part: .guideGap, anchor: plan.point(lastGapX, springA.center)))
        callouts += Self.place(top, side: .top, line: topLine, lower: plan.left + 40, upper: plan.right)
        // The base callout sits at the corner of its bracket
        callouts.append(Callout(part: .base, anchor: Point(x: plan.left - 12, y: plan.top - 12),
                                center: Point(x: plan.left - 44, y: plan.top - 44)))

        // Bottom row
        var bottom: [Request] = []
        // The relief gap beside the middle B arm, reached from below through the spine of half A
        let reliefX = (l.slots[l.slotQ].upper + l.slots[l.slotQ + 1].lower) / 2
        let springB = plan.shifted(l.springY(of: .b), .b)
        bottom.append(Request(part: .reliefGap, anchor: plan.point(reliefX, springB.center)))
        let padA = plan.shifted(l.padY(of: .a), .a)
        bottom.append(Request(part: .pad, anchor: plan.point(l.padX(of: .a).center, (padA.lower + plan.shifted(l.spineY(of: .a), .a).upper) / 2)))
        callouts += Self.place(bottom, side: .bottom, line: bottomLine, lower: plan.left, upper: plan.right)

        // The opening travel: the room left between the pad of half A and the back wall of half B's
        // head, beside the pad. The full travel is the room at the stop plus what is already open.
        let padFrontY = l.padFront + plan.shift(.a)
        let headBackY = l.headY(of: .b).lower + plan.shift(.b)
        let travelMid = plan.y((padFrontY + headBackY) / 2)
        let padCenter = plan.x(l.padX(of: .a).center)
        callouts.append(Callout(part: .openingTravel, anchor: Point(x: padCenter, y: travelMid),
                                center: Point(x: padCenter + 4 * Self.calloutRadius, y: travelMid)))
        return callouts.map(Self.render)
    }

    // MARK: View 2, the section

    func sectionView(_ plan: Plan) -> String {
        let l = layout, s = Self.scale
        let baseY = section.baseY(plan)
        func z(_ value: Double) -> Double { baseY - value * s }
        func x(_ value: Double) -> Double { plan.x(value) }
        func rect(_ xs: Interval, _ zs: Interval, _ attributes: [(String, String)]) -> String {
            SVG.rect(x(xs.lower), z(zs.upper), xs.length * s, zs.length * s, attributes)
        }
        var shapes: [String] = []
        shapes.append(SVG.text(40, section.captionY(plan), size: 16,
                               "View 2: section A-A along X through the plug of half A", bold: true))
        // The bed
        shapes.append(SVG.line(plan.left - 20, baseY, plan.right + 20, baseY, [("stroke", Self.light), ("stroke-width", "1")]))

        // Arms of both halves
        for k in 0..<l.slotCount {
            let half: Half = k % 2 == 0 ? .a : .b
            shapes.append(rect(l.slots[k], Interval(0, input.height),
                               [("fill", Self.color(of: half)), ("data-role", "section-arm"), ("data-half", Self.name(of: half))]))
        }
        // The exit shaft cuts both arms under the plug slot
        let reach = l.plugReach
        let shaftX = Interval(center: l.jawCenterX, length: 2 * reach.x)
        shapes.append(rect(shaftX, Interval(0, input.height),
                           [("fill", "#FFFFFF"), ("stroke", Self.ink), ("stroke-width", "1.6"), ("stroke-dasharray", "4 2.5"),
                            ("data-role", "exit-shaft-section")]))

        // The legs of head A, with the plug's void left clear
        let headX = l.headX(of: .a)
        for slot in l.legSlots(of: .a) {
            let legX = l.slots[slot].intersection(headX)!
            var pieces: [Interval] = []
            if legX.lower < shaftX.lower { pieces.append(Interval(legX.lower, min(legX.upper, shaftX.lower))) }
            if legX.upper > shaftX.upper { pieces.append(Interval(max(legX.lower, shaftX.upper), legX.upper)) }
            for piece in pieces {
                shapes.append(rect(piece, Interval(input.height, l.headBottomZ),
                                   [("fill", Self.purple), ("fill-opacity", "0.6"), ("stroke", Self.purple), ("stroke-width", "1.2"),
                                    ("data-role", "leg-section")]))
            }
        }
        // The bracket: ledge, walls, and the slot through the ledge
        let slotWidth = l.slotWidth
        let slotL = l.jawCenterX - slotWidth / 2, slotR = l.jawCenterX + slotWidth / 2
        let pocket = l.pocketX
        let polygon: [(Double, Double)] = [
            (x(headX.lower), z(l.headBottomZ)), (x(slotL), z(l.headBottomZ)), (x(slotL), z(l.ledgeTopZ)),
            (x(slotR), z(l.ledgeTopZ)), (x(slotR), z(l.headBottomZ)), (x(headX.upper), z(l.headBottomZ)),
            (x(headX.upper), z(l.headTopZ)), (x(pocket.upper), z(l.headTopZ)), (x(pocket.upper), z(l.ledgeTopZ)),
            (x(pocket.lower), z(l.ledgeTopZ)), (x(pocket.lower), z(l.headTopZ)), (x(headX.lower), z(l.headTopZ)),
        ]
        shapes.append(SVG.polygon(polygon, [("fill", Self.purple), ("fill-opacity", "0.38"), ("stroke", Self.purple),
                                            ("stroke-width", "1.6"), ("data-role", "bracket-section")]))

        // The insert, seated with its bottom on the ledge
        let ledgeZ = l.ledgeTopZ
        let half = input.legacy.faceWidth / 2
        let gap = input.legacy.prongGap / 2, outer = gap + input.legacy.prongThickness
        let reliefReach = outer + LegacyLayout.reliefWidth
        let bodyHeight = input.legacy.pocketDepth + input.jawHeight
        let c = l.jawCenterX
        let relief = input.legacy.reliefDepth
        let backbone: [(Double, Double)] = [
            (c - half, 0), (c - reliefReach, 0), (c - reliefReach, relief), (c + reliefReach, relief),
            (c + reliefReach, 0), (c + half, 0), (c + half, bodyHeight), (c - half, bodyHeight),
        ].map { (x($0.0), z(ledgeZ + $0.1)) }
        shapes.append(SVG.polygon(backbone, [("fill", Self.gray), ("stroke", Self.mid), ("stroke-width", "1.2"),
                                             ("data-role", "backbone-section")]))
        // The plug: the neck is behind the cut plane, so it is drawn lighter
        let reachDown = input.legacy.ledgeThickness + input.legacy.hookClearance + input.legacy.hookLength
        let neckLength = LegacyLayout.neckLength
        for (side, lo) in [("left", c - outer), ("right", c + gap)] {
            let xs = Interval(lo, lo + input.legacy.prongThickness)
            let attrs: [(String, String)] = [("fill", Self.gray), ("stroke", Self.mid), ("stroke-width", "1.2"), ("data-side", side)]
            shapes.append(rect(xs, Interval(ledgeZ - reachDown, ledgeZ), attrs + [("data-role", "prong-section"), ("data-part-z", "lower")]))
            shapes.append(rect(xs, Interval(ledgeZ + neckLength, ledgeZ + relief + 0.02), attrs + [("data-role", "prong-section"), ("data-part-z", "upper")]))
            shapes.append(rect(xs, Interval(ledgeZ, ledgeZ + neckLength),
                               [("fill", Self.gray), ("fill-opacity", "0.45"), ("stroke", Self.mid), ("stroke-width", "1"),
                                ("stroke-dasharray", "3 2"), ("data-role", "neck-section"), ("data-side", side)]))
        }
        // The hooks
        let hookTop = ledgeZ - (input.legacy.ledgeThickness + input.legacy.hookClearance)
        let hookTip = hookTop - input.legacy.hookLength
        for sign in [-1.0, 1.0] {
            let edge = c + sign * outer
            shapes.append(SVG.polygon([(x(edge), z(hookTop)), (x(edge + sign * input.legacy.hookDepth), z(hookTop)), (x(edge), z(hookTip))],
                                      [("fill", Self.gray), ("stroke", Self.mid), ("stroke-width", "1.2"), ("data-role", "hook-section")]))
        }
        // The hook room under the bridge, outlined
        let postLeft = l.slots[l.legSlots(of: .a)[0]].intersection(headX)!
        let postRight = l.slots[l.legSlots(of: .a)[1]].intersection(headX)!
        let roomX = Interval(min(postLeft.upper, shaftX.lower), postRight.lower)
        shapes.append(rect(Interval(shaftX.upper, roomX.upper), Interval(input.height, l.headBottomZ),
                           [("fill", "none"), ("stroke", Self.mid), ("stroke-width", "1.2"), ("stroke-dasharray", "2 3"),
                            ("data-role", "hook-room")]))

        // Callouts
        var callouts: [Callout] = []
        func at(_ worldX: Double, _ zValue: Double) -> Point { Point(x: x(worldX), y: z(zValue)) }
        let leftLine = plan.left - 58, rightLine = plan.right + 40
        let topY = section.topY(plan, l)
        let topLine = topY - 28, bottomLine = baseY + 38

        var left: [Request] = []
        left.append(Request(part: .ledge, anchor: at(pocket.lower + 1.2, l.headBottomZ + 0.5)))
        left.append(Request(part: .pocket, anchor: at(pocket.lower, (l.ledgeTopZ + l.headTopZ) / 2)))
        left.append(Request(part: .plugSlot, anchor: at(slotL + input.legacy.plugClearance / 2, l.ledgeTopZ - 0.5)))
        left.append(Request(part: .leg, anchor: at(postLeft.lower + postLeft.length * 0.4, (input.height + l.headBottomZ) / 2)))
        callouts += Self.place(left, side: .left, line: leftLine, lower: topY, upper: baseY)

        var right: [Request] = []
        right.append(Request(part: .leg, anchor: at(postRight.upper - postRight.length * 0.15, (input.height + l.headBottomZ) / 2 + 0.3)))
        callouts += Self.place(right, side: .right, line: rightLine, lower: topY, upper: baseY)

        var topRow: [Request] = []
        topRow.append(Request(part: .backbone, anchor: at(c + half * 0.55, ledgeZ + bodyHeight - 3)))
        topRow.append(Request(part: .bridge, anchor: at((pocket.upper + postRight.lower) / 2, l.headTopZ)))
        callouts += Self.place(topRow, side: .top, line: topLine, lower: plan.left, upper: plan.right)

        var bottomRow: [Request] = []
        bottomRow.append(Request(part: .exitShaft, anchor: at(shaftX.lower + 0.5, input.height * 0.4)))
        bottomRow.append(Request(part: .hookRoom, anchor: at(shaftX.upper, (input.height + l.headBottomZ) / 2)))
        callouts += Self.place(bottomRow, side: .bottom, line: bottomLine, lower: plan.left, upper: plan.right)

        return SVG.element("g", [("id", "view-section")], "\n" + (shapes + callouts.map(Self.render)).joined(separator: "\n") + "\n")
    }

    // MARK: View 3, the jaw insert

    func insertViews(_ plan: Plan) -> String {
        let s = Self.scale
        let bodyHeight = input.legacy.pocketDepth + input.jawHeight
        let frontCx = 860.0
        let topY = plan.top + 26
        func fz(_ z: Double) -> Double { topY + (bodyHeight - z) * s }
        func fx(_ x: Double) -> Double { frontCx + x * s }
        var shapes: [String] = []
        shapes.append(SVG.text(745, 96, size: 16, "View 3: jaw insert, front (face) and side", bold: true))

        let half = input.legacy.faceWidth / 2
        let gap = input.legacy.prongGap / 2, outer = gap + input.legacy.prongThickness
        let reach = outer + LegacyLayout.reliefWidth
        let reachDown = input.legacy.ledgeThickness + input.legacy.hookClearance + input.legacy.hookLength
        let relief = input.legacy.reliefDepth
        let margin = 1.0

        // Front view
        shapes.append(SVG.rect(fx(-half), fz(bodyHeight), input.legacy.faceWidth * s, bodyHeight * s,
                               [("fill", Self.gray), ("stroke", Self.mid), ("stroke-width", "1.2")]))
        shapes.append(SVG.rect(fx(-half), fz(bodyHeight), input.legacy.faceWidth * s, bodyHeight * s,
                               [("fill", Self.red), ("stroke", Self.ink), ("stroke-width", "1.2"), ("data-role", "face-front")]))
        let grooveFill: [(String, String)] = [("fill", "#000000"), ("fill-opacity", "0.35")]
        for i in 0..<input.verticalGrooves {
            let gx = -half + Double(i + 1) * input.legacy.faceWidth / Double(input.verticalGrooves + 1)
            shapes.append(SVG.rect(fx(gx - input.grooveWidth / 2), fz(bodyHeight), input.grooveWidth * s, bodyHeight * s,
                                   grooveFill + [("data-role", "groove-vertical")]))
        }
        for j in 0..<input.horizontalGrooves {
            let gz = Double(j + 1) * bodyHeight / Double(input.horizontalGrooves + 1)
            shapes.append(SVG.rect(fx(-half), fz(gz + input.grooveWidth / 2), input.legacy.faceWidth * s, input.grooveWidth * s,
                                   grooveFill + [("data-role", "groove-horizontal")]))
        }
        // A cutaway window in the face shows the backbone, the relief slots and the plug
        let window = Interval(-(reach + margin), reach + margin)
        shapes.append(SVG.rect(fx(window.lower), fz(relief + margin), window.length * s, (relief + margin) * s,
                               [("fill", Self.gray), ("stroke", Self.ink), ("stroke-width", "1.2"), ("stroke-dasharray", "4 2.5"),
                                ("data-role", "cutaway")]))
        shapes.append(SVG.rect(fx(-reach), fz(relief), 2 * reach * s, relief * s,
                               [("fill", "#FFFFFF"), ("stroke", Self.mid), ("stroke-width", "1"), ("data-role", "relief-slot")]))
        for sign in [-1.0, 1.0] {
            let lo = sign < 0 ? -outer : gap
            shapes.append(SVG.rect(fx(lo), fz(relief), input.legacy.prongThickness * s, (relief + reachDown) * s,
                                   [("fill", Self.gray), ("stroke", Self.mid), ("stroke-width", "1.2"), ("data-role", "prong-front")]))
            let edge = sign * outer
            let top = -(input.legacy.ledgeThickness + input.legacy.hookClearance), tip = top - input.legacy.hookLength
            shapes.append(SVG.polygon([(fx(edge), fz(top)), (fx(edge + sign * input.legacy.hookDepth), fz(top)), (fx(edge), fz(tip))],
                                      [("fill", Self.gray), ("stroke", Self.mid), ("stroke-width", "1.2"), ("data-role", "hook-front")]))
        }
        // Brackets
        let plugReach = outer + input.legacy.hookDepth + 0.3
        let dash: [(String, String)] = [("fill", "none"), ("stroke", Self.ink), ("stroke-width", "1.2"), ("stroke-dasharray", "5 3")]
        shapes.append(SVG.rect(fx(-plugReach), fz(0), 2 * plugReach * s, (reachDown + 0.3) * s, dash + [("data-role", "plug-bracket")]))
        shapes.append(SVG.rect(fx(-half) - 6, fz(bodyHeight) - 6, input.legacy.faceWidth * s + 12, (bodyHeight + reachDown + 0.3) * s + 12 + 3, dash + [("data-role", "insert-bracket")]))

        // Side view: the face on the left, the back on the right
        let sideX0 = 1005.0
        func sy(_ y: Double) -> Double { sideX0 + y * s }
        let plugLength = input.insertThickness * LegacyLayout.plugFraction
        let plugLow = input.insertThickness - plugLength
        let cutLow = plugLow - LegacyLayout.reliefLead
        let neckLow = input.insertThickness - input.legacy.neckThickness
        let neckLength = LegacyLayout.neckLength
        let silhouette: [(Double, Double)] = [
            (input.faceLayer, bodyHeight), (input.insertThickness, bodyHeight), (input.insertThickness, -reachDown),
            (plugLow, -reachDown), (plugLow, 0), (neckLow, 0), (neckLow, neckLength), (plugLow, neckLength),
            (plugLow, relief), (cutLow, relief), (cutLow, 0), (input.faceLayer, 0),
        ]
        shapes.append(SVG.polygon(silhouette.map { (sy($0.0), fz($0.1)) },
                                  [("fill", Self.gray), ("stroke", Self.mid), ("stroke-width", "1.2"), ("data-role", "backbone-side")]))
        shapes.append(SVG.rect(sy(0), fz(bodyHeight), input.faceLayer * s, bodyHeight * s,
                               [("fill", Self.red), ("stroke", Self.ink), ("stroke-width", "1.2"), ("data-role", "face-side")]))
        for j in 0..<input.horizontalGrooves {
            let gz = Double(j + 1) * bodyHeight / Double(input.horizontalGrooves + 1)
            shapes.append(SVG.rect(sy(0) - 0.6, fz(gz + input.grooveWidth / 2), input.grooveDepth * s + 0.6, input.grooveWidth * s,
                                   [("fill", "#FFFFFF"), ("stroke", Self.ink), ("stroke-width", "0.8")]))
        }
        shapes.append(SVG.text(frontCx, fz(-reachDown) + 44, size: 14, "front (face)", anchor: "middle", fill: Self.mid))
        shapes.append(SVG.text(sy(input.insertThickness / 2), fz(-reachDown) + 44, size: 14, "side", anchor: "middle", fill: Self.mid))

        // Callouts
        func front(_ worldX: Double, _ worldZ: Double) -> Point { Point(x: fx(worldX), y: fz(worldZ)) }
        func side(_ worldY: Double, _ worldZ: Double) -> Point { Point(x: sy(worldY), y: fz(worldZ)) }
        var callouts: [Callout] = []
        let spacing = input.legacy.faceWidth / Double(input.verticalGrooves + 1)
        let grooveBand = bodyHeight / Double(input.horizontalGrooves + 1)

        var leftReqs: [Request] = []
        leftReqs.append(Request(part: .jawInsert, anchor: Point(x: fx(-half) - 6, y: fz(bodyHeight) - 6)))
        leftReqs.append(Request(part: .face, anchor: front(-half + spacing / 2, bodyHeight - grooveBand / 2)))
        leftReqs.append(Request(part: .plug, anchor: Point(x: fx(-plugReach), y: fz(-reachDown / 2))))
        callouts += Self.place(leftReqs, side: .left, line: fx(-half) - 48, lower: topY, upper: fz(-reachDown) + 20)

        var rightReqs: [Request] = []
        rightReqs.append(Request(part: .groove, anchor: front(-half + spacing * 2, grooveBand * 1.5)))
        rightReqs.append(Request(part: .backbone, anchor: front(reach + margin / 2, relief + margin / 2 - 0.2)))
        rightReqs.append(Request(part: .reliefSlot, anchor: front((outer + reach) / 2, relief / 2)))
        rightReqs.append(Request(part: .prong, anchor: front((gap + outer) / 2, -reachDown * 0.3)))
        rightReqs.append(Request(part: .hook, anchor: front(outer + input.legacy.hookDepth * 0.3, -(input.legacy.ledgeThickness + input.legacy.hookClearance + input.legacy.hookLength * 0.7))))
        callouts += Self.place(rightReqs, side: .right, line: fx(half) + 44, lower: topY + 20, upper: fz(-reachDown) + 46)

        var sideReqs: [Request] = []
        sideReqs.append(Request(part: .neck, anchor: side(input.insertThickness - input.legacy.neckThickness / 2, neckLength / 2)))
        sideReqs.append(Request(part: .reliefSlot, anchor: side((cutLow + plugLow) / 2, relief / 2)))
        callouts += Self.place(sideReqs, side: .right, line: sy(input.insertThickness) + 44, lower: topY + 40, upper: fz(-reachDown) + 46)

        return SVG.element("g", [("id", "view-insert")], "\n" + (shapes + callouts.map(Self.render)).joined(separator: "\n") + "\n")
    }

    // MARK: Key and legend

    /// Formats a length with one decimal at most, without trailing zeros: 4.5, 3, 1.5.
    static func mm(_ value: Double) -> String {
        var text = String(format: "%.1f", value)
        if text.hasSuffix(".0") { text.removeLast(2) }
        return text
    }

    /// What the top view shows, with the numbers from the input.
    public var stateNote: String {
        let percent = Int((opening * 100).rounded())
        return "Drawn partly squeezed open (\(percent) percent of the opening travel, \(Self.mm(squeeze)) mm of squeeze): "
            + "this is not the printed rest position. At rest the inserts overlap by the \(Self.mm(input.preload)) mm preload. "
            + "The jaws are open by \(Self.mm(squeeze - input.preload)) mm."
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

    func key(_ plan: Plan) -> String {
        let x0 = 760.0
        var y = section.captionY(plan)
        var parts: [String] = []
        parts.append(SVG.text(x0, y, size: 16, "Colors and lines", bold: true))
        y += 26
        let swatches: [(String, String, Double, HolderPart)] = [
            (Self.blue, "", 1, .halfA), (Self.orange, "", 1, .halfB), (Self.purple, "", 0.38, .jawHead),
            (Self.purple, "", 0.6, .leg), (Self.gray, "", 1, .backbone), (Self.red, "", 1, .face),
        ]
        for swatch in swatches {
            parts.append(SVG.rect(x0, y - 12, 26, 16, [("fill", swatch.0), ("fill-opacity", SVG.num(swatch.2)), ("stroke", Self.mid), ("stroke-width", "0.8")]))
            parts.append(SVG.text(x0 + 38, y, size: 14, swatch.3.name))
            y += 24
        }
        parts.append(SVG.line(x0, y - 4, x0 + 26, y - 4, [("stroke", Self.ink), ("stroke-width", "1.6"), ("stroke-dasharray", "4 2.5")]))
        parts.append(SVG.text(x0 + 38, y, size: 14, HolderPart.exitShaft.name))
        y += 34
        for line in Self.wrap(stateNote, width: 350, size: 14) {
            parts.append(SVG.text(x0, y, size: 14, line, fill: Self.mid, [("class", "key-note")]))
            y += 20
        }
        y += 6
        parts.append(SVG.text(x0, y, size: 14, "Section A-A is the line A in View 1.", fill: Self.mid))
        return SVG.element("g", [("id", "key")], "\n" + parts.joined(separator: "\n") + "\n")
    }

    func legend() -> String {
        let x0 = 1150.0
        var y = 96.0
        var parts: [String] = []
        parts.append(SVG.text(x0, y, size: 16, "Parts", bold: true))
        y += 12
        for group in HolderPart.Group.allCases {
            y += 26
            parts.append(SVG.text(x0, y, size: 13, group.title, bold: true, [("class", "legend-group")]))
            for part in HolderPart.parts(in: group) {
                y += 21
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
