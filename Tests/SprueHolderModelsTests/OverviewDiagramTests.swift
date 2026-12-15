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
    static let partCount = HolderPart.allCases.count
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

    static func view(_ root: SVGNode, _ id: String) -> SVGNode {
        root.descendants.first { $0.attributes["id"] == id }!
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

    @Test func `the sheet is 1400 wide and about 1300 high with a white background`() {
        let svg = root
        let width = svg.number("width") ?? 0, height = svg.number("height") ?? 0
        #expect(width == 1400)
        #expect(height > 1100 && height < 1450)
        #expect(svg.attributes["viewBox"] == "0 0 1400 \(svg.attributes["height"]!)")
        let background = svg.children.first { $0.name == "rect" }
        #expect(background?.attributes["fill"] == "#FFFFFF")
        #expect(background?.number("width") == width)
    }

    @Test func `the title and the six views are present`() {
        let texts = root.all("text").map(\.allText)
        #expect(texts.filter { $0 == "SprueHolder: parts of the holder" }.count == 1)
        #expect(!texts.contains("SprueHolder: no such title"))
        for id in ["view-top", "view-section", "view-jaw", "view-key-detail", "view-tab-detail", "view-label"] {
            #expect(root.descendants.contains { $0.attributes["id"] == id }, "\(id)")
        }
        for prefix in ["View 1:", "View 2:", "View 3:", "View 4:", "View 5:", "View 6:"] {
            #expect(texts.contains { $0.hasPrefix(prefix) }, "\(prefix)")
        }
    }

    @Test func `every text is at least 12 px and says so`() {
        let texts = root.all("text")
        // Every callout number, every legend line and group heading, and the labels
        #expect(texts.count > Self.partCount + 5 + Self.partCount)
        let sizes = texts.compactMap { $0.number("font-size") }
        #expect(sizes.count == texts.count)
        #expect(sizes.min()! >= 12)
        #expect(root.attributes["font-family"] == "Helvetica, Arial, sans-serif")
    }

    @Test func `no text on the sheet uses an em dash or names a removed part`() {
        let texts = root.all("text").map(\.allText) + root.all("title").map(\.allText)
        for text in texts {
            #expect(!text.contains("\u{2014}"), "\(text)")
            for name in GlossaryTests.removedNames {
                #expect(!text.contains(name), "\(text) names \(name)")
            }
            #expect(!text.lowercased().contains("insert"), "\(text)")
        }
        // Control: the sheet has text to check
        #expect(texts.count > 60)
    }

    // MARK: Callouts and legend

    func callouts(_ root: SVGNode) -> [SVGNode] {
        root.all("g").filter { $0.attributes["class"] == "callout" }
    }

    func legendEntries(_ root: SVGNode) -> [SVGNode] {
        root.all("text").filter { $0.attributes["data-legend"] != nil }
    }

    func missingNumbers(_ found: Set<Int>) -> [Int] {
        (1...Self.partCount).filter { !found.contains($0) }
    }

    func parts(in view: SVGNode) -> Set<Int> {
        Set(callouts(view).compactMap { $0.attributes["data-part"].flatMap(Int.init) })
    }

    @Test func `there is a callout for every part number`() {
        let found = parts(in: root)
        #expect(missingNumbers(found).isEmpty)
        #expect(found.isSubset(of: Set(1...Self.partCount)))
        // Control: the check reports a part that has no callout
        #expect(missingNumbers(found.subtracting([5])) == [5])
    }

    @Test func `each view calls out the parts it is drawn for`() {
        let svg = root
        let top = parts(in: Self.view(svg, "view-top"))
        let expectedTop: [HolderPart] = [.base, .halfA, .halfB, .spine, .arm, .endArm, .tabSlot, .guideGap, .reliefGap,
                                         .pad, .spring, .run, .turn, .foldGap, .squeezeAxis, .clampGap]
        #expect(Set(expectedTop.map(\.number)).isSubset(of: top))
        let section = parts(in: Self.view(svg, "view-section"))
        let expectedSection: [HolderPart] = [.crest, .rearCurve, .rearSkin, .skinKey, .pad, .backbone, .face, .tab,
                                             .clampGap, .openingTravel]
        #expect(Set(expectedSection.map(\.number)).isSubset(of: section))
        let jaw = parts(in: Self.view(svg, "view-jaw"))
        #expect(Set([HolderPart.jaw, .jawBar, .face, .groove, .tab].map(\.number)).isSubset(of: jaw))
        let key = parts(in: Self.view(svg, "view-key-detail"))
        #expect(Set([HolderPart.skinKey, .keySlot].map(\.number)).isSubset(of: key))
        let tab = parts(in: Self.view(svg, "view-tab-detail"))
        #expect(Set([HolderPart.tab, .tabSlot].map(\.number)).isSubset(of: tab))
        // View 6 calls out every part of the label slot and the label, and only those
        let label = parts(in: Self.view(svg, "view-label"))
        let labelParts = HolderPart.parts(in: .labelSlot) + HolderPart.parts(in: .label)
        #expect(label == Set(labelParts.map(\.number)))
        #expect(labelParts.count == 11)
        // Controls: the squeeze axis is only on the top view, the key slot only on its detail
        #expect(!section.contains(HolderPart.squeezeAxis.number))
        #expect(!top.contains(HolderPart.keySlot.number))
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
        let nine = entries.first { $0.attributes["data-legend"] == "9" }!
        #expect(nine.allText == "9 Relief gap")
        #expect(nine.allText != "9 \(HolderPart.guideGap.name)")
    }

    @Test func `the legend has one entry per part under the seven group headings`() {
        let entries = legendEntries(root)
        #expect(entries.count == Self.partCount)
        #expect(Set(entries.compactMap { $0.attributes["data-legend"] }).count == Self.partCount)
        let headings = root.all("text").filter { $0.attributes["class"] == "legend-group" }.map(\.allText)
        #expect(headings == HolderPart.Group.allCases.map(\.title))
    }

    static func clutter(_ svg: SVGNode, callouts: [SVGNode]) -> [(String, Box2)] {
        var boxes: [(String, Box2)] = []
        for node in callouts {
            let circle = node.children.first { $0.name == "circle" && $0.attributes["class"] == "callout-circle" }!
            let cx = circle.number("cx")!, cy = circle.number("cy")!, r = circle.number("r")!
            boxes.append(("callout \(node.attributes["data-part"]!)", Box2(x0: cx - r, y0: cy - r, x1: cx + r, y1: cy + r)))
        }
        for text in svg.all("text") where text.attributes["class"] != "callout-number" {
            boxes.append(("text '\(text.allText)'", textBox(text)))
        }
        return boxes
    }

    @Test func `callout circles and text labels never overlap`() {
        let boxes = Self.clutter(root, callouts: callouts(root))
        #expect(boxes.count > Self.partCount + 5 + Self.partCount)
        let clash = firstPairOverlap(boxes)
        #expect(clash == nil, "\(clash.map { "\($0.0) overlaps \($0.1)" } ?? "")")

        // Controls: the check does see an overlap when one is made, and a legend label too
        let legend = boxes.first { $0.0.hasPrefix("text '9 ") }!
        #expect(firstPairOverlap(boxes + [("moved", legend.1)]) != nil)
        let circle = boxes.first { $0.0 == "callout 9" }!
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
        for text in svg.all("text") {
            let box = textBox(text)
            #expect(inside(box.x0, box.y0) && inside(box.x1, box.y1), "text \(text.allText)")
        }
        // Control: the test would catch an anchor outside the canvas
        #expect(!inside(-1, 5) && !inside(width + 1, 5) && !inside(5, height + 1))
    }

    // MARK: Derived from the layout

    var modified: SprueHolderInput {
        var input = SprueHolderInput.defaults
        input.springLength = 16
        input.beamThickness = 0.9
        input.endArmWidth = 4
        input.skinKeys = 4
        input.tabWidth = 5
        return input.validated()
    }

    static func inputs(_ modified: SprueHolderInput) -> [SprueHolderInput] {
        [SprueHolderInput.defaults.validated(), modified]
    }

    static func rectBox(_ node: SVGNode) -> Box2 {
        let x = node.number("x")!, y = node.number("y")!
        return Box2(x0: x, y0: y, x1: x + node.number("width")!, y1: y + node.number("height")!)
    }

    /// The box of a rect or polygon.
    static func box(_ node: SVGNode) -> Box2 {
        node.name == "polygon" ? polygonBox(node) : rectBox(node)
    }

    static func near(_ a: Double, _ b: Double, _ tolerance: Double = 0.02) -> Bool { abs(a - b) <= tolerance }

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

    @Test func `the arms, end arms and tab slots of the top view follow the layout`() {
        for input in Self.inputs(modified) {
            let layout = SprueHolderLayout(input)
            let svg = Self.root(of: input)
            let s = Self.scale
            let origin = Self.box(Self.element(svg, role: "end-arm", half: "b")[0]).x0
            for (name, half) in [("a", Half.a), ("b", Half.b)] {
                let arms = Self.element(svg, role: "arm", half: name).sorted { $0.number("x")! < $1.number("x")! }
                #expect(arms.map { Int($0.attributes["data-slot"]!)! } == layout.workingSlots(of: half))
                for (node, k) in zip(arms, layout.workingSlots(of: half)) {
                    #expect(Self.near(node.number("x")!, origin + layout.slots[k].lower * s))
                    #expect(Self.near(node.number("width")!, layout.armWidth * s))
                    // From the inner edge of the spine to the tip
                    #expect(Self.near(node.number("height")!, layout.armLength * s))
                }
                let end = Self.element(svg, role: "end-arm", half: name)
                #expect(end.count == 1)
                let endBox = Self.box(end[0])
                #expect(Self.near(endBox.x1 - endBox.x0, input.endArmWidth * s))
                #expect(Self.near(endBox.x0, origin + layout.slots[layout.endSlot(of: half)].lower * s))
                // The end arm tip is rounded: its corner points are cut away
                let points = Self.polygonPoints(end[0])
                let tipY = half == .a ? endBox.y0 : endBox.y1
                #expect(!points.contains { Self.near($0.y, tipY, 0.01) && (Self.near($0.x, endBox.x0, 0.01) || Self.near($0.x, endBox.x1, 0.01)) })
                // One dashed tab slot per working arm, the slot's size
                let slots = Self.element(svg, role: "tab-slot", half: name).sorted { $0.number("x")! < $1.number("x")! }
                #expect(slots.count == input.armsPerHalf)
                for (node, k) in zip(slots, layout.workingSlots(of: half)) {
                    let x = layout.slotX(slot: k)
                    #expect(Self.near(node.number("x")!, origin + x.lower * s))
                    #expect(Self.near(node.number("width")!, x.length * s))
                    #expect(Self.near(node.number("height")!, layout.slotY(of: half).length * s))
                    #expect(node.attributes["stroke-dasharray"] != nil)
                }
            }
        }
        // Control: the modified input has narrower end arms and tabs
        #expect(modified.endArmWidth != SprueHolderInput.defaults.endArmWidth)
        #expect(modified.tabWidth != SprueHolderInput.defaults.tabWidth)
    }

    @Test func `the pads and the jaw bars of the top view span the full width at the layout positions`() {
        for input in Self.inputs(modified) {
            let layout = SprueHolderLayout(input)
            let svg = Self.root(of: input)
            let s = Self.scale
            for (name, half) in [("a", Half.a), ("b", Half.b)] {
                let pad = Self.element(svg, role: "pad", half: name)
                #expect(pad.count == 1)
                let padBox = Self.box(pad[0])
                #expect(Self.near(padBox.x1 - padBox.x0, input.width * s))
                #expect(Self.near(padBox.y1 - padBox.y0, layout.padY(of: half).length * s))
                let backbone = Self.element(svg, role: "backbone-plan", half: name)
                let face = Self.element(svg, role: "face-plan", half: name)
                #expect(backbone.count == 1 && face.count == 1)
                #expect(Self.near(backbone[0].number("width")!, input.width * s))
                #expect(Self.near(backbone[0].number("height")!, layout.backboneThickness * s))
                #expect(Self.near(face[0].number("height")!, input.faceLayer * s))
            }
        }
    }

    @Test func `the section draws the rear profile, the keys, the jaws and the tab from the layout`() {
        for input in Self.inputs(modified) {
            let layout = SprueHolderLayout(input)
            let svg = Self.root(of: input)
            let s = Self.scale
            #expect(Self.element(svg, role: "section-key").count == 2 * input.skinKeys)
            #expect(Self.element(svg, role: "section-skin").count == 2)
            #expect(Self.element(svg, role: "section-rear-curve").count == 2)
            let bed = Self.element(svg, role: "section-bed")[0].number("y1")!
            // The crest: the top of the skin is crestZ above the bed
            for skin in Self.element(svg, role: "section-skin") {
                #expect(Self.near(bed - Self.polygonBox(skin).y0, layout.crestZ * s, 0.05))
            }
            // The tab ends tabRecess above the bed and reaches up to the bar
            let tab = Self.element(svg, role: "section-tab", half: "a")
            #expect(tab.count == 1)
            let tabBox = Self.rectBox(tab[0])
            #expect(Self.near(bed - tabBox.y1, layout.tabBottomZ * s))
            #expect(Self.near(bed - tabBox.y0, layout.jawBottomZ * s))
            #expect(Self.near(tabBox.x1 - tabBox.x0, input.tabThickness * s))
            // The tab passes through the slot in the arm, which is the slot's length
            let slot = Self.rectBox(Self.element(svg, role: "section-slot")[0])
            #expect(Self.near(slot.x1 - slot.x0, layout.slotY(of: .a).length * s))
            #expect(slot.x0 < tabBox.x0 && tabBox.x1 < slot.x1)
            // Both bars float the Z clearance above the arms
            for name in ["a", "b"] {
                let bar = Self.rectBox(Self.element(svg, role: "section-bar", half: name)[0])
                #expect(Self.near(bed - bar.y1, layout.jawBottomZ * s))
                #expect(Self.near(bed - bar.y0, layout.jawTopZ * s))
            }
            // The spring of the cut arm shows each run
            #expect(Self.element(svg, role: "section-run").count == input.folds)
        }
    }

    @Test func `the jaw front view has a plain tab on each working arm of half A`() {
        for input in Self.inputs(modified) {
            let layout = SprueHolderLayout(input)
            let svg = Self.root(of: input)
            let s = Self.scale
            let origin = Self.box(Self.element(svg, role: "end-arm", half: "b")[0]).x0
            let tabs = Self.element(svg, role: "jaw-tab").map(Self.rectBox).sorted { $0.x0 < $1.x0 }
            #expect(tabs.count == input.armsPerHalf)
            for (tab, k) in zip(tabs, layout.workingSlots(of: .a)) {
                #expect(Self.near((tab.x0 + tab.x1) / 2, origin + layout.slots[k].center * s))
                #expect(Self.near(tab.x1 - tab.x0, input.tabWidth * s))
            }
            let bar = Self.box(Self.element(svg, role: "jaw-bar")[0])
            #expect(Self.near(bar.x1 - bar.x0, input.width * s))
            #expect(Self.element(svg, role: "jaw-groove-vertical").count > 0)
            #expect(Self.element(svg, role: "jaw-groove-horizontal").count == JawDesign(layout: layout).horizontalGrooveZ.count)
        }
    }

    /// Every shape the jaw front view draws: the bar, the face and its grooves, the plain tabs and
    /// the bracket, and the cutaway of the face.
    static let jawViewRoles: Set<String> = ["jaw-bar", "jaw-bracket", "jaw-face", "jaw-groove-horizontal",
                                            "jaw-groove-vertical", "jaw-tab", "cutaway"]

    @Test func `View 5 stays below its caption for a short jaw`() {
        for height in [8.0, 12, 18, 32] {
            var input = SprueHolderInput.defaults
            input.setJawHeight(height)
            let svg = Self.root(of: input.validated())
            let detail = Self.view(svg, "view-tab-detail")
            let caption = detail.all("text").first { $0.text.hasPrefix("View 5") }
            let bar = Self.rectBox(Self.element(svg, role: "detail-bar")[0])
            #expect(bar.y0 >= (caption?.number("y") ?? .infinity) + 10, "jaw height \(height)")
        }
    }

    @Test func `View 5 shows a plain tab in its slot with the clearance on both sides`() {
        let input = SprueHolderInput.defaults.validated()
        let s = OverviewDiagram.tabScale
        let tab = Self.rectBox(Self.element(root, role: "detail-tab")[0])
        let slot = Self.rectBox(Self.element(root, role: "detail-slot")[0])
        #expect(Self.near(tab.x1 - tab.x0, input.tabWidth * s))
        #expect(Self.near(slot.x1 - slot.x0, (input.tabWidth + input.slotClearance) * s))
        #expect(Self.near(tab.x0 - slot.x0, input.slotClearance / 2 * s))
        #expect(Self.near(slot.x1 - tab.x1, input.slotClearance / 2 * s))
        // Nothing is drawn on the tab edges, in View 5 or in the jaw view
        let detail = Self.view(root, "view-tab-detail")
        let roles = Set(detail.descendants.compactMap { $0.attributes["data-role"] })
        #expect(roles.isSubset(of: ["detail-arm", "detail-slot", "detail-bar", "detail-tab"]), "\(roles)")
        let jawRoles = Set(Self.view(root, "view-jaw").descendants.compactMap { $0.attributes["data-role"] })
        #expect(jawRoles.isSubset(of: Self.jawViewRoles), "\(jawRoles.subtracting(Self.jawViewRoles))")
        // View 5 draws the slot and nothing cut into its walls: its only circles are the callouts
        // and their anchor dots
        let circles = detail.descendants.filter { $0.name == "circle" }
        #expect(!circles.isEmpty)
        #expect(circles.allSatisfy { $0.attributes["class"] == "callout-circle" || $0.attributes["r"] == "2.6" })
    }

    @Test func `changing the input changes the SVG numbers`() {
        let base = OverviewDiagram(input: .defaults).svg
        var wider = SprueHolderInput.defaults
        wider.width = 90
        var longer = SprueHolderInput.defaults
        longer.springLength = 18
        var curved = SprueHolderInput.defaults
        curved.thumbrestHeight = 9
        #expect(OverviewDiagram(input: wider).svg != base)
        #expect(OverviewDiagram(input: longer).svg != base)
        #expect(OverviewDiagram(input: curved).svg != base)
        #expect(OverviewDiagram(input: modified).svg != base)
        // Control: the same input gives the same SVG
        #expect(OverviewDiagram(input: .defaults).svg == base)
    }

    @Test func `the overview is drawn from the new layout, not the compatibility layer`() throws {
        let url = Self.repositoryRoot.appendingPathComponent("Sources/SprueHolderModels/Diagrams/OverviewDiagram.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        #expect(!source.contains("LegacyLayout"))
        #expect(!source.contains(".legacy"))
        #expect(source.contains("SprueHolderLayout"))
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

    @Test func `the top view and the section equal the layout shifted by the squeeze, from the design's function`() {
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
                let faceA = Self.rectBox(Self.element(svg, role: "face-plan", half: "a")[0])
                let faceB = Self.rectBox(Self.element(svg, role: "face-plan", half: "b")[0])
                let backboneB = Self.rectBox(Self.element(svg, role: "backbone-plan", half: "b")[0])
                let padA = Self.box(Self.element(svg, role: "pad", half: "a")[0])
                // Each half has moved half the squeeze toward the other: the clamp gap is the
                // squeeze less the preload
                #expect(abs((faceB.y0 - faceA.y1) - (squeeze - valid.preload) * s) < 0.02, "clamp gap, opening \(opening), travel \(travel)")
                // The pad of half A stops short of the back of half B's jaw bar by travel + preload - squeeze
                let padGap = (layout.backY(of: .b) - layout.padFront(of: .a) - squeeze) * s
                #expect(abs((padA.y0 - backboneB.y1) - padGap) < 0.02)
                // The same gap in the section
                let core = Self.polygonBox(Self.element(svg, role: "section-core", half: "a")[0])
                let barB = Self.rectBox(Self.element(svg, role: "section-bar", half: "b")[0])
                #expect(abs((barB.x0 - core.x1) - padGap) < 0.02)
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
        #expect(keyText(svg) == "Drawn partly squeezed open (50 percent of the opening travel, 4.5 mm of squeeze): this is not the printed rest position. At rest the jaw faces overlap by the 2 mm preload. The jaws are open by 2.5 mm, and the pads stop against the jaw bars after 2.5 mm more.")
        var input = SprueHolderInput.defaults
        input.preload = 1.5
        input.openingTravel = 8
        let changed = keyText(Self.root(of: input))
        #expect(changed.contains("(50 percent of the opening travel, 5.5 mm of squeeze)"))
        #expect(changed.contains("overlap by the 1.5 mm preload"))
        #expect(changed.contains("open by 4 mm,"))
        #expect(changed.contains("after 4 mm more."))
        #expect(changed != keyText(svg))
        let wide = OverviewDiagram(input: .defaults, opening: 0.25).svg
        #expect(keyText(SVGReader.parse(wide).root!).contains("25 percent"))
    }

    @Test func `View 6 draws the slot and the seated label from LabelSlots and LabelDesign`() async throws {
        let svg = root, v = diagram.labelView, s = OverviewDiagram.LabelView.scale
        let L = SprueHolderLimits.self
        func box(_ role: String) -> Box2 { Self.box(Self.element(svg, role: role)[0]) }
        // The plan section: the groove floor, the strip, the plate, the border and the I
        let groove = Self.polygonPoints(Self.element(svg, role: "label-plan-groove")[0])
        let floorY = groove.map(\.y).min()!
        let floor = groove.filter { abs($0.y - floorY) < 0.01 }.map(\.x)
        #expect(Self.near(floor.max()! - floor.min()!, v.slot.floorWidth * s), "\(floor)")
        #expect(abs(v.slot.floorWidth - 6.33) < 0.005)
        let strip = box("label-plan-strip"), plate = box("label-plan-plate")
        #expect(Self.near(strip.x1 - strip.x0, L.labelStripWidth * s) && Self.near(plate.x1 - plate.x0, L.labelPlateWidth * s))
        // The label is drawn the lift out of its slot: its tail tip is the lift behind the tail tip seated
        let tail = box("label-plan-tail")
        #expect(Self.near(tail.x1 - tail.x0, L.labelTipWidth * s))
        #expect(Self.near(floorY + (v.slot.floorY - L.labelTipY + OverviewDiagram.LabelView.lift) * s, tail.y0))
        // The label dimples are the bumps grown by half the clearance, two of each
        #expect(Self.element(svg, role: "label-plan-dimple").count == 2 && Self.element(svg, role: "label-plan-bump").count == 2)
        // The section: the border reaches the face plane of the text, the hull is under the text
        let hull = Self.polygonPoints(Self.element(svg, role: "label-section-hull")[0])
        let text = Self.polygonPoints(Self.element(svg, role: "label-section-text")[0])
        func length(_ a: Pt, _ b: Pt) -> Double { ((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)).squareRoot() }
        #expect(Self.near(length(hull[0], hull[1]), LabelText.capHeight * s) && Self.near(length(text[0], text[1]), LabelText.capHeight * s))
        #expect(Self.near(length(hull[1], hull[2]), v.label.hullHeight * s) && Self.near(length(text[1], text[2]), v.label.raisedHeight * s))
        for border in Self.element(svg, role: "label-section-border").map(Self.polygonPoints) {
            #expect(Self.near(length(border[0], border[1]), v.label.borderWidth * s))
            #expect(Self.near(length(border[1], border[2]), (v.label.hullHeight + v.label.raisedHeight) * s))
        }
        // The plate in the section is the plate height up the face: the raised plate, shortened
        // at its top edge by its relief times tan 30, so it ends 0.3 mm under the crest
        #expect(abs(v.label.plateHeight - (13.74 - tan(Double.pi / 6))) < 0.005 && abs(v.label.topZ - (v.layout.crestZ - 0.3)) < 1e-9)
        // The I of the label is as wide as the font makes it
        let i = try await LabelDesignTests.textBounds(OverviewDiagram.LabelView.character)
        #expect(abs(i.size.x - OverviewDiagram.LabelView.characterWidth) < 0.1, "\(i.size.x)")
        #expect(Self.near(box("label-plan-text").x1 - box("label-plan-text").x0, OverviewDiagram.LabelView.characterWidth * s))
        // The slot is the middle one of half A
        #expect(v.slotX == SprueHolderLayout(.defaults).labelSlotCenters[1])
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

    static func polylinePoints(_ node: SVGNode) -> [Pt] { polygonPoints(node) }

    static func inside(_ p: Pt, _ boxes: [Box2], tolerance: Double = 1.5) -> Bool {
        boxes.contains { p.x >= $0.x0 - tolerance && p.x <= $0.x1 + tolerance && p.y >= $0.y0 - tolerance && p.y <= $0.y1 + tolerance }
    }

    /// Whether `p` lies inside the polygon, or within `tolerance` of its outline.
    static func inside(_ p: Pt, polygon: [Pt], tolerance: Double = 1.5) -> Bool {
        var inside = false
        var j = polygon.count - 1
        for i in polygon.indices {
            let a = polygon[i], b = polygon[j]
            if (a.y > p.y) != (b.y > p.y), p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x { inside.toggle() }
            j = i
        }
        return inside || distance(p, toLine: polygon + [polygon[0]]) <= tolerance
    }

    /// Whether `p` lies on one of the drawn elements of `role`, rects or polygons.
    static func onRole(_ p: Pt, _ svg: SVGNode, _ role: String, half: String? = nil, tolerance: Double = 1.5) -> Bool {
        element(svg, role: role, half: half).contains { node in
            node.name == "polygon" ? inside(p, polygon: polygonPoints(node), tolerance: tolerance)
                                   : inside(p, [rectBox(node)], tolerance: tolerance)
        }
    }

    /// Whether `point` lies on a region of `part` in the given view of the SVG. Regions are read
    /// from the drawn elements and from the layout, not from the callouts.
    static func onPart(_ part: HolderPart, view: String, point p: Pt, svg: SVGNode, layout: SprueHolderLayout) -> Bool {
        func boxes(_ role: String, _ half: String? = nil) -> [Box2] { element(svg, role: role, half: half).map(box) }
        func on(_ role: String, _ half: String? = nil, tolerance: Double = 1.5) -> Bool { onRole(p, svg, role, half: half, tolerance: tolerance) }
        let s = scale
        switch view {
        case "view-top":
            let originX = boxes("end-arm", "b")[0].x0
            // Frame parts under a jaw bar are hidden, so no anchor of the frame may lie there
            let underJaw = on("backbone-plan", tolerance: 0) || on("face-plan", tolerance: 0)
            // A gap between two arms is a channel from the spine of half B to the spine of half A
            let channel = (top: boxes("spine", "b")[0].y1, bottom: boxes("spine", "a")[0].y0)
            func gapBoxes(width: Double) -> [Box2] {
                (0..<(layout.slotCount - 1)).filter { abs(layout.gaps[$0] - width) < 1e-9 }.map {
                    Box2(x0: originX + layout.slots[$0].upper * s, y0: channel.top, x1: originX + layout.slots[$0 + 1].lower * s, y1: channel.bottom)
                }
            }
            switch part {
            case .base: return inside(p, boxes("base-bracket"))
            case .halfA: return !underJaw && (on("arm", "a") || on("end-arm", "a") || on("spine", "a"))
            case .halfB: return !underJaw && (on("arm", "b") || on("end-arm", "b") || on("spine", "b"))
            case .spine: return on("spine")
            case .arm: return !underJaw && on("arm", tolerance: 0.5)
            case .endArm: return !underJaw && on("end-arm", tolerance: 0.5)
            case .tabSlot: return on("tab-slot", tolerance: 0.5)
            case .guideGap: return !underJaw && inside(p, gapBoxes(width: layout.input.guideClearance))
            case .reliefGap: return !underJaw && inside(p, gapBoxes(width: layout.input.reliefClearance))
            case .pad: return on("pad")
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
            case .squeezeAxis:
                let shafts = element(svg, role: "squeeze-arrow").map {
                    Box2(x0: $0.number("x1")! - 4, y0: min($0.number("y1")!, $0.number("y2")!), x1: $0.number("x1")! + 4, y1: max($0.number("y1")!, $0.number("y2")!))
                }
                return inside(p, shafts)
            case .clampGap:
                let a = boxes("face-plan", "a")[0], b = boxes("face-plan", "b")[0]
                return inside(p, [Box2(x0: a.x0, y0: a.y1, x1: a.x1, y1: b.y0)])
            default: return false
            }
        case "view-section":
            switch part {
            case .pad: return on("section-core")
            case .crest:
                // Near the top of a skin, which is the crest
                return element(svg, role: "section-skin").contains { skin in
                    let points = polygonPoints(skin)
                    let top = points.map(\.y).min()!
                    let crest = points.filter { $0.y < top + 0.5 }
                    return crest.contains { (($0.x - p.x) * ($0.x - p.x) + ($0.y - p.y) * ($0.y - p.y)).squareRoot() <= s }
                        && inside(p, polygon: points, tolerance: 1.5)
                }
            case .rearCurve:
                return element(svg, role: "section-rear-curve").contains { distance(p, toLine: polylinePoints($0)) <= 2 }
            case .rearSkin: return on("section-skin", tolerance: 1)
            case .skinKey: return on("section-key", tolerance: 1)
            case .backbone: return on("section-bar", tolerance: 1) || on("section-tab", tolerance: 1)
            case .jawBar: return on("section-bar", tolerance: 1) || on("section-face", tolerance: 1)
            case .face: return on("section-face", tolerance: 1)
            case .tab: return on("section-tab", tolerance: 1)
            case .arm: return on("section-arm", tolerance: 1) && !on("section-slot", tolerance: 0)
            case .spring: return on("section-run", tolerance: 1.5)
            case .clampGap:
                let a = boxes("section-face", "a")[0], b = boxes("section-face", "b")[0]
                return inside(p, [Box2(x0: b.x1, y0: a.y0, x1: a.x0, y1: a.y1)])
            case .openingTravel:
                let core = boxes("section-core", "a")[0], bar = boxes("section-bar", "b")[0]
                return inside(p, [Box2(x0: core.x1, y0: core.y0, x1: bar.x0, y1: bar.y1)])
            default: return false
            }
        case "view-jaw":
            switch part {
            case .jaw: return inside(p, boxes("jaw-bracket"))
            case .jawBar: return on("jaw-bar", tolerance: 1) && !on("jaw-face", tolerance: 0)
            case .face: return on("jaw-face", tolerance: 0) && !on("jaw-groove-vertical", tolerance: 0) && !on("jaw-groove-horizontal", tolerance: 0)
            case .groove: return on("jaw-groove-vertical", tolerance: 1) || on("jaw-groove-horizontal", tolerance: 1)
            case .tab: return on("jaw-tab", tolerance: 1)
            default: return false
            }
        case "view-key-detail":
            switch part {
            case .skinKey: return on("detail-key", tolerance: 1)
            case .keySlot: return on("detail-key-slot", tolerance: 1)
            case .rearSkin: return on("detail-skin", tolerance: 1) || on("detail-key", tolerance: 1)
            default: return false
            }
        case "view-tab-detail":
            switch part {
            case .tab: return on("detail-tab", tolerance: 1)
            case .tabSlot: return on("detail-slot", tolerance: 0.5) && !on("detail-tab", tolerance: 0)
            case .arm: return on("detail-arm", tolerance: 0) && !on("detail-slot", tolerance: 0)
            default: return false
            }
        case "view-label":
            // The label is drawn over the base, so a part of the base must not lie under it
            let underLabel = on("label-section-plate", tolerance: 0) || on("label-section-tail", tolerance: 0)
                || on("label-plan-plate", tolerance: 0) || on("label-plan-tail", tolerance: 0)
            switch part {
            case .label: return inside(p, boxes("label-bracket"))
            case .labelPlate: return (on("label-section-plate", tolerance: 1) || on("label-plan-plate", tolerance: 1))
                && !on("label-section-hull", tolerance: 0) && !on("label-section-text", tolerance: 0)
            case .tail: return on("label-section-tail", tolerance: 0) || on("label-plan-tail", tolerance: 0)
            case .labelText: return on("label-section-text", tolerance: 1) || on("label-plan-text", tolerance: 1)
            case .textHull: return on("label-section-hull", tolerance: 1) || on("label-plan-hull", tolerance: 1)
            case .border: return on("label-section-border", tolerance: 1) || on("label-plan-border", tolerance: 1)
            case .slotLedge: return on("label-ledge", tolerance: 0.5) && !underLabel
            case .labelSlot: return on("label-plan-groove", tolerance: 0) && !underLabel
            case .labelStrip: return on("label-plan-strip", tolerance: 0) && !on("label-plan-groove", tolerance: 0)
                && !on("label-plan-dimple", tolerance: 0) && !underLabel
            case .detentDimple: return on("label-plan-dimple", tolerance: 0.5) && !on("label-plan-groove", tolerance: 0)
            case .detentBump: return on("label-plan-bump", tolerance: 0.5) && !on("label-plan-tail", tolerance: 0)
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
        func center(_ role: String, _ half: String? = nil) -> Pt {
            let b = Self.box(Self.element(svg, role: role, half: half)[0])
            return (x: (b.x0 + b.x1) / 2, y: (b.y0 + b.y1) / 2)
        }
        func on(_ part: HolderPart, _ view: String, _ p: Pt) -> Bool { Self.onPart(part, view: view, point: p, svg: svg, layout: layout) }
        // Anchors moved onto a neighbouring part
        #expect(!on(.tabSlot, "view-top", center("end-arm", "a")))
        #expect(!on(.endArm, "view-top", center("tab-slot", "a")))
        #expect(!on(.arm, "view-top", center("tab-slot", "a")), "an arm under the jaw bar is hidden")
        #expect(!on(.guideGap, "view-top", center("arm", "a")))
        #expect(!on(.keySlot, "view-key-detail", center("detail-key")))
        #expect(!on(.skinKey, "view-key-detail", center("detail-key-slot")))
        #expect(!on(.tab, "view-section", center("section-bar", "b")))
        #expect(!on(.face, "view-section", center("section-bar", "a")))
        #expect(!on(.tabSlot, "view-tab-detail", center("detail-tab")))
        #expect(!on(.jawBar, "view-jaw", center("jaw-groove-vertical")))
        #expect(!on(.labelStrip, "view-label", center("label-plan-groove")))
        #expect(!on(.labelSlot, "view-label", center("label-plan-skin")))
        #expect(!on(.tail, "view-label", center("label-plan-plate")))
        #expect(!on(.detentBump, "view-label", center("label-plan-tail")))
        #expect(!on(.slotLedge, "view-label", center("label-section-plate")))
        #expect(!on(.textHull, "view-label", center("label-section-text")))
        // Controls that the checker accepts correct points
        #expect(on(.pad, "view-top", center("pad", "a")))
        #expect(on(.tab, "view-section", center("section-tab", "a")))
        #expect(on(.keySlot, "view-key-detail", center("detail-key-slot")))
    }

    @Test func `the clamp gap is on the top view and the section, the opening travel on the section`() {
        let svg = root
        #expect(Set(anchors(svg).filter { $0.part == .clampGap }.map(\.view)) == ["view-top", "view-section"])
        #expect(Set(anchors(svg).filter { $0.part == .openingTravel }.map(\.view)) == ["view-section"])
    }

    // MARK: Leaders

    static func leader(_ node: SVGNode) -> (Pt, Pt) {
        let circle = node.children.first { $0.attributes["class"] == "callout-circle" }!
        return ((circle.number("cx")!, circle.number("cy")!), (node.number("data-anchor-x")!, node.number("data-anchor-y")!))
    }

    static func segmentsCross(_ a: (Pt, Pt), _ b: (Pt, Pt)) -> Bool {
        func side(_ p: Pt, _ q: Pt, _ r: Pt) -> Double { (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x) }
        let d1 = side(a.0, a.1, b.0), d2 = side(a.0, a.1, b.1), d3 = side(b.0, b.1, a.0), d4 = side(b.0, b.1, a.1)
        return d1 * d2 < 0 && d3 * d4 < 0
    }

    static func firstCrossing(_ leaders: [(String, (Pt, Pt))]) -> (String, String)? {
        for i in leaders.indices {
            for j in leaders.indices where j > i {
                if segmentsCross(leaders[i].1, leaders[j].1) { return (leaders[i].0, leaders[j].0) }
            }
        }
        return nil
    }

    func leaders(_ svg: SVGNode, view: String) -> [(String, (Pt, Pt))] {
        callouts(Self.view(svg, view)).map { ($0.attributes["data-part"]!, Self.leader($0)) }
    }

    static let views = ["view-top", "view-section", "view-jaw", "view-key-detail", "view-tab-detail", "view-label"]

    @Test func `no two leaders cross, in the top view and in every other view`() {
        let svg = root
        let top = leaders(svg, view: "view-top")
        #expect(top.count >= 16)
        let crossing = Self.firstCrossing(top)
        #expect(crossing == nil, "top view leaders \(crossing.map { "\($0.0) and \($0.1)" } ?? "") cross")
        for view in Self.views.dropFirst() {
            let found = Self.firstCrossing(leaders(svg, view: view))
            #expect(found == nil, "\(view) leaders \(found.map { "\($0.0) and \($0.1)" } ?? "") cross")
        }
        // Control: the check sees two crossing segments
        #expect(Self.segmentsCross(((0, 0), (10, 10)), ((0, 10), (10, 0))))
        #expect(!Self.segmentsCross(((0, 0), (10, 0)), ((0, 5), (10, 5))))
        #expect(Self.firstCrossing([("a", ((0, 0), (10, 10))), ("b", ((0, 10), (10, 0)))]) != nil)
    }

    @Test func `no leader runs through another callout circle`() {
        let svg = root
        let nodes = callouts(svg)
        for node in nodes {
            let line = Self.leader(node)
            for other in nodes where other !== node {
                let c = Self.leader(other).0
                #expect(Self.distance(c, toLine: [line.0, line.1]) > OverviewDiagram.calloutRadius,
                        "the leader of \(node.attributes["data-part"]!) runs through callout \(other.attributes["data-part"]!)")
            }
        }
        // Control: a segment through a center is at distance 0
        #expect(Self.distance((5, 0), toLine: [(0, 0), (10, 0)]) == 0)
    }

    @Test func `the leaders cross no other leader and end on their part for other inputs`() {
        var twoArms = SprueHolderInput.defaults
        twoArms.armsPerHalf = 2
        var tall = SprueHolderInput.defaults
        tall.thumbrestHeight = 9
        tall.skinKeys = 3
        for input in [modified, twoArms.validated(), tall.validated()] {
            let diagram = OverviewDiagram(input: input)
            let svg = SVGReader.parse(diagram.svg).root!
            for view in Self.views {
                let found = Self.firstCrossing(leaders(svg, view: view))
                #expect(found == nil, "\(view) leaders \(found.map { "\($0.0) and \($0.1)" } ?? "") cross")
            }
            for item in anchors(svg) {
                #expect(Self.onPart(item.part, view: item.view, point: item.point, svg: svg, layout: diagram.layout),
                        "\(input.armsPerHalf) arms: callout \(item.part.number) \(item.part.name) in \(item.view)")
            }
            let clash = firstPairOverlap(Self.clutter(svg, callouts: callouts(svg)))
            #expect(clash == nil, "\(clash.map { "\($0.0) overlaps \($0.1)" } ?? "")")
        }
    }

    @Test func `the spring anchor is on the serpentine away from every arm and spine`() {
        let svg = root
        let spring = anchors(svg).first { $0.part == .spring && $0.view == "view-top" }!
        let beam = Self.polylines(svg)[0].width
        let junctions = (Self.element(svg, role: "arm") + Self.element(svg, role: "end-arm") + Self.element(svg, role: "spine")).map(Self.box)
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
            (.arm, .endArm), (.endArm, .arm), (.tabSlot, .arm), (.arm, .tabSlot), (.halfA, .halfB), (.halfB, .halfA),
        ]
        for (own, other) in pairs {
            #expect(on(own, point(own)), "\(own.name) anchor on its own part")
            #expect(!on(own, point(other)), "\(other.name) anchor must not pass as \(own.name)")
        }
        // The spring anchor is anywhere on the serpentine, so the run and the turn anchors pass
        #expect(on(.spring, point(.run)) && on(.spring, point(.turn)))
        #expect(!on(.spring, point(.foldGap)))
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
        #expect(Set(calls.compactMap { $0.attributes["data-part"] }).count >= Self.partCount)
        for node in calls {
            let x = node.number("data-anchor-x")!, y = node.number("data-anchor-y")!
            #expect(x >= 0 && x <= width && y >= 0 && y <= height)
            let circle = node.children.first { $0.attributes["class"] == "callout-circle" }!
            #expect(circle.number("cx")! - 11 >= 0 && circle.number("cx")! + 11 <= width)
        }
        let clash = firstPairOverlap(Self.clutter(svg, callouts: calls))
        #expect(clash == nil, "\(folds) folds: \(clash.map { "\($0.0) overlaps \($0.1)" } ?? "")")
        // The run, turn and fold gap anchors lie on the spring (2 folds have one turn, no inner run)
        for item in anchors(svg) where [.spring, .run, .turn, .foldGap].contains(item.part) {
            #expect(Self.onPart(item.part, view: item.view, point: item.point, svg: svg, layout: diagram.layout), "\(folds) folds, \(item.part.name)")
        }
        let crossing = Self.firstCrossing(leaders(svg, view: "view-top"))
        #expect(crossing == nil, "\(folds) folds: leaders \(crossing.map { "\($0.0) and \($0.1)" } ?? "") cross")
        // Control: the number of springs and their drawn width follow the input
        #expect(Self.element(svg, role: "spring").count == 2 * input.armsPerHalf)
        #expect(abs(Self.element(svg, role: "spring")[0].number("stroke-width")! - input.beamThickness * Self.scale) < 0.01)
        #expect(Self.element(svg, role: "section-run").count == folds)
    }

    @Test func `the fold count search is not vacuous`() {
        for folds in [2, 3, 4, 6, 16] {
            #expect(Self.input(keepingFolds: folds) != nil, "\(folds)")
        }
        // Control: 17 folds is outside the range, so no input keeps it
        #expect(Self.input(keepingFolds: 17) == nil)
    }

    @Test func `the opening is clamped once so the percent and the squeeze agree`() {
        let high = OverviewDiagram(input: .defaults, opening: 1.7)
        let full = OverviewDiagram(input: .defaults, opening: 1)
        #expect(high.opening == 1)
        #expect(abs(high.squeeze - SprueHolderDesign(.defaults).assemblySqueeze(opening: 1)) < 1e-12)
        #expect(high.stateNote.contains("(100 percent of the opening travel, 7 mm of squeeze)"))
        #expect(high.svg == full.svg)
        let low = OverviewDiagram(input: .defaults, opening: -0.4)
        #expect(low.opening == 0 && low.stateNote.contains("(0 percent"))
        // Control: a value inside the range is kept
        #expect(OverviewDiagram(input: .defaults, opening: 0.25).opening == 0.25)
    }
}
