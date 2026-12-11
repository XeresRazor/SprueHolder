import Testing
@testable import SprueHolderModels

struct GlossaryTests {
    static let expectedNames = [
        "Base", "Half A", "Half B", "Spine", "Arm", "End arm", "Tab slot", "Guide gap", "Relief gap", "Pad",
        "Crest", "Rear curve",
        "Rear skin", "Skin key", "Key slot",
        "Spring", "Run", "Turn", "Fold gap",
        "Jaw", "Jaw bar", "Backbone", "Face", "Groove", "Tab", "Retention feature",
        "Squeeze axis", "Clamp gap", "Opening travel",
    ]

    /// The parts of the jaw head holder and its snap-fit plug, which are not parts of the holder.
    static let removedNames = [
        "Jaw head", "Leg", "Bridge", "Back wall", "Ledge", "Pocket", "Plug slot", "Hook room", "Exit shaft",
        "Plug", "Prong", "Hook", "Neck", "Relief slot", "Jaw insert",
    ]

    /// Types and members that no longer exist, and words of the removed parts.
    static let removedWords = [
        "JawInsertDesign", "headX", "headY", "legSlots", "backY(of:), SprueHolderInput.headWall", "headWall",
        "ledge", "pocket", "plug", "hook", "prong", "neck", "reliefDepth", "exitShaft", "slotWidth", "padX",
        "jaw head", "insert",
    ]

    static let count = 29

    @Test func `the numbers are 1 to 29, contiguous, unique and in order`() {
        let numbers = HolderPart.allCases.map(\.number)
        #expect(numbers == Array(1...Self.count))
        #expect(Set(numbers).count == Self.count)
    }

    @Test func `the names are the canonical names, unique and non-empty`() {
        let names = HolderPart.allCases.map(\.name)
        #expect(names == Self.expectedNames)
        #expect(Set(names).count == names.count)
        #expect(names.allSatisfy { !$0.isEmpty })
    }

    @Test func `the glossary has no removed part`() {
        let names = Set(HolderPart.allCases.map(\.name))
        for name in Self.removedNames {
            #expect(!names.contains(name), "\(name)")
        }
        // Control: a kept name is found by the same check
        #expect(names.contains("Backbone"))
    }

    @Test func `no summary or code name names a removed type, member or part`() {
        for part in HolderPart.allCases {
            let text = (part.summary + " " + part.codeName).lowercased()
            for word in Self.removedWords {
                #expect(!text.contains(word.lowercased()), "\(part.name) mentions \(word)")
            }
        }
        // Control: the check reads the text; the jaw summary names the jaw
        #expect(HolderPart.jaw.summary.lowercased().contains("jaw"))
    }

    @Test func `the parts fall into the five groups in the agreed sizes and titles`() {
        let sizes = HolderPart.Group.allCases.map { HolderPart.parts(in: $0).count }
        #expect(sizes == [12, 3, 4, 7, 3])
        #expect(HolderPart.Group.allCases.map(\.title)
            == ["Base (PETG core)", "Rear skin (TPU)", "Spring", "Jaw (backbone plus TPU face)", "Motion"])
        // The groups are contiguous runs of numbers
        var next = 1
        for group in HolderPart.Group.allCases {
            let numbers = HolderPart.parts(in: group).map(\.number)
            #expect(numbers == Array(next..<(next + numbers.count)), "\(group.title)")
            next += numbers.count
        }
        #expect(HolderPart.parts(in: .rearSkin) == [.rearSkin, .skinKey, .keySlot])
        #expect(HolderPart.parts(in: .motion).map(\.number) == [27, 28, 29])
    }

    @Test func `the new parts sit in the groups of the spec table`() {
        for part in [HolderPart.endArm, .tabSlot, .crest, .rearCurve] { #expect(part.group == .base, "\(part.name)") }
        for part in [HolderPart.rearSkin, .skinKey, .keySlot] { #expect(part.group == .rearSkin, "\(part.name)") }
        for part in [HolderPart.jaw, .jawBar, .backbone, .face, .groove, .tab, .retentionFeature] {
            #expect(part.group == .jaw, "\(part.name)")
        }
        // Control: a spring part is not in the jaw group
        #expect(HolderPart.run.group == .spring)
    }

    @Test func `the run is part 17 and the opening travel is part 29 in the motion group`() {
        #expect(HolderPart.allCases.count == Self.count)
        #expect(HolderPart.run.number == 17)
        #expect(HolderPart.run.name == "Run")
        #expect(HolderPart.run.summary == "One straight run of the serpentine, along X.")
        #expect(HolderPart.openingTravel.number == 29)
        #expect(HolderPart.openingTravel.name == "Opening travel")
        #expect(HolderPart.openingTravel.group == .motion)
        #expect(HolderPart.openingTravel.codeName == "SprueHolderInput.openingTravel")
        #expect(HolderPart.openingTravel.summary == "How far the clamp gap can open when the base is squeezed.")
        // Control: the neighbours are not these parts
        #expect(HolderPart.clampGap.number == 28 && HolderPart.clampGap.name != "Opening travel")
        // No summary uses the old word for either meaning
        for part in HolderPart.allCases {
            #expect(!part.summary.lowercased().contains("stroke"), "\(part.name)")
        }
        // Control: the check looks at the summary text, which does say run
        #expect(HolderPart.run.summary.lowercased().contains("run"))
    }

    @Test func `the guide and relief summaries describe the symmetric pattern`() {
        #expect(HolderPart.guideGap.summary
            == "The tight gap between two arms; at each end one arm lies between two guide gaps, which keeps the halves in line along X.")
        #expect(HolderPart.reliefGap.summary
            == "The wider gap between two arms: beside each end arm and between the pairs of guide gaps.")
        // The summaries agree with the layout: the outer gaps are relief, the next ones guide
        let gaps = SprueHolderLayout(.defaults).gaps
        let input = SprueHolderInput.defaults
        #expect(gaps.first == input.reliefClearance && gaps.last == input.reliefClearance)
        #expect(gaps[1] == input.guideClearance && gaps[2] == input.guideClearance)
        // Control: the guide gap is narrower than the relief gap
        #expect(input.guideClearance < input.reliefClearance)
    }

    @Test func `every part has a code name and a one sentence summary without an em dash`() {
        for part in HolderPart.allCases {
            #expect(!part.codeName.isEmpty, "\(part.name)")
            #expect(part.summary.hasSuffix("."), "\(part.name)")
            #expect(!part.summary.contains("\u{2014}"), "\(part.name)")
            #expect(!part.codeName.contains("\u{2014}"), "\(part.name)")
            // One sentence: no full stop before the end
            #expect(!part.summary.dropLast().contains(". "), "\(part.name)")
        }
        // Control: the em dash check sees one
        #expect("a \u{2014} b".contains("\u{2014}"))
    }

    @Test func `the markdown starts with the generated note and lists every part`() {
        let markdown = Glossary.markdown()
        #expect(markdown.hasPrefix(Glossary.note + "\n"))
        for part in HolderPart.allCases {
            #expect(markdown.contains("| \(part.number) | \(part.name) | \(part.group.title) |"), "\(part.name)")
            #expect(markdown.contains(part.summary), "\(part.name)")
        }
        // Control: a row that is not in the glossary is not found, so the check above can fail
        #expect(!markdown.contains("| 30 |"))
        #expect(!markdown.contains("| 7 | Guide gap |"))
        for name in Self.removedNames {
            #expect(!markdown.contains("| \(name) |"), "\(name)")
        }
        #expect(!markdown.contains("\u{2014}"))
    }

    @Test func `the markdown has one table row per part`() {
        let rows = Glossary.markdown().split(separator: "\n").filter { $0.hasPrefix("| ") && !$0.hasPrefix("| Number") }
        #expect(rows.count == Self.count)
    }
}
