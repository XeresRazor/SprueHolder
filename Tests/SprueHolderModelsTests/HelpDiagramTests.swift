import Foundation
import Testing
@testable import SprueHolderModels

/// The diagrams of the Base frame and the Jaw head and insert parameters: each marks its dimension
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
        Case(id: "height", dimension: "height", scale: ParameterDiagrams.armSectionScale, value: { $0.height },
             text: { "H = \($0) mm" }, edit: { $0.height = 10 }),
        Case(id: "spine-thickness", dimension: "spine", scale: ParameterDiagrams.planScale, value: { $0.spineThickness },
             text: mm, edit: { $0.spineThickness = 9 }),
        Case(id: "guide-clearance", dimension: "guide", scale: ParameterDiagrams.gapScale, value: { $0.guideClearance },
             text: mm, edit: { $0.guideClearance = 0.4 }),
        Case(id: "relief-clearance", dimension: "relief", scale: ParameterDiagrams.gapScale, value: { $0.reliefClearance },
             text: mm, edit: { $0.reliefClearance = 1.5 }),
        Case(id: "thumbrest-height", dimension: "thumbrest", scale: ParameterDiagrams.padSectionScale, value: { $0.thumbrestHeight },
             text: mm, edit: { $0.thumbrestHeight = 9 }),
        Case(id: "z-clearance", dimension: "z-clearance", scale: ParameterDiagrams.bridgeScale, value: { $0.zClearance },
             text: mm, edit: { $0.zClearance = 0.6 }),
        Case(id: "insert-thickness", dimension: "insert", scale: ParameterDiagrams.jawScale, value: { $0.insertThickness },
             text: mm, edit: { $0.insertThickness = 8 }),
        Case(id: "preload", dimension: "preload", scale: ParameterDiagrams.jawScale, value: { $0.preload },
             text: mm, edit: { $0.preload = 3 }),
        Case(id: "face-width", dimension: "face-width", scale: ParameterDiagrams.faceScale, value: { $0.faceWidth },
             text: mm, edit: { $0.faceWidth = 12 }),
        Case(id: "jaw-height", dimension: "jaw", scale: ParameterDiagrams.jawScale, value: { $0.jawHeight },
             text: mm, edit: { $0.jawHeight = 20 }),
        Case(id: "pocket-depth", dimension: "pocket", scale: ParameterDiagrams.pocketScale, value: { $0.pocketDepth },
             text: mm, edit: { $0.pocketDepth = 10 }),
        Case(id: "head-wall", dimension: "wall", scale: ParameterDiagrams.jawScale, value: { $0.headWall },
             text: mm, edit: { $0.headWall = 4.5 }),
        Case(id: "face-layer", dimension: "face", scale: ParameterDiagrams.jawScale, value: { $0.faceLayer },
             text: mm, edit: { $0.faceLayer = 2.4 }),
        Case(id: "groove-width", dimension: "groove-width", scale: ParameterDiagrams.grooveWidthScale, value: { $0.grooveWidth },
             text: mm, edit: { $0.grooveWidth = 2 }),
        Case(id: "groove-depth", dimension: "groove-depth", scale: ParameterDiagrams.grooveSectionScale, value: { $0.grooveDepth },
             text: mm, edit: { $0.grooveDepth = 1 }),
        Case(id: "neck-thickness", dimension: "neck", scale: ParameterDiagrams.snapScale, value: { $0.neckThickness },
             text: mm, edit: { $0.neckThickness = 2 }),
        Case(id: "hook-depth", dimension: "hook-depth", scale: ParameterDiagrams.snapScale, value: { $0.hookDepth },
             text: mm, edit: { $0.hookDepth = 0.9 }),
        Case(id: "prong-thickness", dimension: "prong-thickness", scale: ParameterDiagrams.snapScale, value: { $0.prongThickness },
             text: mm, edit: { $0.prongThickness = 2 }),
        Case(id: "prong-gap", dimension: "prong-gap", scale: ParameterDiagrams.snapScale, value: { $0.prongGap },
             text: mm, edit: { $0.prongGap = 2.5 }),
        Case(id: "ledge-thickness", dimension: "ledge-thickness", scale: ParameterDiagrams.snapScale, value: { $0.ledgeThickness },
             text: mm, edit: { $0.ledgeThickness = 3 }),
        Case(id: "hook-length", dimension: "hook-length", scale: ParameterDiagrams.snapScale, value: { $0.hookLength },
             text: mm, edit: { $0.hookLength = 3 }),
        Case(id: "hook-clearance", dimension: "hook-clearance", scale: ParameterDiagrams.snapScale, value: { $0.hookClearance },
             text: mm, edit: { $0.hookClearance = 0.4 }),
        Case(id: "relief-depth", dimension: "relief-depth", scale: ParameterDiagrams.snapScale, value: { $0.reliefDepth },
             text: mm, edit: { $0.reliefDepth = 6 }),
        Case(id: "plug-clearance", dimension: "plug-clearance", scale: ParameterDiagrams.snapScale, value: { $0.plugClearance },
             text: mm, edit: { $0.plugClearance = 0.35 }),
        Case(id: "pocket-clearance", dimension: "pocket-clearance", scale: ParameterDiagrams.snapScale, value: { $0.pocketClearance },
             text: mm, edit: { $0.pocketClearance = 0.35 }),
    ]

    /// The diagrams whose dimension sits in the part itself, so it has no extension lines.
    static let inPlace: Set<String> = ["z-clearance", "neck-thickness"]

    /// The diagrams that show a count, not a length; they are checked on their own below.
    static let counts: Set<String> = ["arms-per-half", "vertical-grooves", "horizontal-grooves"]

    /// The glossary parts each diagram names.
    static let labels: [String: [HolderPart]] = [
        "width": [.halfA, .halfB, .arm],
        "depth": [.spine],
        "height": [.arm, .spring, .pad],
        "arms-per-half": [.halfA, .halfB],
        "spine-thickness": [.spine, .arm],
        "guide-clearance": [.guideGap, .reliefGap, .halfA, .halfB],
        "relief-clearance": [.guideGap, .reliefGap, .halfA, .halfB],
        "thumbrest-height": [.pad, .jawHead],
        "z-clearance": [.arm, .halfA],
        "insert-thickness": [.jawInsert, .backWall],
        "preload": [.jawInsert, .backWall],
        "face-width": [.face, .jawHead],
        "jaw-height": [.jawInsert, .jawHead],
        "pocket-depth": [.pocket, .ledge],
        "head-wall": [.backWall, .jawInsert],
        "face-layer": [.face, .backbone],
        "vertical-grooves": [.groove, .face, .jawHead],
        "horizontal-grooves": [.groove, .face, .jawHead],
        "groove-width": [.groove, .face],
        "groove-depth": [.groove, .face, .backbone],
        "neck-thickness": [.neck, .face, .backbone, .reliefSlot, .ledge, .backWall, .prong],
        "hook-depth": plugParts,
        "prong-thickness": plugParts,
        "prong-gap": plugParts,
        "ledge-thickness": plugParts,
        "hook-length": plugParts,
        "hook-clearance": plugParts,
        "relief-depth": plugParts,
        "plug-clearance": plugParts + [.plugSlot],
        "pocket-clearance": [.jawHead, .jawInsert, .ledge],
    ]

    static let plugParts: [HolderPart] = [.jawInsert, .reliefSlot, .prong, .ledge, .hook]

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
        #expect(Set(Self.cases.map(\.id)).union(Self.counts) == Set(ids))
        #expect(Set(Self.cases.map(\.id)).isDisjoint(with: Self.counts))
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
        // Control: a part that is not drawn is not named
        #expect(!texts.contains("\(HolderPart.exitShaft.name) (\(HolderPart.exitShaft.number))"))
    }

    // MARK: The base from above

    @Test func `width and depth run between the outer edges of the spines`() throws {
        let width = T.root("width")
        let v = SprueHolderInput.defaults.validated()
        let spines = width.all("rect").filter { $0.attributes["data-role"] == "spine" }
        #expect(spines.count == 2)
        let x = Self.ends(try #require(T.dimension(width, "width"))).x
        for spine in spines {
            #expect(Self.near(x[0], spine.number("x")!) && Self.near(x[1], spine.number("x")! + spine.number("width")!))
        }
        let depth = T.root("depth")
        let y = Self.ends(try #require(T.dimension(depth, "depth"))).y
        let b = try #require(depth.all("rect").first { $0.attributes["data-role"] == "spine" && $0.attributes["data-half"] == "b" })
        let a = try #require(depth.all("rect").first { $0.attributes["data-role"] == "spine" && $0.attributes["data-half"] == "a" })
        #expect(Self.near(y[0], b.number("y")!))
        #expect(Self.near(y[1], a.number("y")! + a.number("height")!))
        #expect(Self.near(y[1] - y[0], v.depth * ParameterDiagrams.planScale))
        // Control: the spine of half A is not at the top
        #expect(!Self.near(y[0], a.number("y")!))
    }

    @Test func `the spine dimension spans the spine of half A`() throws {
        let root = T.root("spine-thickness")
        let spine = try #require(root.all("rect").first { $0.attributes["data-role"] == "spine" && $0.attributes["data-half"] == "a" })
        let y = Self.ends(try #require(T.dimension(root, "spine"))).y
        #expect(Self.near(y[0], spine.number("y")!) && Self.near(y[1], spine.number("y")! + spine.number("height")!))
    }

    @Test(arguments: [2, 3, 4, 5])
    func `arms per half numbers every arm of each half`(arms: Int) throws {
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
        // Each number sits over the middle of its arm
        let layout = SprueHolderLayout(v)
        let numberA1 = try #require(root.all("text").first { $0.attributes["data-arm-number"] == "a1" })
        let armA1 = try #require(rects.first { $0.attributes["data-slot"] == String(layout.slotIndices(of: .a)[0]) })
        #expect(Self.near(numberA1.number("x")!, armA1.number("x")! + armA1.number("width")! / 2))
    }

    // MARK: The clearances

    @Test(arguments: [true, false])
    func `the clearance close-up has both gaps at their widths and marks one`(guide: Bool) throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.guideClearance = 0.4; $0.reliefClearance = 1.5 }] {
            let v = input.validated()
            let s = ParameterDiagrams.gapScale
            let root = T.root(guide ? "guide-clearance" : "relief-clearance", input)
            let arms = root.all("rect").filter { $0.attributes["data-role"] == "arm" }
            #expect(arms.map { $0.attributes["data-slot"] } == ["1", "2", "3"])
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

    // MARK: The section along the pad arm

    @Test func `the height runs from the bed to the top of the far spine`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.height = 10 }] {
            let v = input.validated()
            let root = T.root("height", input)
            let arm = try #require(Self.rect(root, role: "arm")), spine = try #require(Self.rect(root, role: "spine-b"))
            #expect(Self.near(arm.number("height")!, v.height * ParameterDiagrams.armSectionScale))
            let y = Self.ends(try #require(T.dimension(root, "height"))).y
            #expect(Self.near(y[0], spine.number("y")!) && Self.near(y[1], spine.number("y")! + spine.number("height")!))
            // The cut runs of the spring are as tall as the base
            let runs = root.all("rect").filter { $0.attributes["data-role"] == "run" }
            #expect(!runs.isEmpty && runs.allSatisfy { Self.near($0.number("height")!, arm.number("height")!) })
            #expect(runs.allSatisfy { Self.near($0.number("width")!, v.beamThickness * ParameterDiagrams.armSectionScale) })
        }
    }

    @Test func `the thumbrest height is counted from the arm top plus the Z clearance`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.thumbrestHeight = 9; $0.zClearance = 0.6 }] {
            let v = input.validated()
            let layout = SprueHolderLayout(v)
            let s = ParameterDiagrams.padSectionScale
            let root = T.root("thumbrest-height", input)
            let pad = try #require(Self.rect(root, role: "pad")), arm = try #require(Self.rect(root, role: "arm"))
            #expect(Self.near(pad.number("height")!, layout.raisedTopZ * s))
            let y = Self.ends(try #require(T.dimension(root, "thumbrest"))).y
            let armTop = arm.number("y")!
            #expect(Self.near(y[0], pad.number("y")!))
            #expect(Self.near(armTop - y[1], v.zClearance * s))
            // Control: the dimension does not start at the arm top
            #expect(!Self.near(y[1], armTop))
        }
    }

    @Test func `the Z clearance spans the gap between the arm and the bridge`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.zClearance = 0.6 }] {
            let v = input.validated()
            let root = T.root("z-clearance", input)
            let span = try #require(root.all("rect").first { $0.attributes["data-role"] == "arm" && $0.attributes["data-slot"] == "1" })
            let bridge = try #require(Self.rect(root, role: "bridge"))
            let line = try #require(T.dimension(root, "z-clearance"))
            let y = Self.ends(line).y
            #expect(Self.near(y[1], span.number("y")!))
            #expect(Self.near(y[0], bridge.number("y")! + bridge.number("height")!))
            // The dimension stands over the arm the bridge passes over, and the bridge spans it
            let x = line.number("x1")!
            #expect(x > span.number("x")! && x < span.number("x")! + span.number("width")!)
            #expect(bridge.number("x")! < span.number("x")!)
            #expect(bridge.number("x")! + bridge.number("width")! > span.number("x")! + span.number("width")!)
            #expect(Self.near(span.number("y")! - (bridge.number("y")! + bridge.number("height")!), v.zClearance * ParameterDiagrams.bridgeScale))
        }
    }

    // MARK: The jaws

    @Test func `installed, the faces touch and the insert parts have their thicknesses`() throws {
        for id in ["insert-thickness", "jaw-height", "head-wall", "face-layer"] {
            for input in [SprueHolderInput.defaults, Self.changed { $0.insertThickness = 8; $0.faceLayer = 2.4 }] {
                let v = input.validated()
                let s = ParameterDiagrams.jawScale
                let root = T.root(id, input)
                let faceA = try #require(Self.rect(root, role: "face-a")), faceB = try #require(Self.rect(root, role: "face-b"))
                let backboneA = try #require(Self.rect(root, role: "backbone-a"))
                #expect(Self.near(faceA.number("x")!, faceB.number("x")! + faceB.number("width")!), "\(id): the faces touch")
                #expect(Self.near(faceA.number("width")!, v.faceLayer * s), "\(id)")
                #expect(Self.near(faceA.number("width")! + backboneA.number("width")!, v.insertThickness * s), "\(id)")
                #expect(Self.near(faceA.number("height")!, (v.pocketDepth + v.jawHeight) * s), "\(id)")
            }
        }
    }

    @Test func `the jaw dimensions end on the edges they measure`() throws {
        let s = ParameterDiagrams.jawScale
        let v = SprueHolderInput.defaults.validated()
        let layout = SprueHolderLayout(v)
        // The insert: from its face to its back
        let insert = T.root("insert-thickness")
        let faceA = try #require(Self.rect(insert, role: "face-a")), backboneA = try #require(Self.rect(insert, role: "backbone-a"))
        let x = Self.ends(try #require(T.dimension(insert, "insert"))).x
        #expect(Self.near(x[0], faceA.number("x")!) && Self.near(x[1], backboneA.number("x")! + backboneA.number("width")!))
        // The face layer: the red layer of half A
        let face = T.root("face-layer")
        let faceRect = try #require(Self.rect(face, role: "face-a"))
        let fx = Self.ends(try #require(T.dimension(face, "face"))).x
        #expect(Self.near(fx[0], faceRect.number("x")!) && Self.near(fx[1], faceRect.number("x")! + faceRect.number("width")!))
        // The jaw height: from the top of the insert down to the head top
        let jaw = T.root("jaw-height")
        let jawFace = try #require(Self.rect(jaw, role: "face-a"))
        let jy = Self.ends(try #require(T.dimension(jaw, "jaw"))).y
        #expect(Self.near(jy[0], jawFace.number("y")!))
        #expect(Self.near(jy[1] - jy[0], v.jawHeight * s))
        // The head wall: from the back of the insert to the outer face of the wall
        let wall = T.root("head-wall")
        let wallBackbone = try #require(Self.rect(wall, role: "backbone-a"))
        let wx = Self.ends(try #require(T.dimension(wall, "wall"))).x
        #expect(Self.near(wx[0], wallBackbone.number("x")! + wallBackbone.number("width")!))
        #expect(Self.near(wx[1] - wx[0], v.headWall * s))
        // Control: the head top is below the insert top by the jaw height, not the pocket depth
        #expect(!Self.near(layout.insertTopZ - layout.headTopZ, v.pocketDepth))
    }

    @Test func `as printed, two inserts would overlap by the preload`() throws {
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
            // No insert is drawn installed in this diagram
            #expect(Self.rect(root, role: "face-a") == nil)
        }
    }

    @Test func `the pocket depth runs from the ledge top to the head top of an empty pocket`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.pocketDepth = 10 }] {
            let v = input.validated()
            let layout = SprueHolderLayout(v)
            let s = ParameterDiagrams.pocketScale
            let root = T.root("pocket-depth", input)
            #expect(Self.rect(root, role: "face-a") == nil && Self.rect(root, role: "ghost-a") == nil, "the pockets are empty")
            let head = try #require(root.all("polygon").first { $0.attributes["data-role"] == "head-a" })
            let ys = head.attributes["points"]!.split(separator: " ").map { Double($0.split(separator: ",")[1])! }
            let headTop = ys.min()!, headBottom = ys.max()!
            #expect(Self.near(headBottom - headTop, (layout.headTopZ - layout.headBottomZ) * s))
            let y = Self.ends(try #require(T.dimension(root, "pocket"))).y
            #expect(Self.near(y[0], headTop))
            #expect(Self.near(y[1], headBottom - v.ledgeThickness * s))
        }
    }

    @Test func `the face width spans the face of the insert of half A from above`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.faceWidth = 12 }] {
            let v = input.validated()
            let layout = SprueHolderLayout(v)
            let s = ParameterDiagrams.faceScale
            let root = T.root("face-width", input)
            let faceA = try #require(Self.rect(root, role: "face-a")), headA = try #require(Self.rect(root, role: "head-a"))
            #expect(Self.near(faceA.number("width")!, v.faceWidth * s))
            #expect(Self.near(faceA.number("height")!, v.faceLayer * s))
            #expect(Self.near(headA.number("width")!, layout.headX(of: .a).length * s))
            let x = Self.ends(try #require(T.dimension(root, "face-width"))).x
            #expect(Self.near(x[0], faceA.number("x")!) && Self.near(x[1], faceA.number("x")! + faceA.number("width")!))
            // The face lies between the walls of the head
            #expect(faceA.number("x")! > headA.number("x")! && x[1] < headA.number("x")! + headA.number("width")!)
        }
    }

    @Test func `the diagrams show the defaults the owner sees`() {
        let expected: [(String, String, String)] = [
            ("width", "width", "Width = 70 mm"), ("depth", "depth", "Depth = 57 mm"), ("height", "height", "H = 8 mm"),
            ("spine-thickness", "spine", "6 mm"), ("guide-clearance", "guide", "0.25 mm"),
            ("relief-clearance", "relief", "0.8 mm"), ("thumbrest-height", "thumbrest", "6 mm"),
            ("z-clearance", "z-clearance", "0.4 mm"), ("insert-thickness", "insert", "6 mm"), ("preload", "preload", "1.5 mm"),
            ("face-width", "face-width", "16 mm"), ("jaw-height", "jaw", "15 mm"), ("pocket-depth", "pocket", "8 mm"),
            ("head-wall", "wall", "3 mm"), ("face-layer", "face", "1.6 mm"),
        ]
        for (id, name, text) in expected {
            #expect(T.dimensionText(T.root(id), name) == text, "\(id)")
        }
        #expect(T.root("arms-per-half").all("text").contains { $0.allText == "3 arms per half" })
        let snap: [(String, String, String)] = [
            ("groove-width", "groove-width", "1 mm"), ("groove-depth", "groove-depth", "0.6 mm"),
            ("neck-thickness", "neck", "1.2 mm"), ("hook-depth", "hook-depth", "0.6 mm"),
            ("prong-thickness", "prong-thickness", "1.2 mm"), ("prong-gap", "prong-gap", "1.5 mm"),
            ("ledge-thickness", "ledge-thickness", "2 mm"), ("hook-length", "hook-length", "2 mm"),
            ("hook-clearance", "hook-clearance", "0.15 mm"), ("relief-depth", "relief-depth", "4 mm"),
            ("plug-clearance", "plug-clearance", "0.2 mm"), ("pocket-clearance", "pocket-clearance", "0.15 mm"),
        ]
        for (id, name, text) in snap {
            #expect(T.dimensionText(T.root(id), name) == text, "\(id)")
        }
        #expect(T.root("vertical-grooves").all("text").contains { $0.allText == "5 vertical grooves" })
        #expect(T.root("horizontal-grooves").all("text").contains { $0.allText == "4 horizontal grooves" })
    }

    // MARK: The face grooves

    static func points(_ polygon: SVGNode) -> [(x: Double, y: Double)] {
        polygon.attributes["points"]!.split(separator: " ").map {
            let xy = $0.split(separator: ",").map { Double($0)! }
            return (xy[0], xy[1])
        }
    }

    @Test(arguments: [true, false])
    func `the groove counts number every groove of the face`(vertical: Bool) throws {
        for count in [5, 3, 1, 0] {
            let input = Self.changed { if vertical { $0.verticalGrooves = count } else { $0.horizontalGrooves = count } }
            let v = input.validated()
            let root = T.root(vertical ? "vertical-grooves" : "horizontal-grooves", input)
            let prefix = vertical ? "v" : "h"
            let grooves = root.all("rect").filter { ($0.attributes["data-groove"] ?? "").hasPrefix(prefix) }
            let numbers = root.all("text").filter { ($0.attributes["data-groove-number"] ?? "").hasPrefix(prefix) }
            #expect(grooves.count == count && numbers.count == count, "\(count)")
            #expect(numbers.map(\.allText) == (0..<count).map { String($0 + 1) })
            // Each number is level with its groove: over its middle, or at its height
            for (number, groove) in zip(numbers, grooves) {
                if vertical {
                    #expect(Self.near(number.number("x")!, groove.number("x")! + groove.number("width")! / 2))
                } else {
                    #expect(Self.near(number.number("y")! - 7, groove.number("y")! + groove.number("height")! / 2))
                }
            }
            let kind = vertical ? "vertical" : "horizontal"
            #expect(root.all("text").contains { $0.allText == "\(count) \(kind) groove\(count == 1 ? "" : "s")" })
            // The grooves are spread evenly over the face, as the insert has them
            let face = try #require(Self.rect(root, role: "face"))
            let s = ParameterDiagrams.grooveFaceScale
            #expect(Self.near(face.number("width")!, v.faceWidth * s))
            #expect(Self.near(face.number("height")!, (v.pocketDepth + v.jawHeight) * s))
            for groove in grooves {
                #expect(Self.near(vertical ? groove.number("width")! : groove.number("height")!, v.grooveWidth * s))
            }
            if count >= 1, vertical {
                let first = grooves[0].number("x")! + grooves[0].number("width")! / 2
                #expect(Self.near(first - face.number("x")!, v.faceWidth / Double(count + 1) * s))
            }
        }
    }

    @Test func `the groove width spans the last vertical groove`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.grooveWidth = 2 }] {
            let v = input.validated()
            let root = T.root("groove-width", input)
            let groove = try #require(root.all("rect").first { $0.attributes["data-groove"] == "v\(v.verticalGrooves)" })
            let x = Self.ends(try #require(T.dimension(root, "groove-width"))).x
            #expect(Self.near(x[0], groove.number("x")!) && Self.near(x[1], groove.number("x")! + groove.number("width")!))
        }
        // With no vertical grooves the top horizontal groove is marked instead
        let input = Self.changed { $0.verticalGrooves = 0 }
        let root = T.root("groove-width", input)
        let top = try #require(root.all("rect").first { $0.attributes["data-groove"] == "h\(input.validated().horizontalGrooves)" })
        let y = Self.ends(try #require(T.dimension(root, "groove-width"))).y
        #expect(Self.near(y[0], top.number("y")!) && Self.near(y[1], top.number("y")! + top.number("height")!))
        // Control: without any grooves nothing is marked
        let none = T.root("groove-width", Self.changed { $0.verticalGrooves = 0; $0.horizontalGrooves = 0 })
        #expect(T.dimension(none, "groove-width") == nil)
    }

    @Test func `the groove depth runs from the face surface to the groove floor`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.grooveDepth = 1 }] {
            let v = input.validated()
            let s = ParameterDiagrams.grooveSectionScale
            let root = T.root("groove-depth", input)
            let face = try #require(Self.rect(root, role: "face"))
            #expect(Self.near(face.number("height")!, v.faceLayer * s))
            let grooves = root.all("rect").filter { $0.attributes["data-role"] == "groove" }
            let last = try #require(grooves.last)
            #expect(Self.near(last.number("height")!, v.grooveDepth * s) && Self.near(last.number("width")!, v.grooveWidth * s))
            // The groove opens on the face surface, the bottom edge of the face layer
            #expect(Self.near(last.number("y")! + last.number("height")!, face.number("y")! + face.number("height")!))
            let y = Self.ends(try #require(T.dimension(root, "groove-depth"))).y
            #expect(Self.near(y[0], last.number("y")!) && Self.near(y[1], last.number("y")! + last.number("height")!))
            // At least 0.4 mm of the face layer stays behind the groove
            #expect(face.number("height")! - last.number("height")! >= 0.4 * s - 0.01)
        }
        // Control: without vertical grooves there is no groove in this section to mark
        #expect(T.dimension(T.root("groove-depth", Self.changed { $0.verticalGrooves = 0 }), "groove-depth") == nil)
    }

    // MARK: The snap fit

    /// The world X (across) or Z (upright) of the two ends of each dimension of the close-up across the plug.
    static func plugEnds(_ id: String, _ n: ParameterDiagrams.Snap) -> (Double, Double) {
        switch id {
        case "prong-thickness": (n.x(n.gap), n.x(n.outer))
        case "prong-gap": (n.x(-n.gap), n.x(n.gap))
        case "hook-depth": (n.x(n.outer), n.x(n.hookPoint))
        case "plug-clearance": (n.x(n.outer), n.x(n.slot))
        case "ledge-thickness": (n.ledgeBottom, n.ledgeTop)
        case "hook-length": (n.tip, n.hookTop)
        case "hook-clearance": (n.hookTop, n.ledgeBottom)
        default: (n.ledgeTop, n.reliefTop)
        }
    }

    @Test(arguments: ["prong-thickness", "prong-gap", "hook-depth", "plug-clearance",
                      "ledge-thickness", "hook-length", "hook-clearance", "relief-depth"])
    func `the plug dimensions end on the parts they measure`(id: String) throws {
        let c = try #require(Self.cases.first { $0.id == id })
        for input in [SprueHolderInput.defaults, Self.changed(c.edit)] {
            let v = input.validated()
            let layout = SprueHolderLayout(v)
            let n = ParameterDiagrams.Snap(v, layout)
            let view = ParameterDiagrams.plugView(v, layout)
            let root = T.root(id, input)
            let line = try #require(T.dimension(root, id))
            let (a, b) = Self.plugEnds(id, n)
            let across = ["prong-thickness", "prong-gap", "hook-depth", "plug-clearance"].contains(id)
            let ends = across ? Self.ends(line).x : Self.ends(line).y
            let expected = (across ? [view.x(a), view.x(b)] : [view.y(a), view.y(b)]).sorted()
            #expect(Self.near(ends[0], expected[0]) && Self.near(ends[1], expected[1]), "\(id): \(ends) \(expected)")
            // The drawing has the edges there: the insert outline, or the plug slot wall of the head
            let insert = try #require(root.all("polygon").first { $0.attributes["data-role"] == "insert" })
            let heads = root.all("polygon").filter { $0.attributes["data-role"] == "head-a" }
            let vertices = (Self.points(insert) + heads.flatMap(Self.points)).map { across ? $0.x : $0.y }
            for end in ends { #expect(vertices.contains { Self.near($0, end) }, "\(id): an edge at \(end)") }
        }
    }

    @Test func `the insert in the plug close-up has the prongs, hooks and relief of the input`() throws {
        let v = SprueHolderInput.defaults.validated()
        let s = ParameterDiagrams.snapScale
        let root = T.root("hook-depth")
        let insert = Self.points(try #require(root.all("polygon").first { $0.attributes["data-role"] == "insert" }))
        // The two hook points are the widest vertices below the ledge, a slot width plus two hooks apart
        let n = ParameterDiagrams.Snap(v, SprueHolderLayout(v))
        let xs = insert.map(\.x)
        let lowest = insert.map(\.y).max()!
        let tips = insert.filter { Self.near($0.y, lowest) }.map(\.x).sorted()
        #expect(tips.count == 4, "the four corners of the two prong ends")
        #expect(Self.near(tips[1] - tips[0], v.prongThickness * s) && Self.near(tips[2] - tips[1], v.prongGap * s))
        let hookPoints = insert.filter { $0.x < tips[0] - 1 || $0.x > tips[3] + 1 }.filter { $0.y > insert.map(\.y).min()! + 1 }
        let widest = hookPoints.filter { Self.near($0.y, hookPoints.map(\.y).max()!) }
        #expect(widest.count == 2)
        #expect(Self.near((widest.map(\.x).max()! - widest.map(\.x).min()!), 2 * n.hookPoint * s))
        #expect(xs.min()! < tips[0])
    }

    @Test func `the neck runs from its front face to the back face of the insert`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.neckThickness = 2 }] {
            let v = input.validated()
            let layout = SprueHolderLayout(v)
            let view = ParameterDiagrams.neckView(v, layout)
            let root = T.root("neck-thickness", input)
            let x = Self.ends(try #require(T.dimension(root, "neck"))).x
            let back = layout.backY(of: .a)
            #expect(Self.near(x[0], view.x(back - v.neckThickness)) && Self.near(x[1], view.x(back)))
            let backbone = Self.points(try #require(root.all("polygon").first { $0.attributes["data-role"] == "backbone" }))
            for end in x { #expect(backbone.contains { Self.near($0.x, end) }) }
            // The back face is the back wall of the pocket
            let walls = root.all("polygon").filter { $0.attributes["data-role"] == "head-a" }.flatMap(Self.points)
            #expect(walls.contains { Self.near($0.x, x[1]) })
            // The face layer is the face layer of the input
            let face = try #require(Self.rect(root, role: "face"))
            #expect(Self.near(face.number("width")!, v.faceLayer * ParameterDiagrams.snapScale))
        }
    }

    @Test func `the pocket clearance spans the gap between the pocket wall and the insert`() throws {
        for input in [SprueHolderInput.defaults, Self.changed { $0.pocketClearance = 0.35 }] {
            let v = input.validated()
            let layout = SprueHolderLayout(v)
            let view = ParameterDiagrams.pocketSideView(v, layout)
            let root = T.root("pocket-clearance", input)
            let x = Self.ends(try #require(T.dimension(root, "pocket-clearance"))).x
            #expect(Self.near(x[0], view.x(layout.pocketX.lower)))
            #expect(Self.near(x[1], view.x(layout.jawCenterX - v.faceWidth / 2)))
            let walls = root.all("polygon").filter { $0.attributes["data-role"] == "head-a" }.flatMap(Self.points)
            let insert = Self.points(try #require(root.all("polygon").first { $0.attributes["data-role"] == "insert" }))
            #expect(walls.contains { Self.near($0.x, x[0]) } && insert.contains { Self.near($0.x, x[1]) })
            // Control: the insert does not touch the wall
            #expect(x[1] - x[0] > 1)
        }
    }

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
