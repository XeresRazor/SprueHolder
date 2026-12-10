import Testing
@testable import SprueHolderModels

struct GlossaryTests {
    static let expectedNames = [
        "Base", "Half A", "Half B", "Spine", "Arm", "Guide gap", "Relief gap", "Pad",
        "Spring", "Run", "Turn", "Fold gap",
        "Jaw head", "Leg", "Bridge", "Back wall", "Ledge", "Pocket", "Plug slot", "Hook room", "Exit shaft",
        "Jaw insert", "Backbone", "Face", "Groove", "Plug", "Prong", "Hook", "Neck", "Relief slot",
        "Squeeze axis", "Clamp gap", "Opening travel",
    ]

    @Test func `the numbers are 1 to 33, contiguous, unique and in order`() {
        let numbers = HolderPart.allCases.map(\.number)
        #expect(numbers == Array(1...33))
        #expect(Set(numbers).count == 33)
    }

    @Test func `the names are the canonical names, unique and non-empty`() {
        let names = HolderPart.allCases.map(\.name)
        #expect(names == Self.expectedNames)
        #expect(Set(names).count == names.count)
        #expect(names.allSatisfy { !$0.isEmpty })
    }

    @Test func `the parts fall into the five groups in the agreed sizes`() {
        let sizes = HolderPart.Group.allCases.map { HolderPart.parts(in: $0).count }
        #expect(sizes == [8, 4, 9, 9, 3])
        #expect(HolderPart.Group.allCases.count == 5)
        // The groups are contiguous runs of numbers
        #expect(HolderPart.parts(in: .motion).map(\.number) == [31, 32, 33])
        #expect(HolderPart.parts(in: .spring).map(\.number) == [9, 10, 11, 12])
    }

    @Test func `the run is part 10 and the opening travel is part 33 in the motion group`() {
        #expect(HolderPart.allCases.count == 33)
        #expect(HolderPart.run.number == 10)
        #expect(HolderPart.run.name == "Run")
        #expect(HolderPart.run.summary == "One straight run of the serpentine, along X.")
        #expect(HolderPart.openingTravel.number == 33)
        #expect(HolderPart.openingTravel.name == "Opening travel")
        #expect(HolderPart.openingTravel.group == .motion)
        #expect(HolderPart.openingTravel.codeName == "SprueHolderInput.openingTravel")
        #expect(HolderPart.openingTravel.summary == "How far the clamp gap can open when the base is squeezed.")
        // Control: the neighbours are not these parts
        #expect(HolderPart.clampGap.number == 32 && HolderPart.clampGap.name != "Opening travel")
        // No summary uses the old word for either meaning
        for part in HolderPart.allCases {
            #expect(!part.summary.lowercased().contains("stroke"), "\(part.name)")
        }
        // Control: the check looks at the summary text, which does say run
        #expect(HolderPart.run.summary.lowercased().contains("run"))
    }

    @Test func `every part has a code name and a one sentence summary`() {
        for part in HolderPart.allCases {
            #expect(!part.codeName.isEmpty, "\(part.name)")
            #expect(part.summary.hasSuffix("."), "\(part.name)")
            #expect(!part.summary.contains("\u{2014}"), "\(part.name)")
        }
    }

    @Test func `the markdown starts with the generated note and lists every part`() {
        let markdown = Glossary.markdown()
        #expect(markdown.hasPrefix(Glossary.note + "\n"))
        for part in HolderPart.allCases {
            #expect(markdown.contains("| \(part.number) | \(part.name) | \(part.group.title) |"), "\(part.name)")
            #expect(markdown.contains(part.summary), "\(part.name)")
        }
        // Control: a row that is not in the glossary is not found, so the check above can fail
        #expect(!markdown.contains("| 34 |"))
        #expect(!markdown.contains("| 7 | Guide gap |"))
    }

    @Test func `the markdown has one table row per part`() {
        let rows = Glossary.markdown().split(separator: "\n").filter { $0.hasPrefix("| ") && !$0.hasPrefix("| Number") }
        #expect(rows.count == 33)
    }
}
