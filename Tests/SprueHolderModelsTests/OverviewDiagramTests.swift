import Foundation
import Testing
@testable import SprueHolderModels

// MARK: - A small XML tree for reading the SVG back

final class SVGNode {
    let name: String
    let attributes: [String: String]
    var children: [SVGNode] = []
    var text = ""
    weak var parent: SVGNode?

    init(name: String, attributes: [String: String]) {
        self.name = name
        self.attributes = attributes
    }

    static let childMarker = "\u{1}"

    func number(_ key: String) -> Double? { attributes[key].flatMap(Double.init) }

    var descendants: [SVGNode] { children + children.flatMap(\.descendants) }

    func all(_ name: String) -> [SVGNode] { descendants.filter { $0.name == name } }

    func ancestor(withClass cls: String) -> SVGNode? {
        var node = parent
        while let current = node {
            if current.attributes["class"] == cls { return current }
            node = current.parent
        }
        return nil
    }
}

final class SVGReader: NSObject, XMLParserDelegate {
    var root: SVGNode?
    private var stack: [SVGNode] = []

    static func parse(_ text: String) -> (root: SVGNode?, error: Error?) {
        let reader = SVGReader()
        let parser = XMLParser(data: Data(text.utf8))
        parser.delegate = reader
        let ok = parser.parse()
        return (ok ? reader.root : nil, ok ? nil : parser.parserError)
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes attributeDict: [String: String]) {
        let node = SVGNode(name: elementName, attributes: attributeDict)
        node.parent = stack.last
        stack.last?.children.append(node)
        // Mark where the child sits in the parent's text, so mixed content keeps its order
        stack.last?.text += SVGNode.childMarker
        if root == nil { root = node }
        stack.append(node)
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        stack.last?.text += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        stack.removeLast()
    }
}

// MARK: - Boxes

struct Box2: Equatable {
    var x0, y0, x1, y1: Double

    func overlaps(_ other: Box2) -> Bool {
        x0 < other.x1 && other.x0 < x1 && y0 < other.y1 && other.y0 < y1
    }
}

func textBox(_ node: SVGNode) -> Box2 {
    let size = node.number("font-size") ?? 0
    let x = node.number("x") ?? 0, y = node.number("y") ?? 0
    let width = SVG.estimatedWidth(of: node.allText, size: size)
    let x0: Double
    switch node.attributes["text-anchor"] ?? "start" {
    case "middle": x0 = x - width / 2
    case "end": x0 = x - width
    default: x0 = x
    }
    return Box2(x0: x0, y0: y - size, x1: x0 + width, y1: y + size * 0.25)
}

extension SVGNode {
    /// The text of this node and its children, in document order.
    var allText: String {
        var result = ""
        var next = children.makeIterator()
        for character in text {
            if String(character) == SVGNode.childMarker {
                result += next.next()?.allText ?? ""
            } else {
                result.append(character)
            }
        }
        return result
    }
}

func firstPairOverlap(_ boxes: [(String, Box2)]) -> (String, String)? {
    for i in boxes.indices {
        for j in boxes.indices where j > i {
            if boxes[i].1.overlaps(boxes[j].1) { return (boxes[i].0, boxes[j].0) }
        }
    }
    return nil
}

// MARK: - Tests

struct OverviewDiagramTests {
    static let scale = 8.0
    let diagram = OverviewDiagram(input: .defaults)
    var root: SVGNode { SVGReader.parse(diagram.svg).root! }

    static func root(of input: SprueHolderInput) -> SVGNode {
        SVGReader.parse(OverviewDiagram(input: input).svg).root!
    }

    static func element(_ root: SVGNode, role: String, half: String? = nil, side: String? = nil) -> [SVGNode] {
        root.descendants.filter {
            $0.attributes["data-role"] == role
                && (half == nil || $0.attributes["data-half"] == half)
                && (side == nil || $0.attributes["data-side"] == side)
        }
    }

    // MARK: Structure

    @Test func `the SVG is well-formed XML and the parser can fail`() {
        let good = SVGReader.parse(diagram.svg)
        #expect(good.error == nil)
        #expect(good.root?.name == "svg")
        // Control: broken markup is rejected
        let bad = SVGReader.parse("<svg><g></svg>")
        #expect(bad.root == nil)
        #expect(bad.error != nil)
    }

    @Test func `the sheet is about 1400 by 1000 with a white background`() {
        let svg = root
        let width = svg.number("width") ?? 0, height = svg.number("height") ?? 0
        #expect(width == 1400)
        #expect(height > 900 && height < 1200)
        #expect(svg.attributes["viewBox"] == "0 0 1400 \(svg.attributes["height"]!)")
        let background = svg.children.first { $0.name == "rect" }
        #expect(background?.attributes["fill"] == "#FFFFFF")
        #expect(background?.number("width") == width)
    }

    @Test func `the title is present`() {
        let titles = root.all("text").filter { $0.allText == "SprueHolder: parts of the holder" }
        #expect(titles.count == 1)
        #expect(root.all("text").filter { $0.allText == "SprueHolder: no such title" }.isEmpty)
    }

    @Test func `every text is at least 12 px and says so`() {
        let texts = root.all("text")
        // Every callout number, every legend line and group heading, and the labels
        #expect(texts.count > 33 + 5 + 33)
        let sizes = texts.compactMap { $0.number("font-size") }
        #expect(sizes.count == texts.count)
        #expect(sizes.min()! >= 12)
        // The sheet uses 12 px or more throughout, and its font family is set once on the root
        #expect(root.attributes["font-family"] == "Helvetica, Arial, sans-serif")
    }

    // MARK: Callouts and legend

    func callouts(_ root: SVGNode) -> [SVGNode] {
        root.all("g").filter { $0.attributes["class"] == "callout" }
    }

    func legendEntries(_ root: SVGNode) -> [SVGNode] {
        root.all("text").filter { $0.attributes["data-legend"] != nil }
    }

    func missingNumbers(_ found: Set<Int>) -> [Int] {
        (1...33).filter { !found.contains($0) }
    }

    @Test func `there is a callout for every part number`() {
        let found = Set(callouts(root).compactMap { $0.attributes["data-part"].flatMap(Int.init) })
        #expect(missingNumbers(found).isEmpty)
        #expect(found.isSubset(of: Set(1...33)))
        // Control: the check reports a part that has no callout
        #expect(missingNumbers(found.subtracting([5])) == [5])
    }

    @Test func `the squeeze axis and the clamp gap are called out on the top view`() {
        let top = root.descendants.first { $0.attributes["id"] == "view-top" }!
        let inTop = Set(callouts(top).compactMap { $0.attributes["data-part"].flatMap(Int.init) })
        #expect(inTop.contains(HolderPart.squeezeAxis.number))
        #expect(inTop.contains(HolderPart.clampGap.number))
        // Control: the section view has no clamp gap callout
        let section = root.descendants.first { $0.attributes["id"] == "view-section" }!
        let inSection = Set(callouts(section).compactMap { $0.attributes["data-part"].flatMap(Int.init) })
        #expect(!inSection.contains(HolderPart.clampGap.number))
        #expect(inSection.contains(HolderPart.ledge.number))
    }

    @Test func `callouts and the legend use the glossary names`() {
        for node in callouts(root) {
            let part = HolderPart(rawValue: Int(node.attributes["data-part"]!)!)!
            let title = node.children.first { $0.name == "title" }
            #expect(title?.allText == part.name, "callout \(part.number)")
            let digits = node.children.first { $0.attributes["class"] == "callout-number" }
            #expect(digits?.allText == String(part.number), "callout \(part.number)")
        }
        let entries = legendEntries(root)
        for entry in entries {
            let part = HolderPart(rawValue: Int(entry.attributes["data-legend"]!)!)!
            #expect(entry.allText == "\(part.number) \(part.name)")
        }
        // Control: an entry does not match another part's name
        let seven = entries.first { $0.attributes["data-legend"] == "7" }!
        #expect(seven.allText == "7 Relief gap")
        #expect(seven.allText != "7 \(HolderPart.guideGap.name)")
    }

    @Test func `the legend has exactly 33 entries under the five group headings`() {
        let entries = legendEntries(root)
        #expect(entries.count == 33)
        #expect(Set(entries.compactMap { $0.attributes["data-legend"] }).count == 33)
        let headings = root.all("text").filter { $0.attributes["class"] == "legend-group" }.map(\.allText)
        #expect(headings == HolderPart.Group.allCases.map(\.title))
    }

    @Test func `callout circles and text labels never overlap`() {
        var boxes: [(String, Box2)] = []
        for node in callouts(root) {
            let circle = node.children.first { $0.name == "circle" && $0.attributes["class"] == "callout-circle" }!
            let cx = circle.number("cx")!, cy = circle.number("cy")!, r = circle.number("r")!
            boxes.append(("callout \(node.attributes["data-part"]!)", Box2(x0: cx - r, y0: cy - r, x1: cx + r, y1: cy + r)))
        }
        for text in root.all("text") where text.attributes["class"] != "callout-number" {
            boxes.append(("text '\(text.allText)'", textBox(text)))
        }
        #expect(boxes.count > 33 + 5 + 33)
        let clash = firstPairOverlap(boxes)
        #expect(clash == nil, "\(clash.map { "\($0.0) overlaps \($0.1)" } ?? "")")

        // Controls: the check does see an overlap when one is made, and a legend label too
        let legend = boxes.first { $0.0.hasPrefix("text '7 ") }!
        #expect(firstPairOverlap(boxes + [("moved", legend.1)]) != nil)
        let circle = boxes.first { $0.0 == "callout 7" }!
        #expect(firstPairOverlap([circle, ("legend", Box2(x0: circle.1.x0 + 1, y0: circle.1.y0 + 1, x1: circle.1.x1 + 40, y1: circle.1.y1))]) != nil)
    }

    @Test func `every callout anchor, circle and legend entry lies inside the canvas`() {
        let svg = root
        let width = svg.number("width")!, height = svg.number("height")!
        func inside(_ x: Double, _ y: Double) -> Bool { x >= 0 && x <= width && y >= 0 && y <= height }
        for node in callouts(svg) {
            #expect(inside(node.number("data-anchor-x")!, node.number("data-anchor-y")!), "anchor \(node.attributes["data-part"]!)")
            let circle = node.children.first { $0.attributes["class"] == "callout-circle" }!
            #expect(inside(circle.number("cx")! - circle.number("r")!, circle.number("cy")! - circle.number("r")!))
            #expect(inside(circle.number("cx")! + circle.number("r")!, circle.number("cy")! + circle.number("r")!))
        }
        for entry in legendEntries(svg) {
            let box = textBox(entry)
            #expect(inside(box.x0, box.y0) && inside(box.x1, box.y1), "legend \(entry.allText)")
        }
        // Control: the test would catch an anchor outside the canvas
        #expect(!inside(-1, 5) && !inside(width + 1, 5) && !inside(5, height + 1))
    }

    // MARK: Derived from the layout

    var modified: SprueHolderInput {
        var input = SprueHolderInput.defaults
        input.faceWidth = 14
        input.springLength = 16
        input.beamThickness = 0.9
        input.prongThickness = 1.4
        input.prongGap = 1.8
        return input.validated()
    }

    static func inputs(_ modified: SprueHolderInput) -> [SprueHolderInput] {
        [SprueHolderInput.defaults.validated(), modified]
    }

    @Test func `the spring path stroke-width is the beam thickness times the scale`() {
        for input in Self.inputs(modified) {
            let springs = Self.element(Self.root(of: input), role: "spring")
            #expect(springs.count == 2 * input.armsPerHalf)
            for spring in springs {
                #expect(abs(spring.number("stroke-width")! - input.beamThickness * Self.scale) < 0.01)
                #expect(spring.attributes["stroke-linejoin"] == "round")
                #expect(spring.attributes["fill"] == "none")
            }
        }
        // Control: the two inputs have different beams
        #expect(modified.beamThickness != SprueHolderInput.defaults.beamThickness)
    }

    @Test func `the spring path spans the squeezed spring length`() {
        for input in Self.inputs(modified) {
            let diagram = OverviewDiagram(input: input)
            let spring = Self.element(SVGReader.parse(diagram.svg).root!, role: "spring").first!
            let numbers = spring.attributes["d"]!.split(whereSeparator: { " ML".contains($0) }).compactMap { Double($0) }
            let ys = stride(from: 1, to: numbers.count, by: 2).map { numbers[$0] }
            // The centerline runs from half a beam above the start to half a beam below the end
            let span = (ys.max()! - ys.min()!) / Self.scale + input.beamThickness
            #expect(abs(span - (input.springLength - diagram.squeeze)) < 0.05)
        }
    }

    @Test func `the jaw head rectangles follow the layout head spans`() {
        for input in Self.inputs(modified) {
            let layout = SprueHolderLayout(input)
            let svg = Self.root(of: input)
            for (name, half) in [("a", Half.a), ("b", Half.b)] {
                let head = Self.element(svg, role: "head", half: name)
                #expect(head.count == 1)
                let span = layout.headX(of: half)
                #expect(abs(head[0].number("width")! - span.length * Self.scale) < 0.01)
                // The plan's x origin is the left edge of the base
                let origin = Self.element(svg, role: "arm", half: "a").map { $0.number("x")! }.min()!
                #expect(abs(head[0].number("x")! - (origin + span.lower * Self.scale)) < 0.01)
            }
        }
    }

    @Test func `the pad and the exit shaft rectangles follow the layout`() {
        for input in Self.inputs(modified) {
            let layout = SprueHolderLayout(input)
            let reach = BaseDesign(layout: layout).plugReach
            let svg = Self.root(of: input)
            for (name, half) in [("a", Half.a), ("b", Half.b)] {
                let pad = Self.element(svg, role: "pad", half: name)
                #expect(pad.count == 1)
                #expect(abs(pad[0].number("width")! - layout.padX(of: half).length * Self.scale) < 0.01)
                #expect(abs(pad[0].number("height")! - layout.padY(of: half).length * Self.scale) < 0.01)
                let shaft = Self.element(svg, role: "exit-shaft", half: name)
                #expect(shaft.count == 1)
                #expect(abs(shaft[0].number("width")! - 2 * reach.x * Self.scale) < 0.01)
                #expect(abs(shaft[0].number("height")! - 2 * reach.y * Self.scale) < 0.01)
            }
        }
    }

    @Test func `the plug in the section has the prong thickness and gap from the input`() {
        for input in Self.inputs(modified) {
            let prongs = Self.element(Self.root(of: input), role: "prong-section")
            let upper = prongs.filter { $0.attributes["data-part-z"] == "upper" }.sorted { $0.number("x")! < $1.number("x")! }
            #expect(upper.count == 2)
            for prong in upper {
                #expect(abs(prong.number("width")! - input.prongThickness * Self.scale) < 0.01)
            }
            let gap = upper[1].number("x")! - (upper[0].number("x")! + upper[0].number("width")!)
            #expect(abs(gap - input.prongGap * Self.scale) < 0.01)
        }
        #expect(modified.prongGap != SprueHolderInput.defaults.prongGap)
    }

    @Test func `the face width in the front view follows the input and changes with it`() {
        var widths: [Double] = []
        for input in Self.inputs(modified) {
            let face = Self.element(Self.root(of: input), role: "face-front")
            #expect(face.count == 1)
            #expect(abs(face[0].number("width")! - input.faceWidth * Self.scale) < 0.01)
            widths.append(face[0].number("width")!)
        }
        #expect(widths[0] != widths[1])
    }

    @Test func `changing the input changes the SVG numbers`() {
        let base = OverviewDiagram(input: .defaults).svg
        var wider = SprueHolderInput.defaults
        wider.width = 90
        var longer = SprueHolderInput.defaults
        longer.springLength = 18
        #expect(OverviewDiagram(input: wider).svg != base)
        #expect(OverviewDiagram(input: longer).svg != base)
        #expect(OverviewDiagram(input: modified).svg != base)
        // Control: the same input gives the same SVG
        #expect(OverviewDiagram(input: .defaults).svg == base)
    }

    // MARK: Generated files

    static var repositoryRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    @Test func `the committed overview and glossary equal what the code generates`() throws {
        let command = "run `swift run sprue-holder-diagrams` and commit docs/diagrams/overview.svg and docs/glossary.md"
        let files: [(String, String)] = [
            ("docs/diagrams/overview.svg", OverviewDiagram(input: .defaults).svg),
            ("docs/glossary.md", Glossary.markdown()),
        ]
        for (path, expected) in files {
            let url = Self.repositoryRoot.appendingPathComponent(path)
            guard let committed = try? String(contentsOf: url, encoding: .utf8) else {
                Issue.record("\(path) is missing: \(command)")
                continue
            }
            #expect(committed == expected, "\(path) is out of date: \(command)")
        }
    }

    @Test func `the writer produces both files and they have content`() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("sprue-diagrams-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let written = try DiagramFiles.write(to: directory)
        #expect(written.map(\.lastPathComponent) == ["overview.svg", "glossary.md"])
        let svg = try String(contentsOf: directory.appendingPathComponent("diagrams/overview.svg"), encoding: .utf8)
        let markdown = try String(contentsOf: directory.appendingPathComponent("glossary.md"), encoding: .utf8)
        #expect(svg == OverviewDiagram(input: .defaults).svg)
        #expect(markdown == Glossary.markdown())
        // Control: a path that cannot be created is an error
        #expect(throws: (any Error).self) {
            try DiagramFiles.write(to: URL(fileURLWithPath: "/dev/null/nope"))
        }
    }

    // MARK: Squeeze state

    static func rectBox(_ node: SVGNode) -> Box2 {
        let x = node.number("x")!, y = node.number("y")!
        return Box2(x0: x, y0: y, x1: x + node.number("width")!, y1: y + node.number("height")!)
    }

    @Test func `the top view equals the layout shifted by the squeeze, from the design's function`() {
        for opening in [0.0, 0.5, 1.0] {
            for travel in [6.0, 9.0] {
                var input = SprueHolderInput.defaults
                input.openingTravel = travel
                let valid = input.validated()
                let squeeze = SprueHolderDesign(valid).assemblySqueeze(opening: opening)
                let diagram = OverviewDiagram(input: input, opening: opening)
                #expect(abs(diagram.squeeze - squeeze) < 1e-9)
                let layout = SprueHolderLayout(valid)
                let svg = SVGReader.parse(diagram.svg).root!
                let s = Self.scale
                let headA = Self.rectBox(Self.element(svg, role: "head", half: "a")[0])
                let headB = Self.rectBox(Self.element(svg, role: "head", half: "b")[0])
                let padA = Self.rectBox(Self.element(svg, role: "pad", half: "a")[0])
                // Each half has moved half the squeeze toward the other: the screen distance from
                // the lower edge of head A to the upper edge of head B grows by the whole squeeze
                let headGap = (layout.headY(of: .a).lower - layout.headY(of: .b).upper + squeeze) * s
                #expect(abs((headB.y0 - headA.y1) - headGap) < 0.02, "head gap, opening \(opening), travel \(travel)")
                // The pad of half A stops short of the back wall of head B by travel + preload - squeeze
                let padGap = (layout.headY(of: .b).lower - layout.padFront - squeeze) * s
                #expect(abs((padA.y0 - headB.y1) - padGap) < 0.02)
                // The spring is shorter by the squeeze
                let spring = Self.element(svg, role: "spring").first!
                let numbers = spring.attributes["d"]!.split(whereSeparator: { " ML".contains($0) }).compactMap { Double($0) }
                let ys = stride(from: 1, to: numbers.count, by: 2).map { numbers[$0] }
                #expect(abs((ys.max()! - ys.min()!) / s + valid.beamThickness - (valid.springLength - squeeze)) < 0.05)
            }
        }
    }

    @Test func `the squeeze changes the numbers`() {
        let closed = OverviewDiagram(input: .defaults, opening: 0).svg
        let open = OverviewDiagram(input: .defaults, opening: 1).svg
        #expect(closed != open)
        var longer = SprueHolderInput.defaults
        longer.openingTravel = 9
        #expect(OverviewDiagram(input: longer).svg != OverviewDiagram(input: .defaults).svg)
        #expect(OverviewDiagram(input: .defaults, opening: 0.5).svg == OverviewDiagram(input: .defaults).svg)
    }

    func keyText(_ svg: SVGNode) -> String {
        svg.all("text").filter { $0.attributes["class"] == "key-note" }.map(\.allText).joined(separator: " ")
    }

    @Test func `the title and the key state what is drawn, with numbers from the input`() {
        let svg = root
        #expect(svg.all("text").contains { $0.allText == "View 1: top view of the base, drawn partly squeezed open" })
        #expect(keyText(svg) == "Drawn partly squeezed open (50 percent of the opening travel, 4.5 mm of squeeze): this is not the printed rest position. At rest the inserts overlap by the 1.5 mm preload. The jaws are open by 3 mm.")
        var input = SprueHolderInput.defaults
        input.preload = 2
        input.openingTravel = 8
        let changed = keyText(Self.root(of: input))
        #expect(changed.contains("(50 percent of the opening travel, 6 mm of squeeze)"))
        #expect(changed.contains("overlap by the 2 mm preload"))
        #expect(changed.contains("open by 4 mm."))
        #expect(changed != keyText(svg))
        let wide = OverviewDiagram(input: .defaults, opening: 0.25).svg
        #expect(keyText(SVGReader.parse(wide).root!).contains("25 percent"))
    }

    // MARK: Anchors lie on their parts

    typealias Pt = (x: Double, y: Double)

    static func viewID(of node: SVGNode) -> String {
        var current: SVGNode? = node
        while let n = current {
            if let id = n.attributes["id"], id.hasPrefix("view-") { return id }
            current = n.parent
        }
        return ""
    }

    static func polylines(_ svg: SVGNode) -> [(points: [Pt], width: Double)] {
        element(svg, role: "spring").map { node in
            let nums = node.attributes["d"]!.split(whereSeparator: { " ML".contains($0) }).compactMap { Double($0) }
            let pts = stride(from: 0, to: nums.count - 1, by: 2).map { (x: nums[$0], y: nums[$0 + 1]) }
            return (pts, node.number("stroke-width")!)
        }
    }

    static func distance(_ p: Pt, toLine line: [Pt]) -> Double {
        zip(line, line.dropFirst()).map { a, b -> Double in
            let dx = b.x - a.x, dy = b.y - a.y
            let l2 = dx * dx + dy * dy
            let t = l2 == 0 ? 0 : max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / l2))
            let qx = a.x + t * dx - p.x, qy = a.y + t * dy - p.y
            return (qx * qx + qy * qy).squareRoot()
        }.min() ?? .infinity
    }

    /// The straight runs of a drawn centerline: its horizontal pieces. The turns are the others.
    static func runSegments(_ points: [Pt]) -> [(Pt, Pt)] {
        zip(points, points.dropFirst()).filter { abs($0.y - $1.y) < 0.05 && abs($0.x - $1.x) > 0.5 }.map { ($0, $1) }
    }

    static func turnSegments(_ points: [Pt]) -> [(Pt, Pt)] {
        zip(points, points.dropFirst()).filter { abs($0.y - $1.y) >= 0.05 }.map { ($0, $1) }
    }

    static func polygonBox(_ node: SVGNode) -> Box2 {
        let pts = polygonPoints(node)
        return Box2(x0: pts.map(\.x).min()!, y0: pts.map(\.y).min()!, x1: pts.map(\.x).max()!, y1: pts.map(\.y).max()!)
    }

    static func polygonPoints(_ node: SVGNode) -> [Pt] {
        node.attributes["points"]!.split(separator: " ").map { pair in
            let v = pair.split(separator: ",").compactMap { Double($0) }
            return (x: v[0], y: v[1])
        }
    }

    static func inside(_ p: Pt, _ boxes: [Box2], tolerance: Double = 1.5) -> Bool {
        boxes.contains { p.x >= $0.x0 - tolerance && p.x <= $0.x1 + tolerance && p.y >= $0.y0 - tolerance && p.y <= $0.y1 + tolerance }
    }

    /// Whether `point` lies on a region of `part` in the given view of the SVG. Regions are read
    /// from the drawn elements and from the layout, not from the callouts.
    static func onPart(_ part: HolderPart, view: String, point p: Pt, svg: SVGNode, layout: SprueHolderLayout) -> Bool {
        func boxes(_ role: String, _ half: String? = nil) -> [Box2] { element(svg, role: role, half: half).map(rectBox) }
        let s = scale
        switch view {
        case "view-top":
            let arms = boxes("arm"), spines = boxes("spine"), heads = boxes("head"), legs = boxes("leg")
            let originX = arms.map(\.x0).min()!
            let planTop = boxes("base-bracket").first!, planBoxes = [planTop]
            // A gap between two arms is a channel from the spine of half A to the spine of half B
            let channel = (top: boxes("spine", "b")[0].y1, bottom: boxes("spine", "a")[0].y0)
            func gapBoxes(width: Double) -> [Box2] {
                (0..<(layout.slotCount - 1)).filter { abs(layout.gaps[$0] - width) < 1e-9 }.map {
                    Box2(x0: originX + layout.slots[$0].upper * s, y0: channel.top, x1: originX + layout.slots[$0 + 1].lower * s, y1: channel.bottom)
                }
            }
            switch part {
            case .base: return inside(p, planBoxes)
            case .halfA: return inside(p, boxes("arm", "a") + boxes("spine", "a"))
            case .halfB: return inside(p, boxes("arm", "b") + boxes("spine", "b"))
            case .spine: return inside(p, spines)
            case .arm: return inside(p, arms)
            case .guideGap: return inside(p, gapBoxes(width: layout.input.guideClearance))
            case .reliefGap: return inside(p, gapBoxes(width: layout.input.reliefClearance))
            case .pad: return inside(p, boxes("pad"))
            case .spring:
                return polylines(svg).contains { distance(p, toLine: $0.points) <= $0.width / 2 + 1.5 }
            case .run:
                // On a straight run: the horizontal pieces of the centerline
                return polylines(svg).contains { line in
                    runSegments(line.points).contains { distance(p, toLine: [$0.0, $0.1]) <= line.width / 2 + 1.5 }
                }
            case .turn:
                return polylines(svg).contains { line in
                    turnSegments(line.points).contains { distance(p, toLine: [$0.0, $0.1]) <= line.width / 2 + 1.5 }
                }
            case .foldGap:
                // In the white between two neighbouring runs: between their beams, off the beam
                return polylines(svg).contains { line in
                    let ys = Array(Set(runSegments(line.points).map { ($0.0.y * 10).rounded() / 10 })).sorted()
                    let xs = line.points.map(\.x)
                    guard p.x >= xs.min()! && p.x <= xs.max()! else { return false }
                    let inBand = zip(ys, ys.dropFirst()).contains { lo, hi in p.y > lo + line.width / 2 - 0.5 && p.y < hi - line.width / 2 + 0.5 }
                    return inBand && distance(p, toLine: line.points) >= line.width / 2 - 0.5
                }
            case .jawHead: return inside(p, heads)
            case .leg: return inside(p, legs)
            case .bridge: return inside(p, heads, tolerance: 0) && !inside(p, legs, tolerance: 0)
            case .backWall:
                for half in ["a", "b"] {
                    let head = boxes("head", half)[0], pocket = boxes("pocket", half)[0]
                    let strip = half == "a" ? Box2(x0: head.x0, y0: head.y0, x1: head.x1, y1: pocket.y0)
                                            : Box2(x0: head.x0, y0: pocket.y1, x1: head.x1, y1: head.y1)
                    if inside(p, [strip], tolerance: 0) { return true }
                }
                return false
            case .exitShaft: return inside(p, boxes("exit-shaft"))
            case .squeezeAxis:
                let shafts = svg.all("line").filter { $0.attributes["stroke-width"] == "3" }
                    .map { Box2(x0: $0.number("x1")! - 4, y0: min($0.number("y1")!, $0.number("y2")!), x1: $0.number("x1")! + 4, y1: max($0.number("y1")!, $0.number("y2")!)) }
                return inside(p, shafts)
            case .clampGap:
                let a = boxes("face-plan", "a")[0], b = boxes("face-plan", "b")[0]
                return inside(p, [Box2(x0: a.x0, y0: a.y1, x1: a.x1, y1: b.y0)])
            case .openingTravel:
                let pad = boxes("pad", "a")[0], head = boxes("head", "b")[0]
                return inside(p, [Box2(x0: pad.x0, y0: head.y1, x1: pad.x1, y1: pad.y0)])
            default: return false
            }
        case "view-section":
            let bracket = element(svg, role: "bracket-section").first.map(polygonPoints)!
            let legsS = boxes("leg-section").sorted { $0.x0 < $1.x0 }
            let bracketBox = polygonBox(element(svg, role: "bracket-section").first!)
            switch part {
            case .leg: return inside(p, legsS)
            case .bridge:
                return inside(p, [Box2(x0: legsS.first!.x1, y0: bracketBox.y0, x1: legsS.last!.x0, y1: bracketBox.y1)])
            case .ledge: return inside(p, [Box2(x0: bracket[10].x, y0: bracket[2].y, x1: bracket[8].x, y1: bracket[0].y)])
            case .pocket: return inside(p, [Box2(x0: bracket[10].x, y0: bracket[6].y, x1: bracket[8].x, y1: bracket[2].y)])
            case .plugSlot: return inside(p, [Box2(x0: bracket[1].x, y0: bracket[2].y, x1: bracket[4].x, y1: bracket[1].y)])
            case .hookRoom: return inside(p, boxes("hook-room"))
            case .exitShaft: return inside(p, boxes("exit-shaft-section"))
            case .backbone: return inside(p, [polygonBox(element(svg, role: "backbone-section").first!)])
            default: return false
            }
        case "view-insert":
            let side = polygonBox(element(svg, role: "backbone-side").first!)
            switch part {
            case .jawInsert: return inside(p, boxes("insert-bracket"))
            case .plug: return inside(p, boxes("plug-bracket"))
            case .face: return inside(p, boxes("face-front") + boxes("face-side"))
            case .groove: return inside(p, boxes("groove-vertical") + boxes("groove-horizontal"))
            case .backbone: return inside(p, boxes("cutaway") + [side])
            case .prong: return inside(p, boxes("prong-front"))
            case .hook: return inside(p, element(svg, role: "hook-front").map(polygonBox))
            case .reliefSlot: return inside(p, boxes("relief-slot") + [side])
            case .neck: return inside(p, [side])
            default: return false
            }
        default: return false
        }
    }

    func anchors(_ svg: SVGNode) -> [(part: HolderPart, view: String, point: Pt)] {
        callouts(svg).map {
            (HolderPart(rawValue: Int($0.attributes["data-part"]!)!)!, Self.viewID(of: $0),
             (x: $0.number("data-anchor-x")!, y: $0.number("data-anchor-y")!))
        }
    }

    @Test func `every callout leader ends on its part`() {
        let svg = root
        let all = anchors(svg)
        #expect(all.count >= HolderPart.allCases.count)
        for item in all {
            #expect(Self.onPart(item.part, view: item.view, point: item.point, svg: svg, layout: diagram.layout),
                    "callout \(item.part.number) \(item.part.name) in \(item.view) at \(item.point)")
        }
    }

    @Test func `the anchor checker rejects wrong anchors`() {
        let svg = root
        let layout = diagram.layout
        for item in anchors(svg) {
            let off = (x: item.point.x, y: item.point.y + 3000)
            #expect(!Self.onPart(item.part, view: item.view, point: off, svg: svg, layout: layout), "\(item.part.name) off canvas")
        }
        func center(_ role: String, _ half: String) -> Pt {
            let b = Self.rectBox(Self.element(svg, role: role, half: half)[0])
            return (x: (b.x0 + b.x1) / 2, y: (b.y0 + b.y1) / 2)
        }
        // A spine anchor moved onto the pad, a head anchor moved onto a spring, a bridge anchor moved onto a leg
        #expect(!Self.onPart(.spine, view: "view-top", point: center("pad", "a"), svg: svg, layout: layout))
        #expect(!Self.onPart(.jawHead, view: "view-top", point: Self.polylines(svg)[0].points[0], svg: svg, layout: layout))
        #expect(!Self.onPart(.bridge, view: "view-top", point: center("leg", "a"), svg: svg, layout: layout))
        #expect(!Self.onPart(.guideGap, view: "view-top", point: center("pad", "a"), svg: svg, layout: layout))
        // Controls that the checker accepts correct points
        #expect(Self.onPart(.pad, view: "view-top", point: center("pad", "a"), svg: svg, layout: layout))
        #expect(Self.onPart(.leg, view: "view-top", point: center("leg", "a"), svg: svg, layout: layout))
    }

    @Test func `callout 21 is on the top view and the section`() {
        let svg = root
        let views = Set(anchors(svg).filter { $0.part == .exitShaft }.map(\.view))
        #expect(views == ["view-top", "view-section"])
        // Control: the clamp gap is only on the top view
        #expect(Set(anchors(svg).filter { $0.part == .clampGap }.map(\.view)) == ["view-top"])
    }

    // MARK: Fold counts

    /// An input that keeps `folds` after validation, found by trying spring lengths and beams.
    static func input(keepingFolds folds: Int) -> SprueHolderInput? {
        for (width, arms, travel) in [(70.0, 3, 6.0), (70.0, 2, 2.0)] {
            for beam in stride(from: 0.6, through: 3.0, by: 0.3) {
                for length in stride(from: 8.0, through: 40.0, by: 2.0) {
                    var input = SprueHolderInput.defaults
                    input.width = width
                    input.armsPerHalf = arms
                    input.openingTravel = travel
                    input.beamThickness = beam
                    input.springLength = length
                    input.folds = folds
                    let valid = input.validated()
                    if valid.folds == folds && SprueHolderLayout(valid).isFeasible { return valid }
                }
            }
        }
        return nil
    }

    @Test(arguments: [2, 3, 4, 6, 16])
    func `the sheet is valid and clear for the fold count`(folds: Int) throws {
        let input = try #require(Self.input(keepingFolds: folds), "no feasible input with \(folds) folds")
        #expect(input.folds == folds)
        let diagram = OverviewDiagram(input: input)
        let parsed = SVGReader.parse(diagram.svg)
        #expect(parsed.error == nil)
        let svg = parsed.root!
        let width = svg.number("width")!, height = svg.number("height")!
        let calls = callouts(svg)
        #expect(Set(calls.compactMap { $0.attributes["data-part"] }).count >= 33)
        for node in calls {
            let x = node.number("data-anchor-x")!, y = node.number("data-anchor-y")!
            #expect(x >= 0 && x <= width && y >= 0 && y <= height)
            let circle = node.children.first { $0.attributes["class"] == "callout-circle" }!
            #expect(circle.number("cx")! - 11 >= 0 && circle.number("cx")! + 11 <= width)
        }
        var boxes: [(String, Box2)] = []
        for node in calls {
            let c = node.children.first { $0.attributes["class"] == "callout-circle" }!
            let cx = c.number("cx")!, cy = c.number("cy")!, r = c.number("r")!
            boxes.append(("callout \(node.attributes["data-part"]!)", Box2(x0: cx - r, y0: cy - r, x1: cx + r, y1: cy + r)))
        }
        for text in svg.all("text") where text.attributes["class"] != "callout-number" {
            boxes.append(("text '\(text.allText)'", textBox(text)))
        }
        let clash = firstPairOverlap(boxes)
        #expect(clash == nil, "\(folds) folds: \(clash.map { "\($0.0) overlaps \($0.1)" } ?? "")")
        // The run, turn and fold gap anchors lie on the spring (2 folds have one turn, no inner run)
        for item in anchors(svg) where [.spring, .run, .turn, .foldGap].contains(item.part) {
            #expect(Self.onPart(item.part, view: item.view, point: item.point, svg: svg, layout: diagram.layout), "\(folds) folds, \(item.part.name)")
        }
        // Control: the number of springs and their drawn width follow the input
        #expect(Self.element(svg, role: "spring").count == 2 * input.armsPerHalf)
        #expect(abs(Self.element(svg, role: "spring")[0].number("stroke-width")! - input.beamThickness * Self.scale) < 0.01)
    }

    @Test func `the fold count search is not vacuous`() {
        for folds in [2, 3, 4, 6, 16] {
            #expect(Self.input(keepingFolds: folds) != nil, "\(folds)")
        }
        // Control: 17 folds is outside the range, so no input keeps it
        #expect(Self.input(keepingFolds: 17) == nil)
    }

    // MARK: Fix round 1

    static func leader(_ node: SVGNode) -> (Pt, Pt) {
        let circle = node.children.first { $0.attributes["class"] == "callout-circle" }!
        return ((circle.number("cx")!, circle.number("cy")!), (node.number("data-anchor-x")!, node.number("data-anchor-y")!))
    }

    static func segmentsCross(_ a: (Pt, Pt), _ b: (Pt, Pt)) -> Bool {
        func side(_ p: Pt, _ q: Pt, _ r: Pt) -> Double { (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x) }
        let d1 = side(a.0, a.1, b.0), d2 = side(a.0, a.1, b.1), d3 = side(b.0, b.1, a.0), d4 = side(b.0, b.1, a.1)
        return d1 * d2 < 0 && d3 * d4 < 0
    }

    @Test func `the leaders of the spring parts do not cross each other`() {
        let svg = root
        let springParts: [HolderPart] = [.spring, .run, .turn, .foldGap]
        let leaders = callouts(svg).filter { springParts.contains(HolderPart(rawValue: Int($0.attributes["data-part"]!)!)!) }
            .map { ($0.attributes["data-part"]!, Self.leader($0)) }
        #expect(leaders.count == 4)
        for i in leaders.indices {
            for j in leaders.indices where j > i {
                #expect(!Self.segmentsCross(leaders[i].1, leaders[j].1), "leaders \(leaders[i].0) and \(leaders[j].0) cross")
            }
        }
        // Control: the check sees two crossing segments
        #expect(Self.segmentsCross(((0, 0), (10, 10)), ((0, 10), (10, 0))))
        #expect(!Self.segmentsCross(((0, 0), (10, 0)), ((0, 5), (10, 5))))
    }

    @Test func `the spring anchor is on the serpentine away from every arm and spine`() {
        let svg = root
        let spring = anchors(svg).first { $0.part == .spring }!
        let beam = Self.polylines(svg)[0].width
        let junctions = Self.element(svg, role: "arm").map(Self.rectBox) + Self.element(svg, role: "spine").map(Self.rectBox)
        func clearance(_ p: Pt) -> Double {
            junctions.map { b in
                let dx = max(b.x0 - p.x, 0, p.x - b.x1), dy = max(b.y0 - p.y, 0, p.y - b.y1)
                return (dx * dx + dy * dy).squareRoot()
            }.min()!
        }
        #expect(Self.onPart(.spring, view: "view-top", point: spring.point, svg: svg, layout: diagram.layout))
        #expect(clearance(spring.point) >= beam, "the anchor is \(clearance(spring.point)) px from an arm or spine")
        // Control: the start of a spring touches the arm tip, which this check rejects
        let start = Self.polylines(svg).first { $0.points.first!.y > 0 }!.points.first!
        #expect(clearance(start) < beam)
    }

    @Test func `each anchor check rejects an anchor on a neighbouring part`() {
        let svg = root, layout = diagram.layout
        func point(_ part: HolderPart) -> Pt { anchors(svg).first { $0.part == part && $0.view == "view-top" }!.point }
        func on(_ part: HolderPart, _ p: Pt) -> Bool { Self.onPart(part, view: "view-top", point: p, svg: svg, layout: layout) }
        // Each part's own anchor passes, and the neighbouring part's anchor does not
        let pairs: [(HolderPart, HolderPart)] = [
            (.run, .turn), (.turn, .run), (.foldGap, .run), (.run, .foldGap), (.foldGap, .turn),
            (.guideGap, .reliefGap), (.reliefGap, .guideGap), (.guideGap, .pad), (.reliefGap, .spine),
        ]
        for (own, other) in pairs {
            #expect(on(own, point(own)), "\(own.name) anchor on its own part")
            #expect(!on(own, point(other)), "\(other.name) anchor must not pass as \(own.name)")
        }
        // The spring anchor is anywhere on the serpentine, so the run and the turn anchors pass
        #expect(on(.spring, point(.run)) && on(.spring, point(.turn)))
        #expect(!on(.spring, point(.foldGap)))
    }

    @Test func `the opening is clamped once so the percent and the squeeze agree`() {
        let high = OverviewDiagram(input: .defaults, opening: 1.7)
        let full = OverviewDiagram(input: .defaults, opening: 1)
        #expect(high.opening == 1)
        #expect(abs(high.squeeze - SprueHolderDesign(.defaults).assemblySqueeze(opening: 1)) < 1e-12)
        #expect(high.stateNote.contains("(100 percent of the opening travel, 7.5 mm of squeeze)"))
        #expect(high.svg == full.svg)
        let low = OverviewDiagram(input: .defaults, opening: -0.4)
        #expect(low.opening == 0 && low.stateNote.contains("(0 percent"))
        // Control: a value inside the range is kept
        #expect(OverviewDiagram(input: .defaults, opening: 0.25).opening == 0.25)
    }
}
