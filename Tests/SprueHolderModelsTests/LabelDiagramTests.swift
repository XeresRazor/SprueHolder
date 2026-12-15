import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// Test 14 of the labels spec: every `data-dimension` value in `docs/diagrams/labels/*.svg` matches
/// the constant or the measured value it names, at the precision the diagram writes it, so the
/// diagrams cannot drift from the design; and every callout number names its `HolderPart`.
struct LabelDiagramTests {
    typealias L = SprueHolderLimits

    static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    static func diagrams() throws -> [(name: String, text: String)] {
        let directory = root.appending(path: "docs/diagrams/labels")
        return try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "svg" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .map { ($0.lastPathComponent, try String(contentsOf: $0, encoding: .utf8)) }
    }

    static func matches(_ pattern: String, in text: String) -> [[String]] {
        let regex = try! NSRegularExpression(pattern: pattern)
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).map { m in
            (1..<m.numberOfRanges).map { String(text[Range(m.range(at: $0), in: text)!]) }
        }
    }

    /// The value each dimension name stands for, from the code at the defaults or measured.
    static func values() async throws -> [String: Double] {
        let v = SprueHolderInput.defaults.validated()
        let layout = SprueHolderLayout(v), profile = RearProfile(layout)
        let slot = LabelSlots(profile: profile, clearance: v.labelClearance)
        let inset = LabelDesign(input: v, text: "G")
        var raisedInput = v
        raisedInput.textStyle = .raised
        let raised = LabelDesign(input: raisedInput, text: "G")
        func bed(_ type: LabelType, text: String = "A1") -> LabelPlateLayout {
            var i = v
            i.labelType = type
            i.labelText = text
            return LabelPlateLayout(i)
        }
        // The cap height of a font in a form: the character height times its font scale
        func fontCap(_ font: LabelFont, _ style: LabelDesign.TextStyle) -> Double {
            var i = v
            i.labelFont = font
            i.textStyle = style
            return LabelDesign(input: i.validated(), text: "").fontCapHeight
        }
        func sideMargin(_ sections: Int) -> Double {
            SprueHolderInput.width(forSections: sections) / 2 - L.labelPitch - L.labelPlateWidth / 2
        }
        // The tail runs from the ledge to where the back reaches the tip plane: the back is the
        // chords of the curve the label follows (`LabelDesign.curveSamples`), moved out by the back
        // gap along their normals, which point away from the base, (t.z, -t.y) for a tangent t
        // from the crest to the bed
        var tailTop = 0.0
        let chords = profile.curve(samples: LabelDesign.curveSamples)
        for (a, b) in zip(chords, chords.dropFirst()) {
            let dy = b.y - a.y, dz = b.z - a.z, n = (dy * dy + dz * dz).squareRoot()
            let oy = L.labelBackGap * dz / n, oz = -L.labelBackGap * dy / n
            let (ya, yb) = (a.y + oy, b.y + oy)
            if (ya - L.labelTipY) * (yb - L.labelTipY) <= 0, ya != yb {
                let t = (L.labelTipY - ya) / (yb - ya)
                tailTop = max(tailTop, a.z + oz + t * dz)
            }
        }
        // Measured: the printed heights of the two forms
        let printedInset = try #require(try await measure(inset.printOrientation(inset.fused())).bounds).size.z
        let printedRaised = try #require(try await measure(raised.printOrientation(raised.fused())).bounds).size.z
        let mouthY = LabelSlotsTests.curveY(atZ: L.labelLedgeZ)
        let angle = 90 - L.labelLean
        return [
            // label-anatomy
            "bump-above-tail-bottom": L.labelBumpAboveLedge, "character-height": LabelText.capHeight,
            "character-width": L.labelWidthCap, "corner-radius": L.labelCornerRadius,
            "label-depth": L.labelTipY - inset.faceBottom.y, "label-height": inset.topZ - L.labelBedMargin,
            "lean": L.labelLean, "plate-height": inset.plateHeight, "plate-width": L.labelPlateWidth,
            "proud-at-bottom": -inset.faceBottom.y, "tail-bottom": L.labelLedgeZ - L.labelBedMargin,
            "tail-length": tailTop - L.labelLedgeZ, "tail-tip-width": L.labelTipWidth, "tail-tip-y": L.labelTipY,
            // label-layout
            "groove-length": slot.runoutZ - L.labelLedgeZ, "groove-mouth": 2 * slot.grooveHalfWidth(atY: mouthY),
            "ledge": L.labelLedgeZ, "pitch": L.labelPitch, "plate-gap": L.labelPitch - L.labelPlateWidth,
            "plate-width-2": LabelDesign(input: v, text: "", tails: 2).plateWidth,
            "side-margin-2": sideMargin(2), "side-margin-3": sideMargin(3), "side-margin-4": sideMargin(4),
            "slot-span-centers": 2 * L.labelPitch, "strip-width": L.labelStripWidth,
            "width-2": SprueHolderInput.width(forSections: 2), "width-3": SprueHolderInput.width(forSections: 3),
            "width-4": SprueHolderInput.width(forSections: 4),
            // label-plates
            "gap": LabelPlateLayout.gap, "letters-width": bed(.letters).size.x, "letters-height": bed(.letters).size.y,
            "numbers-width": bed(.numbers).size.x, "numbers-height": bed(.numbers).size.y,
            "plate-width-3": LabelDesign(input: v, text: "", tails: 3).plateWidth,
            "text-width-max": LabelDesign(input: v, text: "", tails: 3).textWidthLimit,
            "plate-width-runner": bed(.label, text: "RUNNER").labels[0].plateWidth,
            "plate-maximum": L.labelPlateMaximum, "label-length-max": Double(LabelPlateLayout.maximumLabelLength),
            "font-cap-orbitron": fontCap(.orbitron, .inset), "font-cap-inter": fontCap(.inter, .inset),
            "font-cap-noto-sans": fontCap(.notoSans, .inset), "font-cap-liberation-mono": fontCap(.liberationMono, .inset),
            "font-cap-inter-raised": fontCap(.inter, .raised), "font-cap-noto-sans-raised": fontCap(.notoSans, .raised),
            "font-cap-liberation-mono-raised": fontCap(.liberationMono, .raised),
            // label-print
            "border-width": v.borderWidth, "hull-height": v.hullHeight, "inset-depth": v.insetDepth,
            "raised-height": v.raisedHeight,
            "plate-bottom-angle": angle, "slide-axis-angle": angle, "stop-face-angle": angle, "tip-face-angle": L.labelLean,
            // The plate edges are square to the face, which lies on the bed
            "plate-edge-angle": 90,
            "print-height-inset": printedInset, "print-height-raised": printedRaised,
            "print-length": inset.plateHeight, "print-length-raised": raised.plateHeight,
            "rim-bridge": raised.plateHeight / 2 - raised.borderWidth - LabelText.capHeight / 2,
            // The typical width of a letter line at the cap height: the I is one line wide
            "stroke": LabelText.width("I"),
            // label-section
            "bump-height": L.labelBumpHeight, "crest": layout.crestZ, "detent-z": L.labelLedgeZ + L.labelBumpAboveLedge,
            "dimple-width": slot.dimpleWidth, "dimple-floor": slot.dimpleFloor, "bump-width": L.labelBumpWidth,
            "bump-top": L.labelBumpTop, "flank": L.labelFlankAngle, "floor-depth": slot.floorY,
            "groove-floor-width": slot.floorWidth, "label-bottom": L.labelBedMargin,
            "lane-wall": profile.spineThickness - slot.floorY, "plate-minimum": L.labelPlateMinimum,
            "runout": slot.runoutZ, "skin-start": layout.skinStartZ, "strip-top": slot.stripTop.outer.z,
        ]
    }

    @Test func `every data-value of the label diagrams is the value its dimension names`() async throws {
        let values = try await Self.values()
        var checked = 0
        for (name, text) in try Self.diagrams() {
            for pair in Self.matches(#"data-dimension="([^"]*)" data-value="([^"]*)""#, in: text) {
                let dimension = pair[0], written = pair[1]
                guard let code = values[dimension] else {
                    Issue.record("\(name): the dimension \(dimension) has no value in the table")
                    continue
                }
                let value = try #require(Double(written), "\(name): \(dimension) = \(written)")
                let decimals = written.split(separator: ".").dropFirst().first?.count ?? 0
                let tolerance = 0.5 * pow(10, -Double(decimals)) + 1e-9
                #expect(abs(code - value) <= tolerance, "\(name): \(dimension) is \(written) in the diagram, \(code) in the code")
                checked += 1
            }
        }
        print("LABEL DIAGRAMS checked \(checked) values")
        #expect(checked > 250)
    }

    @Test func `every callout of the label diagrams names its glossary part`() throws {
        var checked = 0
        for (name, text) in try Self.diagrams() {
            for pair in Self.matches(#"data-part="(\d+)">\s*<title>([^<]*)</title>"#, in: text) {
                let part = try #require(HolderPart(rawValue: Int(pair[0])!), "\(name): part \(pair[0])")
                #expect(part.name == pair[1], "\(name): callout \(pair[0]) is titled \(pair[1]), the glossary calls it \(part.name)")
                checked += 1
            }
            #expect(Self.matches(#"data-part=""#, in: text).count == Self.matches(#"data-part="(\d+)">\s*<title>"#, in: text).count, "\(name)")
        }
        #expect(checked > 30)
    }
}
