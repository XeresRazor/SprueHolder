import Foundation
import Testing
@testable import SprueHolderModels

/// The diagrams of the Base frame and the Jaw parameters: each marks its dimension
/// at the input's value times the diagram's scale, reads the value from the input, puts the ends
/// of the dimension on the edges of the parts it measures, and names the parts it shows with the
/// glossary names. The checks shared by every diagram (sheet, title, caption, text size, overlaps,
/// files) are in `HelpCatalogTests`.
struct HelpDiagramTests {
    typealias T = HelpCatalogTests

    struct Case: Sendable {
        let id: String
        let dimension: String
        let scale: Double
        let value: @Sendable (SprueHolderInput) -> Double
        let text: @Sendable (String) -> String
        let edit: @Sendable (inout SprueHolderInput) -> Void
    }

    static func mm(_ value: String) -> String { "\(value) mm" }

    static let cases: [Case] = [
        Case(id: "width", dimension: "width", scale: ParameterDiagrams.planScale, value: { $0.width },
             text: { "Width = \($0) mm" }, edit: { $0.width = 90 }),
        Case(id: "depth", dimension: "depth", scale: ParameterDiagrams.planScale, value: { $0.depth },
             text: { "Depth = \($0) mm" }, edit: { $0.depth = 66 }),
        Case(id: "height", dimension: "height", scale: ParameterDiagrams.heightScale, value: { $0.height },
             text: { "H = \($0) mm" }, edit: { $0.height = 10 }),
        Case(id: "spine-thickness", dimension: "spine", scale: ParameterDiagrams.planScale, value: { $0.spineThickness },
             text: mm, edit: { $0.spineThickness = 9 }),
        Case(id: "guide-clearance", dimension: "guide", scale: ParameterDiagrams.gapScale, value: { $0.guideClearance },
             text: mm, edit: { $0.guideClearance = 0.4 }),
        Case(id: "relief-clearance", dimension: "relief", scale: ParameterDiagrams.gapScale, value: { $0.reliefClearance },
             text: mm, edit: { $0.reliefClearance = 1.5 }),
        Case(id: "thumbrest-height", dimension: "thumbrest", scale: ParameterDiagrams.padSectionScale, value: { $0.thumbrestHeight },
             text: mm, edit: { $0.thumbrestHeight = 9 }),
        Case(id: "z-clearance", dimension: "z-clearance", scale: ParameterDiagrams.barScale, value: { $0.zClearance },
             text: mm, edit: { $0.zClearance = 0.6 }),
        Case(id: "insert-thickness", dimension: "insert", scale: ParameterDiagrams.jawScale, value: { $0.insertThickness },
             text: mm, edit: { $0.insertThickness = 8 }),
        Case(id: "preload", dimension: "preload", scale: ParameterDiagrams.jawScale, value: { $0.preload },
             text: mm, edit: { $0.preload = 3 }),
        Case(id: "face-layer", dimension: "face", scale: ParameterDiagrams.jawScale, value: { $0.faceLayer },
             text: mm, edit: { $0.faceLayer = 2.4 }),
        // The whole jaw at the scale of the pad face: 9 px per mm at the default width and both rows
        Case(id: "pad-columns", dimension: "pad-width", scale: padColumnsScale, value: { $0.padWidth },
             text: mm, edit: { $0.padColumns = 4 }),
        Case(id: "pad-length", dimension: "pad-length", scale: ParameterDiagrams.padSizeScale, value: { $0.padLength },
             text: mm, edit: { $0.padLength = 7 }),
        Case(id: "groove-width", dimension: "groove-width", scale: ParameterDiagrams.grooveWidthScale, value: { $0.grooveWidth },
             text: mm, edit: { $0.grooveWidth = 2 }),
        Case(id: "pad-height", dimension: "pad-height", scale: ParameterDiagrams.padHeightScale, value: { $0.padHeight },
             text: mm, edit: { $0.padHeight = 0.6 }),
        Case(id: "end-arm-width", dimension: "end-arm", scale: ParameterDiagrams.endArmScale, value: { $0.endArmWidth },
             text: mm, edit: { $0.endArmWidth = 7 }),
        Case(id: "skin-thickness", dimension: "skin", scale: ParameterDiagrams.skinScale, value: { $0.skinThickness },
             text: mm, edit: { $0.skinThickness = 2 }),
        // Deeper keys need a thinner skin to fit on the default pad
        Case(id: "key-depth", dimension: "key-depth", scale: ParameterDiagrams.keyDepthScale, value: { $0.keyDepth },
             text: mm, edit: { $0.skinThickness = 1.2; $0.keyDepth = 0.9 }),
        Case(id: "tab-thickness", dimension: "tab-thickness", scale: ParameterDiagrams.tabPlanScale, value: { $0.tabThickness },
             text: mm, edit: { $0.tabThickness = 2.4 }),
        Case(id: "tab-width", dimension: "tab-width", scale: ParameterDiagrams.tabPlanScale, value: { $0.tabWidth },
             text: mm, edit: { $0.tabWidth = 5 }),
        Case(id: "tab-recess", dimension: "tab-recess", scale: ParameterDiagrams.recessScale, value: { $0.tabRecess },
             text: mm, edit: { $0.tabRecess = 1.5 }),
    ]

    /// The scale of the pad columns diagram at the defaults, which its edit keeps.
    static let padColumnsScale: Double = {
        let v = SprueHolderInput.defaults.validated()
        return ParameterDiagrams.padFaceScale(v, SprueHolderLayout(v))
    }()

    /// The diagrams whose dimension sits in the part itself, so it has no extension lines.
    static let inPlace: Set<String> = ["z-clearance", "skin-thickness"]

    /// The diagrams that show a count, not a length; they are checked on their own below.
    static let counts: Set<String> = ["arms-per-half", "spring-sections", "pad-rows"]

    /// The diagrams with a radius, a half value, a least value or no dimension at all; they are
    /// checked on their own below.
    static let others: Set<String> = ["skin-keys", "rear-radius", "jaw-corner-radius",
                                      "slot-clearance", "slot-wall", "arm-root-radius", "arm-tip-radius",
                                      "pad-style", "pad-slope", "pad-diameter", "pad-arrangement"]

    /// The glossary parts each diagram names.
    static let labels: [String: [HolderPart]] = [
        "width": [.halfA, .halfB, .arm, .endArm],
        "depth": [.spine, .tabSlot],
        "height": [.arm, .endArm],
        "arms-per-half": [.halfA, .halfB, .endArm],
        "spring-sections": [.arm, .spring],
        "spine-thickness": [.spine, .arm],
        "guide-clearance": [.guideGap, .reliefGap, .halfA, .halfB],
        "relief-clearance": [.guideGap, .reliefGap, .halfA, .halfB],
        "thumbrest-height": [.pad, .crest, .arm],
        "z-clearance": [.arm, .tab, .jawBar],
        "insert-thickness": [.jaw, .tab],
        "preload": [.jaw, .tabSlot],
        "face-layer": [.face, .backbone],
        "pad-rows": [.face],
        "pad-columns": [.face],
        "pad-length": [.face, .groove],
        "groove-width": [.groove, .face],
        "pad-height": [.groove, .face, .backbone],
        "pad-style": [.face, .groove],
        "pad-slope": [.face, .groove],
        "pad-diameter": [.face],
        "pad-arrangement": [.face],
        "end-arm-width": [.endArm, .arm],
        "rear-radius": [.spine, .endArm],
        "arm-root-radius": [.arm, .spine, .spring, .guideGap],
        "arm-tip-radius": [.arm, .run, .guideGap],
        "skin-thickness": [.rearSkin, .pad],
        "skin-keys": [.skinKey, .rearSkin, .pad],
        "key-depth": [.skinKey, .rearSkin, .pad],
        "jaw-corner-radius": [.face, .groove],
        "tab-thickness": [.tab, .tabSlot, .arm],
        "tab-width": [.tab, .tabSlot, .arm],
        "tab-recess": [.tab, .arm, .jawBar],
        "slot-clearance": [.tab, .tabSlot, .arm],
        "slot-wall": [.tabSlot, .arm, .spring],
    ]

    static func changed(_ edit: (inout SprueHolderInput) -> Void) -> SprueHolderInput {
        var input = SprueHolderInput.defaults
        edit(&input)
        return input
    }

    static func rect(_ root: SVGNode, role: String) -> SVGNode? {
        root.all("rect").first { $0.attributes["data-role"] == role }
    }

    static func ends(_ line: SVGNode) -> (x: [Double], y: [Double]) {
        ([line.number("x1")!, line.number("x2")!].sorted(), [line.number("y1")!, line.number("y2")!].sorted())
    }

    static func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 0.02 }

    // MARK: Every diagram outside the Springs section

    @Test func `the cases cover every diagram outside the Springs section`() {
        let ids = HelpCatalog.entries.filter { $0.section != "Springs" }.compactMap(\.diagram)
        #expect(Set(Self.cases.map(\.id)).union(Self.counts).union(Self.others) == Set(ids))
        #expect(Set(Self.cases.map(\.id)).isDisjoint(with: Self.counts.union(Self.others)) && Self.counts.isDisjoint(with: Self.others))
        #expect(Set(Self.labels.keys) == Set(ids))
        // Control: a Springs diagram is not a case
        #expect(!Self.cases.contains { $0.id == "folds" })
    }

    @Test(arguments: HelpDiagramTests.cases.map(\.id))
    func `the dimension is the value times the scale and its text reads the value`(id: String) throws {
        let c = try #require(Self.cases.first { $0.id == id })
        var lengths: [Double] = []
        for input in [SprueHolderInput.defaults, Self.changed(c.edit)] {
            let v = input.validated()
            let root = T.root(id, input)
            let line = try #require(T.dimension(root, c.dimension), "\(id)")
            #expect(abs(T.length(line) - c.value(v) * c.scale) < 0.01, "\(id): \(T.length(line)) for \(c.value(v))")
            #expect(T.dimensionText(root, c.dimension) == c.text(SVG.num(c.value(v))), "\(id)")
            let heads = root.all("polygon").filter { $0.attributes["data-dimension"] == c.dimension }
            #expect(heads.count == 2, "\(id) has an arrowhead at each end")
            if !Self.inPlace.contains(id) {
                #expect(T.isComplete(root, c.dimension), "\(id) has its extension lines")
            }
            lengths.append(T.length(line))
        }
        // Control: the edit changes the dimension
        #expect(abs(lengths[0] - lengths[1]) > 1, "\(id)")
    }

    @Test(arguments: Array(HelpDiagramTests.labels.keys).sorted())
    func `the diagram names its parts with the glossary names`(id: String) throws {
        let texts = T.root(id).all("text").map(\.allText)
        for part in try #require(Self.labels[id]) {
            #expect(texts.contains("\(part.name) (\(part.number))"), "\(id): \(part.name)")
        }
        // Control: a part that no help diagram draws is not named
        #expect(!texts.contains("\(HolderPart.squeezeAxis.name) (\(HolderPart.squeezeAxis.number))"))
    }

    // MARK: The base from above

    /// The bounding box of a polygon's points.
    static func bounds(_ polygon: SVGNode) -> (x0: Double, y0: Double, x1: Double, y1: Double) {
        let p = points(polygon)
        return (p.map(\.x).min()!, p.map(\.y).min()!, p.map(\.x).max()!, p.map(\.y).max()!)
    }

    static func polygon(_ root: SVGNode, role: String, half: String? = nil) -> SVGNode? {
        root.all("polygon").first { $0.attributes["data-role"] == role && (half == nil || $0.attributes["data-half"] == half) }
    }

    @Test func `width and depth run between the outer edges of the spines`() throws {
        let width = T.root("width")
        let v = SprueHolderInput.defaults.validated()
        let spines = width.all("polygon").filter { $0.attributes["data-role"] == "spine" }
        #expect(spines.count == 2)
        let x = Self.ends(try #require(T.dimension(width, "width"))).x
        for spine in spines {
            let b = Self.bounds(spine)
            #expect(Self.near(x[0], b.x0) && Self.near(x[1], b.x1))
        }
        let depth = T.root("depth")
        let y = Self.ends(try #require(T.dimension(depth, "depth"))).y
        let b = Self.bounds(try #require(Self.polygon(depth, role: "spine", half: "b")))
        let a = Self.bounds(try #require(Self.polygon(depth, role: "spine", half: "a")))
        #expect(Self.near(y[0], b.y0))
        #expect(Self.near(y[1], a.y1))
        #expect(Self.near(y[1] - y[0], v.depth * ParameterDiagrams.planScale))
        // Control: the spine of half A is not at the top
        #expect(!Self.near(y[0], a.y0))
    }

    @Test(arguments: [SprueHolderInput.defaults, HelpDiagramTests.changed { $0.armsPerHalf = 2; $0.width = 60 }])
    func `the plan has end arms, slotted working arms and rounded rear corners from the layout`(input: SprueHolderInput) throws {
        let v = input.validated()
        let layout = SprueHolderLayout(v)
        let s = ParameterDiagrams.planScale
        for id in ["width", "depth", "arms-per-half", "spine-thickness"] {
            let root = T.root(id, input)
            let arms = root.all("rect").filter { $0.attributes["data-role"] == "arm" }
            #expect(arms.count == 2 * v.armsPerHalf, "\(id)")
            for arm in arms {
                let k = Int(arm.attributes["data-slot"]!)!
                #expect(!layout.isEndArm(k) && Self.near(arm.number("width")!, layout.armWidth * s), "\(id)")
            }
            // One tab slot in every working arm, inside its arm
            let slots = root.all("rect").filter { $0.attributes["data-role"] == "tab-slot" }
            #expect(slots.count == 2 * v.armsPerHalf, "\(id)")
            for slot in slots {
                let arm = try #require(arms.first { $0.attributes["data-slot"] == slot.attributes["data-slot"] })
                #expect(slot.number("x")! > arm.number("x")! && slot.number("x")! + slot.number("width")! < arm.number("x")! + arm.number("width")!)
                #expect(Self.near(slot.number("width")!, (v.tabWidth + v.slotClearance) * s))
            }
            // An end arm at each side, the end arm width wide
            let ends = root.all("polygon").filter { $0.attributes["data-role"] == "end-arm" }
            #expect(ends.count == 2, "\(id)")
            #expect(ends.allSatisfy { let b = Self.bounds($0); return Self.near(b.x1 - b.x0, v.endArmWidth * s) })
            // The rear corners of the spines are rounded: the outer corner point is not on the outline
            let spine = Self.bounds(try #require(Self.polygon(root, role: "spine", half: "a")))
            #expect(!Self.points(try #require(Self.polygon(root, role: "spine", half: "a"))).contains { Self.near($0.x, spine.x0) && Self.near($0.y, spine.y1) })
            // A see-through pad on each half
            #expect(root.all("polygon").filter { $0.attributes["data-role"] == "pad" }.count == 2)
        }
    }

    @Test(arguments: [4.0, 10.0])
    func `the plan rounds the rear corners with the radius BaseDesign cuts`(radius: Double) throws {
        let input = Self.changed { $0.rearRadius = radius }
        let v = input.validated(), layout = SprueHolderLayout(v)
        let r = layout.rearCornerRadius, s = ParameterDiagrams.planScale
        #expect(r == radius)
        let root = T.root("width", input)
        let spineNode = try #require(Self.polygon(root, role: "spine", half: "a"))
        let spine = Self.bounds(spineNode)
        // World coordinates of a drawn point: from a working arm of half A, whose left edge is at
        // its slot's lower X, and the back edge of half A's spine at world y = 0
        let k = layout.workingSlots(of: .a)[0]
        let arm = try #require(root.all("rect").first { $0.attributes["data-role"] == "arm" && $0.attributes["data-slot"] == String(k) })
        let left = arm.number("x")! - layout.slots[k].lower * s
        func world(_ p: (x: Double, y: Double)) -> (x: Double, y: Double) { ((p.x - left) / s, (spine.y1 - p.y) / s) }
        func outsideCut(_ p: (x: Double, y: Double)) -> Bool {
            for cx in [r, v.width - r] where abs(p.x - cx) < r - 1e-6 && p.y < r - 1e-6 {
                if hypot(p.x - cx, p.y - r) > r + 0.02 { return false }
            }
            return true
        }
        let spinePoints = Self.points(spineNode).map(world)
        #expect(spinePoints.allSatisfy(outsideCut), "spine outside the corner arcs")
        // Where the arc leaves the spine's inner edge: the full radius, not one clipped to the spine.
        // The plan draws the arc as 8 chords, so the point is where those chords cross the edge
        let t = v.spineThickness
        func chordCrossing() -> (x: Double, y: Double) {
            let outline = OverviewDiagram.roundedOutline(Interval(0, v.width), Interval(0, 2 * v.depth), radius: r,
                                                         rounded: OverviewDiagram.rearCorners(of: .a), steps: 8)
            for (a, b) in zip(outline, outline.dropFirst() + [outline[0]])
            where min(a.0, b.0) < r && (a.1 - t) * (b.1 - t) <= 0 && abs(b.1 - a.1) > 1e-12 {
                return (a.0 + (t - a.1) / (b.1 - a.1) * (b.0 - a.0), t)
            }
            return (.nan, t)
        }
        let meet = r > t ? chordCrossing() : (x: 0.0, y: r)
        if r > t { #expect(abs(meet.x - (r - (r * r - (r - t) * (r - t)).squareRoot())) < 0.1) }
        #expect(spinePoints.contains { abs($0.y - meet.y) < 0.02 && abs($0.x - meet.x) < 0.02 }, "the arc leaves the spine at \(meet)")
        // Half A's end arm at the right is cut too when the radius passes the spine
        let end = try #require(root.all("polygon").first { $0.attributes["data-role"] == "end-arm" && $0.attributes["data-half"] == "a" })
        let endPoints = Self.points(end).map(world)
        #expect(endPoints.allSatisfy(outsideCut), "end arm outside the corner arcs")
        let corner = endPoints.contains { abs($0.x - v.width) < 0.02 && abs($0.y - t) < 0.02 }
        #expect(corner == (r <= t), "end arm corner at the spine is \(r <= t ? "kept" : "cut")")
    }

    @Test(arguments: [SprueHolderInput.defaults, HelpDiagramTests.changed { $0.armsPerHalf = 5; $0.width = 90 }])
    func `the spring sections diagram has the base at every count, drawn from the layout`(input: SprueHolderInput) throws {
        let root = T.root("spring-sections", input)
        let s = ParameterDiagrams.sectionsScale
        let groups = root.all("g").filter { $0.attributes["data-sections"] != nil }
        #expect(groups.compactMap { $0.attributes["data-sections"] } == ["2", "3", "4"])
        var right = -Double.infinity
        for group in groups {
            let n = Int(group.attributes["data-sections"]!)!
            let v = ParameterDiagrams.sectionsInput(input.validated(), n)
            let layout = SprueHolderLayout(v)
            #expect(v.armsPerHalf == n && v.width == SprueHolderInput.width(forSections: n))
            // Every working arm is the default arm width, whatever the count
            let arms = group.all("rect").filter { $0.attributes["data-role"] == "arm" }
            #expect(arms.count == 2 * n)
            for arm in arms {
                #expect(Self.near(arm.number("width")!, SprueHolderLayout(.defaults).armWidth * s), "\(n)")
                #expect(Self.near(arm.number("width")!, layout.armWidth * s), "\(n)")
            }
            #expect(group.all("path").filter { $0.attributes["data-role"] == "spring" }.count == 2 * n)
            // One numbered bracket per section, over its two working arms
            let numbers = group.all("text").filter { $0.attributes["data-section-number"] != nil }.map(\.allText)
            #expect(numbers == (1...n).map(String.init))
            #expect(group.all("path").filter { $0.attributes["data-section"] != nil }.count == n)
            #expect(group.all("text").contains { $0.allText == "\(n) sections" })
            // The width, at the plan scale
            let line = try #require(T.dimension(group, "width-\(n)"))
            #expect(abs(T.length(line) - v.width * s) < 0.02, "\(n): \(T.length(line))")
            #expect(T.dimensionText(group, "width-\(n)") == "\(SVG.num(v.width)) mm")
            #expect(T.isComplete(group, "width-\(n)"))
            // The plans stand side by side, left to right
            let x = Self.ends(line).x
            #expect(x[0] > right && x[1] <= 560)
            right = x[1]
        }
        // Control: the widths differ from count to count
        #expect(T.dimensionText(root, "width-2") != T.dimensionText(root, "width-3"))
    }

    @Test func `the spring sections diagram shows the default widths`() {
        let root = T.root("spring-sections")
        #expect(T.dimensionText(root, "width-2") == "47.35 mm")
        #expect(T.dimensionText(root, "width-3") == "65.9 mm")
        #expect(T.dimensionText(root, "width-4") == "85 mm")
    }

    @Test func `the spine dimension spans the spine of half A`() throws {
        let root = T.root("spine-thickness")
        let spine = Self.bounds(try #require(Self.polygon(root, role: "spine", half: "a")))
        let y = Self.ends(try #require(T.dimension(root, "spine"))).y
        #expect(Self.near(y[0], spine.y0) && Self.near(y[1], spine.y1))
    }

    @Test(arguments: [2, 3, 4, 5])
    func `arms per half numbers every working arm of each half`(arms: Int) throws {
        let input = Self.changed { $0.armsPerHalf = arms }
        let v = input.validated()
        let root = T.root("arms-per-half", input)
        let rects = root.all("rect").filter { $0.attributes["data-role"] == "arm" }
        #expect(rects.count == 2 * v.armsPerHalf)
        for half in ["a", "b"] {
            #expect(rects.filter { $0.attributes["data-half"] == half }.count == v.armsPerHalf)
            let numbers = root.all("text").compactMap { $0.attributes["data-arm-number"] }.filter { $0.hasPrefix(half) }
            #expect(numbers == (1...v.armsPerHalf).map { "\(half)\($0)" })
        }
        #expect(root.all("text").contains { $0.allText == "\(v.armsPerHalf) arms per half" })
        // Each number sits over the middle of its arm; the end arms are not numbered
        let layout = SprueHolderLayout(v)
        let numberA1 = try #require(root.all("text").first { $0.attributes["data-arm-number"] == "a1" })
        let armA1 = try #require(rects.first { $0.attributes["data-slot"] == String(layout.workingSlots(of: .a)[0]) })
        #expect(Self.near(numberA1.number("x")!, armA1.number("x")! + armA1.number("width")! / 2))
        #expect(root.all("polygon").filter { $0.attributes["data-role"] == "end-arm" }.count == 2)
    }

    // MARK: The clearances

    @Test(arguments: [true, false])
    func `the clearance close-up has both gaps at their widths and marks one`(guide: Bool) throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.guideClearance = 0.4; $0.reliefClearance = 1.5 }] {
            let v = input.validated()
            let s = ParameterDiagrams.gapScale
            let root = T.root(guide ? "guide-clearance" : "relief-clearance", input)
            let arms = root.all("rect").filter { ["arm", "end-arm"].contains($0.attributes["data-role"]) }
            let k = ParameterDiagrams.clearanceSlot(SprueHolderLayout(v))
            #expect(arms.map { $0.attributes["data-slot"] } == [k - 1, k, k + 1].map(String.init))
            // The middle arm has the guide clearance at its left and the relief clearance at its right
            #expect(SprueHolderLayout(v).gaps[k - 1] == v.guideClearance && SprueHolderLayout(v).gaps[k] == v.reliefClearance)
            func right(_ n: SVGNode) -> Double { n.number("x")! + n.number("width")! }
            #expect(Self.near(arms[1].number("x")! - right(arms[0]), v.guideClearance * s))
            #expect(Self.near(arms[2].number("x")! - right(arms[1]), v.reliefClearance * s))
            let guideGap = try #require(Self.rect(root, role: "guide-gap")), reliefGap = try #require(Self.rect(root, role: "relief-gap"))
            #expect(Self.near(guideGap.number("width")!, v.guideClearance * s))
            #expect(Self.near(reliefGap.number("width")!, v.reliefClearance * s))
            let marked = guide ? guideGap : reliefGap
            let x = Self.ends(try #require(T.dimension(root, guide ? "guide" : "relief"))).x
            #expect(Self.near(x[0], marked.number("x")!) && Self.near(x[1], right(marked)))
            // Only one gap is marked
            #expect(T.dimension(root, guide ? "relief" : "guide") == nil)
        }
    }

    // MARK: The sections

    @Test func `the height runs from the bed to the top of the arms across the base`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.height = 10 }] {
            let v = input.validated()
            let s = ParameterDiagrams.heightScale
            let root = T.root("height", input)
            let arms = root.all("rect").filter { ["arm", "end-arm"].contains($0.attributes["data-role"]) }
            #expect(!arms.isEmpty && arms.allSatisfy { Self.near($0.number("height")!, v.height * s) })
            let end = try #require(arms.first { $0.attributes["data-role"] == "end-arm" })
            #expect(Self.near(end.number("width")!, v.endArmWidth * s))
            let y = Self.ends(try #require(T.dimension(root, "height"))).y
            #expect(Self.near(y[0], end.number("y")!) && Self.near(y[1], end.number("y")! + end.number("height")!))
            // The section is at the middle of the base, clear of the slots, and has no jaw
            #expect(root.all("rect").filter { $0.attributes["data-role"] == "tab-slot" }.isEmpty)
            #expect(Self.rect(root, role: "bar") == nil)
        }
    }

    @Test func `the thumbrest height is the crest above the arm top plus the Z clearance`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.thumbrestHeight = 9; $0.zClearance = 0.6 }] {
            let v = input.validated()
            let layout = SprueHolderLayout(v)
            let s = ParameterDiagrams.padSectionScale
            let root = T.root("thumbrest-height", input)
            let arm = try #require(Self.rect(root, role: "arm"))
            let armTop = arm.number("y")!
            let y = Self.ends(try #require(T.dimension(root, "thumbrest"))).y
            #expect(Self.near(armTop - y[1], v.zClearance * s))
            #expect(Self.near(armTop - y[0], (layout.crestZ - v.height) * s))
            // The top of the skin is the crest: the highest point of the section
            let skin = Self.bounds(try #require(Self.polygon(root, role: "skin-a")))
            #expect(Self.near(skin.y0, y[0]))
            // The crest is at least the Z clearance plus 3 mm above the arms
            #expect(armTop - y[0] >= (v.zClearance + 3) * s - 0.01)
            // The pad core and the key teeth of the skin are drawn (the default skin has none), and
            // the arm has its tab slot
            #expect(Self.polygon(root, role: "core-a") != nil)
            #expect(root.all("polygon").filter { $0.attributes["data-role"] == "key" }.count == RearProfile(layout).teeth.count)
            #expect(Self.rect(root, role: "slot") != nil)
            // Control: the dimension does not start at the arm top
            #expect(!Self.near(y[1], armTop))
        }
    }

    @Test func `the Z clearance spans the gap between an arm of half B and the jaw bar`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.zClearance = 0.6 }, Self.changed { $0.armsPerHalf = 2; $0.width = 60 }] {
            let v = input.validated()
            let root = T.root("z-clearance", input)
            let span = try #require(root.all("rect").first { $0.attributes["data-role"] == "arm" && $0.attributes["data-slot"] == "2" })
            #expect(span.attributes["data-half"] == "b")
            let bar = try #require(Self.rect(root, role: "bar"))
            #expect(bar.attributes["data-half"] == "a")
            let line = try #require(T.dimension(root, "z-clearance"))
            let y = Self.ends(line).y
            #expect(Self.near(y[1], span.number("y")!))
            #expect(Self.near(y[0], bar.number("y")! + bar.number("height")!))
            // The dimension stands over the arm, and the bar spans it
            let x = line.number("x1")!
            #expect(x > span.number("x")! && x < span.number("x")! + span.number("width")!)
            #expect(bar.number("x")! < span.number("x")!)
            #expect(bar.number("x")! + bar.number("width")! > span.number("x")! + span.number("width")!)
            #expect(Self.near(span.number("y")! - (bar.number("y")! + bar.number("height")!), v.zClearance * ParameterDiagrams.barScale))
            // The tabs of half A go down through the slots of half A's arms, and the arm of half B has no slot
            let tabs = root.all("rect").filter { $0.attributes["data-role"] == "tab" }
            #expect(!tabs.isEmpty && tabs.allSatisfy { ["1", "3"].contains($0.attributes["data-slot"]) })
            for tab in tabs {
                let slot = try #require(root.all("rect").first { $0.attributes["data-role"] == "tab-slot" && $0.attributes["data-slot"] == tab.attributes["data-slot"] })
                // Inside its slot; the slot and the tab of the last arm are both cut at the right edge of the view
                #expect(tab.number("x")! > slot.number("x")! && tab.number("x")! + tab.number("width")! <= slot.number("x")! + slot.number("width")! + 0.01)
                #expect(Self.near(tab.number("y")!, bar.number("y")! + bar.number("height")!), "the tab hangs from the bar")
            }
            #expect(!root.all("rect").contains { $0.attributes["data-role"] == "tab-slot" && $0.attributes["data-slot"] == "2" })
        }
    }

    // MARK: The jaws

    @Test func `installed, the faces touch and the jaw parts have their thicknesses`() throws {
        for id in ["insert-thickness", "face-layer"] {
            for input in [SprueHolderInput.defaults, Self.changed { $0.insertThickness = 8; $0.faceLayer = 2.4 }] {
                let v = input.validated()
                let layout = SprueHolderLayout(v)
                let s = ParameterDiagrams.jawScale
                let root = T.root(id, input)
                let faceA = try #require(Self.rect(root, role: "face-a")), faceB = try #require(Self.rect(root, role: "face-b"))
                let backboneA = try #require(Self.rect(root, role: "backbone-a"))
                #expect(Self.near(faceA.number("x")!, faceB.number("x")! + faceB.number("width")!), "\(id): the faces touch")
                #expect(Self.near(faceA.number("width")!, v.faceLayer * s), "\(id)")
                #expect(Self.near(faceA.number("width")! + backboneA.number("width")!, v.insertThickness * s), "\(id)")
                #expect(Self.near(faceA.number("height")!, (layout.jawTopZ - layout.jawBottomZ) * s), "\(id)")
                // Half A's tab is flush with the back of its backbone and as thick as the tab thickness
                let tab = try #require(Self.rect(root, role: "tab-a"))
                #expect(Self.near(tab.number("x")! + tab.number("width")!, backboneA.number("x")! + backboneA.number("width")!), "\(id)")
                #expect(Self.near(tab.number("width")!, v.tabThickness * s), "\(id)")
                #expect(Self.near(tab.number("y")!, backboneA.number("y")! + backboneA.number("height")!), "\(id): the tab hangs from the bar")
            }
        }
    }

    @Test func `the jaw dimensions end on the edges they measure`() throws {
        let s = ParameterDiagrams.jawScale
        let v = SprueHolderInput.defaults.validated()
        // The jaw: from its face to its back
        let insert = T.root("insert-thickness")
        let faceA = try #require(Self.rect(insert, role: "face-a")), backboneA = try #require(Self.rect(insert, role: "backbone-a"))
        let x = Self.ends(try #require(T.dimension(insert, "insert"))).x
        #expect(Self.near(x[0], faceA.number("x")!) && Self.near(x[1], backboneA.number("x")! + backboneA.number("width")!))
        // The face layer: the red layer of half A
        let face = T.root("face-layer")
        let faceRect = try #require(Self.rect(face, role: "face-a"))
        let fx = Self.ends(try #require(T.dimension(face, "face"))).x
        #expect(Self.near(fx[0], faceRect.number("x")!) && Self.near(fx[1], faceRect.number("x")! + faceRect.number("width")!))
        // The bar of the face is the jaw height less the Z clearance tall
        #expect(Self.near(faceRect.number("height")!, (v.jawHeight - v.zClearance) * s))
        #expect(!Self.near(faceRect.number("height")!, v.jawHeight * s))
    }

    @Test func `as printed, two jaws would overlap by the preload`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.preload = 3 }] {
            let v = input.validated()
            let s = ParameterDiagrams.jawScale
            let root = T.root("preload", input)
            let ghostA = try #require(Self.rect(root, role: "ghost-a")), ghostB = try #require(Self.rect(root, role: "ghost-b"))
            #expect(Self.near(ghostA.number("width")!, v.insertThickness * s))
            #expect(Self.near(ghostB.number("width")!, v.insertThickness * s))
            let overlap = ghostB.number("x")! + ghostB.number("width")! - ghostA.number("x")!
            #expect(Self.near(overlap, v.preload * s))
            let x = Self.ends(try #require(T.dimension(root, "preload"))).x
            #expect(Self.near(x[0], ghostA.number("x")!) && Self.near(x[1], ghostB.number("x")! + ghostB.number("width")!))
            // Half A's tab is drawn in its slot, the slot clearance around it
            let tab = try #require(Self.rect(root, role: "ghost-tab-a")), slot = try #require(Self.rect(root, role: "slot"))
            #expect(Self.near(slot.number("width")! - tab.number("width")!, v.slotClearance * s))
            // No jaw is drawn installed in this diagram
            #expect(Self.rect(root, role: "face-a") == nil)
        }
    }

    @Test func `the diagrams show the defaults the owner sees`() {
        let expected: [(String, String, String)] = [
            ("width", "width", "Width = 47.35 mm"), ("depth", "depth", "Depth = 64.35 mm"), ("height", "height", "H = 8 mm"),
            ("spine-thickness", "spine", "4 mm"), ("guide-clearance", "guide", "0.25 mm"),
            ("relief-clearance", "relief", "0.8 mm"), ("thumbrest-height", "thumbrest", "4 mm"),
            ("z-clearance", "z-clearance", "0.4 mm"), ("insert-thickness", "insert", "6 mm"), ("preload", "preload", "2 mm"),
            ("face-layer", "face", "3 mm"), ("pad-columns", "pad-width", "5.81 mm"), ("pad-length", "pad-length", "4.55 mm"),
        ]
        for (id, name, text) in expected {
            #expect(T.dimensionText(T.root(id), name) == text, "\(id)")
        }
        #expect(T.root("arms-per-half").all("text").contains { $0.allText == "2 arms per half" })
        let grooves: [(String, String, String)] = [
            ("groove-width", "groove-width", "2.5 mm"), ("pad-height", "pad-height", "1 mm"),
        ]
        for (id, name, text) in grooves {
            #expect(T.dimensionText(T.root(id), name) == text, "\(id)")
        }
        let redesign: [(String, String, String)] = [
            ("end-arm-width", "end-arm", "5 mm"), ("rear-radius", "rear-radius-corner", "R 4 mm"),
            ("rear-radius", "rear-radius-tip", "R 2.5 mm"), ("skin-thickness", "skin", "1.7 mm"),
            ("key-depth", "key-depth", "0.6 mm"), ("jaw-corner-radius", "jaw-corner", "R 3 mm"),
            ("tab-thickness", "tab-thickness", "3 mm"), ("tab-width", "tab-width", "6 mm"),
            ("tab-recess", "tab-recess", "0.4 mm"), ("slot-clearance", "slot-clearance-x", "Half of 0.35 mm"),
            ("slot-clearance", "slot-clearance-y", "Half of 0.35 mm"), ("slot-wall", "slot-wall", "At least 3 mm"),
        ]
        for (id, name, text) in redesign {
            #expect(T.dimensionText(T.root(id), name) == text, "\(id) \(name)")
        }
        #expect(T.root("skin-keys").all("text").contains { $0.allText == "2 skin keys" })
        #expect(T.root("pad-rows").all("text").contains { $0.allText == "2 rows" })
        #expect(T.root("pad-rows").all("text").contains { $0.allText == "Jaw height 12 mm" })
        #expect(T.root("pad-columns").all("text").contains { $0.allText == "6 columns" })
    }

    // MARK: The face grooves

    static func points(_ polygon: SVGNode) -> [(x: Double, y: Double)] {
        polygon.attributes["points"]!.split(separator: " ").map {
            let xy = $0.split(separator: ",").map { Double($0)! }
            return (xy[0], xy[1])
        }
    }

    @Test(arguments: [PadStyle.square, .circular])
    func `the pad rows diagram numbers every row and gives the jaw height`(_ style: PadStyle) throws {
        for rows in 1...6 {
            let input = Self.changed { $0.padStyle = style; $0.padRows = rows; $0.padLength = 3; $0.padDiameter = 3 }
            let v = input.validated()
            let layout = SprueHolderLayout(v)
            let root = T.root("pad-rows", input)
            let s = ParameterDiagrams.padFaceScale(v, layout)
            let view = ParameterDiagrams.View(ox: 280 - v.width * s / 2, oy: 100 + layout.jawTopZ * s, scale: s)
            let numbers = root.all("text").filter { $0.attributes["data-row-number"] != nil }
            #expect(numbers.count == v.padRows && numbers.map(\.allText) == (0..<v.padRows).map { String($0 + 1) }, "\(style) \(rows)")
            // Each number is level with its row
            for (number, z) in zip(numbers, ParameterDiagrams.padRowZs(v, layout)) {
                #expect(Self.near(number.number("y")! - 7, view.y(z)))
            }
            #expect(root.all("text").contains { $0.attributes["class"] == "count" && $0.allText == "\(v.padRows) row\(v.padRows == 1 ? "" : "s")" })
            #expect(root.all("text").contains { $0.attributes["class"] == "jaw-height" && $0.allText == "Jaw height \(SVG.num(v.jawHeight)) mm" })
            // The pads are the jaw's: rectangles for Square, circles for Circular
            if style == .circular {
                #expect(root.all("circle").filter { $0.attributes["data-role"] == "pad" }.count == JawDesign(v).padCircleCenters.count)
            } else {
                let face = Self.bounds(try #require(Self.polygon(root, role: "face")))
                #expect(Self.near(face.y1 - face.y0, (layout.jawTopZ - layout.jawBottomZ) * s) && Self.near(face.x1 - face.x0, v.width * s))
                let grooves = root.all("rect").filter { ($0.attributes["data-groove"] ?? "").hasPrefix("h") }
                #expect(grooves.count == v.padRows - 1)
            }
            // The jaw fits the sheet
            #expect(view.x(0) >= 24 && view.x(v.width) <= 536 && view.y(layout.jawBottomZ) <= 240)
        }
        // Six rows of the default pads are lowered to four
        let lowered = T.root("pad-rows", Self.changed { $0.padRows = 6 })
        #expect(lowered.all("text").contains { $0.allText == "4 rows" } && lowered.all("text").contains { $0.allText == "Jaw height 26.1 mm" })
    }

    @Test func `the pad length diagram marks a pad of the jaw`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.padColumns = 4; $0.padLength = 7; $0.padRows = 3 }] {
            let v = input.validated(), layout = SprueHolderLayout(v)
            let cells = ParameterDiagrams.worldPadCells(v, layout)
            let view = ParameterDiagrams.padSizeView(v, layout)
            // The height spans the right pad of the bottom row
            let height = Self.ends(try #require(T.dimension(T.root("pad-length", input), "pad-length"))).y
            #expect(Self.near(height[0], view.y(cells[0].z.upper)) && Self.near(height[1], view.y(cells[0].z.lower)))
            // The columns fill the face, so no margin at its end is drawn
            let margins = T.root("pad-length", input).all("polygon").filter { $0.attributes["data-role"] == "margin" }
            #expect(margins.isEmpty)
            #expect(Self.near(view.x(cells[0].x.upper), view.x(v.width)))
        }
    }

    @Test(arguments: [2, 3, 4])
    func `the pad columns diagram numbers every column and marks the width they give a pad`(sections: Int) throws {
        let width = SprueHolderInput.width(forSections: sections)
        let most = SprueHolderInput.maximumPadColumns(faceWidth: width, spacing: SprueHolderInput.defaults.grooveWidth)
        for columns in 1...most {
            let input = Self.changed { $0.armsPerHalf = sections; $0.width = width; $0.padColumns = columns }
            let v = input.validated(), layout = SprueHolderLayout(v)
            #expect(v.padColumns == columns && v.width == width)
            let root = T.root("pad-columns", input)
            let s = ParameterDiagrams.padFaceScale(v, layout)
            let view = ParameterDiagrams.View(ox: 280 - v.width * s / 2, oy: 100 + layout.jawTopZ * s, scale: s)
            // One number over each column, in order from the left
            let numbers = root.all("text").filter { $0.attributes["data-column-number"] != nil }
            #expect(numbers.map(\.allText) == (1...columns).map(String.init), "\(sections) \(columns)")
            for (number, x) in zip(numbers, ParameterDiagrams.padColumnXs(v, layout)) {
                #expect(Self.near(number.number("x")!, view.x(x)) && number.number("y")! < view.y(layout.jawTopZ))
            }
            #expect(root.all("text").contains { $0.attributes["class"] == "count" && $0.allText == "\(columns) column\(columns == 1 ? "" : "s")" })
            // The width spans the second pad from the left of the bottom row, or the only one, at the derived width
            let cells = ParameterDiagrams.worldPadCells(v, layout).filter { abs($0.z.lower - layout.jawBottomZ) < 1e-9 }.sorted { $0.x.lower < $1.x.lower }
            let pad = cells.count > 1 ? cells[1] : cells[0]
            let x = Self.ends(try #require(T.dimension(root, "pad-width"))).x
            #expect(Self.near(x[0], view.x(pad.x.lower)) && Self.near(x[1], view.x(pad.x.upper)))
            #expect(abs(x[1] - x[0] - v.padWidth * s) < 0.01 && T.dimensionText(root, "pad-width") == "\(SVG.num(v.padWidth)) mm")
            // The outer pads reach the ends of the face: no margin is drawn
            #expect(root.all("polygon").filter { $0.attributes["data-role"] == "margin" }.isEmpty)
            #expect(Self.near(view.x(cells.first!.x.lower), view.x(0)) && Self.near(view.x(cells.last!.x.upper), view.x(v.width)))
            // The jaw fits the sheet
            #expect(view.x(0) >= 24 && view.x(v.width) <= 536 && view.y(layout.jawBottomZ) <= 240)
        }
    }

    @Test func `the groove width spans the last vertical groove`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.grooveWidth = 2 }] {
            let v = input.validated()
            let root = T.root("groove-width", input)
            let groove = try #require(root.all("rect").first { $0.attributes["data-groove"] == "v\(JawDesign(v).verticalGrooveX.count)" })
            let x = Self.ends(try #require(T.dimension(root, "groove-width"))).x
            #expect(Self.near(x[0], groove.number("x")!) && Self.near(x[1], groove.number("x")! + groove.number("width")!))
            #expect(Self.near(x[1] - x[0], v.grooveWidth * ParameterDiagrams.grooveWidthScale))
        }
    }

    @Test func `the pad height section draws three rows stepping down toward the tabs with the height of each row`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.padHeight = 1.2 }, Self.changed { $0.padHeightStep = 0 },
                      Self.changed { $0.padSlope = .degrees30 }] {
            let shown = ParameterDiagrams.padHeightInput(input)
            let jaw = JawDesign(shown)
            #expect(shown.padRows == 3 && jaw.rowHeights.count == 3)
            let s = ParameterDiagrams.padHeightScale
            let root = T.root("pad-height", input)
            let pads = root.all("polygon").filter { $0.attributes["data-role"] == "pad" }
            #expect(pads.map { $0.attributes["data-row"] } == ["1", "2", "3"])
            let face = try #require(Self.rect(root, role: "face"))
            let baseTop = Self.right(face)
            for (row, pad) in pads.enumerated() {
                let h = jaw.rowHeight(row)
                #expect(pad.attributes["data-height"] == SVG.num(h))
                // Each pad stands on the base layer and is as high as its row
                let b = Self.bounds(pad)
                #expect(Self.near(b.x0, baseTop) && Self.near(b.x1 - b.x0, h * s), "row \(row + 1)")
                // Its dimension spans it, and its text reads the row's height
                let id = row == 0 ? "pad-height" : "pad-height-row-\(row + 1)"
                let x = Self.ends(try #require(T.dimension(root, id))).x
                #expect(Self.near(x[0], b.x0) && Self.near(x[1], b.x1), "row \(row + 1)")
                #expect(T.dimensionText(root, id) == "\(SVG.num(h)) mm")
                #expect(T.isComplete(root, id), "row \(row + 1)")
            }
            // The rows go down the sheet from the top row, and each lower pad is no taller
            let tops = pads.map { Self.bounds($0).y0 }
            #expect(tops == tops.sorted())
            let widths = pads.map { Self.bounds($0).x1 - Self.bounds($0).x0 }
            #expect(zip(widths, widths.dropFirst()).allSatisfy { $0 >= $1 - 1e-9 })
            // The top row reaches the face plane
            let plane = try #require(root.all("line").first { $0.attributes["data-role"] == "face-plane" })
            #expect(Self.near(plane.number("x1")!, Self.bounds(pads[0]).x1))
            // The base layer is the face layer less the pad height of the top row
            #expect(Self.near(face.number("width")!, (shown.faceLayer - jaw.padHeight) * s))
            #expect(root.all("text").contains { $0.allText == "Top row" } && root.all("text").contains { $0.allText == "By the tabs" })
        }
        // At the defaults the rows are 1, 0.8 and 0.6 mm, the heights the Pad height text quotes
        let texts = T.root("pad-height").all("text").filter { $0.attributes["class"] == "dimension-text" }.map(\.allText)
        #expect(texts == ["1 mm", "0.8 mm", "0.6 mm"])
        // With no step every row is the pad height
        let flat = T.root("pad-height", Self.changed { $0.padHeightStep = 0 }).all("text").filter { $0.attributes["class"] == "dimension-text" }
        #expect(flat.map(\.allText) == ["1 mm", "1 mm", "1 mm"])
    }

    // MARK: The redesign parameters

    static func right(_ n: SVGNode) -> Double { n.number("x")! + n.number("width")! }
    static func bottom(_ n: SVGNode) -> Double { n.number("y")! + n.number("height")! }

    // MARK: Pads

    @Test(arguments: [SprueHolderInput.defaults, HelpDiagramTests.changed { $0.grooveWidth = 1.2; $0.padRows = 3 }])
    func `the pad style panels draw two by two pads of the jaw's pad size in each style`(input: SprueHolderInput) throws {
        let v = input.validated(), layout = SprueHolderLayout(v)
        let root = T.root("pad-style", input)
        let cell = ParameterDiagrams.shownPadCell(v, layout)
        let s = ParameterDiagrams.padStyleScale(v, layout)
        // The shown cell is an inner pad of the bottom row
        #expect(cell.x.lower > 0 && abs(cell.z.lower - JawDesign(layout: layout).barZ.lower) < 1e-9)
        for style in [PadStyle.square, .rounded] {
            let pads = root.all("rect").filter { $0.attributes["data-role"] == "pad" && $0.attributes["data-style"] == style.rawValue }
            #expect(pads.count == 4, "\(style)")
            let r = style == .rounded ? min(cell.x.length, cell.z.length) / 2 * s : 0
            for pad in pads {
                #expect(Self.near(pad.number("width")!, cell.x.length * s) && Self.near(pad.number("height")!, cell.z.length * s))
                #expect(Self.near(pad.number("rx") ?? 0, r) && Self.near(pad.number("ry") ?? 0, r), "\(style)")
            }
            // The pads are a groove width apart
            let xs = Set(pads.map { $0.number("x")! }).sorted()
            #expect(xs.count == 2 && Self.near(xs[1] - xs[0], (cell.x.length + v.grooveWidth) * s))
            #expect(root.all("text").contains { $0.attributes["class"] == "style-name" && $0.allText == style.displayName })
        }
        // The radius of a round end, and its value
        let r = min(cell.x.length, cell.z.length) / 2
        let line = try #require(T.dimension(root, "pad-radius"))
        #expect(abs(T.length(line) - r * s) < 0.01)
        #expect(T.dimensionText(root, "pad-radius") == "r = \(SVG.num(r)) mm")
        // The radius text stays out of the third column
        let radiusText = try #require(root.all("text").first { $0.attributes["data-dimension"] == "pad-radius" })
        #expect(textBox(radiusText).x1 <= 390 - 10)
        // The circular panel: two by two round pads of the pad diameter, the groove width apart
        let circles = root.all("circle").filter { $0.attributes["data-role"] == "pad" && $0.attributes["data-style"] == "circular" }
        #expect(circles.count == 4)
        let cs = ParameterDiagrams.circularPanelScale(v, layout)
        #expect(cs <= s + 1e-9)
        for circle in circles { #expect(Self.near(circle.number("r")!, v.padDiameter / 2 * cs)) }
        let cxs = Set(circles.map { $0.number("cx")! }).sorted(), cys = Set(circles.map { $0.number("cy")! }).sorted()
        #expect(cxs.count == 2 && cys.count == 2 && Self.near(cxs[1] - cxs[0], (v.padDiameter + v.grooveWidth) * cs) && Self.near(cys[1] - cys[0], cxs[1] - cxs[0]))
        #expect(root.all("text").contains { $0.attributes["class"] == "style-name" && $0.allText == "Circular" })
        // Every panel stays in its column
        for node in root.all("rect") where node.attributes["data-style"] != nil {
            let column = PadStyle.allCases.firstIndex { $0.rawValue == node.attributes["data-style"] }!
            let left = ParameterDiagrams.padPanelLefts[column]
            #expect(node.number("x")! >= left - 1 - 1e-9 && node.number("x")! + node.number("width")! <= left + ParameterDiagrams.padPanel.width + 1 + 1e-9)
        }
        for circle in circles {
            #expect(circle.number("cx")! - circle.number("r")! >= 390 && circle.number("cx")! + circle.number("r")! <= 390 + ParameterDiagrams.padPanel.width)
        }
    }

    static let circularInputs: [SprueHolderInput] = [
        .defaults,
        HelpDiagramTests.changed { $0.padArrangement = .diamond; $0.padDiameter = 3 },
        HelpDiagramTests.changed { $0.padDiameter = 2.5; $0.grooveWidth = 1; $0.padRows = 6; $0.armsPerHalf = 4 },
        HelpDiagramTests.changed { $0.padDiameter = 12; $0.padRows = 2; $0.padArrangement = .diamond },
    ]

    @Test(arguments: HelpDiagramTests.circularInputs)
    func `the pad diameter shows the round pads of the jaw and the diameter of one`(input: SprueHolderInput) throws {
        // The jaw of the Circular style of the validated input, with the jaw height its round pads give
        let v = ParameterDiagrams.circular(input.validated()), layout = SprueHolderLayout(v)
        let root = T.root("pad-diameter", input)
        let s = ParameterDiagrams.padFaceScale(v, layout)
        // One circle per pad of the Circular jaw at the input's diameter and arrangement, where the jaw has it
        let jaw = JawDesign(v)
        #expect(v.padStyle == .circular && v.jawHeight == v.jawHeight(forRows: v.padRows))
        let circles = root.all("circle").filter { $0.attributes["data-role"] == "pad" }
        #expect(circles.count == jaw.padCircleCenters.count && !circles.isEmpty)
        let view = ParameterDiagrams.View(ox: 280 - v.width * s / 2, oy: 100 + layout.jawTopZ * s, scale: s)
        let drawn = Set(circles.map { "\(SVG.num($0.number("cx")!)),\(SVG.num($0.number("cy")!))" })
        for c in jaw.padCircleCenters {
            #expect(drawn.contains("\(SVG.num(view.x(v.width - c.x))),\(SVG.num(view.y(c.y + layout.tabBottomZ)))"), "\(c)")
        }
        for circle in circles { #expect(Self.near(circle.number("r")!, v.padDiameter / 2 * s)) }
        // The dimension spans one pad, with its extension lines, and reads the diameter
        let line = try #require(T.dimension(root, "pad-diameter"))
        #expect(abs(T.length(line) - v.padDiameter * s) < 0.01)
        #expect(T.dimensionText(root, "pad-diameter") == "\(SVG.num(v.padDiameter)) mm")
        #expect(T.isComplete(root, "pad-diameter"))
        #expect(root.all("text").contains { $0.attributes["class"] == "count" && $0.allText == "\(circles.count) pad\(circles.count == 1 ? "" : "s")" })
        // The jaw fits the sheet
        #expect(view.x(0) >= 24 && view.x(v.width) <= 536 && view.y(layout.jawBottomZ) <= 240)
    }

    @Test(arguments: HelpDiagramTests.circularInputs)
    func `the pad arrangement panels show both grids with neighbours a pitch apart`(input: SprueHolderInput) throws {
        let v = input.validated()
        let root = T.root("pad-arrangement", input)
        let s = ParameterDiagrams.arrangementScale(v), p = v.padDiameter + v.grooveWidth
        for (arrangement, count) in [(PadArrangement.square, 6), (.diamond, 5)] {
            let name = arrangement.rawValue
            let pads = root.all("circle").filter { $0.attributes["data-role"] == "pad" && $0.attributes["data-arrangement"] == name }
            #expect(pads.count == count, "\(arrangement)")
            for pad in pads { #expect(Self.near(pad.number("r")!, v.padDiameter / 2 * s)) }
            // The grid lines join neighbour centers a pitch apart: along the rows and columns of the
            // square, along the diagonals of the diamond
            let lines = root.all("line").filter { $0.attributes["data-role"] == "grid" && $0.attributes["data-arrangement"] == name }
            #expect(lines.count == (arrangement == .square ? 7 : 4), "\(arrangement): \(lines.count)")
            // The diamond shows two rows of 3 and 2 pads, offset by half the in-row pitch, on a piece
            // of face as high as the least face for two rows
            if arrangement == .diamond {
                let rows = Dictionary(grouping: pads) { ($0.number("cy")! * 1e3).rounded() }.sorted { $0.key > $1.key }.map(\.value)
                #expect(rows.map(\.count) == [3, 2])
                let bottom = rows[0].map { $0.number("cx")! }.sorted(), top = rows[1].map { $0.number("cx")! }.sorted()
                #expect(Self.near(bottom[1] - bottom[0], p * 2.0.squareRoot() * s) && Self.near(top[0] - bottom[0], p / 2.0.squareRoot() * s))
                let face = try #require(root.all("rect").first { $0.attributes["data-role"] == "face" && $0.attributes["data-arrangement"] == name })
                let least = PadLayout.minimumFaceHeight(forRows: 2, diameter: v.padDiameter, spacing: v.grooveWidth, arrangement: .diamond)
                #expect(Self.near(face.number("height")!, least * s))
            }
            for line in lines {
                #expect(abs(T.length(line) - p * s) < 0.02)
                let dx = abs(line.number("x2")! - line.number("x1")!), dy = abs(line.number("y2")! - line.number("y1")!)
                if arrangement == .square {
                    #expect(dx < 0.01 || dy < 0.01)
                } else {
                    #expect(abs(dx - dy) < 0.02)
                }
            }
            // Each panel stays in its half of the sheet
            let column = PadArrangement.allCases.firstIndex(of: arrangement)!
            let left = ParameterDiagrams.arrangementPanelLefts[column]
            for node in root.all("rect") where node.attributes["data-arrangement"] == name {
                #expect(node.number("x")! >= left - 1 - 1e-9 && node.number("x")! + node.number("width")! <= left + ParameterDiagrams.arrangementPanel.width + 1 + 1e-9)
            }
            #expect(root.all("text").contains { $0.attributes["class"] == "arrangement-name" && $0.allText == arrangement.displayName })
        }
        #expect(root.all("text").contains { $0.attributes["class"] == "pitch" && $0.allText == "Centers \(SVG.num(p)) mm apart" })
    }

    @Test(arguments: PadSlope.allCases)
    func `the pad slope section has the wall of each choice at its angle and the pad at the input's`(slope: PadSlope) throws {
        var input = SprueHolderInput.defaults
        input.padSlope = slope
        let root = T.root("pad-slope", input)
        let v = input.validated()
        // One wall line per choice, from the base corner of the pad, leaning in by its angle
        let walls = root.all("line").filter { $0.attributes["data-role"] == "slope" }
        #expect(walls.map { $0.attributes["data-slope"] } == PadSlope.allCases.map(\.rawValue))
        for (wall, choice) in zip(walls, PadSlope.allCases) {
            let dx = wall.number("x1")! - wall.number("x2")!, dy = wall.number("y1")! - wall.number("y2")!
            #expect(abs(atan2(dx, dy) * 180 / Double.pi - choice.degrees) < 0.05, "\(choice)")
            // The chosen wall is solid, the others dashed
            #expect((wall.attributes["stroke-dasharray"] == nil) == (choice == slope), "\(choice)")
            #expect(root.all("text").contains { $0.attributes["data-slope"] == choice.rawValue && $0.allText == choice.displayName })
        }
        // The pad: its top is inset by the depth times the tangent of the slope, at the diagram's scale
        let pad = try #require(root.all("polygon").first { $0.attributes["data-role"] == "pad" })
        #expect(pad.attributes["data-slope"] == slope.rawValue)
        let p = Self.points(pad)
        let d = JawDesign(v).padHeight, scale = ParameterDiagrams.padSlopeScale
        #expect(Self.near(p[1].x - p[2].x, slope.inset(depth: d) * scale), "\(slope)")
        #expect(Self.near(p[1].y - p[2].y, d * scale))
        // The angle mark spans the steepest choice
        #expect(root.all("path").contains { $0.attributes["data-role"] == "angle" && $0.attributes["data-slope"] == "45" })
    }

    @Test func `the end arm width spans the end arm of half A`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.endArmWidth = 7 }] {
            let root = T.root("end-arm-width", input)
            let end = Self.bounds(try #require(Self.polygon(root, role: "end-arm", half: "a")))
            let x = Self.ends(try #require(T.dimension(root, "end-arm"))).x
            #expect(Self.near(x[0], end.x0) && Self.near(x[1], end.x1))
            // The tip is rounded: the top corner point of the end arm is not on its outline
            #expect(!Self.points(try #require(Self.polygon(root, role: "end-arm", half: "a"))).contains { Self.near($0.x, end.x1) && Self.near($0.y, end.y0) })
        }
    }

    @Test func `the rear radius is drawn from the center of the corner and of the end arm tip`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.rearRadius = 2 }, Self.changed { $0.rearRadius = 6; $0.endArmWidth = 8 }] {
            let v = input.validated()
            let root = T.root("rear-radius", input)
            let s = ParameterDiagrams.rearRadiusScale(v), st = ParameterDiagrams.rearTipScale(v)
            let corner = try #require(T.dimension(root, "rear-radius-corner"))
            #expect(abs(T.length(corner) - v.rearRadius * s) < 0.02)
            func panel(_ role: String, _ name: String) -> SVGNode? {
                root.all("polygon").first { $0.attributes["data-role"] == role && $0.attributes["data-half"] == "a" && $0.attributes["data-panel"] == name }
            }
            // The right edge of the base in the corner panel: the spine's, or past a spine thinner
            // than the radius the end arm's
            let spine = Self.bounds(try #require(panel("spine", "corner")))
            let rightEdge = max(spine.x1, panel("end-arm", "corner").map { Self.bounds($0).x1 } ?? spine.x1)
            #expect(Self.near(corner.number("x1")!, rightEdge - v.rearRadius * s) && Self.near(corner.number("y1")!, spine.y1 - v.rearRadius * s))
            let tipRadius = min(v.rearRadius, v.endArmWidth / 2)
            let tip = try #require(T.dimension(root, "rear-radius-tip"))
            #expect(abs(T.length(tip) - tipRadius * st) < 0.02)
            let end = Self.bounds(try #require(panel("end-arm", "tip")))
            #expect(Self.near(tip.number("x1")!, end.x1 - tipRadius * st) && Self.near(tip.number("y1")!, end.y0 + tipRadius * st))
            #expect(T.dimensionText(root, "rear-radius-corner") == "R \(SVG.num(v.rearRadius)) mm")
            #expect(T.dimensionText(root, "rear-radius-tip") == "R \(SVG.num(tipRadius)) mm")
            // One arrowhead each, on the outline
            #expect(root.all("polygon").filter { $0.attributes["data-dimension"] == "rear-radius-corner" }.count == 1)
        }
        // Control: square corners have no radius
        let square = T.root("rear-radius", Self.changed { $0.rearRadius = 0 })
        #expect(T.dimension(square, "rear-radius-corner") == nil && T.dimension(square, "rear-radius-tip") == nil)
        #expect(square.all("text").contains { $0.allText.contains("Square corners") })
    }

    // MARK: The plan fillets

    /// The distance between two points of the sheet.
    static func distance(_ a: (x: Double, y: Double), _ b: (x: Double, y: Double)) -> Double {
        ((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)).squareRoot()
    }

    /// The shape a fillet diagram marks, with `data-marked`.
    static func marked(_ root: SVGNode, role: String) -> SVGNode? {
        root.all("polygon").first { $0.attributes["data-role"] == role && $0.attributes["data-marked"] == "true" }
    }

    @Test func `the arm root radius is drawn from the center of the fillet, clear of the spring beside it`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.pocketCornerRadius = 0.4 }, Self.changed { $0.armsPerHalf = 5 }] {
            let v = input.validated(), layout = SprueHolderLayout(v)
            let root = T.root("arm-root-radius", input)
            let s = ParameterDiagrams.armRootScale, r = v.pocketCornerRadius
            let fillet = Self.points(try #require(Self.marked(root, role: "arm-root-fillet")))
            // The corner, then the foot of the fillet on the spine face, then the arc to the side of the arm
            let corner = fillet[0], foot = fillet[1], side = fillet[fillet.count - 1]
            #expect(Self.near(foot.y, corner.y) && Self.near(corner.x - foot.x, r * s))
            #expect(Self.near(side.x, corner.x) && Self.near(corner.y - side.y, r * s))
            let line = try #require(T.dimension(root, "arm-root-radius"))
            let center = (x: line.number("x1")!, y: line.number("y1")!)
            #expect(Self.near(center.x, corner.x - r * s) && Self.near(center.y, corner.y - r * s))
            #expect(abs(T.length(line) - r * s) < 0.02)
            #expect(T.dimensionText(root, "arm-root-radius") == "R \(SVG.num(r)) mm")
            // Every point of the arc is the radius from the center
            for p in fillet.dropFirst() { #expect(abs(Self.distance(p, center) - r * s) < 0.05) }
            // The gap from the edge of the spring of the other half to the foot of the fillet
            let gap = v.springMargin + v.guideClearance - r
            let clearance = try #require(T.dimension(root, "arm-root-clearance"))
            let x = Self.ends(clearance).x
            #expect(Self.near(x[1], foot.x) && abs((x[1] - x[0]) - gap * s) < 0.02)
            #expect(T.dimensionText(root, "arm-root-clearance") == "\(SVG.num(gap)) mm")
            #expect(T.isComplete(root, "arm-root-clearance"))
            // The fillet under the turn ends on the spine face 2 sqrt(R f) from the point under
            // the turn, R the outer radius of the turn: at the spring's edge when f is a quarter of
            // R, and short of it for a smaller fillet, as at the defaults
            let lift = Self.points(try #require(Self.marked(root, role: "spring-lift-fillet")))
            let outer = layout.springTurnOuterRadius, g = layout.springLiftFillet
            #expect(Self.near(lift.map(\.x).max()!, x[0] - (outer - 2 * (outer * g).squareRoot()) * s))
            #expect(layout.pocketCorners(of: .a).count > 0)
        }
        // At the defaults the gap is the clearance `validated()` keeps
        let d = SprueHolderInput.defaults
        #expect(abs(d.springMargin + d.guideClearance - d.pocketCornerRadius - SprueHolderInput.filletClearance) < 1e-12)
        #expect(T.dimensionText(T.root("arm-root-radius"), "arm-root-clearance") == "0.1 mm")
        // Control: square corners have no radius and no fillet
        let square = T.root("arm-root-radius", Self.changed { $0.pocketCornerRadius = 0 })
        #expect(T.dimension(square, "arm-root-radius") == nil && Self.marked(square, role: "arm-root-fillet") == nil)
        #expect(square.all("text").contains { $0.allText.contains("Square corners") })
    }

    @Test func `the arm tip radius is drawn from the center of the rounded corner, inside the margin`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.armTipRadius = 0.3 }, Self.changed { $0.springMargin = 1 }] {
            let v = input.validated()
            let root = T.root("arm-tip-radius", input)
            let s = ParameterDiagrams.armTipScale, r = v.armTipRadius
            let arm = try #require(Self.marked(root, role: "arm"))
            let b = Self.bounds(arm)
            let line = try #require(T.dimension(root, "arm-tip-radius"))
            #expect(Self.near(line.number("x1")!, b.x0 + r * s) && Self.near(line.number("y1")!, b.y0 + r * s))
            #expect(abs(T.length(line) - r * s) < 0.02)
            #expect(T.dimensionText(root, "arm-tip-radius") == "R \(SVG.num(r)) mm")
            // The tip corner itself is cut away
            #expect(!Self.points(arm).contains { Self.near($0.x, b.x0) && Self.near($0.y, b.y0) })
            // The margin, from the side of the arm to the end of the first run, is at least the radius
            let margin = try #require(T.dimension(root, "arm-tip-margin"))
            let x = Self.ends(margin).x
            #expect(Self.near(x[0], b.x0) && abs((x[1] - x[0]) - v.springMargin * s) < 0.02)
            #expect(T.dimensionText(root, "arm-tip-margin") == "Margin = \(SVG.num(v.springMargin)) mm")
            #expect(T.isComplete(root, "arm-tip-margin"))
            #expect(r <= v.springMargin)
        }
        let square = T.root("arm-tip-radius", Self.changed { $0.armTipRadius = 0 })
        #expect(T.dimension(square, "arm-tip-radius") == nil)
        #expect(square.all("text").contains { $0.allText.contains("Square corners") })
    }

    @Test func `the spring root fillets are drawn from their centers on the spine and under the turn`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.springRootFillet = 0.3 }, Self.changed { $0.armsPerHalf = 2; $0.width = 60 }] {
            let v = input.validated(), layout = SprueHolderLayout(v)
            let root = T.root("spring-root-fillet", input)
            let s = ParameterDiagrams.springRootScale
            // On the spine: the end of the run, the corner at the face, the foot on the face, then the arc
            let free = Self.points(try #require(Self.marked(root, role: "spring-root-fillet")))
            let f = layout.springRootFillet
            #expect(Self.near(free[0].x, free[1].x) && Self.near(free[1].y - free[0].y, f * s))
            #expect(Self.near(free[2].y, free[1].y) && Self.near(abs(free[2].x - free[1].x), f * s))
            let spine = try #require(T.dimension(root, "spring-root-spine"))
            let c = (x: spine.number("x1")!, y: spine.number("y1")!)
            #expect(Self.near(c.x, free[2].x) && Self.near(c.y, free[0].y))
            #expect(abs(T.length(spine) - f * s) < 0.02)
            #expect(T.dimensionText(root, "spring-root-spine") == "R \(SVG.num(f)) mm")
            // Under the turn: the face under the turn, the foot on the face, then the arcs
            let lift = Self.points(try #require(Self.marked(root, role: "spring-lift-fillet")))
            let g = layout.springLiftFillet
            #expect(Self.near(lift[0].y, lift[1].y))
            let turn = try #require(T.dimension(root, "spring-root-lift"))
            let tc = (x: turn.number("x1")!, y: turn.number("y1")!)
            #expect(Self.near(tc.x, lift[1].x) && Self.near(tc.y, lift[1].y - g * s))
            #expect(abs(T.length(turn) - g * s) < 0.02)
            #expect(T.dimensionText(root, "spring-root-lift") == "R \(SVG.num(g)) mm")
            // The foot of the fillet under the turn is where the turn's edge is at the side of the spring
            #expect(abs(abs(lift[1].x - lift[0].x) - 2 * (layout.springTurnOuterRadius * g).squareRoot() * s) < 0.02)
            let texts = root.all("text").map(\.allText)
            for part in [HolderPart.spine, .run, .turn, .arm] {
                #expect(texts.contains("\(part.name) (\(part.number))"), "\(part.name)")
            }
        }
        let square = T.root("spring-root-fillet", Self.changed { $0.springRootFillet = 0 })
        #expect(T.dimension(square, "spring-root-spine") == nil && T.dimension(square, "spring-root-lift") == nil)
        #expect(square.all("text").contains { $0.allText.contains("Square corners") })
    }

    @Test func `the jaw corner radius is drawn from the center of the rounded corner`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.jawCornerRadius = 6 }] {
            let v = input.validated()
            let root = T.root("jaw-corner-radius", input)
            let s = ParameterDiagrams.jawCornerScale(v)
            let r = JawDesign(v).cornerRadius
            let line = try #require(T.dimension(root, "jaw-corner"))
            #expect(abs(T.length(line) - r * s) < 0.02)
            let face = Self.bounds(try #require(Self.polygon(root, role: "face")))
            #expect(Self.near(line.number("x1")!, face.x1 - r * s) && Self.near(line.number("y1")!, face.y0 + r * s))
            #expect(T.dimensionText(root, "jaw-corner") == "R \(SVG.num(r)) mm")
        }
        let square = T.root("jaw-corner-radius", Self.changed { $0.jawCornerRadius = 0 })
        #expect(T.dimension(square, "jaw-corner") == nil)
        #expect(square.all("text").contains { $0.allText.contains("Square corners") })
    }

    @Test(arguments: [2, 5, 7])
    func `the skin keys are numbered along the rear curve`(keys: Int) throws {
        // With a 1.2 mm skin, where up to 3 keys fit on the default pad
        var input = SprueHolderInput.defaults
        input.skinThickness = 1.2
        input.skinKeys = keys
        let v = input.validated()
        let root = T.root("skin-keys", input)
        #expect(root.all("polygon").filter { $0.attributes["data-role"] == "key" }.count == v.skinKeys)
        let numbers = root.all("text").filter { $0.attributes["data-key-number"] != nil }
        #expect(numbers.map(\.allText) == (1...v.skinKeys).map(String.init))
        #expect(root.all("text").contains { $0.allText == "\(v.skinKeys) skin keys" })
        #expect(Self.polygon(root, role: "core-a") != nil && Self.polygon(root, role: "skin-a") != nil)
    }

    @Test func `the key depth runs from the neck of a key to its inner end`() throws {
        var deeper = SprueHolderInput.defaults
        deeper.skinThickness = 1.2
        deeper.keyDepth = 0.9
        for input in [SprueHolderInput.defaults, deeper] {
            let v = input.validated()
            #expect(v.skinKeys > 0)
            let root = T.root("key-depth", input)
            let line = try #require(T.dimension(root, "key-depth"))
            // Parallel to the key axis: the axis from the neck middle to the inner middle of the key drawn
            let profile = RearProfile(SprueHolderLayout(v))
            let tooth = profile.teeth[ParameterDiagrams.keyDepthTooth(v)]
            let axis = (y: (tooth[1].y + tooth[2].y - tooth[0].y - tooth[3].y) / 2, z: (tooth[1].z + tooth[2].z - tooth[0].z - tooth[3].z) / 2)
            let dx = line.number("x2")! - line.number("x1")!, dy = line.number("y2")! - line.number("y1")!
            // World Y is the sheet x and world Z the sheet -y
            #expect(abs(dx * -axis.z - dy * axis.y) / (T.length(line) * v.keyDepth) < 1e-3, "parallel")
            #expect(Self.polygon(root, role: "core-a") != nil && root.all("polygon").contains { $0.attributes["data-role"] == "key" })
        }
    }

    @Test func `the skin thickness runs square to the curve across the skin`() throws {
        let root = T.root("skin-thickness")
        let line = try #require(T.dimension(root, "skin"))
        let skin = Self.points(try #require(Self.polygon(root, role: "skin-a")))
        // Its middle lies inside the skin ribbon
        let middle = (x: (line.number("x1")! + line.number("x2")!) / 2, y: (line.number("y1")! + line.number("y2")!) / 2)
        #expect(OverviewDiagramTests.inside(middle, polygon: skin, tolerance: 0))
    }

    @Test func `the tab plan section has the tab in its slot with half the clearance on each side`() throws {
        for id in ["tab-thickness", "tab-width"] {
            for input in [SprueHolderInput.defaults, Self.changed { $0.slotClearance = 0.4; $0.tabWidth = 5 }] {
                let v = input.validated()
                let s = ParameterDiagrams.tabPlanScale
                let root = T.root(id, input)
                let tab = try #require(Self.rect(root, role: "tab")), slot = try #require(Self.rect(root, role: "tab-slot"))
                #expect(Self.near(tab.number("width")!, v.tabWidth * s) && Self.near(tab.number("height")!, v.tabThickness * s), "\(id)")
                #expect(Self.near(tab.number("x")! - slot.number("x")!, v.slotClearance / 2 * s), "\(id)")
                #expect(Self.near(slot.number("height")! - tab.number("height")!, v.slotClearance * s), "\(id)")
                let line = try #require(T.dimension(root, id))
                if id == "tab-width" {
                    let x = Self.ends(line).x
                    #expect(Self.near(x[0], tab.number("x")!) && Self.near(x[1], Self.right(tab)))
                } else {
                    let y = Self.ends(line).y
                    #expect(Self.near(y[0], tab.number("y")!) && Self.near(y[1], Self.bottom(tab)))
                }
            }
        }
    }

    @Test func `the tab recess runs from the bed to the tab end`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.tabRecess = 1.5 }] {
            let root = T.root("tab-recess", input)
            let tab = try #require(Self.rect(root, role: "tab-a"))
            let bed = try #require(root.all("line").first { $0.attributes["data-role"] == "bed" })
            let y = Self.ends(try #require(T.dimension(root, "tab-recess"))).y
            #expect(Self.near(y[0], Self.bottom(tab)) && Self.near(y[1], bed.number("y1")!))
        }
        // Control: a flush tab has no gap to mark
        let flush = T.root("tab-recess", Self.changed { $0.tabRecess = 0 })
        #expect(T.dimension(flush, "tab-recess") == nil)
        #expect(flush.all("text").contains { $0.allText.contains("flush") })
    }

    @Test func `the slot clearance is half the value on each side of the tab`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.slotClearance = 0.4 }] {
            let v = input.validated()
            let s = ParameterDiagrams.slotClearanceScale
            let root = T.root("slot-clearance", input)
            let tab = try #require(Self.rect(root, role: "tab")), slot = try #require(Self.rect(root, role: "tab-slot"))
            let x = Self.ends(try #require(T.dimension(root, "slot-clearance-x"))).x
            #expect(Self.near(x[0], Self.right(tab)) && Self.near(x[1], Self.right(slot)))
            #expect(Self.near(x[1] - x[0], v.slotClearance / 2 * s))
            let y = Self.ends(try #require(T.dimension(root, "slot-clearance-y"))).y
            #expect(Self.near(y[0], slot.number("y")!) && Self.near(y[1], tab.number("y")!))
            #expect(Self.near(y[1] - y[0], v.slotClearance / 2 * s))
            #expect(T.dimensionText(root, "slot-clearance-x") == "Half of \(SVG.num(v.slotClearance)) mm")
        }
    }

    @Test func `the slot wall runs from the slot to the arm tip`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.slotWall = 5 }] {
            let v = input.validated()
            let layout = SprueHolderLayout(v)
            let s = ParameterDiagrams.slotWallScale
            let root = T.root("slot-wall", input)
            let slot = try #require(Self.rect(root, role: "slot")), arm = try #require(Self.rect(root, role: "arm"))
            let line = try #require(T.dimension(root, "slot-wall"))
            let x = Self.ends(line).x
            #expect(Self.near(x[0], Self.right(slot)) && Self.near(x[1], Self.right(arm)))
            let wall = layout.armY(of: .a).upper - layout.slotY(of: .a).upper
            #expect(abs(T.length(line) - wall * s) < 0.02 && wall >= v.slotWall - 1e-9)
            #expect(T.dimensionText(root, "slot-wall") == "At least \(SVG.num(v.slotWall)) mm")
            #expect(T.isComplete(root, "slot-wall"))
        }
    }

    // MARK: Leaders

    typealias Pt = OverviewDiagramTests.Pt

    /// The leader lines of a diagram, from the label end to the dot on the part.
    static func leaders(_ root: SVGNode) -> [(Pt, Pt)] {
        root.all("line").filter { $0.attributes["class"] == "leader" }.map {
            ((x: $0.number("x1")!, y: $0.number("y1")!), (x: $0.number("x2")!, y: $0.number("y2")!))
        }
    }

    /// Whether the segment passes through the inside of the box (Liang and Barsky).
    static func crosses(_ segment: (Pt, Pt), _ box: Box2) -> Bool {
        let (a, b) = segment
        let dx = b.x - a.x, dy = b.y - a.y
        var t0 = 0.0, t1 = 1.0
        for (p, q) in [(-dx, a.x - box.x0), (dx, box.x1 - a.x), (-dy, a.y - box.y0), (dy, box.y1 - a.y)] {
            if p == 0 {
                if q <= 0 { return false }
            } else {
                let r = q / p
                if p < 0 { t0 = max(t0, r) } else { t1 = min(t1, r) }
            }
        }
        return t0 < t1
    }

    /// The inputs the leader checks draw every diagram with.
    static let leaderInputs: [SprueHolderInput] = [
        .defaults,
        changed { $0.armsPerHalf = 2; $0.width = 60 },
        changed { $0.armsPerHalf = 5 },
        changed { $0.padRows = 3; $0.padColumns = 8 },
        changed { $0.padStyle = .circular; $0.padRows = 3 },
        changed { $0.insertThickness = 8; $0.faceLayer = 2.4; $0.preload = 3 },
        changed { $0.thumbrestHeight = 9; $0.zClearance = 0.6; $0.height = 10 },
    ]

    @Test(arguments: HelpCatalog.entries.compactMap(\.diagram))
    func `no two leaders cross and no leader runs through a text`(id: String) {
        for (index, input) in Self.leaderInputs.enumerated() {
            let root = T.root(id, input)
            let leaders = Self.leaders(root)
            for i in leaders.indices {
                for j in leaders.indices where j > i {
                    #expect(!OverviewDiagramTests.segmentsCross(leaders[i], leaders[j]), "\(id), input \(index): leaders \(i) and \(j) cross")
                }
            }
            // A text box shrunk by a pixel, so a leader may start right beside its own label
            for text in root.all("text") {
                let b = textBox(text)
                let box = Box2(x0: b.x0 + 1, y0: b.y0 + 1, x1: b.x1 - 1, y1: b.y1 - 1)
                for leader in leaders {
                    #expect(!Self.crosses(leader, box), "\(id), input \(index): a leader runs through \(text.allText)")
                }
            }
            // Every leader ends on the sheet
            #expect(leaders.allSatisfy { $0.1.x > 0 && $0.1.x < 560 && $0.1.y > 0 && $0.1.y < 360 }, "\(id)")
        }
        // Control: two crossing segments and a segment through a box are found
        #expect(OverviewDiagramTests.segmentsCross(((x: 0, y: 0), (x: 10, y: 10)), ((x: 0, y: 10), (x: 10, y: 0))))
        #expect(Self.crosses(((x: -5, y: 5), (x: 15, y: 5)), Box2(x0: 0, y0: 0, x1: 10, y1: 10)))
        #expect(!Self.crosses(((x: -5, y: 15), (x: 15, y: 15)), Box2(x0: 0, y0: 0, x1: 10, y1: 10)))
    }

    @Test func `the help diagrams are drawn from the new layout, with no compatibility layer`() throws {
        for file in ["ParameterDiagrams", "BaseFrameDiagrams", "JawDiagrams", "GrooveDiagrams", "SkinDiagrams", "ConnectionDiagrams"] {
            let source = try T.source("Sources/SprueHolderModels/Diagrams/\(file).swift")
            for name in ["LegacyLayout", "LegacyPart", "LegacyDiagramParts", ".legacy", "purple", "headX", "pocket"] {
                #expect(!source.contains(name), "\(file): \(name)")
            }
        }
        #expect(!FileManager.default.fileExists(atPath: T.repositoryRoot.appendingPathComponent("Sources/SprueHolderModels/Diagrams/LegacyDiagramLayout.swift").path))
        // Control: the check reads the sources
        #expect(try T.source("Sources/SprueHolderModels/Diagrams/JawDiagrams.swift").contains("SprueHolderLayout"))
    }

    // MARK: The crop

    @Test func `the polygon cut keeps the part inside the crop and nothing outside`() {
        let view = ParameterDiagrams.View(ox: 0, oy: 0, scale: 1)
        let crop = ParameterDiagrams.Crop(x: Interval(0, 10), z: Interval(0, 10))
        // A U shape that reaches out of the crop at the right
        let u: [(Double, Double)] = [(2, 2), (14, 2), (14, 8), (12, 8), (12, 4), (4, 4), (4, 8), (2, 8)]
        let svg = ParameterDiagrams.cropPolygon(view, u, crop, [])!
        let node = SVGReader.parse(svg).root!
        let pts = Self.points(node)
        #expect(pts.allSatisfy { $0.x >= 0 && $0.x <= 10 && -$0.y >= 0 && -$0.y <= 10 })
        #expect(pts.contains { Self.near($0.x, 10) && Self.near($0.y, -2) })
        #expect(pts.contains { Self.near($0.x, 4) && Self.near($0.y, -8) })
        // Control: a shape wholly outside is dropped
        #expect(ParameterDiagrams.cropPolygon(view, [(20, 20), (30, 20), (30, 30)], crop, []) == nil)
    }
}
