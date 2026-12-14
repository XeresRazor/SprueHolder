import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The Diamond arrangement of the Circular pads raises the jaw height to the least that fits two
/// rows of pads of the pad diameter (`PadLayout.minimumFaceHeight(forRows:...)`,
/// `SprueHolderInput.minimumJawHeight(...)`), never lowers it, and stops at the jaw height limit.
/// The other styles and the square arrangement keep the requested height.
struct DiamondJawHeightTests {
    static func input(_ style: PadStyle = .circular, _ arrangement: PadArrangement = .diamond,
                      _ change: (inout SprueHolderInput) -> Void = { _ in }) -> SprueHolderInput {
        var v = SprueHolderInput.defaults
        v.padStyle = style
        v.padArrangement = arrangement
        change(&v)
        return v
    }

    /// The pad counts of each row of a jaw, from the bottom.
    static func rows(_ jaw: JawDesign) -> [Int] {
        Dictionary(grouping: jaw.padCircleCenters) { ($0.y * 1e6).rounded() }
            .sorted { $0.key < $1.key }.map(\.value.count)
    }

    static func rowCount(height: Double, diameter: Double, spacing: Double, width: Double = 47.35,
                         arrangement: PadArrangement = .diamond) -> Int {
        Set(PadLayout.circles(faceWidth: width, faceHeight: height, diameter: diameter, spacing: spacing, arrangement: arrangement)
            .map { ($0.y * 1e6).rounded() }).count
    }

    /// The diameters of the page range in 0.5 mm steps, and spacings across the groove width range.
    static let diameters = stride(from: 2.0, through: 12.0, by: 0.5).map { $0 }
    static let spacings = [0.4, 1.0, 1.5, 2.5, 3.0]

    @Test func `two diamond rows need the pitch plus one row step of face`() {
        // The default pads: a pitch of 7.5 mm and rows 7.5 / sqrt(2) apart
        let h = PadLayout.minimumFaceHeight(forRows: 2, diameter: 5, spacing: 2.5, arrangement: .diamond)
        #expect(abs(h - (7.5 + 7.5 / 2.0.squareRoot())) < 1e-12)
        #expect(SVG.num(h) == "12.8")
        #expect(Self.rowCount(height: h, diameter: 5, spacing: 2.5) == 2)
        #expect(Self.rowCount(height: h - 0.1, diameter: 5, spacing: 2.5) == 1)
        // One row needs a pitch, the square grid a pitch per row
        #expect(PadLayout.minimumFaceHeight(forRows: 1, diameter: 5, spacing: 2.5, arrangement: .diamond) == 7.5)
        #expect(PadLayout.minimumFaceHeight(forRows: 2, diameter: 5, spacing: 2.5, arrangement: .square) == 15)
        #expect(Self.rowCount(height: 15, diameter: 5, spacing: 2.5, arrangement: .square) == 2)
        #expect(Self.rowCount(height: 14.9, diameter: 5, spacing: 2.5, arrangement: .square) == 1)
        // Every diameter and spacing: two rows at the height and one row 0.1 mm lower
        for d in Self.diameters {
            for s in Self.spacings {
                let h = PadLayout.minimumFaceHeight(forRows: 2, diameter: d, spacing: s, arrangement: .diamond)
                #expect(Self.rowCount(height: h, diameter: d, spacing: s) == 2, "\(d) \(s)")
                #expect(Self.rowCount(height: h - 0.1, diameter: d, spacing: s) == 1, "\(d) \(s)")
                // Three rows need one more step
                let h3 = PadLayout.minimumFaceHeight(forRows: 3, diameter: d, spacing: s, arrangement: .diamond)
                #expect(abs(h3 - h - (d + s) / 2.0.squareRoot()) < 1e-9)
                #expect(Self.rowCount(height: h3, diameter: d, spacing: s) == 3, "\(d) \(s)")
            }
        }
    }

    @Test func `the least jaw height for two diamond rows is the face height plus the Z clearance, up to the next 0.01 mm`() {
        let d = SprueHolderInput.defaults
        let h = SprueHolderInput.minimumJawHeight(forRows: 2, diameter: 5, spacing: 2.5, zClearance: 0.4)
        #expect(abs(h - 13.21) < 1e-9)
        // The bar of that jaw holds two rows, and 0.1 mm less holds one
        #expect(Self.rowCount(height: h - d.zClearance, diameter: 5, spacing: 2.5) == 2)
        #expect(Self.rowCount(height: h - d.zClearance - 0.1, diameter: 5, spacing: 2.5) == 1)
        // Monotone in the diameter and the spacing
        for s in Self.spacings {
            let heights = Self.diameters.map { SprueHolderInput.minimumJawHeight(forRows: 2, diameter: $0, spacing: s, zClearance: 0.4) }
            #expect(zip(heights, heights.dropFirst()).allSatisfy { $0 < $1 }, "\(s)")
        }
        for diameter in Self.diameters {
            let heights = Self.spacings.map { SprueHolderInput.minimumJawHeight(forRows: 2, diameter: diameter, spacing: $0, zClearance: 0.4) }
            #expect(zip(heights, heights.dropFirst()).allSatisfy { $0 < $1 }, "\(diameter)")
        }
    }

    @Test func `the fitted jaw height keeps a taller request and stops at 32 mm`() {
        // Raised to the least height, a taller request kept
        #expect(abs(SprueHolderInput.diamondJawHeight(12, diameter: 5, spacing: 2.5, zClearance: 0.4) - 13.21) < 1e-9)
        #expect(SprueHolderInput.diamondJawHeight(20, diameter: 5, spacing: 2.5, zClearance: 0.4) == 20)
        #expect(SprueHolderInput.diamondJawHeight(13.21, diameter: 5, spacing: 2.5, zClearance: 0.4) == 13.21)
        // Pads too large for two rows even at 32 mm get 32 mm
        #expect(SprueHolderInput.minimumJawHeight(forRows: 2, diameter: 20, spacing: 3, zClearance: 0.4) > 32)
        #expect(SprueHolderInput.diamondJawHeight(12, diameter: 20, spacing: 3, zClearance: 0.4) == 32)
        #expect(SprueHolderInput.diamondJawHeight(32, diameter: 20, spacing: 3, zClearance: 0.4) == 32)
        // The largest pads of the page fit two rows below the limit
        let largest = SprueHolderInput.minimumJawHeight(forRows: 2, diameter: SprueHolderLimits.padDiameter.upperBound,
                                                        spacing: SprueHolderLimits.grooveWidth.upperBound,
                                                        zClearance: SprueHolderLimits.zClearance.upperBound)
        #expect(largest <= SprueHolderLimits.jawHeight.upperBound, "\(largest)")
    }

    @Test func `the diamond at the defaults raises the jaw to 13.21 mm with two rows of 4 pads`() {
        let v = Self.input().validated()
        #expect(abs(v.jawHeight - 13.21) < 1e-9)
        let jaw = JawDesign(v)
        #expect(SVG.num(jaw.barZ.length) == "12.81")
        #expect(Self.rows(jaw) == [4, 4])
        // The rows are offset by half the in-row pitch and a row step apart
        let p = v.padDiameter + v.grooveWidth
        let bottom = jaw.padCircleCenters.filter { abs($0.y - jaw.padCircleCenters[0].y) < 1e-6 }.map(\.x).sorted()
        let top = jaw.padCircleCenters.filter { abs($0.y - jaw.padCircleCenters[0].y) > 1e-6 }
        #expect(abs(top[0].y - jaw.padCircleCenters[0].y - p / 2.0.squareRoot()) < 1e-9)
        #expect(abs(bottom[1] - bottom[0] - p * 2.0.squareRoot()) < 1e-9)
        #expect(abs(top.map(\.x).sorted()[0] - bottom[0] - p / 2.0.squareRoot()) < 1e-9)
        // The other fields are the defaults
        var same = v
        same.jawHeight = SprueHolderInput.defaults.jawHeight
        #expect(String(reflecting: same) == String(reflecting: Self.input()))
        // A lower request is raised too, a taller one kept
        #expect(abs(Self.input { $0.jawHeight = 8 }.validated().jawHeight - 13.21) < 1e-9)
        #expect(Self.input { $0.jawHeight = 20 }.validated().jawHeight == 20)
        #expect(Self.input { $0.jawHeight = 13.5 }.validated().jawHeight == 13.5)
    }

    @Test(arguments: [PadStyle.square, .rounded, .circular])
    func `the other styles and the square arrangement keep the requested jaw height`(_ style: PadStyle) {
        for height in [8.0, 12, 20, 32] {
            // Square and Rounded ignore the arrangement; Circular with the square grid keeps it too
            for arrangement in style == .circular ? [PadArrangement.square] : PadArrangement.allCases {
                #expect(Self.input(style, arrangement) { $0.jawHeight = height }.validated().jawHeight == height, "\(style) \(arrangement) \(height)")
            }
        }
        // The default Circular square grid stays one row of 6
        if style == .circular {
            #expect(Self.rows(JawDesign(Self.input(.circular, .square))) == [6])
        }
    }

    @Test func `the rule holds over the diameters, spacings and jaw heights, and validation is idempotent`() {
        for s in Self.spacings {
            for height in [8.0, 12, 20, 32] {
                var previous = 0.0
                for d in Self.diameters {
                    let v = Self.input { $0.padDiameter = d; $0.grooveWidth = s; $0.jawHeight = height }.validated()
                    let name = "d \(d) s \(s) height \(height)"
                    // Never lowered, never above the limit, at least the least height of the final diameter
                    #expect(v.jawHeight >= height - 1e-12 && v.jawHeight <= 32, "\(name)")
                    let least = SprueHolderInput.minimumJawHeight(forRows: 2, diameter: v.padDiameter, spacing: v.grooveWidth, zClearance: v.zClearance)
                    #expect(abs(v.jawHeight - min(max(height, least), 32)) < 1e-9, "\(name)")
                    // Two rows of pads on the face
                    #expect(Self.rows(JawDesign(v)).count >= 2, "\(name)")
                    // Monotone in the requested diameter
                    #expect(v.jawHeight >= previous - 1e-12, "\(name)")
                    previous = v.jawHeight
                    #expect(String(reflecting: v.validated()) == String(reflecting: v), "\(name)")
                    // The pad stop and the feasibility rules still hold on the taller jaw
                    let layout = SprueHolderLayout(v)
                    #expect(min(layout.crestZ, layout.jawTopZ) - layout.jawBottomZ >= 3, "\(name)")
                    #expect(layout.isFeasible, "\(name): \(layout.failedChecks)")
                }
            }
        }
    }

    @Test func `the horizontal groove cap uses the raised bar`() {
        // A jaw of 8 mm takes no horizontal groove of the default width, the raised 13.21 mm jaw one
        var v = Self.input { $0.jawHeight = 8; $0.horizontalGrooves = 20 }.validated()
        #expect(abs(v.jawHeight - 13.21) < 1e-9)
        #expect(v.horizontalGrooves == Int((13.21 - 0.4) / 5) - 1 && v.horizontalGrooves == 1)
        // Back to Square with this input: the counts are ready for the taller bar
        v.padStyle = .square
        #expect(JawDesign(v).horizontalGrooveZ.count == 1)
    }

    @Test func `the description shows the raised jaw`() {
        let design = SprueHolderDesign(Self.input())
        #expect(design.layout.jawTopZ == 8 + 13.21)
        #expect(design.description.contains("jaws up to 21.21 mm"))
        #expect(SprueHolderDesign(Self.input(.circular, .square)).description.contains("jaws up to 20 mm"))
    }
}
