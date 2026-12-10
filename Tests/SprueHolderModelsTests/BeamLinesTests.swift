import Foundation
import Testing
@testable import SprueHolderModels

/// The page sets the spring wall as a number of printed lines; the thickness is derived.
struct BeamLinesTests {
    @Test func `the thickness is the line count times the effective line width`() {
        let expected: [(NozzleSize, Double)] = [(.mm02, 0.21), (.mm04, 0.42), (.mm06, 0.63), (.mm08, 0.84)]
        for (nozzle, perLine) in expected {
            var i = SprueHolderInput.defaults
            i.nozzle = nozzle
            for lines in [1, 2, 3, 5] {
                #expect(abs(i.beamThickness(forLines: lines) - Double(lines) * perLine) < 1e-9, "\(nozzle) \(lines)")
            }
        }
        // A line width override wins over the nozzle
        var o = SprueHolderInput.defaults
        o.lineWidth = 0.45
        #expect(abs(o.beamThickness(forLines: 3) - 1.35) < 1e-9)
        // Control: the override changes the result
        #expect(abs(o.beamThickness(forLines: 3) - SprueHolderInput.defaults.beamThickness(forLines: 3)) > 0.05)
    }

    @Test func `the default thickness is the default line count of default lines`() {
        let d = SprueHolderInput.defaults
        #expect(d.beamLines == 2)
        #expect(d.beamThickness == d.beamThickness(forLines: d.beamLines))
        #expect(d.beamThickness == 0.84)
        #expect(d.validated().beamThickness == 0.84 && d.validated().beamLines == 2)
        // Control: another line count is another thickness
        #expect(d.beamThickness != d.beamThickness(forLines: 3))
    }

    @Test func `the line count is limited to 1 to 8 and the thickness to 3 mm`() {
        #expect(SprueHolderLimits.beamLines == 1...8)
        var i = SprueHolderInput.defaults
        i.beamLines = 0
        #expect(i.validated().beamLines == 1)
        i.beamLines = 99
        #expect(i.validated().beamLines == 8)
        i.beamLines = 5
        #expect(i.validated().beamLines == 5)
        // 8 lines of a 0.84 mm line are 6.72 mm; the thickness is lowered to 3 mm
        var wide = SprueHolderInput.defaults
        wide.nozzle = .mm08
        wide.beamLines = 8
        wide.beamThickness = wide.beamThickness(forLines: 8)
        #expect(abs(wide.beamThickness - 6.72) < 1e-9)
        #expect(wide.validated().beamThickness <= 3.0 + 1e-9)
        // Control: a thickness inside the range is kept
        var ok = SprueHolderInput.defaults
        ok.beamThickness = ok.beamThickness(forLines: 4)
        #expect(abs(ok.validated().beamThickness - 1.68) < 1e-9)
    }

    @Test func `the description reports the spring wall and follows the input`() {
        let d = SprueHolderDesign(.defaults).description
        #expect(d.contains("Spring wall: 2 lines x 0.42 mm = 0.84 mm"))
        var i = SprueHolderInput.defaults
        i.nozzle = .mm06
        i.beamLines = 3
        i.beamThickness = i.beamThickness(forLines: 3)
        let changed = SprueHolderDesign(i).description
        #expect(changed.contains("Spring wall: 3 lines x 0.63 mm = 1.89 mm"))
        // Control: the two descriptions differ, and the old text is not in the new one
        #expect(d != changed)
        #expect(!changed.contains("2 lines x 0.42"))
    }

    /// True when the source assigns the beam thickness from the lines after the nozzle and the line width.
    static func setsBeamAfterPrinter(_ source: String) -> Bool {
        func offset(_ needle: String) -> Int? { source.range(of: needle).map { source.distance(from: source.startIndex, to: $0.lowerBound) } }
        guard let nozzle = offset("input.nozzle = "), let line = offset("input.lineWidth = "),
              let beam = offset("input.beamThickness = input.beamThickness(forLines: beamLines)") else { return false }
        return nozzle < beam && line < beam
    }

    @Test func `the page sets the thickness after the nozzle and the line width`() throws {
        let source = try PageSectionTests.mainSource()
        #expect(Self.setsBeamAfterPrinter(source))
        #expect(source.contains("input.beamLines = beamLines"))
        // Controls: the beam first, a missing line width and the old direct assignment are rejected
        let call = "input.beamThickness = input.beamThickness(forLines: beamLines)\n"
        #expect(Self.setsBeamAfterPrinter("input.nozzle = n\ninput.lineWidth = w\n" + call))
        #expect(!Self.setsBeamAfterPrinter(call + "input.nozzle = n\ninput.lineWidth = w\n"))
        #expect(!Self.setsBeamAfterPrinter("input.nozzle = n\n" + call))
        #expect(!Self.setsBeamAfterPrinter("input.nozzle = n\ninput.lineWidth = w\ninput.beamThickness = beamThickness\n"))
    }
}
