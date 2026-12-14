import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The Multi-material switch of the Output section. On, the Base, the Jaw and the Assembly have a
/// part for each material: Core and Skin, Backbone and Face, and Core, Skin, Backbones and Faces.
/// Off, the same geometry is fused into one part per printed piece: the Base in the core color, the
/// Jaw in the backbone color, and the Assembly as Base and Jaws. The test tabs keep their parts.
struct MultiMaterialTests {
    enum Model: String, CaseIterable, Sendable { case base, jaw, assembly }

    /// What a part of a model is made of, measured from its mesh.
    struct PartInfo: Sendable {
        let material: Material?
        let volume: Double
        let bounds: BoundingBox3D?
        let points: Int
        let triangles: Int
        let edges: Int
        let surfaceArea: Double
        /// The connected solids of more than 1e-6 mm^3
        let solids: Int
    }

    /// The parts of `model` as its page model builds them, by name.
    static func parts(_ model: Model, _ input: SprueHolderInput) async throws -> [String: PartInfo] {
        let design = SprueHolderDesign(input)
        let geometry: any Geometry3D, semantic: PartSemantic
        switch model {
        case .base: (geometry, semantic) = (design.coloredBase(), .solid)
        case .jaw: (geometry, semantic) = (design.coloredJaw(), .solid)
        case .assembly: (geometry, semantic) = (design.coloredAssembly(), .visual)
        }
        return try await partInfos(of: geometry, semantic: semantic)
    }

    /// The parts of a geometry, by name.
    static func partInfos(of geometry: any Geometry3D, semantic: PartSemantic = .solid) async throws -> [String: PartInfo] {
        try await ModelFileGenerator.evaluate { e in
            var result: [String: PartInfo] = [:]
            for (part, g) in await e.parts(of: geometry, ofType: semantic) {
                let m = await e.measurements(of: g)
                var solids = 0
                for component in await e.components(of: g) where await e.measurements(of: component).volume > 1e-6 {
                    solids += 1
                }
                result[part.name] = PartInfo(
                    material: part.defaultMaterial, volume: await m.volume, bounds: await e.bounds(of: g),
                    points: m.pointCount, triangles: m.triangleCount, edges: m.edgeCount,
                    surfaceArea: await m.surfaceArea, solids: solids)
            }
            return result
        }
    }

    /// The input at a number of spring sections, as the release page sets it, with the switch.
    static func input(sections: Int, multiMaterial: Bool) -> SprueHolderInput {
        var input = SprueHolderInput.defaults
        input.armsPerHalf = sections
        input.width = SprueHolderInput.width(forSections: sections)
        input.multiMaterial = multiMaterial
        return input
    }

    /// Four colors that differ from each other, so each part's color tells which setting it uses.
    static func colored(_ input: SprueHolderInput) -> SprueHolderInput {
        var input = input
        input.coreColor = Color(hex: "#112233")
        input.skinColor = Color(hex: "#445566")
        input.backboneColor = Color(hex: "#778899")
        input.faceColor = Color(hex: "#AABBCC")
        return input
    }

    /// The parts with the switch on and the color setting of each.
    static func separate(_ model: Model, _ v: SprueHolderInput) -> [String: Color] {
        switch model {
        case .base: ["Core": v.coreColor, "Skin": v.skinColor]
        case .jaw: ["Backbone": v.backboneColor, "Face": v.faceColor]
        case .assembly: ["Core": v.coreColor, "Skin": v.skinColor, "Backbones": v.backboneColor, "Faces": v.faceColor]
        }
    }

    /// The parts with the switch off, the parts of the switch on that each one fuses, its color
    /// and its number of solids (the two jaws of the assembly stay apart).
    static func fused(_ model: Model, _ v: SprueHolderInput) -> [String: (members: [String], color: Color, solids: Int)] {
        switch model {
        case .base: ["Base": (["Core", "Skin"], v.coreColor, 1)]
        case .jaw: ["Jaw": (["Backbone", "Face"], v.backboneColor, 1)]
        case .assembly: ["Base": (["Core", "Skin"], v.coreColor, 1), "Jaws": (["Backbones", "Faces"], v.backboneColor, 2)]
        }
    }

    static let cases: [(Model, Int)] = Model.allCases.flatMap { model in [2, 3, 4].map { (model, $0) } }

    @Test func `the switch is on by default and validated keeps it`() {
        let d = SprueHolderInput.defaults
        #expect(d.multiMaterial)
        var off = d
        off.multiMaterial = false
        #expect(!off.validated().multiMaterial && d.validated().multiMaterial)
        // 2 spring sections are the defaults
        #expect(Self.input(sections: 2, multiMaterial: true).width == d.width && d.armsPerHalf == 2)
    }

    @Test(arguments: cases)
    func `with the switch on each material is its own part in its own color`(_ model: Model, _ sections: Int) async throws {
        let v = Self.colored(Self.input(sections: sections, multiMaterial: true))
        let parts = try await Self.parts(model, v)
        let expected = Self.separate(model, v)
        #expect(parts.keys.sorted() == expected.keys.sorted(), "\(model) \(sections)")
        for (name, color) in expected {
            let part = try #require(parts[name], "\(model) \(sections) \(name)")
            #expect(part.material == .plain(color), "\(model) \(sections) \(name)")
            #expect(part.volume > 1, "\(model) \(sections) \(name)")
        }
    }

    @Test(arguments: cases)
    func `with the switch off each piece is one fused solid of the same geometry`(_ model: Model, _ sections: Int) async throws {
        let on = Self.colored(Self.input(sections: sections, multiMaterial: true))
        var off = on
        off.multiMaterial = false
        let separate = try await Self.parts(model, on), fusedParts = try await Self.parts(model, off)
        let expected = Self.fused(model, off)
        let label = "\(model) \(sections)"
        #expect(fusedParts.keys.sorted() == expected.keys.sorted(), "\(label)")
        for (name, (members, color, solids)) in expected {
            let part = try #require(fusedParts[name], "\(label) \(name)")
            let pieces = try members.map { try #require(separate[$0], "\(label) \($0)") }
            // The core color for the base, the backbone color for the jaws
            #expect(part.material == .plain(color), "\(label) \(name)")
            // The same geometry: the volume of the parts, and their bounds
            let sum = pieces.map(\.volume).reduce(0, +)
            #expect(abs(part.volume - sum) < 1e-6, "\(label) \(name): \(part.volume) vs \(sum)")
            let box = try #require(part.bounds)
            let boxes = try pieces.map { try #require($0.bounds) }
            let union = BoundingBox3D(union: boxes)
            #expect((box.minimum - union.minimum).magnitude < 1e-9 && (box.maximum - union.maximum).magnitude < 1e-9,
                    "\(label) \(name): \(box) vs \(union)")
            // One connected solid per piece, closed and manifold (every edge on two triangles)
            #expect(part.solids == solids, "\(label) \(name): \(part.solids) solids")
            #expect(3 * part.triangles == 2 * part.edges, "\(label) \(name)")
            // No internal faces: the faces where the materials meet are gone, so the fused mesh has
            // fewer vertices and less surface than the parts together
            #expect(part.points < pieces.map(\.points).reduce(0, +), "\(label) \(name)")
            #expect(part.surfaceArea < pieces.map(\.surfaceArea).reduce(0, +) - 1, "\(label) \(name)")
        }
    }

    @Test(arguments: Model.allCases)
    func `with the switch off the skin and face colors are unused`(_ model: Model) async throws {
        var v = Self.colored(SprueHolderInput.defaults)
        v.multiMaterial = false
        let used = try await Self.parts(model, v).values.map(\.material)
        #expect(!used.contains(.plain(v.skinColor)) && !used.contains(.plain(v.faceColor)), "\(model)")
        #expect(used.allSatisfy { $0 == .plain(v.coreColor) || $0 == .plain(v.backboneColor) }, "\(model)")
        // Control: with the switch on the skin color is used
        v.multiMaterial = true
        let on = try await Self.parts(.base, v).values.map(\.material)
        #expect(on.contains(.plain(v.skinColor)))
    }

    /// The names of the solid parts of a geometry, sorted.
    static func partNames(_ geometry: any Geometry3D) async throws -> [String] {
        try await ModelFileGenerator.evaluate { e in
            await e.parts(of: geometry).keys.map(\.name).sorted()
        }
    }

    @Test func `the test tabs keep their parts with the switch off`() async throws {
        var off = SprueHolderInput.defaults
        off.multiMaterial = false
        #expect(try await Self.partNames(SlotSweepDesign(off).colored()) == ["Slot plate"])
        #expect(try await Self.partNames(SlotSweepDesign(off).coloredJaw()) == ["Test jaw (PLA)"])
        #expect(try await Self.partNames(TestPieceDesign(off).coloredPlate()) == ["Rear skin (TPU)", "Test pieces (PETG)"])
    }

    // MARK: The slot sweep

    @Test func `the slot sweep has a plate and a label part with the switch on and one fused part off`() async throws {
        let on = Self.colored(Self.input(sections: 2, multiMaterial: true))
        var off = on
        off.multiMaterial = false
        let separate = try await Self.partInfos(of: SlotSweepDesign(on).colored())
        let fused = try await Self.partInfos(of: SlotSweepDesign(off).colored())
        #expect(separate.keys.sorted() == ["Slot labels", "Slot plate"])
        let plate = try #require(separate["Slot plate"]), labels = try #require(separate["Slot labels"])
        #expect(plate.material == .plain(on.coreColor) && labels.material == .plain(on.backboneColor))
        #expect(plate.volume > 1 && labels.volume > 1)
        // The labels start where the plate ends: touching, and the parts differ in their lowest point
        let height = SlotSweepDesign(on).plateHeight
        #expect(abs(try #require(labels.bounds).minimum.z - height) < 1e-9)
        #expect(abs(try #require(plate.bounds).minimum.z) < 1e-9)
        #expect(try #require(labels.bounds).minimum.z != (try #require(plate.bounds).minimum.z))
        #expect(abs(try #require(labels.bounds).size.z - SlotSweepDesign.labelHeight) < 1e-9)
        #expect(plate.solids == 1)
        // Off: one solid part in the core color, the same geometry
        #expect(fused.keys.sorted() == ["Slot plate"])
        let part = try #require(fused["Slot plate"])
        #expect(part.material == .plain(off.coreColor))
        #expect(abs(part.volume - (plate.volume + labels.volume)) < 1e-6, "\(part.volume)")
        let box = try #require(part.bounds), union = BoundingBox3D(union: [try #require(plate.bounds), try #require(labels.bounds)])
        #expect((box.minimum - union.minimum).magnitude < 1e-9 && (box.maximum - union.maximum).magnitude < 1e-9)
        #expect(part.solids == 1 && 3 * part.triangles == 2 * part.edges)
        // The backbone color is unused with the switch off
        #expect(!fused.values.map(\.material).contains(.plain(off.backboneColor)))
    }

    @Test func `the exported slot sweep has two parts with the switch on and one with it off`() async throws {
        for multiMaterial in [false, true] {
            var v = SprueHolderInput.defaults
            v.multiMaterial = multiMaterial
            let design = SlotSweepDesign(v)
            let file = try await ModelFileGenerator.build(named: "Test: slot sweep") { design.colored() }
            let package = try Self.objects(in: try await file.data())
            let meshes = package.objects.filter(\.mesh).map(\.name).sorted()
            #expect(meshes == (multiMaterial ? ["Slot labels", "Slot plate"] : ["Slot plate"]), "\(multiMaterial): \(meshes)")
            #expect(package.objects.count == meshes.count && package.items == meshes.count, "\(multiMaterial)")
        }
    }

    @Test func `the test jaw is the same with the switch on and off`() async throws {
        var on = SprueHolderInput.defaults
        on.multiMaterial = true
        var off = on
        off.multiMaterial = false
        let a = try await Self.partInfos(of: SlotSweepDesign(on).coloredJaw())
        let b = try await Self.partInfos(of: SlotSweepDesign(off).coloredJaw())
        #expect(a.keys.sorted() == ["Test jaw (PLA)"] && b.keys.sorted() == ["Test jaw (PLA)"])
        #expect(abs(try #require(a["Test jaw (PLA)"]).volume - (try #require(b["Test jaw (PLA)"]).volume)) < 1e-9)
    }

    // MARK: Export

    /// The `<object>` elements of the model files of a 3MF package, as (name, has a mesh), and the
    /// number of items on its build plate.
    static func objects(in data: Data) throws -> (objects: [(name: String, mesh: Bool)], items: Int) {
        let directory = FileManager.default.temporaryDirectory.appending(path: "multi-material-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appending(path: "model.3mf")
        try data.write(to: file)
        let unzip = Process()
        unzip.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        unzip.arguments = ["-o", "-q", file.path, "-d", directory.path]
        try unzip.run()
        unzip.waitUntilExit()
        #expect(unzip.terminationStatus == 0)
        // The root model holds the build plate; a package of several parts puts each part's object
        // in its own model file next to it (the production extension), so every model file counts
        let root = try XMLDocument(contentsOf: directory.appending(path: "3D/3dmodel.model"))
        let items = try root.nodes(forXPath: "//*[local-name()='build']/*[local-name()='item']").count
        let files = try FileManager.default.contentsOfDirectory(at: directory.appending(path: "3D"), includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "model" }
        var objects: [(name: String, mesh: Bool)] = []
        for file in files {
            let model = try XMLDocument(contentsOf: file)
            for case let object as XMLElement in try model.nodes(forXPath: "//*[local-name()='object']") {
                let name = object.attribute(forName: "name")?.stringValue ?? ""
                objects.append((name, try !object.nodes(forXPath: "*[local-name()='mesh']").isEmpty))
            }
        }
        return (objects, items)
    }

    @Test func `the exported Base has one object with the switch off and two with it on`() async throws {
        for multiMaterial in [false, true] {
            var v = SprueHolderInput.defaults
            v.multiMaterial = multiMaterial
            let design = SprueHolderDesign(v)
            let file = try await ModelFileGenerator.build(named: "Base") { design.coloredBase() }
            let package = try Self.objects(in: try await file.data())
            let meshes = package.objects.filter(\.mesh).map(\.name).sorted()
            #expect(meshes == (multiMaterial ? ["Core", "Skin"] : ["Base"]), "\(multiMaterial): \(meshes)")
            #expect(package.objects.count == meshes.count && package.items == meshes.count, "\(multiMaterial)")
        }
    }

    @Test func `the README and the redesign spec describe the switch without em dashes`() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let readme = try String(contentsOf: root.appending(path: "README.md"), encoding: .utf8)
        #expect(readme.contains("| Output | Multi-material |"))
        #expect(readme.contains("the Base\ntab has one part, \"Base\", in the core color, and the Jaw tab one part, \"Jaw\", in the backbone color."))
        let spec = try String(contentsOf: root.appending(path: "docs/superpowers/specs/2026-12-10-holder-redesign-design.md"), encoding: .utf8)
        #expect(spec.contains("### Output") && spec.contains("| Multi-material | on |"))
        for text in [readme, spec] {
            #expect(!text.contains("\u{2014}"))
        }
    }

    // MARK: Viewing

    /// Writes the Base, the Jaw and the Assembly with the switch on and off as 3MF files for the
    /// viewer when `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil), arguments: [true, false])
    func `write the models for viewing`(_ multiMaterial: Bool) async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        var v = SprueHolderInput.defaults
        v.multiMaterial = multiMaterial
        let design = SprueHolderDesign(v)
        let suffix = multiMaterial ? "on" : "off"
        try await ModelFileGenerator.build(named: "Base \(suffix)") { design.coloredBase() }
            .write(to: directory.appending(path: "multi-material base \(suffix).3mf"))
        try await ModelFileGenerator.build(named: "Jaw \(suffix)") { design.coloredJaw() }
            .write(to: directory.appending(path: "multi-material jaw \(suffix).3mf"))
        try await ModelFileGenerator.build(named: "Assembly \(suffix)") { design.coloredAssembly() }
            .write(to: directory.appending(path: "multi-material assembly \(suffix).3mf"))
    }
}
