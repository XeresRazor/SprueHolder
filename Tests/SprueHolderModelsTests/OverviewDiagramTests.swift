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
}
