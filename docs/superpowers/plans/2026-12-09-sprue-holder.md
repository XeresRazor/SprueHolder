# Sprue Holder Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the placeholder block with the real sprue holder: a single PETG base with two interleaved E halves joined by wavy springs, two identical PLA and TPU jaw inserts, and a web customizer page for both.

**Architecture:** A pure-number layer (`SprueHolderLayout`) computes every coordinate from `SprueHolderInput`. Three geometry types (`SpringDesign`, `BaseDesign`, `JawInsertDesign`) turn those numbers into Cadova geometry, and `SprueHolderDesign` assembles them. The `sprue-holder` executable declares the page parameters and the models. Tests check the numbers first, then the built geometry.

**Tech Stack:** Swift 6.3, Cadova 1.3 (`from: "1.3.0"`), Swift Testing, GitHub Pages via Cadova's `BuildCustomizer` action.

**Spec:** `docs/superpowers/specs/2026-12-09-sprue-holder-design.md`

## Global Constraints

- Swift tools version 6.3, `platforms: [.macOS(.v15)]`, Cadova `from: "1.3.0"`, and `.interoperabilityMode(.Cxx)` on every target that imports Cadova.
- Product names: library `SprueHolderModels`, executable `sprue-holder`.
- Colors are written `Color(hex: "#RRGGBB")`.
- Documentation (README, specs, plans, code comments) uses no em dashes and no references to earlier drafts.
- **Do not run `git commit`.** Each task ends by staging its files with `git add` and stopping, so the user can inspect the diff. Only the user commits. The repo is not an Apple repo: its local config is already XeresRazor with signing off.
- All commands run from the repo root, `/Users/shinohara/Downloads/3D Printing/Cadova/My Model Projects/SprueHolder`.
- Test names use Swift Testing backtick function names. Run one with `swift test --filter SprueHolderModelsTests.<StructName>`.
- The Cadova calls in this plan (`Box(x:y:z:)`, `Polygon([Vector2D])`, `.extruded(height:)`, `.rotated(x:y:z:)`, `.translated(x:y:z:)`, `.subtracting { }`, `.inPart(name:color:)`, `ModelFileGenerator.evaluate`, `GeometryEvaluator.measurements(of:)`, `.bounds(of:)`, `.components(of:)`) were checked against the Cadova 1.3 sources in `.build/checkouts/Cadova`. If a call fails to compile, read the signature there and adapt it without changing the numbers.
- A geometry coordinate system, used by every task: X across the base, Y along the squeeze axis, Z up, bed at z = 0. Half A has its spine at y = 0 and its arms pointing up in Y. Half B has its spine at y = depth and its arms pointing down.

## Execution Order

Tasks 1 to 5 build the library, in order. Task 9 (the test pieces) needs only Tasks 1 to 5, so run it next, before Task 6. Task 10 adds the test pieces to the holder page that Task 7 creates, so it runs after Task 7. The last tasks are 8 and 10. To print test pieces early, Task 9 can be checked with `swift test` and a temporary one-line `main.swift` that writes `TestPieceDesign(.defaults).coloredPlate()` as a model; Task 10 replaces that.

## File Structure

| File | Responsibility |
|---|---|
| `Sources/SprueHolderModels/SprueHolderLimits.swift` | Every range |
| `Sources/SprueHolderModels/SprueHolderInput.swift` | Every parameter, `defaults`, `validated()` |
| `Sources/SprueHolderModels/SprueHolderLayout.swift` | `Interval`, `Half`, and all coordinates as plain numbers |
| `Sources/SprueHolderModels/SpringDesign.swift` | One wavy spring beam |
| `Sources/SprueHolderModels/BaseDesign.swift` | The base: halves, springs, heads, pad, wings |
| `Sources/SprueHolderModels/JawInsertDesign.swift` | The insert: backbone, face with grooves, plug |
| `Sources/SprueHolderModels/SprueHolderDesign.swift` | Entry point: base, insert, installed inserts, assembly |
| `Sources/sprue-holder/main.swift` | The page: parameters, metadata, models |
| `Sources/SprueHolderModels/TestPieceDesign.swift` | Small quick-print pieces that test one mechanism each, and the plate that lays them out and colors them |
| `Tests/SprueHolderModelsTests/*.swift` | One test file per source file, plus fit and build-time tests |

---

### Task 1: Parameters, limits and validation

**Files:**
- Replace: `Sources/SprueHolderModels/SprueHolderLimits.swift`
- Replace: `Sources/SprueHolderModels/SprueHolderInput.swift`
- Replace: `Tests/SprueHolderModelsTests/SprueHolderInputTests.swift`
- Delete: `Sources/SprueHolderModels/SprueHolderDesign.swift` (rewritten in Task 6; until then the executable does not build, so this task and Tasks 2 to 6 only build the library and run the tests)
- Modify: `Sources/sprue-holder/main.swift` (replace its body with `print("placeholder")` until Task 7 so the package keeps building)

**Interfaces:**
- Produces: `SprueHolderLimits` static ranges; `SprueHolderInput` with all fields below; `SprueHolderInput.defaults`; `SprueHolderInput.validated() -> SprueHolderInput`. `validated()` calls `SprueHolderLayout` (Task 2), so its dependent steps are added in Task 2. In this task `validated()` does the range and local dependency steps only.

- [ ] **Step 1: Write the failing tests**

Replace `Tests/SprueHolderModelsTests/SprueHolderInputTests.swift`:

```swift
import Testing
@testable import SprueHolderModels

struct SprueHolderInputTests {
    @Test func `defaults are inside the limits`() {
        let d = SprueHolderInput.defaults
        #expect(SprueHolderLimits.width.contains(d.width))
        #expect(SprueHolderLimits.depth.contains(d.depth))
        #expect(SprueHolderLimits.height.contains(d.height))
        #expect(SprueHolderLimits.armsPerHalf.contains(d.armsPerHalf))
        #expect(SprueHolderLimits.stroke.contains(d.stroke))
        #expect(SprueHolderLimits.springLength.contains(d.springLength))
        #expect(SprueHolderLimits.preload.contains(d.preload))
        #expect(SprueHolderLimits.insertThickness.contains(d.insertThickness))
        #expect(SprueHolderLimits.hookDepth.contains(d.hookDepth))
    }

    @Test func `the defaults are already valid`() {
        let d = SprueHolderInput.defaults
        let v = d.validated()
        #expect(v.width == d.width)
        #expect(v.depth == d.depth)
        #expect(v.stroke == d.stroke)
        #expect(v.springLength == d.springLength)
        #expect(v.insertThickness == d.insertThickness)
        #expect(v.reliefClearance == d.reliefClearance)
        #expect(v.hookDepth == d.hookDepth)
        #expect(v.grooveDepth == d.grooveDepth)
    }

    @Test func `validated clamps out of range values`() {
        var input = SprueHolderInput.defaults
        input.width = 10_000
        input.height = -5
        input.armsPerHalf = 99
        let v = input.validated()
        #expect(v.width == SprueHolderLimits.width.upperBound)
        #expect(v.height == SprueHolderLimits.height.lowerBound)
        #expect(v.armsPerHalf == SprueHolderLimits.armsPerHalf.upperBound)
    }

    @Test func `the relief clearance stays larger than the guide clearance`() {
        var input = SprueHolderInput.defaults
        input.guideClearance = 0.5
        input.reliefClearance = 0.4
        let v = input.validated()
        #expect(v.reliefClearance >= v.guideClearance + 0.2 - 1e-12)
    }

    @Test func `the groove depth stays inside the face layer`() {
        var input = SprueHolderInput.defaults
        input.faceLayer = 0.8
        input.grooveDepth = 1.5
        let v = input.validated()
        #expect(v.grooveDepth <= v.faceLayer - 0.4 + 1e-12)
    }

    @Test func `stroke plus preload stays under 60 percent of the spring length`() {
        var input = SprueHolderInput.defaults
        input.springLength = 8
        input.stroke = 15
        input.preload = 4
        let v = input.validated()
        #expect(v.stroke + v.preload <= 0.6 * v.springLength + 1e-9)
    }

    @Test func `the hooks are deeper than the plug clearance and the prongs can close`() {
        var input = SprueHolderInput.defaults
        input.plugClearance = 0.5
        input.hookDepth = 0.3
        input.prongGap = 0.8
        let v = input.validated()
        #expect(v.hookDepth >= v.plugClearance + 0.2 - 1e-12)
        #expect(v.prongGap >= 2 * v.hookDepth - 1e-12)
    }

    @Test func `the grooves fit on the face`() {
        var input = SprueHolderInput.defaults
        input.faceWidth = 10
        input.grooveWidth = 3
        input.verticalGrooves = 20
        let v = input.validated()
        #expect(Double(v.verticalGrooves) * 2 * v.grooveWidth <= v.faceWidth + 1e-9)
    }
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `swift test --filter SprueHolderModelsTests.SprueHolderInputTests 2>&1 | tail -20`
Expected: a compile error such as "value of type 'SprueHolderInput' has no member 'armsPerHalf'".

- [ ] **Step 3: Write the limits**

Replace `Sources/SprueHolderModels/SprueHolderLimits.swift`:

```swift
/// The ranges the sprue holder accepts. The customizer offers the same ranges, so a visitor cannot
/// leave them. `SprueHolderInput.validated()` also keeps dependent values consistent.
public struct SprueHolderLimits: Sendable {
    // Base
    public static let width = 40.0...160.0
    public static let depth = 30.0...120.0
    public static let height = 4.0...15.0
    public static let armsPerHalf = 2...5
    public static let spineThickness = 3.0...15.0
    public static let guideClearance = 0.1...0.5
    public static let reliefClearance = 0.4...2.0
    public static let thumbrestHeight = 3.0...15.0
    public static let thumbrestOverhang = 3.0...20.0
    public static let thumbrestWidth = 10.0...60.0
    public static let zClearance = 0.15...0.6

    // Springs
    public static let beamThickness = 0.6...3.0
    public static let springLength = 8.0...40.0
    public static let waves = 1...5
    public static let waveAmplitude = 0.5...5.0
    public static let stroke = 2.0...15.0

    // Jaws
    public static let insertThickness = 3.0...15.0
    public static let preload = 0.5...4.0
    public static let faceWidth = 10.0...60.0
    public static let jawHeight = 5.0...30.0
    public static let pocketDepth = 4.0...20.0
    public static let headWall = 1.5...6.0
    public static let faceLayer = 0.8...4.0
    public static let grooves = 0...20
    public static let grooveWidth = 0.4...3.0
    public static let grooveDepth = 0.2...1.5

    // Retention
    public static let neckThickness = 0.6...3.0
    public static let hookDepth = 0.3...1.2
    public static let prongThickness = 0.8...2.5
    public static let prongGap = 0.8...3.0
    public static let ledgeThickness = 1.0...4.0
    public static let hookLength = 1.0...4.0
    public static let plugClearance = 0.1...0.5
    public static let pocketClearance = 0.05...0.4
}

func clamp<T: Comparable>(_ value: T, _ range: ClosedRange<T>) -> T {
    min(max(value, range.lowerBound), range.upperBound)
}
```

- [ ] **Step 4: Write the input**

Replace `Sources/SprueHolderModels/SprueHolderInput.swift`:

```swift
import Cadova

/// Everything the customizer page sets. Every default lives in `defaults`, so the native build and
/// the page agree.
public struct SprueHolderInput: Sendable {
    // Base
    public var width = 70.0
    public var depth = 50.0
    public var height = 8.0
    public var armsPerHalf = 3
    public var spineThickness = 6.0
    public var guideClearance = 0.25
    public var reliefClearance = 0.8
    public var thumbrestHeight = 6.0
    public var thumbrestOverhang = 8.0
    public var thumbrestWidth = 20.0
    public var zClearance = 0.3

    // Springs
    public var beamThickness = 1.2
    public var springLength = 14.0
    public var waves = 2
    public var waveAmplitude = 2.0
    public var stroke = 6.0

    // Jaws
    public var insertThickness = 6.0
    public var preload = 1.5
    public var faceWidth = 24.0
    public var jawHeight = 15.0
    public var pocketDepth = 8.0
    public var headWall = 3.0
    public var faceLayer = 1.6
    public var verticalGrooves = 5
    public var horizontalGrooves = 4
    public var grooveWidth = 1.0
    public var grooveDepth = 0.6

    // Retention
    public var neckThickness = 1.2
    public var hookDepth = 0.6
    public var prongThickness = 1.2
    public var prongGap = 1.5
    public var ledgeThickness = 2.0
    public var hookLength = 2.0
    public var plugClearance = 0.2
    public var pocketClearance = 0.15

    // Colors
    public var baseColor = Color(hex: "#3A7CA5")
    public var backboneColor = Color(hex: "#E8E8E8")
    public var faceColor = Color(hex: "#D1495B")

    public init() {}

    public static let defaults = SprueHolderInput()

    /// This input with every value moved into its range, and dependent values made consistent.
    public func validated() -> SprueHolderInput {
        var v = self
        let L = SprueHolderLimits.self

        v.width = clamp(v.width, L.width)
        v.depth = clamp(v.depth, L.depth)
        v.height = clamp(v.height, L.height)
        v.armsPerHalf = clamp(v.armsPerHalf, L.armsPerHalf)
        v.spineThickness = clamp(v.spineThickness, L.spineThickness)
        v.guideClearance = clamp(v.guideClearance, L.guideClearance)
        v.reliefClearance = clamp(v.reliefClearance, L.reliefClearance)
        v.thumbrestHeight = clamp(v.thumbrestHeight, L.thumbrestHeight)
        v.thumbrestOverhang = clamp(v.thumbrestOverhang, L.thumbrestOverhang)
        v.thumbrestWidth = clamp(v.thumbrestWidth, L.thumbrestWidth)
        v.zClearance = clamp(v.zClearance, L.zClearance)

        v.beamThickness = clamp(v.beamThickness, L.beamThickness)
        v.springLength = clamp(v.springLength, L.springLength)
        v.waves = clamp(v.waves, L.waves)
        v.waveAmplitude = clamp(v.waveAmplitude, L.waveAmplitude)
        v.stroke = clamp(v.stroke, L.stroke)

        v.insertThickness = clamp(v.insertThickness, L.insertThickness)
        v.preload = clamp(v.preload, L.preload)
        v.faceWidth = clamp(v.faceWidth, L.faceWidth)
        v.jawHeight = clamp(v.jawHeight, L.jawHeight)
        v.pocketDepth = clamp(v.pocketDepth, L.pocketDepth)
        v.headWall = clamp(v.headWall, L.headWall)
        v.faceLayer = clamp(v.faceLayer, L.faceLayer)
        v.verticalGrooves = clamp(v.verticalGrooves, L.grooves)
        v.horizontalGrooves = clamp(v.horizontalGrooves, L.grooves)
        v.grooveWidth = clamp(v.grooveWidth, L.grooveWidth)
        v.grooveDepth = clamp(v.grooveDepth, L.grooveDepth)

        v.neckThickness = clamp(v.neckThickness, L.neckThickness)
        v.hookDepth = clamp(v.hookDepth, L.hookDepth)
        v.prongThickness = clamp(v.prongThickness, L.prongThickness)
        v.prongGap = clamp(v.prongGap, L.prongGap)
        v.ledgeThickness = clamp(v.ledgeThickness, L.ledgeThickness)
        v.hookLength = clamp(v.hookLength, L.hookLength)
        v.plugClearance = clamp(v.plugClearance, L.plugClearance)
        v.pocketClearance = clamp(v.pocketClearance, L.pocketClearance)

        // The relief gap is always wider than the guide gap
        v.reliefClearance = max(v.reliefClearance, v.guideClearance + 0.2)

        // The plug sits in the back part of the pocket, clear of the head's front edge: the plug's
        // front edge is (1 - plugFraction) / 2 of the insert thickness behind the face
        let plugFront = (1 - SprueHolderLayout.plugFraction) / 2
        v.insertThickness = clamp(
            max(v.insertThickness, (SprueHolderLayout.headGap + v.preload / 2 + v.plugClearance) / plugFront),
            L.insertThickness
        )

        // The backbone keeps at least 1.5 mm, and the grooves stay inside the face layer
        v.faceLayer = min(v.faceLayer, v.insertThickness - 1.5)
        v.grooveDepth = min(v.grooveDepth, v.faceLayer - 0.4)

        // The hooks catch under the ledge and the prongs have room to close
        v.hookDepth = max(v.hookDepth, v.plugClearance + 0.2)
        v.prongGap = max(v.prongGap, 2 * v.hookDepth)

        // The springs travel further than the stroke plus the preload
        v.springLength = clamp(max(v.springLength, (v.stroke + v.preload) / 0.6), L.springLength)

        // The grooves leave at least one groove width between them
        v.verticalGrooves = min(v.verticalGrooves, Int(v.faceWidth / (2 * v.grooveWidth)))
        v.horizontalGrooves = min(v.horizontalGrooves, Int((v.pocketDepth + v.jawHeight) / (2 * v.grooveWidth)))

        return v
    }
}
```

With the defaults the insert thickness rule gives `(0.5 + 0.75 + 0.2) / 0.25 = 5.8`, below the default 6, so the default is unchanged.

- [ ] **Step 5: Add temporary constants and a stub layout so the library compiles**

`SprueHolderInput` refers to `SprueHolderLayout.headGap` and `.plugFraction`. Create a minimal `Sources/SprueHolderModels/SprueHolderLayout.swift` now (Task 2 fills it in):

```swift
public struct SprueHolderLayout: Sendable {
    /// Gap between the front edge of a jaw head and the middle of the clamping gap.
    public static let headGap = 0.5
    /// The plug's length along Y as a fraction of the insert thickness.
    public static let plugFraction = 0.5
}
```

Delete `Sources/SprueHolderModels/SprueHolderDesign.swift` and replace `Sources/sprue-holder/main.swift` with:

```swift
print("sprue-holder: page not built yet")
```

- [ ] **Step 6: Run the tests to verify they pass**

Run: `swift test --filter SprueHolderModelsTests.SprueHolderInputTests 2>&1 | tail -20`
Expected: all 8 tests pass.

- [ ] **Step 7: Stage**

```bash
git add Sources Tests
git status --short
```

Stop here. Do not commit.

---

### Task 2: The layout

**Files:**
- Replace: `Sources/SprueHolderModels/SprueHolderLayout.swift`
- Modify: `Sources/SprueHolderModels/SprueHolderInput.swift` (add the layout-dependent steps to `validated()`)
- Create: `Tests/SprueHolderModelsTests/SprueHolderLayoutTests.swift`

**Interfaces:**
- Consumes: `SprueHolderInput` and its fields (Task 1).
- Produces (all `public`):
  - `struct Interval { lower, upper, length, center; init(_:_:); init(center:length:); intersection(_:) -> Interval?; expanded(by:) }`
  - `enum Half { case a, b }`
  - `SprueHolderLayout(_ input: SprueHolderInput)` with:
    - `static let headGap = 0.5`, `wingMargin = 0.5`, `minimumWing = 3.0`, `plugFraction = 0.5`
    - `slotCount: Int`, `gaps: [Double]`, `armWidth: Double`, `slots: [Interval]`, `slotIndices(of: Half) -> [Int]`, `armLength: Double`
    - `spineY(of:) -> Interval`, `armY(of:) -> Interval`, `springY(of:) -> Interval`
    - `centerX: Double`, `centerY: Double`, `backY(of:) -> Double`, `faceY(of:) -> Double`
    - `pocketX: Interval`, `headX: Interval`, `pocketY(of:) -> Interval`, `headY(of:) -> Interval`, `plugCenterY(of:) -> Double`, `plugLength: Double`
    - `postSlot(of:) -> Int`
    - `hookRoom`, `headBottomZ`, `ledgeTopZ`, `headTopZ`, `insertTopZ`, `raisedBottomZ`, `raisedTopZ`: all `Double`
    - `padX: Interval`, `padFront: Double`, `padY(of:) -> Interval`
    - `wingX(of:) -> Interval?`, `wingY(of:) -> Interval`
    - `isFeasible: Bool`

- [ ] **Step 1: Write the failing tests**

Create `Tests/SprueHolderModelsTests/SprueHolderLayoutTests.swift`:

```swift
import Testing
@testable import SprueHolderModels

struct SprueHolderLayoutTests {
    let input = SprueHolderInput.defaults
    var layout: SprueHolderLayout { SprueHolderLayout(input) }

    @Test func `the default layout is feasible`() {
        #expect(layout.isFeasible)
    }

    @Test func `the gaps pair up as guide guide, relief relief`() {
        let l = layout
        #expect(l.gaps == [input.guideClearance, input.guideClearance,
                           input.reliefClearance, input.reliefClearance, input.guideClearance])
    }

    @Test func `the first B arm is held between two A arms by the guide clearance`() {
        let l = layout
        #expect(l.gaps[0] == input.guideClearance)
        #expect(l.gaps[1] == input.guideClearance)
    }

    @Test func `the arms and gaps fill the width`() {
        let l = layout
        #expect(abs(l.armWidth * Double(l.slotCount) + l.gaps.reduce(0, +) - input.width) < 1e-9)
        #expect(abs(l.slots.last!.upper - input.width) < 1e-9)
        #expect(abs(l.slots.first!.lower) < 1e-12)
    }

    @Test func `slots are separated by exactly their gaps`() {
        let l = layout
        for k in 0..<(l.slotCount - 1) {
            #expect(abs((l.slots[k + 1].lower - l.slots[k].upper) - l.gaps[k]) < 1e-9)
        }
    }

    @Test func `the halves take alternate slots`() {
        let l = layout
        #expect(l.slotIndices(of: .a) == [0, 2, 4])
        #expect(l.slotIndices(of: .b) == [1, 3, 5])
    }

    @Test func `a spring fills the gap between an arm tip and the opposite spine`() {
        let l = layout
        #expect(abs(l.springY(of: .a).length - input.springLength) < 1e-9)
        #expect(abs(l.springY(of: .b).length - input.springLength) < 1e-9)
        #expect(abs(l.springY(of: .a).lower - l.armY(of: .a).upper) < 1e-9)
        #expect(abs(l.springY(of: .a).upper - l.spineY(of: .b).lower) < 1e-9)
        #expect(abs(l.springY(of: .b).upper - l.armY(of: .b).lower) < 1e-9)
        #expect(abs(l.springY(of: .b).lower - l.spineY(of: .a).upper) < 1e-9)
    }

    @Test func `the printed pockets are closer than two inserts by the preload`() {
        let l = layout
        let backToBack = l.backY(of: .a) - l.backY(of: .b)
        #expect(abs(backToBack - (2 * input.insertThickness - input.preload)) < 1e-9)
    }

    @Test func `the inserts overlap by the preload at the printed position`() {
        let l = layout
        let overlap = l.faceY(of: .b) - l.faceY(of: .a)
        #expect(abs(overlap - (input.preload)) < 1e-9 || abs(-overlap - input.preload) < 1e-9)
    }

    @Test func `the two heads never touch`() {
        let l = layout
        #expect(l.headY(of: .b).upper < l.headY(of: .a).lower)
        #expect(abs((l.headY(of: .a).lower - l.headY(of: .b).upper) - 2 * SprueHolderLayout.headGap) < 1e-9)
    }

    @Test func `each head overlaps its own arm so it has a post`() {
        let l = layout
        for half in [Half.a, Half.b] {
            let slot = l.slots[l.postSlot(of: half)]
            #expect(slot.intersection(l.headX) != nil)
            let overlap = l.armY(of: half).intersection(l.headY(of: half))
            #expect((overlap?.length ?? 0) >= 2)
        }
    }

    @Test func `the posts stand on opposite halves`() {
        let l = layout
        #expect(l.postSlot(of: .a) % 2 == 0)
        #expect(l.postSlot(of: .b) % 2 == 1)
    }

    @Test func `the plug slot stays behind the head's front edge`() {
        let l = layout
        let front = l.plugCenterY(of: .a) - l.plugLength / 2 - input.plugClearance
        #expect(front >= l.pocketY(of: .a).lower - 1e-9)
        let frontB = l.plugCenterY(of: .b) + l.plugLength / 2 + input.plugClearance
        #expect(frontB <= l.pocketY(of: .b).upper + 1e-9)
    }

    @Test func `heights stack in order`() {
        let l = layout
        #expect(l.headBottomZ > input.height)
        #expect(l.ledgeTopZ > l.headBottomZ)
        #expect(l.headTopZ > l.ledgeTopZ)
        #expect(l.insertTopZ > l.headTopZ)
        #expect(abs(l.raisedBottomZ - (input.height + input.zClearance)) < 1e-12)
        #expect(l.headBottomZ - input.height > input.hookLength)
    }

    @Test func `the pad stops short of the opposite jaw head by stroke plus preload`() {
        let l = layout
        let headBackOuterB = l.headY(of: .b).lower
        #expect(abs((headBackOuterB - l.padFront) - (input.stroke + input.preload)) < 1e-9)
        #expect(l.padFront > input.spineThickness)
        // The B pad mirrors it
        #expect(abs(l.padY(of: .b).lower - (input.depth - l.padFront)) < 1e-9)
        let headBackOuterA = l.headY(of: .a).upper
        #expect(abs((l.padY(of: .b).lower - headBackOuterA) - (input.stroke + input.preload)) < 1e-9)
    }

    @Test func `each wing sits clear of the heads and over an arm of the other half`() {
        let l = layout
        for half in [Half.a, Half.b] {
            let wing = try! #require(l.wingX(of: half))
            #expect(wing.length >= SprueHolderLayout.minimumWing)
            #expect(wing.intersection(l.headX.expanded(by: SprueHolderLayout.wingMargin - 1e-9)) == nil)
            let otherSlots = l.slotIndices(of: half == .a ? .b : .a).map { l.slots[$0] }
            #expect(otherSlots.contains { $0.intersection(wing) != nil })
        }
    }

    @Test func `a wing overlaps the opposite arm tips by the overhang`() {
        let l = layout
        let wingA = l.wingY(of: .a)
        let tipB = l.armY(of: .b).lower
        #expect(abs((wingA.upper - tipB) - input.thumbrestOverhang) < 1e-9)
        let wingB = l.wingY(of: .b)
        let tipA = l.armY(of: .a).upper
        #expect(abs((tipA - wingB.lower) - input.thumbrestOverhang) < 1e-9)
    }

    @Test(arguments: 2...5)
    func `every arm count has wings after validation`(_ arms: Int) {
        var i = SprueHolderInput.defaults
        i.armsPerHalf = arms
        let l = SprueHolderLayout(i.validated())
        #expect(l.isFeasible)
        #expect(l.wingX(of: .a) != nil && l.wingX(of: .b) != nil)
    }

    @Test func `validated raises the depth when the stroke is long`() {
        var i = SprueHolderInput.defaults
        i.depth = 30
        i.stroke = 15
        let v = i.validated()
        #expect(SprueHolderLayout(v).isFeasible)
        #expect(v.depth > 30)
    }

    @Test func `validated keeps the spring beam inside the arm`() {
        var i = SprueHolderInput.defaults
        i.waveAmplitude = 5
        i.beamThickness = 3
        let v = i.validated()
        let l = SprueHolderLayout(v)
        #expect(v.waveAmplitude + v.beamThickness / 2 <= l.armWidth / 2 - 0.3 + 1e-9)
    }
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `swift test --filter SprueHolderModelsTests.SprueHolderLayoutTests 2>&1 | tail -20`
Expected: compile errors, `SprueHolderLayout` has no initializer and no members.

- [ ] **Step 3: Write the layout**

Replace `Sources/SprueHolderModels/SprueHolderLayout.swift`:

```swift
/// A closed range along one axis.
public struct Interval: Sendable, Equatable {
    public var lower: Double
    public var upper: Double

    public init(_ lower: Double, _ upper: Double) {
        self.lower = lower
        self.upper = upper
    }

    public init(center: Double, length: Double) {
        self.init(center - length / 2, center + length / 2)
    }

    public var length: Double { upper - lower }
    public var center: Double { (lower + upper) / 2 }

    /// The overlap with another interval, or nil when they only touch or do not meet.
    public func intersection(_ other: Interval) -> Interval? {
        let lo = max(lower, other.lower), hi = min(upper, other.upper)
        return hi > lo ? Interval(lo, hi) : nil
    }

    public func expanded(by amount: Double) -> Interval {
        Interval(lower - amount, upper + amount)
    }
}

/// Half A has its spine at y = 0 and its arms pointing up in Y. Half B has its spine at
/// y = depth and its arms pointing down.
public enum Half: Sendable, CaseIterable {
    case a, b

    public var other: Half { self == .a ? .b : .a }
}

/// Every coordinate of the holder as a plain number, computed from an input. The geometry types
/// read these, and the tests check them without building any geometry.
///
/// The base is at its printed rest position: the springs are relaxed and the jaw pockets are
/// closer together than two inserts need by `preload`.
public struct SprueHolderLayout: Sendable {
    /// Gap between the front edge of a jaw head and the middle of the clamping gap.
    public static let headGap = 0.5
    /// Clearance in X between a wing and the jaw heads.
    public static let wingMargin = 0.5
    /// The narrowest wing that is worth building.
    public static let minimumWing = 3.0
    /// The plug's length along Y as a fraction of the insert thickness.
    public static let plugFraction = 0.5

    public let input: SprueHolderInput

    public init(_ input: SprueHolderInput) {
        self.input = input
    }

    // MARK: Arms and slots

    public var slotCount: Int { 2 * input.armsPerHalf }

    /// The gap after each slot. Pairs alternate: the first pair has the guide clearance, the next
    /// the relief clearance, and so on. A B arm between two guide gaps is held between two A arms.
    public var gaps: [Double] {
        (0..<(slotCount - 1)).map { ($0 / 2) % 2 == 0 ? input.guideClearance : input.reliefClearance }
    }

    /// The arms and their gaps fill the width.
    public var armWidth: Double {
        (input.width - gaps.reduce(0, +)) / Double(slotCount)
    }

    /// The X range of each slot, left to right. Even slots belong to half A, odd slots to half B.
    public var slots: [Interval] {
        var result: [Interval] = []
        var x = 0.0
        for k in 0..<slotCount {
            result.append(Interval(x, x + armWidth))
            x += armWidth + (k < gaps.count ? gaps[k] : 0)
        }
        return result
    }

    public func slotIndices(of half: Half) -> [Int] {
        (0..<slotCount).filter { ($0 % 2 == 0) == (half == .a) }
    }

    public var armLength: Double { input.depth - 2 * input.spineThickness - input.springLength }

    public func spineY(of half: Half) -> Interval {
        half == .a ? Interval(0, input.spineThickness)
                   : Interval(input.depth - input.spineThickness, input.depth)
    }

    /// The Y range of an arm, including the part inside its spine.
    public func armY(of half: Half) -> Interval {
        half == .a ? Interval(0, input.spineThickness + armLength)
                   : Interval(input.depth - input.spineThickness - armLength, input.depth)
    }

    /// The Y range of the springs on the arms of `half`: from the arm tip to the opposite spine.
    public func springY(of half: Half) -> Interval {
        half == .a ? Interval(input.spineThickness + armLength, input.depth - input.spineThickness)
                   : Interval(input.spineThickness, input.depth - input.spineThickness - armLength)
    }

    // MARK: Jaws

    public var centerX: Double { input.width / 2 }
    public var centerY: Double { input.depth / 2 }

    /// The Y of the inside of the back wall of the pocket.
    public func backY(of half: Half) -> Double {
        half == .a ? centerY + input.insertThickness - input.preload / 2
                   : centerY - input.insertThickness + input.preload / 2
    }

    /// The Y of an installed insert's clamping face, at the printed position of the base.
    public func faceY(of half: Half) -> Double {
        half == .a ? backY(of: .a) - input.insertThickness : backY(of: .b) + input.insertThickness
    }

    public var pocketX: Interval {
        Interval(center: centerX, length: input.faceWidth + 2 * input.pocketClearance)
    }

    public var headX: Interval {
        Interval(center: centerX, length: input.faceWidth + 2 * input.pocketClearance + 2 * input.headWall)
    }

    /// The Y range of the pocket, from the head's open front edge to the back wall.
    public func pocketY(of half: Half) -> Interval {
        half == .a ? Interval(centerY + Self.headGap, backY(of: .a))
                   : Interval(backY(of: .b), centerY - Self.headGap)
    }

    public func headY(of half: Half) -> Interval {
        half == .a ? Interval(centerY + Self.headGap, backY(of: .a) + input.headWall)
                   : Interval(backY(of: .b) - input.headWall, centerY - Self.headGap)
    }

    public var plugLength: Double { input.insertThickness * Self.plugFraction }

    public func plugCenterY(of half: Half) -> Double {
        half == .a ? backY(of: .a) - input.insertThickness / 2
                   : backY(of: .b) + input.insertThickness / 2
    }

    /// The slot of the arm that carries the head: the slot of `half` nearest the middle.
    public func postSlot(of half: Half) -> Int {
        let candidates = [slotCount / 2 - 1, slotCount / 2]
        return candidates.first { ($0 % 2 == 0) == (half == .a) }!
    }

    // MARK: Heights

    /// How far the head stands above the arms: room for the hooks below the ledge.
    public var hookRoom: Double { input.hookLength + 1 }
    public var headBottomZ: Double { input.height + hookRoom }
    public var ledgeTopZ: Double { headBottomZ + input.ledgeThickness }
    public var headTopZ: Double { ledgeTopZ + input.pocketDepth }
    public var insertTopZ: Double { headTopZ + input.jawHeight }
    public var raisedBottomZ: Double { input.height + input.zClearance }
    public var raisedTopZ: Double { raisedBottomZ + input.thumbrestHeight }

    // MARK: Thumbrests

    public var padX: Interval { Interval(center: centerX, length: input.thumbrestWidth) }

    /// Where half A's pad ends along Y. It stops short of the back wall of half B's head by the
    /// stroke plus the preload, so the head meets the pad after that much travel.
    public var padFront: Double {
        headY(of: .b).lower - (input.stroke + input.preload)
    }

    public func padY(of half: Half) -> Interval {
        half == .a ? Interval(0, padFront) : Interval(input.depth - padFront, input.depth)
    }

    /// The X range of the wing of `half`: over an arm of the other half, to one side of the heads.
    /// Nil when no arm has at least `minimumWing` of room there.
    public func wingX(of half: Half) -> Interval? {
        let left = Interval(0, headX.lower - Self.wingMargin)
        let right = Interval(headX.upper + Self.wingMargin, input.width)
        var best: Interval?
        for k in slotIndices(of: half.other) {
            for region in [left, right] {
                if let range = slots[k].intersection(region), range.length > (best?.length ?? 0) {
                    best = range
                }
            }
        }
        guard let best, best.length >= Self.minimumWing else { return nil }
        return best
    }

    /// The wing reaches over the tips of the other half's arms by the thumbrest overhang.
    public func wingY(of half: Half) -> Interval {
        let reach = input.spineThickness + input.springLength + input.thumbrestOverhang
        return half == .a ? Interval(0, reach) : Interval(input.depth - reach, input.depth)
    }

    // MARK: Feasibility

    /// True when the pieces fit together: the pad is longer than the spine, each head overlaps its
    /// arm, the wings exist and stop before the opposite spine.
    public var isFeasible: Bool {
        guard armLength >= 4, padFront >= input.spineThickness + 1 else { return false }
        for half in Half.allCases {
            guard let overlap = armY(of: half).intersection(headY(of: half)), overlap.length >= 2 else { return false }
            guard slots[postSlot(of: half)].intersection(headX) != nil else { return false }
            guard wingX(of: half) != nil else { return false }
            let wing = wingY(of: half)
            let opposite = spineY(of: half.other)
            guard wing.intersection(opposite.expanded(by: 1)) == nil else { return false }
        }
        return true
    }
}
```

- [ ] **Step 4: Add the layout-dependent steps to `validated()`**

In `SprueHolderInput.validated()`, replace the last line `return v` with:

```swift
        // The depth is at least what the pad, the head posts and the wings need
        let s = v.spineThickness
        let pad = 2 * (s + 1 + v.stroke + v.preload + v.insertThickness - v.preload / 2 + v.headWall)
        let post = 2 * (s + v.springLength + SprueHolderLayout.headGap + 2)
        let wing = 2 * s + v.springLength + v.thumbrestOverhang + 1
        v.depth = clamp(max(v.depth, pad, post, wing), L.depth)

        // The width leaves room beside the heads for the wings
        let headSpan = v.faceWidth + 2 * (v.pocketClearance + v.headWall)
        v.width = clamp(max(v.width, headSpan + 24), L.width)
        while SprueHolderLayout(v).wingX(of: .a) == nil || SprueHolderLayout(v).wingX(of: .b) == nil,
              v.width < L.width.upperBound {
            v.width = min(v.width + 2, L.width.upperBound)
        }

        // The spring beam stays inside the width of its arm
        let armWidth = SprueHolderLayout(v).armWidth
        v.waveAmplitude = max(0, min(v.waveAmplitude, (armWidth - v.beamThickness) / 2 - 0.3))

        return v
```

Note: the wave amplitude may drop below its range minimum of 0.5 on a very narrow arm. That is intended: a narrow arm cannot hold a wave, and 0 gives a straight beam.

- [ ] **Step 5: Run the tests to verify they pass**

Run: `swift test --filter SprueHolderModelsTests 2>&1 | tail -30`
Expected: Task 1 and Task 2 tests all pass. If `the default layout is feasible` fails, print `layout.padFront`, `layout.armLength` and each `overlap` to see which condition fails, and fix the formula in `validated()` or `isFeasible`; do not loosen a test.

- [ ] **Step 6: Stage**

```bash
git add Sources Tests
git status --short
```

Stop here. Do not commit.

---

### Task 3: The spring

**Files:**
- Create: `Sources/SprueHolderModels/SpringDesign.swift`
- Create: `Tests/SprueHolderModelsTests/GeometryTestSupport.swift`
- Create: `Tests/SprueHolderModelsTests/SpringDesignTests.swift`

**Interfaces:**
- Consumes: `SprueHolderInput` (Task 1).
- Produces:
  - `SpringDesign(thickness: Double, length: Double, amplitude: Double, waves: Int, height: Double)`
  - `SpringDesign.geometry() -> any Geometry3D`: a wavy beam. Local frame: centered on x = 0, running from y = 0 to y = `length`, z from 0 to `height`. The ends extend 0.02 mm past y = 0 and y = `length` so they fuse to the arm tip and the spine.
  - Test helpers `measure(_:)`, `solidVolumes(_:)` in `GeometryTestSupport.swift`.

- [ ] **Step 1: Write the test helpers and the failing tests**

Create `Tests/SprueHolderModelsTests/GeometryTestSupport.swift`:

```swift
import Cadova

/// The volume and bounds of a geometry.
func measure(_ geometry: any Geometry3D) async throws -> (volume: Double, bounds: BoundingBox3D?) {
    try await ModelFileGenerator.evaluate { e in
        let volume = await e.measurements(of: geometry).volume
        let bounds = await e.bounds(of: geometry)
        return (volume, bounds)
    }
}

/// The volumes of a geometry's solids: its connected components of positive volume (more than
/// 1e-6 mm^3, so zero-volume leftovers do not count).
func solidVolumes(_ geometry: any Geometry3D) async throws -> [Double] {
    try await ModelFileGenerator.evaluate { e in
        var volumes: [Double] = []
        for part in await e.components(of: geometry) {
            volumes.append(await e.measurements(of: part).volume)
        }
        return volumes.filter { $0 > 1e-6 }
    }
}

/// The volume where two geometries overlap.
func overlapVolume(_ a: any Geometry3D, _ b: any Geometry3D) async throws -> Double {
    try await measure(Intersection { a; b }).volume
}
```

Create `Tests/SprueHolderModelsTests/SpringDesignTests.swift`:

```swift
import Testing
import Cadova
@testable import SprueHolderModels

struct SpringDesignTests {
    func spring(amplitude: Double = 2, waves: Int = 2) -> SpringDesign {
        SpringDesign(thickness: 1.2, length: 14, amplitude: amplitude, waves: waves, height: 8)
    }

    @Test func `the spring is one solid`() async throws {
        let solids = try await solidVolumes(spring().geometry())
        #expect(solids.count == 1)
    }

    @Test func `the spring spans its length and height`() async throws {
        let bounds = try #require(try await measure(spring().geometry()).bounds)
        #expect(abs(bounds.minimum.z) < 1e-9)
        #expect(abs(bounds.maximum.z - 8) < 1e-9)
        // The ends fuse 0.02 mm into the arm tip and the spine
        #expect(abs(bounds.minimum.y - (-0.02)) < 1e-6)
        #expect(abs(bounds.maximum.y - 14.02) < 1e-6)
    }

    @Test func `the beam swings by the amplitude plus half its thickness`() async throws {
        let bounds = try #require(try await measure(spring(amplitude: 2).geometry()).bounds)
        #expect(bounds.maximum.x <= 2 + 0.6 + 1e-6)
        #expect(bounds.maximum.x >= 2 + 0.6 - 0.1)
        #expect(abs(bounds.minimum.x + bounds.maximum.x) < 0.1)
    }

    @Test func `zero amplitude gives a straight beam`() async throws {
        let m = try await measure(spring(amplitude: 0).geometry())
        let bounds = try #require(m.bounds)
        #expect(abs(bounds.size.x - 1.2) < 1e-6)
        #expect(abs(m.volume - 1.2 * 14.04 * 8) < 1e-3)
    }

    @Test func `more waves make the beam longer and heavier`() async throws {
        let one = try await measure(spring(waves: 1).geometry()).volume
        let four = try await measure(spring(waves: 4).geometry()).volume
        #expect(four > one)
    }
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `swift test --filter SprueHolderModelsTests.SpringDesignTests 2>&1 | tail -20`
Expected: compile error, `SpringDesign` is not defined.

- [ ] **Step 3: Write the spring**

Create `Sources/SprueHolderModels/SpringDesign.swift`:

```swift
import Foundation
import Cadova

/// A wavy spring beam: a beam of constant horizontal thickness whose centerline is a sine wave
/// along Y. Compressing it along Y bends it, like the wavy lines in the design sketch.
///
/// Local frame: centered on x = 0, running from y = 0 to y = `length`, z from 0 to `height`.
public struct SpringDesign: Sendable {
    public let thickness: Double
    public let length: Double
    public let amplitude: Double
    public let waves: Int
    public let height: Double

    /// How far the ends reach past y = 0 and y = length, to fuse into the arm tip and the spine.
    public static let fuse = 0.02

    public init(thickness: Double, length: Double, amplitude: Double, waves: Int, height: Double) {
        self.thickness = thickness
        self.length = length
        self.amplitude = amplitude
        self.waves = waves
        self.height = height
    }

    /// The beam's outline in the XY plane.
    func profile() -> any Geometry2D {
        let samplesPerWave = 24
        let steps = max(samplesPerWave, waves * samplesPerWave)
        var ys = [-Self.fuse]
        for i in 0...steps { ys.append(length * Double(i) / Double(steps)) }
        ys.append(length + Self.fuse)

        func centerX(_ y: Double) -> Double {
            guard y > 0, y < length else { return 0 }
            return amplitude * Foundation.sin(2 * Double.pi * Double(waves) * y / length)
        }

        let left = ys.map { Vector2D(centerX($0) - thickness / 2, $0) }
        let right = ys.map { Vector2D(centerX($0) + thickness / 2, $0) }
        return Polygon(left + right.reversed())
    }

    public func geometry() -> any Geometry3D {
        profile().extruded(height: height)
    }
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `swift test --filter SprueHolderModelsTests.SpringDesignTests 2>&1 | tail -20`
Expected: 5 tests pass. If `Vector2D(_, _)` is not a valid initializer, use the array literal form `[x, y] as Vector2D`. If `Polygon(left + right.reversed())` complains about the type, wrap with `Array(...)`.

- [ ] **Step 5: Stage**

```bash
git add Sources Tests
git status --short
```

Stop here. Do not commit.

---

### Task 4: The base

**Files:**
- Create: `Sources/SprueHolderModels/BaseDesign.swift`
- Create: `Tests/SprueHolderModelsTests/BaseDesignTests.swift`

**Interfaces:**
- Consumes: `SprueHolderLayout` (Task 2), `SpringDesign` (Task 3), `SprueHolderInput` (Task 1).
- Produces:
  - `BaseDesign(_ input: SprueHolderInput)` (validates it) with `let layout: SprueHolderLayout`.
  - `body(of: Half) -> any Geometry3D`: one half without springs: spine, arms, post, pad, wing, head.
  - `springs(squeezed: Double = 0) -> any Geometry3D`: every spring. With `squeezed` > 0 each spring is `squeezed` shorter and moved with its halves.
  - `geometry(squeezed: Double = 0) -> any Geometry3D`: both halves, shifted apart by `squeezed / 2` each toward each other, and the springs. `squeezed = 0` is the printed position.
  - Internal pieces, also used by the test pieces: `frame(of:exitShafts:)`, `pad(of:)`, `wing(of:x:)`, `head(of:)`, `exitShaft(of:)` (a vertical shaft through the arms under a plug slot), `plugVoid(of:)` (the box under a head's ledge that the post leaves clear), and `init(layout:)` (no validation).

- [ ] **Step 1: Write the failing tests**

Create `Tests/SprueHolderModelsTests/BaseDesignTests.swift`:

```swift
import Testing
import Cadova
@testable import SprueHolderModels

struct BaseDesignTests {
    let base = BaseDesign(SprueHolderInput.defaults)
    var input: SprueHolderInput { base.layout.input }

    @Test func `the base is one solid`() async throws {
        let solids = try await solidVolumes(base.geometry())
        #expect(solids.count == 1)
    }

    @Test func `each half is one solid`() async throws {
        for half in Half.allCases {
            let solids = try await solidVolumes(base.body(of: half))
            #expect(solids.count == 1, "half \(half)")
        }
    }

    @Test func `the halves never touch except through the springs`() async throws {
        let overlap = try await overlapVolume(base.body(of: .a), base.body(of: .b))
        #expect(overlap < 1e-9)
    }

    @Test func `the halves are separated by the guide clearance`() async throws {
        // Grow half A's body outward by slightly less than the smallest gap: still no contact.
        let guide = input.guideClearance
        let grown = base.body(of: .a).offset(amount: guide - 0.01, style: .miter)
        let overlap = try await overlapVolume(grown, base.body(of: .b))
        #expect(overlap < 1e-9)
    }

    @Test func `the base sits on the bed and fills the footprint`() async throws {
        let m = try await measure(base.geometry())
        let bounds = try #require(m.bounds)
        #expect(abs(bounds.minimum.z) < 1e-9)
        #expect(abs(bounds.minimum.x) < 1e-6)
        #expect(abs(bounds.minimum.y) < 1e-6)
        #expect(abs(bounds.maximum.x - input.width) < 1e-6)
        #expect(abs(bounds.maximum.y - input.depth) < 1e-6)
    }

    @Test func `the highest point is the head top`() async throws {
        let bounds = try #require(try await measure(base.geometry()).bounds)
        #expect(abs(bounds.maximum.z - base.layout.headTopZ) < 1e-6)
    }

    @Test func `the pad clears the arms below it and the wing clears the opposite arm`() async throws {
        // Everything above the arms is at least the Z clearance above the other half's arms.
        let l = base.layout
        let z = input.zClearance
        let armsB = Union {
            for k in l.slotIndices(of: .b) {
                box(l.slots[k], l.armY(of: .b), Interval(0, input.height))
            }
        }
        // Raise the arms of B by slightly less than the clearance: they still do not touch A.
        let raised = armsB.translated(z: z - 0.01)
        let overlap = try await overlapVolume(raised, base.body(of: .a))
        #expect(overlap < 1e-9)
    }

    @Test func `squeezing by the stroke plus the preload brings the pad to the opposite head`() async throws {
        let squeeze = input.stroke + input.preload
        let a = base.body(of: .a).translated(y: squeeze / 2)
        let b = base.body(of: .b).translated(y: -squeeze / 2)
        // Just short of the stop: no contact. Slightly beyond: the pad meets the head.
        #expect(try await overlapVolume(a, b) < 1e-9)
        let beyond = base.body(of: .a).translated(y: squeeze / 2 + 0.5)
        let bBeyond = base.body(of: .b).translated(y: -squeeze / 2 - 0.5)
        #expect(try await overlapVolume(beyond, bBeyond) > 1e-3)
    }

    @Test func `the springs are inside their arms' width and join the halves`() async throws {
        let withSprings = try await measure(base.geometry()).volume
        let withoutSprings = try await measure(Union { base.body(of: .a); base.body(of: .b) }).volume
        #expect(withSprings > withoutSprings)
    }

    @Test func `a squeezed base is still one solid`() async throws {
        let solids = try await solidVolumes(base.geometry(squeezed: input.preload))
        #expect(solids.count == 1)
    }

    @Test func `the plug slot passes through the ledge`() async throws {
        let l = base.layout
        // A probe the size of the slot, from the head bottom up through the ledge, hits nothing.
        let probe = box(
            Interval(center: l.centerX, length: input.prongGap + 2 * input.prongThickness),
            Interval(center: l.plugCenterY(of: .a), length: l.plugLength),
            Interval(l.headBottomZ - 0.5, l.ledgeTopZ + 0.5)
        )
        let overlap = try await overlapVolume(probe, base.body(of: .a))
        #expect(overlap < 1e-9)
    }

    @Test func `a shaft runs through the arms under each plug slot`() async throws {
        let l = base.layout
        for half in Half.allCases {
            let probe = box(
                Interval(center: l.centerX, length: input.prongGap + 2 * input.prongThickness + 2 * input.hookDepth),
                Interval(center: l.plugCenterY(of: half), length: l.plugLength),
                Interval(-1, l.headBottomZ - 0.01)
            )
            #expect(try await overlapVolume(probe, base.geometry()) < 1e-9, "half \(half)")
        }
    }

    @Test func `the head has a floor under the pocket`() async throws {
        let l = base.layout
        let probe = box(
            l.pocketX.expanded(by: -0.1),
            Interval(l.pocketY(of: .a).lower + 0.1, l.pocketY(of: .a).lower + 0.5),
            Interval(l.headBottomZ + 0.1, l.ledgeTopZ - 0.1)
        )
        #expect(try await overlapVolume(probe, base.body(of: .a)) > 1e-3)
    }
}
```

The test file uses a free function `box(_:_:_:)` that the implementation also needs; the implementation defines it internal in `BaseDesign.swift`, and the tests reach it through `@testable import`.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `swift test --filter SprueHolderModelsTests.BaseDesignTests 2>&1 | tail -20`
Expected: compile errors, `BaseDesign` and `box` are not defined.

- [ ] **Step 3: Write the base**

Create `Sources/SprueHolderModels/BaseDesign.swift`:

```swift
import Cadova

/// A box over three intervals.
func box(_ x: Interval, _ y: Interval, _ z: Interval) -> any Geometry3D {
    Box(x: x.length, y: y.length, z: z.length).translated(x: x.lower, y: y.lower, z: z.lower)
}

/// The base: two interleaved E-shaped halves joined by wavy springs. Each half carries a raised
/// jaw head on a post, a thumbrest pad and a wing.
public struct BaseDesign: Sendable {
    public let layout: SprueHolderLayout

    /// How far a joint reaches into the piece it joins, so the pieces fuse into one solid.
    static let fuse = 0.02

    public init(_ input: SprueHolderInput) {
        layout = SprueHolderLayout(input.validated())
    }

    /// A base over a layout used as given, without validation. The test pieces use it.
    init(layout: SprueHolderLayout) {
        self.layout = layout
    }

    var input: SprueHolderInput { layout.input }

    // MARK: Halves

    /// One half without its springs: frame, thumbrest and head.
    public func body(of half: Half) -> any Geometry3D {
        Union {
            frame(of: half)
            pad(of: half)
            if let x = layout.wingX(of: half) {
                wing(of: half, x: x)
            }
            head(of: half)
        }
    }

    /// The spine and the arms. Unless `exitShafts` is false, a vertical shaft is cut through the
    /// arms under each plug slot, so that a broken plug stub can fall out of the base.
    func frame(of half: Half, exitShafts: Bool = true) -> any Geometry3D {
        let l = layout
        let plain = Union {
            box(Interval(0, input.width), l.spineY(of: half), Interval(0, input.height))
            for k in l.slotIndices(of: half) {
                box(l.slots[k], l.armY(of: half), Interval(0, input.height))
            }
        }
        guard exitShafts else { return plain }
        return plain.subtracting {
            exitShaft(of: .a)
            exitShaft(of: .b)
        }
    }

    /// A vertical shaft under a plug slot, from below the base up to the arm tops.
    func exitShaft(of half: Half) -> any Geometry3D {
        let l = layout
        let reachX = slotWidth / 2 + input.hookDepth + 0.3
        let reachY = l.plugLength / 2 + input.plugClearance + 0.3
        return box(
            Interval(center: l.centerX, length: 2 * reachX),
            Interval(center: l.plugCenterY(of: half), length: 2 * reachY),
            Interval(-1, input.height + 1)
        )
    }

    /// The thumbrest pad, which stops short of the opposite head.
    func pad(of half: Half) -> any Geometry3D {
        raisedPlate(of: half, x: layout.padX, y: layout.padY(of: half))
    }

    /// A wing over an arm of the other half, over the X range `x`.
    func wing(of half: Half, x: Interval) -> any Geometry3D {
        raisedPlate(of: half, x: x, y: layout.wingY(of: half))
    }

    /// A plate at the thumbrest height, with a column down to the half's spine.
    func raisedPlate(of half: Half, x: Interval, y: Interval) -> any Geometry3D {
        let l = layout
        return Union {
            if let column = y.intersection(l.spineY(of: half)) {
                box(x, column, Interval(input.height - Self.fuse, l.raisedTopZ))
            }
            box(x, y, Interval(l.raisedBottomZ, l.raisedTopZ))
        }
    }

    /// The jaw head: a post on the half's arm, and a U-shaped bracket with a floor ledge. The
    /// pocket is open at the top and at the front. A slot in the ledge lets the plug through, and
    /// the post leaves room under the ledge for the hooks.
    func head(of half: Half) -> any Geometry3D {
        let l = layout
        let f = Self.fuse
        let headY = l.headY(of: half)

        // The post: where the head overlaps its own arm, from the arm top to the head bottom
        let postX = l.slots[l.postSlot(of: half)].intersection(l.headX)!
        let postY = l.armY(of: half).intersection(headY)!
        let post = box(postX, postY, Interval(input.height - f, l.headBottomZ + f))
            .subtracting { plugVoid(of: half) }

        // The bracket, with its pocket and the slot in the ledge
        // The cut reaches 0.1 mm past the head's front edge so that the pocket is open there
        let pocket = l.pocketY(of: half)
        let pocketCutY = half == .a
            ? Interval(pocket.lower - 0.1, pocket.upper)
            : Interval(pocket.lower, pocket.upper + 0.1)
        let pocketCut = box(l.pocketX, pocketCutY, Interval(l.ledgeTopZ, l.headTopZ + 1))
        let slotCut = box(
            Interval(center: l.centerX, length: slotWidth),
            Interval(center: l.plugCenterY(of: half), length: l.plugLength + 2 * input.plugClearance),
            Interval(l.headBottomZ - 1, l.ledgeTopZ + 0.01)
        )
        let bracket = box(l.headX, headY, Interval(l.headBottomZ, l.headTopZ))
            .subtracting { pocketCut; slotCut }

        return Union { post; bracket }
    }

    /// The width of the ledge slot along X: the two prongs and the gap between them, with the
    /// plug clearance on each side.
    var slotWidth: Double {
        input.prongGap + 2 * input.prongThickness + 2 * input.plugClearance
    }

    /// The space below a ledge that the hooks occupy, which the post must leave clear.
    func plugVoid(of half: Half) -> any Geometry3D {
        let l = layout
        let reachX = slotWidth / 2 + input.hookDepth + 0.3
        let reachY = l.plugLength / 2 + input.plugClearance + 0.3
        return box(
            Interval(center: l.centerX, length: 2 * reachX),
            Interval(center: l.plugCenterY(of: half), length: 2 * reachY),
            Interval(input.height - 1, l.headBottomZ)
        )
    }

    // MARK: Springs

    /// The springs of both halves. With `squeezed` > 0 the base is squeezed by that much: each
    /// half has moved `squeezed / 2` toward the other, so each spring is `squeezed` shorter.
    public func springs(squeezed: Double = 0) -> any Geometry3D {
        let l = layout
        let length = input.springLength - squeezed
        let spring = SpringDesign(
            thickness: input.beamThickness, length: length,
            amplitude: input.waveAmplitude, waves: input.waves, height: input.height
        )
        return Union {
            for half in Half.allCases {
                for k in l.slotIndices(of: half) {
                    spring.geometry().translated(x: l.slots[k].center, y: l.springY(of: half).lower + squeezed / 2)
                }
            }
        }
    }

    /// Both halves and the springs. `squeezed` = 0 is the printed position.
    public func geometry(squeezed: Double = 0) -> any Geometry3D {
        Union {
            body(of: .a).translated(y: squeezed / 2)
            body(of: .b).translated(y: -squeezed / 2)
            springs(squeezed: squeezed)
        }
    }
}
```

The `plugVoid` is subtracted from the post only, never from the bracket.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `swift test --filter SprueHolderModelsTests.BaseDesignTests 2>&1 | tail -40`
Expected: 13 tests pass. If `.offset(amount:style:)` is not the Cadova offset spelling, find it with `grep -rn "func offset" .build/checkouts/Cadova/Sources/Cadova | head`; the test needs a 3D grow-by-distance operation, and if only 2D offsetting exists, replace that test with one that checks `l.gaps` against `armY` boxes (compare the X intervals of the two halves' slots: the minimum gap between an A slot and a B slot equals `guideClearance`).

If `the halves never touch except through the springs` fails with a small overlap, the likely cause is the post: `box(postX, postY, ...)` from `h - f` pokes into the other half's arm top at the edges. Check that `postX` is inside the post slot, which it is by construction (`slots[...] ∩ headX`).

- [ ] **Step 5: Stage**

```bash
git add Sources Tests
git status --short
```

Stop here. Do not commit.

---

### Task 5: The jaw insert

**Files:**
- Create: `Sources/SprueHolderModels/JawInsertDesign.swift`
- Create: `Tests/SprueHolderModelsTests/JawInsertDesignTests.swift`

**Interfaces:**
- Consumes: `SprueHolderInput` (Task 1), `box(_:_:_:)` and `Interval` (Tasks 2 and 4).
- Produces: `JawInsertDesign(_ input: SprueHolderInput)` (validates it) with:
  - `bodyHeight: Double` (pocket depth plus jaw height), `backboneThickness: Double` (insert thickness minus face layer)
  - `backbone() -> any Geometry3D`: the PLA plate, the plug prongs with their necks, and the hooks
  - `face() -> any Geometry3D`: the TPU layer with the groove grid
  - Local frame ("installed"): origin at the middle of the insert's X width, y = 0 at the clamping face with the body at y in [0, insertThickness], z = 0 at the bottom of the body (the top of the ledge). The plug reaches down to z = -(ledgeThickness + hookLength).
  - `printOrientation(_ geometry: any Geometry3D) -> any Geometry3D`: turns an installed-frame geometry so the face is up and the lowest point is on the bed.

- [ ] **Step 1: Write the failing tests**

Create `Tests/SprueHolderModelsTests/JawInsertDesignTests.swift`:

```swift
import Testing
import Cadova
@testable import SprueHolderModels

struct JawInsertDesignTests {
    let insert = JawInsertDesign(SprueHolderInput.defaults)
    var input: SprueHolderInput { insert.input }

    @Test func `the backbone is one solid`() async throws {
        #expect(try await solidVolumes(insert.backbone()).count == 1)
    }

    @Test func `the face is one solid`() async throws {
        #expect(try await solidVolumes(insert.face()).count == 1)
    }

    @Test func `the backbone and the face do not overlap and together fill the plate`() async throws {
        #expect(try await overlapVolume(insert.backbone(), insert.face()) < 1e-9)
        let bounds = try #require(try await measure(Union { insert.backbone(); insert.face() }).bounds)
        #expect(abs(bounds.minimum.y) < 1e-9)
        #expect(abs(bounds.maximum.y - input.insertThickness) < 1e-9)
        #expect(abs(bounds.size.x - input.faceWidth) < 1e-9)
    }

    @Test func `the body spans the pocket depth plus the jaw height`() async throws {
        let bounds = try #require(try await measure(insert.backbone()).bounds)
        #expect(abs(bounds.maximum.z - (input.pocketDepth + input.jawHeight)) < 1e-9)
    }

    @Test func `the plug reaches below the ledge by the hook length`() async throws {
        let bounds = try #require(try await measure(insert.backbone()).bounds)
        #expect(abs(bounds.minimum.z + (input.ledgeThickness + input.hookLength)) < 1e-9)
    }

    @Test func `the hooks reach out past the prongs`() async throws {
        let bounds = try #require(try await measure(insert.backbone()).bounds)
        // Below the body, the plug is wider than the two prongs by the hook depth on each side
        let plug = box(
            Interval(-20, 20), Interval(-5, 20),
            Interval(-(input.ledgeThickness + input.hookLength) - 1, -input.ledgeThickness - 0.01)
        )
        let below = try #require(try await measure(Intersection { insert.backbone(); plug }).bounds)
        let prongsWidth = input.prongGap + 2 * input.prongThickness
        #expect(abs(below.size.x - (prongsWidth + 2 * input.hookDepth)) < 1e-6)
        #expect(bounds.size.x == input.faceWidth)
    }

    @Test func `the plug has a neck thinner than the plug`() async throws {
        let neckZ = box(
            Interval(-20, 20), Interval(-5, 20), Interval(-0.5, -0.1)
        )
        let neck = try #require(try await measure(Intersection { insert.backbone(); neckZ }).bounds)
        #expect(abs(neck.size.y - input.neckThickness) < 1e-6)
        let midZ = box(
            Interval(-20, 20), Interval(-5, 20), Interval(-input.ledgeThickness, -input.ledgeThickness + 0.2)
        )
        let mid = try #require(try await measure(Intersection { insert.backbone(); midZ }).bounds)
        #expect(mid.size.y > input.neckThickness + 0.5)
    }

    @Test func `the grooves remove material from the face`() async throws {
        var plain = SprueHolderInput.defaults
        plain.verticalGrooves = 0
        plain.horizontalGrooves = 0
        let withGrooves = try await measure(insert.face()).volume
        let without = try await measure(JawInsertDesign(plain).face()).volume
        #expect(without > withGrooves)
        let expected = input.faceWidth * (input.pocketDepth + input.jawHeight) * input.faceLayer
        #expect(abs(without - expected) < 1e-6)
    }

    @Test func `the grooves do not cut through the face layer`() async throws {
        let backboneSide = box(Interval(-20, 20), Interval(input.faceLayer, input.insertThickness), Interval(0, 100))
        #expect(try await overlapVolume(insert.face(), backboneSide) < 1e-9)
        let rootLayer = box(
            Interval(-20, 20), Interval(input.grooveDepth, input.faceLayer), Interval(0, 100)
        )
        // A solid, ungrooved layer remains behind every groove
        let m = try await measure(Intersection { insert.face(); rootLayer })
        #expect(m.volume > 0.9 * input.faceWidth * (input.pocketDepth + input.jawHeight) * (input.faceLayer - input.grooveDepth))
    }

    @Test func `the print orientation puts the face up on the bed`() async throws {
        let printed = insert.printOrientation(Union { insert.backbone(); insert.face() })
        let m = try await measure(printed)
        let bounds = try #require(m.bounds)
        #expect(abs(bounds.minimum.z) < 1e-9)
        #expect(abs(bounds.maximum.z - input.insertThickness) < 1e-9)
        // The TPU face is the top layer
        let top = box(
            Interval(-30, 30), Interval(-50, 100),
            Interval(input.insertThickness - input.faceLayer + 0.01, input.insertThickness + 1)
        )
        let faceLayer = try await measure(Intersection { insert.printOrientation(insert.face()); top }).volume
        #expect(faceLayer > 0)
        #expect(try await overlapVolume(insert.printOrientation(insert.backbone()), top) < 1e-9)
    }
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `swift test --filter SprueHolderModelsTests.JawInsertDesignTests 2>&1 | tail -20`
Expected: compile error, `JawInsertDesign` is not defined.

- [ ] **Step 3: Write the insert**

Create `Sources/SprueHolderModels/JawInsertDesign.swift`:

```swift
import Foundation
import Cadova

/// The jaw insert. Built in its installed frame: origin at the middle of its X width, y = 0 at the
/// clamping face with the body behind it at y in [0, insertThickness], and z = 0 at the bottom of
/// the body, which sits on the head's ledge. The plug reaches down through the ledge.
public struct JawInsertDesign: Sendable {
    public let input: SprueHolderInput

    /// The length of the neck, measured down from the bottom of the body, in mm.
    static let neckLength = 1.0
    /// How far the geometry reaches past a face it joins, so parts fuse and cuts are clean.
    static let fuse = 0.02

    public init(_ input: SprueHolderInput) {
        self.input = input.validated()
    }

    public var bodyHeight: Double { input.pocketDepth + input.jawHeight }
    public var backboneThickness: Double { input.insertThickness - input.faceLayer }
    var plugLength: Double { input.insertThickness * SprueHolderLayout.plugFraction }
    var plugCenterY: Double { input.insertThickness / 2 }

    // MARK: Face

    /// The TPU layer on the face, with a grid of vertical and horizontal grooves.
    public func face() -> any Geometry3D {
        let half = input.faceWidth / 2
        let eps = Self.fuse
        return box(Interval(-half, half), Interval(0, input.faceLayer), Interval(0, bodyHeight))
            .subtracting {
                // Vertical grooves, running along Z
                for i in 0..<input.verticalGrooves {
                    let x = -half + Double(i + 1) * input.faceWidth / Double(input.verticalGrooves + 1)
                    box(
                        Interval(center: x, length: input.grooveWidth),
                        Interval(-eps, input.grooveDepth),
                        Interval(-eps, bodyHeight + eps)
                    )
                }
                // Horizontal grooves, running along X
                for j in 0..<input.horizontalGrooves {
                    let z = Double(j + 1) * bodyHeight / Double(input.horizontalGrooves + 1)
                    box(
                        Interval(-half - eps, half + eps),
                        Interval(-eps, input.grooveDepth),
                        Interval(center: z, length: input.grooveWidth)
                    )
                }
            }
    }

    // MARK: Backbone and plug

    /// The PLA plate, the plug prongs with their necks, and the hooks.
    public func backbone() -> any Geometry3D {
        let half = input.faceWidth / 2
        return Union {
            box(Interval(-half, half), Interval(input.faceLayer, input.insertThickness), Interval(0, bodyHeight))
            plug()
        }
    }

    /// Two prongs with a V gap between them. Each has an outward hook below the ledge.
    func plug() -> any Geometry3D {
        let reachDown = input.ledgeThickness + input.hookLength
        let gap = input.prongGap / 2
        let outer = gap + input.prongThickness
        let f = Self.fuse
        let yRange = Interval(center: plugCenterY, length: plugLength)
        let neckRange = Interval(center: plugCenterY, length: input.neckThickness)

        func prong(_ x: Interval) -> any Geometry3D {
            Union {
                // The neck: thin along Y, just below the body
                box(x, neckRange, Interval(-Self.neckLength, f))
                // The rest of the prong, full length along Y, down to the end of the hook
                box(x, yRange, Interval(-reachDown, -Self.neckLength))
            }
        }

        return Union {
            prong(Interval(-outer, -gap))
            prong(Interval(gap, outer))
            hook(side: 1, from: outer)
            hook(side: -1, from: -outer)
        }
    }

    /// A wedge on the outside of a prong: a flat locking face on top at the ledge's underside, and
    /// a ramp that narrows toward the tip.
    func hook(side: Double, from x: Double) -> any Geometry3D {
        let ledge = -input.ledgeThickness
        let tip = -(input.ledgeThickness + input.hookLength)
        let d = input.hookDepth * side
        // The outline in the (x, z) plane, with a little overlap into the prong
        let overlap = 0.02 * side
        let outline = Polygon([
            Vector2D(x - overlap, ledge),
            Vector2D(x + d, ledge),
            Vector2D(x - overlap, tip),
        ])
        // Extrude along Y, then stand the outline up: (x, y) of the polygon becomes (x, z)
        return outline
            .extruded(height: plugLength)
            .rotated(x: 90°)
            .translated(y: plugCenterY + plugLength / 2)
    }

    // MARK: Print orientation

    /// Turns an installed-frame geometry so the clamping face is up and its lowest point is on the
    /// bed. The face is at the top, the backbone below it, and the plug lies flat behind the body.
    public func printOrientation(_ geometry: any Geometry3D) -> any Geometry3D {
        geometry
            .rotated(x: -90°)
            .translated(z: input.insertThickness)
    }
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `swift test --filter SprueHolderModelsTests.JawInsertDesignTests 2>&1 | tail -40`
Expected: 10 tests pass. Checks to make if one fails:
- The hook polygon winding: if the hook is missing, reverse the point order in `hook`.
- The rotation: after `.rotated(x: 90°)` the polygon's y axis becomes z and the extrusion axis z becomes -y, so the hook occupies y from `plugCenterY + plugLength/2 - plugLength` to `plugCenterY + plugLength/2`, which is the plug's Y range. If the bounds test on `below.size.x` fails, print the bounds of `hook(side: 1, from: outer)` and adjust the translation.
- `rotated(x: -90°)` in `printOrientation` maps (x, y, z) to (x, z, -y), so the face (y = 0) is at the top (z = 0 before the shift) and the back at z = -insertThickness; the shift by `insertThickness` puts the back on the bed. The plug then extends toward negative Y and positive Y as the body height maps to Y.

- [ ] **Step 5: Stage**

```bash
git add Sources Tests
git status --short
```

Stop here. Do not commit.

---

### Task 6: The design and the fit

**Files:**
- Create: `Sources/SprueHolderModels/SprueHolderDesign.swift`
- Create: `Tests/SprueHolderModelsTests/FitTests.swift`

**Interfaces:**
- Consumes: `BaseDesign` (Task 4), `JawInsertDesign` (Task 5), `SprueHolderLayout` (Task 2).
- Produces: `SprueHolderDesign(_ input: SprueHolderInput)` with:
  - `let input: SprueHolderInput` (validated), `let layout: SprueHolderLayout`
  - `base() -> any Geometry3D` (the printed position)
  - `insert: JawInsertDesign`
  - `installedBackbone(of: Half, squeezed: Double = 0)` and `installedFace(of: Half, squeezed: Double = 0)`: the insert placed in the pocket of that half. With `squeezed` > 0, the insert moves with its half.
  - `assembly() -> (base, backbones, faces)`: the squeezed base with both inserts seated, as three geometries for coloring.
  - `SprueHolderDesign.description: String`: the text the page shows ("Base: W x D x H mm, jaws J mm above the base, ...").

- [ ] **Step 1: Write the failing tests**

Create `Tests/SprueHolderModelsTests/FitTests.swift`:

```swift
import Testing
import Cadova
@testable import SprueHolderModels

struct FitTests {
    let design = SprueHolderDesign(SprueHolderInput.defaults)
    var input: SprueHolderInput { design.input }
    var layout: SprueHolderLayout { design.layout }

    func insert(_ half: Half, squeezed: Double = 0) -> any Geometry3D {
        Union {
            design.installedBackbone(of: half, squeezed: squeezed)
            design.installedFace(of: half, squeezed: squeezed)
        }
    }

    @Test func `an insert fits its pocket and plug slot with no overlap`() async throws {
        for half in Half.allCases {
            let overlap = try await overlapVolume(insert(half), design.base())
            #expect(overlap < 1e-6, "half \(half): overlap \(overlap)")
        }
    }

    @Test func `both inserts fit together at the printed position`() async throws {
        let both = Union { insert(.a); insert(.b) }
        #expect(try await overlapVolume(both, design.base()) < 1e-6)
    }

    @Test func `the two inserts overlap by the preload at the printed position`() async throws {
        let overlap = try await overlapVolume(insert(.a), insert(.b))
        // The overlap is the preload across the whole face, over the body height, minus the grooves
        let full = input.preload * input.faceWidth * layout.input.pocketDepth
        #expect(overlap > 0)
        #expect(overlap < input.preload * input.faceWidth * (input.pocketDepth + input.jawHeight))
        #expect(overlap > 0.5 * full)
    }

    @Test func `squeezed by the preload the inserts just touch`() async throws {
        let a = insert(.a, squeezed: input.preload)
        let b = insert(.b, squeezed: input.preload)
        #expect(try await overlapVolume(a, b) < 1e-6)
    }

    @Test func `squeezed by the preload the inserts still fit the squeezed base`() async throws {
        let base = design.base(squeezed: input.preload)
        let both = Union { insert(.a, squeezed: input.preload); insert(.b, squeezed: input.preload) }
        #expect(try await overlapVolume(both, base) < 1e-6)
    }

    @Test func `an insert sits on its ledge`() async throws {
        let bounds = try #require(try await measure(design.installedBackbone(of: .a)).bounds)
        // The plug reaches down below the head; the top is the insert top
        #expect(abs(bounds.maximum.z - layout.insertTopZ) < 1e-6)
        #expect(abs(bounds.minimum.z - (layout.headBottomZ - input.hookLength)) < 1e-6)
        // The hooks stay above the arms
        #expect(bounds.minimum.z > input.height)
    }

    @Test func `the hooks lock under the ledge`() async throws {
        // Without the head's ledge slot clearance the hooks would overlap the ledge. They reach
        // out past the slot, so a ledge copy with no slot overlaps the hooks.
        let l = layout
        let solidLedge = box(
            l.headX, l.headY(of: .a), Interval(l.headBottomZ, l.ledgeTopZ)
        )
        let hooks = design.installedBackbone(of: .a)
        let overlap = try await overlapVolume(hooks, solidLedge)
        // The prongs themselves fill the slot, so the unslotted ledge overlaps them. The hooks sit
        // below the ledge, so they add nothing: the overlap is the prongs through the ledge only.
        let prongs = (input.prongThickness * 2) * l.plugLength * input.ledgeThickness
        #expect(overlap > 0.9 * prongs)
        #expect(overlap < 1.2 * prongs + 1)
        // A hook flat face is at the ledge's underside, so its top is flush with the ledge bottom
        let bounds = try #require(try await measure(Intersection {
            hooks
            box(Interval(-1000, 1000), Interval(-1000, 1000), Interval(l.headBottomZ - 0.5, l.headBottomZ - 0.01))
        }).bounds)
        let expectedWidth = input.prongGap + 2 * input.prongThickness + 2 * input.hookDepth
        #expect(bounds.size.x > expectedWidth - 0.2)
    }

    @Test func `a broken plug stub can move down through the slot`() async throws {
        // Push the plug straight down past the ledge and out through the shaft: it clears the base.
        let l = layout
        let plug = Intersection {
            design.installedBackbone(of: .a)
            box(Interval(-1000, 1000), Interval(-1000, 1000), Interval(-1000, l.ledgeTopZ))
        }
        let pushed = plug.translated(z: -(input.ledgeThickness + input.hookLength + 0.5))
        #expect(try await overlapVolume(pushed, design.base()) < 1e-6)
    }

    @Test func `the assembly has the base and both inserts as separate solids`() async throws {
        let parts = design.assembly()
        #expect(try await solidVolumes(parts.base).count == 1)
        #expect(try await solidVolumes(parts.backbones).count == 2)
        #expect(try await solidVolumes(parts.faces).count == 2)
    }

    @Test func `the description reports the holder`() {
        #expect(design.description.contains("Base"))
        #expect(design.description.contains("mm"))
    }
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `swift test --filter SprueHolderModelsTests.FitTests 2>&1 | tail -20`
Expected: compile errors, `SprueHolderDesign` has no members.

- [ ] **Step 3: Write the design**

Create `Sources/SprueHolderModels/SprueHolderDesign.swift`:

```swift
import Foundation
import Cadova

/// The sprue holder: the base, the jaw insert, and the inserts seated in the base.
public struct SprueHolderDesign: Sendable {
    public let input: SprueHolderInput
    public let layout: SprueHolderLayout
    public let insert: JawInsertDesign
    let baseDesign: BaseDesign

    public init(_ input: SprueHolderInput) {
        let valid = input.validated()
        self.input = valid
        layout = SprueHolderLayout(valid)
        insert = JawInsertDesign(valid)
        baseDesign = BaseDesign(valid)
    }

    /// The base at its printed position, or squeezed by `squeezed`.
    public func base(squeezed: Double = 0) -> any Geometry3D {
        baseDesign.geometry(squeezed: squeezed)
    }

    /// Where an insert goes: its face at the printed `faceY`, moved with its half when the base is
    /// squeezed. Half B's insert is half A's turned 180 degrees about Z.
    func placed(_ geometry: any Geometry3D, in half: Half, squeezed: Double) -> any Geometry3D {
        let shift = (half == .a ? 1.0 : -1.0) * squeezed / 2
        let turned: any Geometry3D = half == .a ? geometry : geometry.rotated(z: 180°)
        return turned.translated(x: layout.centerX, y: layout.faceY(of: half) + shift, z: layout.ledgeTopZ)
    }

    public func installedBackbone(of half: Half, squeezed: Double = 0) -> any Geometry3D {
        placed(insert.backbone(), in: half, squeezed: squeezed)
    }

    public func installedFace(of half: Half, squeezed: Double = 0) -> any Geometry3D {
        placed(insert.face(), in: half, squeezed: squeezed)
    }

    /// The base squeezed by the preload, with both inserts seated, split by material.
    public func assembly() -> (base: any Geometry3D, backbones: any Geometry3D, faces: any Geometry3D) {
        let squeezed = input.preload
        return (
            base(squeezed: squeezed),
            Union {
                installedBackbone(of: .a, squeezed: squeezed)
                installedBackbone(of: .b, squeezed: squeezed)
            },
            Union {
                installedFace(of: .a, squeezed: squeezed)
                installedFace(of: .b, squeezed: squeezed)
            }
        )
    }

    /// The text the page shows under the title.
    public var description: String {
        func mm(_ value: Double) -> String {
            var text = String(format: "%.2f", value)
            while text.hasSuffix("0") { text.removeLast() }
            if text.hasSuffix(".") { text.removeLast() }
            return text
        }
        let top = layout.insertTopZ
        return "Base: \(mm(input.width)) x \(mm(input.depth)) x \(mm(input.height)) mm, " +
            "jaws up to \(mm(top)) mm, opening \(mm(input.stroke)) mm"
    }
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `swift test --filter SprueHolderModelsTests 2>&1 | tail -40`
Expected: every test in every file passes. If `an insert fits its pocket and plug slot with no overlap` fails, print the overlap and look at where it is: use `Intersection { insert(.a); design.base() }` bounds. Likely causes: the hooks hitting the post (check the `plugVoid` reach), the insert body hitting the head's side walls (check `pocketClearance`), or the insert's face hitting the opposite head (check `headGap`). Fix the geometry, never the tolerance.

- [ ] **Step 5: Stage**

```bash
git add Sources Tests
git status --short
```

Stop here. Do not commit.

---

### Task 7: The customizer page

**Files:**
- Replace: `Sources/sprue-holder/main.swift`

**Interfaces:**
- Consumes: `SprueHolderInput`, `SprueHolderLimits`, `SprueHolderDesign`, `JawInsertDesign.printOrientation`.
- Produces: the page project: models "Base", "Jaw insert" and "Assembly".

- [ ] **Step 1: Write the page**

Replace `Sources/sprue-holder/main.swift`:

```swift
import Foundation
import Cadova
import SprueHolderModels

// The web customizer's project. Built natively (`swift run sprue-holder`), every parameter has its
// default value, so this writes `Models/Base.3mf`, `Models/Jaw insert.3mf` and
// `Models/Assembly.3mf` for the default holder.
//
// The page has three models:
// - "Base": the PETG base, as printed.
// - "Jaw insert": one insert, with a PLA backbone and a TPU face, flat with the face up. Print it
//   twice.
// - "Assembly": a preview with both inserts seated in the squeezed base. It is not for printing.
//
// Every default comes from `SprueHolderInput.defaults`, and every range from `SprueHolderLimits`.

let defaults = SprueHolderInput.defaults

await Project(packageRelative: "Models") {
    // Base
    @Parameter("Width", in: SprueHolderLimits.width, unit: "mm",
               description: "Overall size along X. The arms and their gaps fill this width.")
    var width = defaults.width

    @Parameter("Depth", in: SprueHolderLimits.depth, unit: "mm",
               description: "Overall size along Y, the squeeze axis. It is raised when the other settings need more room.")
    var depth = defaults.depth

    @Parameter("Height", in: SprueHolderLimits.height, unit: "mm",
               description: "Thickness of the base plate along Z. The jaws stand above it.")
    var height = defaults.height

    @Parameter("Arms per half", in: SprueHolderLimits.armsPerHalf, unit: "arms",
               description: "Arms on each E shaped half")
    var armsPerHalf = defaults.armsPerHalf

    @Parameter("Spine thickness", in: SprueHolderLimits.spineThickness, unit: "mm",
               description: "Thickness of the bar that joins the arms of each half")
    var spineThickness = defaults.spineThickness

    @Parameter("Guide clearance", in: SprueHolderLimits.guideClearance, step: 0.05, unit: "mm",
               description: "Gap on the guiding side of the arms. It holds the halves in line along X.")
    var guideClearance = defaults.guideClearance

    @Parameter("Relief clearance", in: SprueHolderLimits.reliefClearance, step: 0.05, unit: "mm",
               description: "Gap on the other side of the arms. Always wider than the guide clearance.")
    var reliefClearance = defaults.reliefClearance

    @Parameter("Thumbrest height", in: SprueHolderLimits.thumbrestHeight, unit: "mm",
               description: "Height of the thumbrest pads and wings")
    var thumbrestHeight = defaults.thumbrestHeight

    @Parameter("Thumbrest overhang", in: SprueHolderLimits.thumbrestOverhang, unit: "mm",
               description: "How far each wing reaches over the arms of the other half")
    var thumbrestOverhang = defaults.thumbrestOverhang

    @Parameter("Thumbrest width", in: SprueHolderLimits.thumbrestWidth, unit: "mm",
               description: "Width of the central pad you press along X")
    var thumbrestWidth = defaults.thumbrestWidth

    @Parameter("Z clearance", in: SprueHolderLimits.zClearance, step: 0.05, unit: "mm",
               description: "Gap between the thumbrests and the arms beneath them")
    var zClearance = defaults.zClearance

    // Springs
    @Parameter("Beam thickness", in: SprueHolderLimits.beamThickness, step: 0.1, unit: "mm",
               description: "Thickness of the spring beams. The main control of spring stiffness.")
    var beamThickness = defaults.beamThickness

    @Parameter("Spring length", in: SprueHolderLimits.springLength, unit: "mm",
               description: "Length of each spring at rest, the gap between an arm tip and the opposite spine")
    var springLength = defaults.springLength

    @Parameter("Waves", in: SprueHolderLimits.waves, unit: "waves",
               description: "Sine periods along each spring. More waves give more travel and a softer spring.")
    var waves = defaults.waves

    @Parameter("Wave amplitude", in: SprueHolderLimits.waveAmplitude, step: 0.1, unit: "mm",
               description: "Sideways swing of the spring. It is limited to the width of the arm.")
    var waveAmplitude = defaults.waveAmplitude

    @Parameter("Stroke", in: SprueHolderLimits.stroke, unit: "mm",
               description: "How far you can squeeze the jaws open, from the installed position")
    var stroke = defaults.stroke

    // Jaws
    @Parameter("Insert thickness", in: SprueHolderLimits.insertThickness, step: 0.1, unit: "mm",
               description: "Thickness of a jaw insert, the backbone plus the face layer")
    var insertThickness = defaults.insertThickness

    @Parameter("Preload", in: SprueHolderLimits.preload, step: 0.1, unit: "mm",
               description: "How far the installed jaws push the base halves apart. More preload clamps harder.")
    var preload = defaults.preload

    @Parameter("Face width", in: SprueHolderLimits.faceWidth, unit: "mm",
               description: "Width of the clamping face along X")
    var faceWidth = defaults.faceWidth

    @Parameter("Jaw height", in: SprueHolderLimits.jawHeight, unit: "mm",
               description: "How far the jaw rises above its head")
    var jawHeight = defaults.jawHeight

    @Parameter("Pocket depth", in: SprueHolderLimits.pocketDepth, unit: "mm",
               description: "How deep the insert sits in its head, above the ledge")
    var pocketDepth = defaults.pocketDepth

    @Parameter("Head wall thickness", in: SprueHolderLimits.headWall, step: 0.1, unit: "mm",
               description: "Thickness of the back and side walls of the jaw head")
    var headWall = defaults.headWall

    @Parameter("Face layer thickness", in: SprueHolderLimits.faceLayer, step: 0.1, unit: "mm",
               description: "Thickness of the soft TPU layer on the clamping face")
    var faceLayer = defaults.faceLayer

    @Parameter("Vertical grooves", in: SprueHolderLimits.grooves, unit: "grooves",
               description: "Grooves running up and down the clamping face")
    var verticalGrooves = defaults.verticalGrooves

    @Parameter("Horizontal grooves", in: SprueHolderLimits.grooves, unit: "grooves",
               description: "Grooves running across the clamping face")
    var horizontalGrooves = defaults.horizontalGrooves

    @Parameter("Groove width", in: SprueHolderLimits.grooveWidth, step: 0.1, unit: "mm",
               description: "Width of each groove")
    var grooveWidth = defaults.grooveWidth

    @Parameter("Groove depth", in: SprueHolderLimits.grooveDepth, step: 0.1, unit: "mm",
               description: "Depth of each groove. It always leaves at least 0.4 mm of the face layer.")
    var grooveDepth = defaults.grooveDepth

    // Retention
    @Parameter("Neck thickness", in: SprueHolderLimits.neckThickness, step: 0.1, unit: "mm",
               description: "Thickness of the thin neck where a jaw breaks if it is overloaded")
    var neckThickness = defaults.neckThickness

    @Parameter("Hook depth", in: SprueHolderLimits.hookDepth, step: 0.1, unit: "mm",
               description: "How far each hook reaches out past its prong")
    var hookDepth = defaults.hookDepth

    @Parameter("Prong thickness", in: SprueHolderLimits.prongThickness, step: 0.1, unit: "mm",
               description: "Thickness of each plug prong")
    var prongThickness = defaults.prongThickness

    @Parameter("Prong gap", in: SprueHolderLimits.prongGap, step: 0.1, unit: "mm",
               description: "The gap between the prongs that lets them close as the plug snaps in")
    var prongGap = defaults.prongGap

    @Parameter("Ledge thickness", in: SprueHolderLimits.ledgeThickness, step: 0.1, unit: "mm",
               description: "Thickness of the pocket floor that the hooks lock under")
    var ledgeThickness = defaults.ledgeThickness

    @Parameter("Hook length", in: SprueHolderLimits.hookLength, step: 0.1, unit: "mm",
               description: "How far the plug reaches below the ledge")
    var hookLength = defaults.hookLength

    @Parameter("Plug clearance", in: SprueHolderLimits.plugClearance, step: 0.05, unit: "mm",
               description: "Gap between the plug and the slot in the ledge")
    var plugClearance = defaults.plugClearance

    @Parameter("Pocket clearance", in: SprueHolderLimits.pocketClearance, step: 0.05, unit: "mm",
               description: "Gap between the insert and the walls of the pocket")
    var pocketClearance = defaults.pocketClearance

    // Colors
    @Parameter("Base color", description: "The color of the base in the downloaded 3MF. It does not change the geometry.")
    var baseColor = defaults.baseColor

    @Parameter("Backbone color", description: "The color of the PLA backbone of the jaw insert")
    var backboneColor = defaults.backboneColor

    @Parameter("Face color", description: "The color of the TPU face of the jaw insert")
    var faceColor = defaults.faceColor

    var input = defaults
    input.width = width
    input.depth = depth
    input.height = height
    input.armsPerHalf = armsPerHalf
    input.spineThickness = spineThickness
    input.guideClearance = guideClearance
    input.reliefClearance = reliefClearance
    input.thumbrestHeight = thumbrestHeight
    input.thumbrestOverhang = thumbrestOverhang
    input.thumbrestWidth = thumbrestWidth
    input.zClearance = zClearance
    input.beamThickness = beamThickness
    input.springLength = springLength
    input.waves = waves
    input.waveAmplitude = waveAmplitude
    input.stroke = stroke
    input.insertThickness = insertThickness
    input.preload = preload
    input.faceWidth = faceWidth
    input.jawHeight = jawHeight
    input.pocketDepth = pocketDepth
    input.headWall = headWall
    input.faceLayer = faceLayer
    input.verticalGrooves = verticalGrooves
    input.horizontalGrooves = horizontalGrooves
    input.grooveWidth = grooveWidth
    input.grooveDepth = grooveDepth
    input.neckThickness = neckThickness
    input.hookDepth = hookDepth
    input.prongThickness = prongThickness
    input.prongGap = prongGap
    input.ledgeThickness = ledgeThickness
    input.hookLength = hookLength
    input.plugClearance = plugClearance
    input.pocketClearance = pocketClearance
    input.baseColor = baseColor
    input.backboneColor = backboneColor
    input.faceColor = faceColor

    let design = SprueHolderDesign(input)

    Metadata(
        title: "Model Kit Sprue Holder",
        description: """
        A holder for model kit sprues. It works like reversed tweezers: squeeze the base to open \
        the jaws, release to clamp. The base prints in one piece in PETG. The two jaw inserts \
        print in PLA with a soft TPU face, and snap into the base. Set the size, the springs, the \
        jaw grooves and the fits, then download the base and one insert (print the insert twice).

        \(design.description)
        """,
        author: "XeresRazor",
        license: "MIT"
    )

    await Model("Base") {
        design.base()
            .inPart(name: "Base", color: design.input.baseColor)
    }

    await Model("Jaw insert") {
        design.insert.printOrientation(design.insert.backbone())
            .inPart(name: "Backbone", color: design.input.backboneColor)
        design.insert.printOrientation(design.insert.face())
            .inPart(name: "Face", color: design.input.faceColor)
    }

    await Model("Assembly") {
        let parts = design.assembly()
        parts.base.inPart(name: "Base", semantic: .visual, color: design.input.baseColor)
        parts.backbones.inPart(name: "Backbones", semantic: .visual, color: design.input.backboneColor)
        parts.faces.inPart(name: "Faces", semantic: .visual, color: design.input.faceColor)
    }
}
```

- [ ] **Step 2: Build and run natively**

Run: `swift build 2>&1 | tail -20 && swift run sprue-holder 2>&1 | tail -20 && ls -la Models`
Expected: build succeeds, the run logs "Wrote model to .../Models/Base.3mf" (and the other two), and `Models/` lists `Base.3mf`, `Jaw insert.3mf` and `Assembly.3mf`. If `@Parameter` rejects `step:` for a Double range, check the form used in `Cadovafinity/GridfinityCustomizers/Sources/gridfinity-vase/main.swift` (`in: ..., step: 1, unit: "mm"`) and match it. If a `.visual` part is not a valid `PartSemantic` spelling, list the cases with `grep -n "case" .build/checkouts/Cadova/Sources/Cadova/Abstract\ Layer/Geometry/Parts/PartSemantic.swift`.

- [ ] **Step 3: Look at the result**

Open the three files: `open Models/Base.3mf "Models/Jaw insert.3mf" Models/Assembly.3mf`. Check by eye: the E halves interleave, the springs are wavy and sit in the arm tips, the heads rise above the arms over the neighbors, the pad and wings are raised, and the inserts seat in the heads in the assembly. Report anything that looks wrong before moving on.

- [ ] **Step 4: Run the full test suite**

Run: `swift test 2>&1 | tail -20`
Expected: all tests pass.

- [ ] **Step 5: Stage**

```bash
git add Sources Tests
git status --short
```

Stop here. Do not commit.

---

### Task 8: Build time, README and the customizer build

**Files:**
- Create: `Tests/SprueHolderModelsTests/BuildTimeTests.swift`
- Modify: `README.md`
- Modify: `.github/workflows/customizer.yml` (only if the verification step shows a change is needed)

**Interfaces:**
- Consumes: `SprueHolderDesign` and `SprueHolderInput` (Tasks 1 and 6).
- Produces: a build-time guard test, an up-to-date README.

- [ ] **Step 1: Write the build-time test**

Create `Tests/SprueHolderModelsTests/BuildTimeTests.swift`:

```swift
import Testing
import Cadova
@testable import SprueHolderModels

/// A page build that takes much longer than this is too slow for a browser. The budget is
/// provisional: native wall time stands in for the browser, which is not timed yet.
struct BuildTimeTests {
    static let budget = 20.0

    func seconds(_ geometry: any Geometry3D) async throws -> Double {
        let elapsed = try await ContinuousClock().measure {
            _ = try await ModelFileGenerator.evaluate { e in
                await e.measurements(of: geometry).volume
            }
        }
        let parts = elapsed.components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }

    @Test func `the default base builds within the budget`() async throws {
        let t = try await seconds(SprueHolderDesign(SprueHolderInput.defaults).base())
        #expect(t < Self.budget, "default base took \(t) s")
    }

    @Test func `the largest base in range builds within the budget`() async throws {
        var i = SprueHolderInput.defaults
        i.width = 160
        i.depth = 120
        i.armsPerHalf = 5
        i.waves = 5
        let t = try await seconds(SprueHolderDesign(i).base())
        #expect(t < Self.budget, "largest base took \(t) s")
    }

    @Test func `a jaw insert with the most grooves builds within the budget`() async throws {
        var i = SprueHolderInput.defaults
        i.verticalGrooves = 20
        i.horizontalGrooves = 20
        i.grooveWidth = 0.4
        i.faceWidth = 60
        let design = SprueHolderDesign(i)
        let t = try await seconds(Union { design.insert.backbone(); design.insert.face() })
        #expect(t < Self.budget, "grooved insert took \(t) s")
    }
}
```

- [ ] **Step 2: Run it and record the numbers**

Run: `swift test --filter SprueHolderModelsTests.BuildTimeTests 2>&1 | tail -20`
Expected: 3 tests pass. If one fails, the failure message has the time. Slow cases usually come from the grooves (one `subtracting` of up to 40 boxes) or the springs (30 polygons). If the largest base is over budget, reduce the repeated work by building one spring and reusing the geometry value (it is already reused), and by merging the box lists into a single `Union` before subtracting. Report the measured times to the user instead of silently raising the budget.

- [ ] **Step 3: Update the README**

Replace `README.md` with:

```markdown
# SprueHolder

A parametric model kit sprue holder, written in Swift with [Cadova](https://github.com/tomasf/Cadova).
It is published as a web customizer at https://xeresrazor.github.io/SprueHolder/ and listed on
https://xeresrazor.github.io/.

The holder works like reversed tweezers: it is normally closed, and squeezing the base opens the
jaws. It holds a sprue upright by any edge, over a range of thicknesses, using soft clamp faces and
spring pressure.

## Prints

| Print | Count | Material |
|---|---|---|
| Base | 1 | PETG |
| Jaw insert | 2, identical | PLA backbone with a TPU face |

The base prints flat in one piece: two interleaved E shaped halves joined by wavy springs. The
jaw inserts print flat with the grooved face up. To assemble, seat the first insert in its head,
squeeze the base to open the second head, seat the second insert, and release. The inserts snap in
and cannot be pulled out. A broken insert can be cleared by pushing the plug stub down through the
open bottom of the head, and replaced.

## Layout

- `SprueHolderModels`, the library:
  - `SprueHolderLimits` and `SprueHolderInput`: every parameter, its range and its default, and
    `validated()`.
  - `SprueHolderLayout`: every coordinate as a plain number.
  - `SpringDesign`, `BaseDesign`, `JawInsertDesign`: the geometry.
  - `SprueHolderDesign`: the base, the insert, and the inserts seated in the base.
- `sprue-holder`, the executable: the customizer page's project. Built natively
  (`swift run sprue-holder`), every parameter has its default value and the 3MF files are written
  to `Models/`.

The design is described in `docs/superpowers/specs/2026-12-09-sprue-holder-design.md`.

## Development

```
swift build
swift test
swift run sprue-holder
```

The default values are starting points. Tune the spring beam thickness, the preload, the clearances
and the hook depth from test prints.
```

- [ ] **Step 4: Check the customizer build runs as CI will**

The workflow builds with Cadova's `BuildCustomizer` action on Linux, which cannot run here. Check what can be checked locally: Cadova's customizer generator is a SwiftPM command plugin.

Run: `swift package plugin --list 2>&1 | tail -10`
Expected: lists `generate-customizer` (or similar) from Cadova. If it is listed, run it for the product:
`swift package --allow-writing-to-package-directory generate-customizer --product sprue-holder 2>&1 | tail -20`
and check that `Customizer/` appears. The exact option names come from the plugin's help text: run `swift package plugin generate-customizer --help`. If the plugin cannot run in this sandbox (it may need the network or WebAssembly tooling), say so in the report and leave the CI run as the first real check. `Customizer/` is gitignored.

- [ ] **Step 5: Run everything one last time**

Run: `swift build 2>&1 | tail -5 && swift test 2>&1 | tail -15`
Expected: build succeeds and every test passes.

- [ ] **Step 6: Stage**

```bash
git add README.md Tests Sources .github
git status --short
```

Stop here. Do not commit. Report the build times, the result of the customizer check, and anything that looked wrong in Task 7's visual check.

---

### Task 9: Test pieces

Small pieces that print in minutes and test one mechanism each, using the same parameters as the full model, so that clearances and fits can be tuned before the full base is printed. They are sized from the validated input, and laid out together on one plate so a single print job tests everything. The plate and each piece are Model tabs on the holder page (Task 10), like the lidded bin's tabs, so a piece can be revised and reprinted on its own, without touching the full design.

| Piece | Print | Tests | Approximate size |
|---|---|---|---|
| Snap head | PETG | The pocket, the ledge slot and the exit shaft, with the post and hook room | 24 x 20 x 20 mm |
| Snap insert | PLA backbone, TPU face | The plug, the hooks and the neck, the face grooves and the two materials | 14 x 15 x 6 mm |
| Spring | PETG | The wavy spring: stiffness, travel and fatigue | 11 x 26 x 8 mm |
| Guides | PETG, two loose halves | The guide and relief clearances, print-in-place gaps, and the wings trapping the opposite arms in Z | 34 x 30 x 14 mm |

**Files:**
- Create: `Sources/SprueHolderModels/TestPieceDesign.swift`
- Create: `Tests/SprueHolderModelsTests/TestPieceTests.swift`

**Interfaces:**
- Consumes: `BaseDesign` internals (Task 4), `JawInsertDesign` (Task 5), `SpringDesign` (Task 3), `SprueHolderLayout` (Task 2). `SprueHolderDesign` (Task 6) is not used by the library part of this task; only the test uses a hand-placed insert, so this task does not depend on Task 6.
- Produces: `TestPieceDesign(_ input: SprueHolderInput)` with:
  - `snapHead() -> any Geometry3D` (at the origin), `snapInsert: JawInsertDesign`, `seatedSnapInsert() -> (backbone: any Geometry3D, face: any Geometry3D)` (the insert in `snapHead()`'s coordinates, for the tests and for a preview), `snapLedgeTopZ: Double`
  - `spring() -> any Geometry3D`
  - `guides() -> (a: any Geometry3D, b: any Geometry3D)`, `guideInput: SprueHolderInput`
  - `enum TestPiece { case snapFit, spring, guides }` (`CaseIterable`)
  - `plate(of: [TestPiece] = TestPiece.allCases, spacing: Double = 8) -> (base: any Geometry3D, backbone: any Geometry3D, face: any Geometry3D)`: the chosen pieces in their print orientation, in a row along X with `spacing` between them, all with their lowest point at z = 0 and their front edge at y = 0. `base` holds the PETG pieces (snap head, spring, both guide halves), `backbone` the PLA part of the insert and `face` its TPU part. `.snapFit` is the head and the insert side by side.
  - `coloredPlate(of: [TestPiece] = TestPiece.allCases, spacing: Double = 8) -> any Geometry3D`: the same, as named, colored parts: "Test pieces (PETG)", and, when `.snapFit` is chosen, "Insert backbone (PLA)" and "Insert face (TPU)"

- [ ] **Step 1: Write the failing tests**

Create `Tests/SprueHolderModelsTests/TestPieceTests.swift`:

```swift
import Testing
import Cadova
@testable import SprueHolderModels

struct TestPieceTests {
    let pieces = TestPieceDesign(SprueHolderInput.defaults)
    var input: SprueHolderInput { pieces.input }

    // MARK: Snap fit

    @Test func `the snap head is one small solid at the origin`() async throws {
        let m = try await measure(pieces.snapHead())
        let bounds = try #require(m.bounds)
        #expect(try await solidVolumes(pieces.snapHead()).count == 1)
        #expect(abs(bounds.minimum.x) < 1e-6 && abs(bounds.minimum.y) < 1e-6 && abs(bounds.minimum.z) < 1e-9)
        #expect(bounds.size.x < 40 && bounds.size.y < 40 && bounds.size.z < 40)
    }

    @Test func `the snap insert seats in the snap head with no overlap`() async throws {
        let seated = pieces.seatedSnapInsert()
        let both = Union { seated.backbone; seated.face }
        #expect(try await overlapVolume(both, pieces.snapHead()) < 1e-6)
    }

    @Test func `a seated snap insert cannot be pulled up`() async throws {
        let seated = pieces.seatedSnapInsert()
        let pulled = seated.backbone.translated(z: 0.5)
        #expect(try await overlapVolume(pulled, pieces.snapHead()) > 1e-3)
    }

    @Test func `a broken plug stub falls out through the shaft`() async throws {
        let seated = pieces.seatedSnapInsert()
        let plug = Intersection {
            seated.backbone
            box(Interval(-1000, 1000), Interval(-1000, 1000), Interval(-1000, pieces.snapLedgeTopZ))
        }
        let pushed = plug.translated(z: -(input.ledgeThickness + input.hookLength + 0.5))
        #expect(try await overlapVolume(pushed, pieces.snapHead()) < 1e-6)
    }

    @Test func `the snap insert prints face up on the bed`() async throws {
        let insert = pieces.snapInsert
        let printed = insert.printOrientation(Union { insert.backbone(); insert.face() })
        let bounds = try #require(try await measure(printed).bounds)
        #expect(abs(bounds.minimum.z) < 1e-9)
        #expect(abs(bounds.maximum.z - insert.input.insertThickness) < 1e-9)
    }

    // MARK: Spring

    @Test func `the spring piece is one solid spanning two spines and the spring`() async throws {
        #expect(try await solidVolumes(pieces.spring()).count == 1)
        let bounds = try #require(try await measure(pieces.spring()).bounds)
        let expected = 2 * input.spineThickness + input.springLength
        #expect(abs(bounds.size.y - expected) < 1e-6)
        #expect(abs(bounds.size.z - input.height) < 1e-9)
    }

    // MARK: Guides

    @Test func `the guide halves are two separate solids that do not touch`() async throws {
        let g = pieces.guides()
        #expect(try await solidVolumes(g.a).count == 1)
        #expect(try await solidVolumes(g.b).count == 1)
        #expect(try await overlapVolume(g.a, g.b) < 1e-9)
        #expect(try await solidVolumes(Union { g.a; g.b }).count == 2)
    }

    @Test func `half A can slide along X by the guide clearance and no further`() async throws {
        let g = pieces.guides()
        let guide = input.guideClearance
        for sign in [1.0, -1.0] {
            let inside = g.a.translated(x: sign * (guide - 0.01))
            #expect(try await overlapVolume(inside, g.b) < 1e-9, "inside, sign \(sign)")
            let beyond = g.a.translated(x: sign * (guide + 0.05))
            #expect(try await overlapVolume(beyond, g.b) > 1e-3, "beyond, sign \(sign)")
        }
    }

    @Test func `half A can slide along Y freely`() async throws {
        let g = pieces.guides()
        #expect(try await overlapVolume(g.a.translated(y: 3), g.b) < 1e-9)
        #expect(try await overlapVolume(g.a.translated(y: -3), g.b) < 1e-9)
    }

    @Test func `the wings trap the halves in Z by the Z clearance`() async throws {
        let g = pieces.guides()
        let z = input.zClearance
        #expect(try await overlapVolume(g.a.translated(z: z - 0.01), g.b) < 1e-9)
        #expect(try await overlapVolume(g.a.translated(z: z + 0.05), g.b) > 1e-3)
        #expect(try await overlapVolume(g.b.translated(z: z + 0.05), g.a) > 1e-3)
    }

    // MARK: Plate

    @Test func `the plate holds every piece on the bed`() async throws {
        let plate = pieces.plate()
        let all = Union { plate.base; plate.backbone; plate.face }
        let bounds = try #require(try await measure(all).bounds)
        #expect(abs(bounds.minimum.z) < 1e-9)
        #expect(bounds.minimum.x > -1e-9 && bounds.minimum.y > -1e-9)
        #expect(bounds.size.x < 200 && bounds.size.y < 100)
    }

    @Test func `the plate has four PETG pieces and one two-material insert`() async throws {
        let plate = pieces.plate()
        // The snap head, the spring, and the two loose guide halves
        #expect(try await solidVolumes(plate.base).count == 4)
        #expect(try await solidVolumes(plate.backbone).count == 1)
        #expect(try await solidVolumes(plate.face).count == 1)
    }

    @Test func `the plate pieces do not overlap`() async throws {
        let plate = pieces.plate()
        #expect(try await overlapVolume(plate.base, plate.backbone) < 1e-9)
        #expect(try await overlapVolume(plate.base, plate.face) < 1e-9)
        #expect(try await overlapVolume(plate.backbone, plate.face) < 1e-9)
    }

    @Test func `the insert on the plate is face up`() async throws {
        let plate = pieces.plate()
        let faceBounds = try #require(try await measure(plate.face).bounds)
        let backboneBounds = try #require(try await measure(plate.backbone).bounds)
        #expect(abs(faceBounds.maximum.z - input.insertThickness) < 1e-9)
        #expect(abs(backboneBounds.minimum.z) < 1e-9)
    }

    @Test func `each piece can be printed alone`() async throws {
        let snap = pieces.plate(of: [.snapFit])
        #expect(try await solidVolumes(snap.base).count == 1)
        #expect(try await solidVolumes(snap.backbone).count == 1)
        #expect(try await solidVolumes(snap.face).count == 1)

        let spring = pieces.plate(of: [.spring])
        #expect(try await solidVolumes(spring.base).count == 1)
        #expect(try await solidVolumes(spring.backbone).isEmpty)

        let guides = pieces.plate(of: [.guides])
        #expect(try await solidVolumes(guides.base).count == 2)
        let bounds = try #require(try await measure(guides.base).bounds)
        #expect(abs(bounds.minimum.x) < 1e-9 && abs(bounds.minimum.y) < 1e-9)
    }

    @Test func `the colored plate has one part per material`() async throws {
        let all = try #require(try await measure(pieces.coloredPlate()).bounds)
        let plain = pieces.plate()
        let reference = try #require(try await measure(Union { plain.base; plain.backbone; plain.face }).bounds)
        #expect(abs(all.size.x - reference.size.x) < 1e-9)
        #expect(abs(all.size.y - reference.size.y) < 1e-9)
    }
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `swift test --filter SprueHolderModelsTests.TestPieceTests 2>&1 | tail -20`
Expected: compile error, `TestPieceDesign` is not defined.

- [ ] **Step 3: Write the test pieces**

Create `Sources/SprueHolderModels/TestPieceDesign.swift`:

```swift
import Cadova

/// Small pieces that print quickly, each testing one mechanism of the holder. They use the same
/// parameters as the full model, so clearances and fits tuned on them carry over.
public struct TestPieceDesign: Sendable {
    public let input: SprueHolderInput

    public init(_ input: SprueHolderInput) {
        self.input = input.validated()
    }

    // MARK: Snap fit

    /// The input the snap-fit pieces are built from: a narrow insert, a short jaw, a shallow pocket.
    var snapInput: SprueHolderInput {
        var i = input
        i.faceWidth = 14
        i.jawHeight = 5
        i.pocketDepth = 4
        return i.validated()
    }

    var snapLayout: SprueHolderLayout { SprueHolderLayout(snapInput) }

    public var snapLedgeTopZ: Double { snapLayout.ledgeTopZ }

    /// How far the snap head's coordinates are moved to put it at the origin, with a 2 mm margin of
    /// plate around the head.
    private func toOrigin(_ geometry: any Geometry3D) -> any Geometry3D {
        let l = snapLayout
        return geometry.translated(x: -(l.headX.lower - 2), y: -(l.headY(of: .a).lower - 2))
    }

    /// Half A's head on a plate the thickness of the arms, with the exit shaft through the plate.
    public func snapHead() -> any Geometry3D {
        let l = snapLayout
        let base = BaseDesign(snapInput)
        let plate = box(
            l.headX.expanded(by: 2), l.headY(of: .a).expanded(by: 2), Interval(0, snapInput.height)
        )
        .subtracting { base.exitShaft(of: .a) }
        return toOrigin(Union { plate; base.head(of: .a) })
    }

    public var snapInsert: JawInsertDesign { JawInsertDesign(snapInput) }

    /// The insert seated in `snapHead()`.
    public func seatedSnapInsert() -> (backbone: any Geometry3D, face: any Geometry3D) {
        let design = SprueHolderDesign(snapInput)
        return (
            toOrigin(design.installedBackbone(of: .a)),
            toOrigin(design.installedFace(of: .a))
        )
    }

    // MARK: Spring

    /// One spring between two blocks the width of an arm and the thickness of a spine. The full
    /// base has one spring for every arm, all in parallel, so it is about that many times stiffer.
    public func spring() -> any Geometry3D {
        let l = SprueHolderLayout(input)
        let width = l.armWidth
        let s = input.spineThickness
        let length = input.springLength
        let h = input.height
        let spring = SpringDesign(
            thickness: input.beamThickness, length: length,
            amplitude: input.waveAmplitude, waves: input.waves, height: h
        )
        return Union {
            box(Interval(0, width), Interval(0, s), Interval(0, h))
            spring.geometry().translated(x: width / 2, y: s)
            box(Interval(0, width), Interval(s + length, 2 * s + length), Interval(0, h))
        }
    }

    // MARK: Guides

    /// Two arms per half, 8 mm wide, with the real guide and relief clearances, springs left out.
    /// The input is used as it is, without validation: the spring length is below its range.
    var guideInput: SprueHolderInput {
        var i = input
        i.armsPerHalf = 2
        i.springLength = 4
        i.width = 4 * 8 + 2 * i.guideClearance + i.reliefClearance
        i.depth = 2 * i.spineThickness + 18
        return i
    }

    /// The two halves of the guide piece. They print loose, in place: each half has its spine, two
    /// arms and a wing over an arm of the other half. They can slide along Y and are held in X by
    /// the guide clearance and in Z by the wings.
    public func guides() -> (a: any Geometry3D, b: any Geometry3D) {
        let base = BaseDesign(layout: SprueHolderLayout(guideInput))
        let l = base.layout
        return (
            Union { base.frame(of: .a, exitShafts: false); base.wing(of: .a, x: l.slots[1]) },
            Union { base.frame(of: .b, exitShafts: false); base.wing(of: .b, x: l.slots[2]) }
        )
    }

    // MARK: Plate

    /// The chosen pieces in their print orientation, in a row along X. The PETG pieces are in
    /// `base`, the PLA part of the insert in `backbone` and its TPU part in `face`.
    public func plate(
        of pieces: [TestPiece] = TestPiece.allCases, spacing: Double = 8
    ) -> (base: any Geometry3D, backbone: any Geometry3D, face: any Geometry3D) {
        let insert = snapInsert
        // The printed insert lies along Y from the end of its plug to the top of its body, and is
        // centered on x = 0
        let insertReach = snapInput.ledgeThickness + snapInput.hookLength
        func placed(_ geometry: any Geometry3D, at insertX: Double) -> any Geometry3D {
            insert.printOrientation(geometry)
                .translated(x: insertX + snapInput.faceWidth / 2, y: insertReach)
        }

        // The x of each piece's left edge
        var x = 0.0
        func place(_ width: Double) -> Double {
            defer { x += width + spacing }
            return x
        }

        var base: [any Geometry3D] = []
        var backbone: [any Geometry3D] = []
        var face: [any Geometry3D] = []

        for piece in pieces {
            switch piece {
            case .snapFit:
                let headX = place(snapLayout.headX.length + 4)
                let insertX = place(snapInput.faceWidth)
                base.append(snapHead().translated(x: headX))
                backbone.append(placed(insert.backbone(), at: insertX))
                face.append(placed(insert.face(), at: insertX))
            case .spring:
                let springX = place(SprueHolderLayout(input).armWidth)
                base.append(spring().translated(x: springX))
            case .guides:
                let guideX = place(guideInput.width)
                let halves = guides()
                base.append(halves.a.translated(x: guideX))
                base.append(halves.b.translated(x: guideX))
            }
        }

        return (
            Union { for g in base { g } },
            Union { for g in backbone { g } },
            Union { for g in face { g } }
        )
    }

    /// The plate as named, colored parts, so that a slicer can give each material its own
    /// filament. The insert parts are present only when the snap fit is chosen.
    public func coloredPlate(
        of pieces: [TestPiece] = TestPiece.allCases, spacing: Double = 8
    ) -> any Geometry3D {
        let plate = plate(of: pieces, spacing: spacing)
        return Union {
            plate.base.inPart(name: "Test pieces (PETG)", color: input.baseColor)
            if pieces.contains(.snapFit) {
                plate.backbone.inPart(name: "Insert backbone (PLA)", color: input.backboneColor)
                plate.face.inPart(name: "Insert face (TPU)", color: input.faceColor)
            }
        }
    }
}

/// The pieces of the test plate.
public enum TestPiece: Sendable, CaseIterable {
    /// A jaw head on a plate, and a short insert for it.
    case snapFit
    /// One wavy spring between two blocks.
    case spring
    /// Two loose halves with arms and wings.
    case guides
}
```

`SprueHolderDesign` (Task 6) is used by `seatedSnapInsert()`, so if Task 9 runs before Task 6, replace that body with the placement written out by hand: the backbone and face of `snapInsert` translated to `(snapLayout.centerX, snapLayout.faceY(of: .a), snapLayout.ledgeTopZ)`, then `toOrigin`. Task 6 then keeps the same behavior through `SprueHolderDesign`.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `swift test --filter SprueHolderModelsTests.TestPieceTests 2>&1 | tail -30`
Expected: 16 tests pass. If the X slide test fails on `beyond`, the A arm is not bearing on the guide gap on that side: check that `slots[1]` (the B arm) has `gaps[0]` and `gaps[1]` (both the guide clearance) on its sides. If the Z test fails, check the wing's `raisedBottomZ` against the other half's arm tops.

- [ ] **Step 5: Print times**

Run: `swift run sprue-holder 2>&1 | tail -5` is not available until Task 10. Instead check the volumes: add `print` lines temporarily, or read them from the Task 10 page. Expected volumes are small: the snap head about 3 cm3, the insert about 1 cm3, the spring piece about 1.5 cm3, the guide halves about 8 cm3 together. These print in 10 to 30 minutes each.

- [ ] **Step 6: Stage**

```bash
git add Sources Tests
git status --short
```

Stop here. Do not commit.

---

### Task 10: Test models on the holder page

The holder page gets four more Model tabs, in the way the lidded bin has tabs for the bin, the lid and the assemblies. They share the page's parameters, so values tuned on a test piece are already the values the full holder uses. A tab can be reprinted on its own, so a piece is revised and reprinted without printing the others.

| Tab | Contents |
|---|---|
| Test plate | Every test piece in one print job |
| Test: snap fit | The jaw head and the insert |
| Test: spring | One spring between two blocks |
| Test: guides | The two loose guide halves |

**Files:**
- Modify: `Sources/sprue-holder/main.swift`
- Modify: `README.md`

**Interfaces:**
- Consumes: `TestPieceDesign.coloredPlate(of:)` and `TestPiece` (Task 9), the page from Task 7.
- Produces: four more models on the page.

- [ ] **Step 1: Add the models**

In `Sources/sprue-holder/main.swift`, after the "Assembly" model and before the closing brace of the `Project` body, add:

```swift
    // Test models: small pieces that print in minutes and check one mechanism each, with the
    // page's settings. They share every parameter above, so the pieces use the same values as
    // the full holder. Parameters that a piece does not read have no effect on it.
    let pieces = TestPieceDesign(input)

    await Model("Test plate") {
        pieces.coloredPlate()
    }

    await Model("Test: snap fit") {
        pieces.coloredPlate(of: [.snapFit])
    }

    await Model("Test: spring") {
        pieces.coloredPlate(of: [.spring])
    }

    await Model("Test: guides") {
        pieces.coloredPlate(of: [.guides])
    }
```

Also update the comment at the top of the file to list the four test models, and add one sentence to the page description in `Metadata`: "The Test tabs are small pieces that check the jaw connection, a spring and the arm guides before you print the full base."

- [ ] **Step 2: Build and run**

Run: `swift build 2>&1 | tail -10 && swift run sprue-holder 2>&1 | tail -15 && ls Models`
Expected: `Models/` also has `Test plate.3mf`, `Test: snap fit.3mf`, `Test: spring.3mf` and `Test: guides.3mf`. Open the plate (`open "Models/Test plate.3mf"`) and check by eye: a snap head on a plate, an insert lying face up, a spring between two blocks, and two separate guide halves with a visible gap, all in one row with space between them, and that it fits a 180 mm bed. If a tab with a single material complains about an empty part, check that `coloredPlate` leaves the insert parts out unless `.snapFit` is chosen. Report anything that looks wrong.

- [ ] **Step 3: Add the README section**

Add this section to `README.md`, before "Development":

```markdown
## Test models

The page has four extra tabs that print in minutes, each testing one mechanism with the page's
parameters. Print the test plate first, adjust the parameters, and print it again until the pieces
work. Each piece also has its own tab, so you can reprint just that one. Then print the full
holder with the same values.

| Tab | Tests | What to check |
|---|---|---|
| Test: snap fit | The jaw to base connection | The insert snaps in with a click, cannot be pulled out, and breaks at the neck under a hard twist. The stub then pushes out through the shaft. The TPU face bonds to the PLA, and the grooves are clean. |
| Test: spring | One wavy spring between two blocks | Squeeze it by the stroke plus the preload and release: it returns fully and does not crack. The full base has one spring per arm, all in parallel, so it is about that many times stiffer. |
| Test: guides | The arm clearances and the wings | The two halves are free, slide along the squeeze axis, rock only by the guide clearance sideways, and cannot be lifted off. |
| Test plate | All of the above | One print job. |

The snap head, the spring and the guide halves print in PETG, and the insert in PLA with a TPU face.
```

- [ ] **Step 4: Run the full suite**

Run: `swift test 2>&1 | tail -15`
Expected: all tests pass.

- [ ] **Step 5: Stage**

```bash
git add Sources Tests README.md
git status --short
```

Stop here. Do not commit.

---

### Task 11: Two-spring test piece, nozzle size and the spring grid layout

The spring test piece gets two parallel springs, which matches the base (one spring per arm, all in parallel). A new page parameter declares the nozzle size, and a pure-number `SpringGridLayout` decides the grid of spring samples: spring thickness in whole numbers of nozzle lines on one axis, base thickness on the other, both centered on a chosen value.

**Files:**
- Modify: `Sources/SprueHolderModels/SprueHolderInput.swift`, `SprueHolderLimits.swift`
- Create: `Sources/SprueHolderModels/NozzleSize.swift`, `Sources/SprueHolderModels/SpringGridLayout.swift`
- Modify: `Sources/SprueHolderModels/TestPieceDesign.swift`
- Create: `Tests/SprueHolderModelsTests/SpringGridLayoutTests.swift`
- Modify: `Tests/SprueHolderModelsTests/TestPieceTests.swift`, `SprueHolderInputTests.swift`

**Interfaces:**
- Produces:
  - `enum NozzleSize: String, CaseIterable, Sendable { case mm02 = "0.2", mm04 = "0.4", mm06 = "0.6", mm08 = "0.8" }` with `var diameter: Double` and `var displayName: String` ("0.2 mm" and so on). It conforms to Cadova's `ParameterChoice` (see `Cadovafinity/LiddedBin/Sources/LiddedBinModel/ParameterChoices.swift` for the pattern: a `displayName` property).
  - `SprueHolderInput` gains `nozzle: NozzleSize = .mm04`, `springGridWidthCenter = 0.8` (mm, the target spring thickness at the grid center), `springGridHeightCenter = 6.0` (mm) and `springGridHeightStep = 2.0` (mm). `SprueHolderLimits` gains `springGridWidthCenter = 0.4...2.4`, `springGridHeightCenter = 5.0...14.0`, `springGridHeightStep = 1.0...4.0`.
  - `SpringGridLayout(_ input: SprueHolderInput)` with `nozzle: Double`, `widthLines: [Int]`, `widths: [Double]` (lines times the nozzle diameter, rounded to 1e-9), `heights: [Double]`, `widthLabel(_ width: Double) -> String` ("w0.8") and `heightLabel(_ height: Double) -> String` ("t6.0"), both with one decimal.
  - `TestPieceDesign.springSample(beam: Double, height: Double) -> any Geometry3D`: two parallel springs between two blocks; `spring()` returns `springSample(beam: input.beamThickness, height: input.height)`.

**Rules (use these exactly):**
- Width lines: `c = max(2, Int((springGridWidthCenter / nozzle).rounded()))`, `k = min(2, c - 1)`, `widthLines = (c - k)...(c + k)`. So at 0.4 mm and a center of 0.8: lines 1, 2, 3 and widths 0.4, 0.8, 1.2. At 0.2 mm: lines 2 to 6, widths 0.4 to 1.2. At 0.6 mm: c = 2, widths 0.6, 1.2, 1.8. At 0.8 mm: c = 2 (center 0.8 rounds to 1, raised to 2), widths 0.8, 1.6, 2.4.
- Heights: three values `center - step`, `center`, `center + step`. `validated()` clamps `springGridHeightStep` to its range, then clamps `springGridHeightCenter` so that `center - step >= SprueHolderLimits.height.lowerBound` and `center + step <= SprueHolderLimits.height.upperBound`. With the defaults (4 to 15): the center range is 6 to 13. Set `SprueHolderLimits.springGridHeightCenter = 5.0...14.0` and let `validated()` do the exact clamp.
- Two-spring piece: the two end blocks are `2 * armWidth` wide (armWidth from `SprueHolderLayout(input)`), the spine thickness deep, and `height` tall. Spring i is centered at `armWidth * (0.5 + i)` for i = 0, 1, with the beam thickness `beam`, the page's spring length, waves and height, and an amplitude capped per beam: `min(input.waveAmplitude, max(0, (armWidth - beam) / 2 - 0.3))`.
- `validated()` must also clamp `springGridWidthCenter` to its limits.

**Tests (write them first):**
- `SpringGridLayoutTests`: the four nozzle cases above (widths and lines exactly); every width is a whole multiple of the nozzle (`abs(w / n - w.rounded() / n ...)`, check `lines * n`); the center width is the middle element; widths are strictly increasing and never below one nozzle width; heights at the defaults are [4, 6, 8]; `validated()` clamps an out-of-range height center so the three heights stay inside `SprueHolderLimits.height`; labels `widthLabel(0.8) == "w0.8"`, `widthLabel(1.0) == "w1.0"`, `heightLabel(4) == "t4.0"`, `heightLabel(6.5) == "t6.5"`.
- `SprueHolderInputTests`: the defaults are inside the new limits; `nozzle` defaults to 0.4 mm.
- `TestPieceTests` (update the existing spring tests): the spring piece is one solid with x extent `2 * armWidth` and y extent `2 * spine + springLength`; it contains two springs (a probe over each spring's x range and the middle of its length overlaps the piece: positive control; a probe between the springs at the same y does not); a sample at beam 1.6 weighs more than one at 0.8 for the same height; a sample's z extent equals its `height` argument.

- [ ] Write the failing tests, run them (RED), implement, run (GREEN), run the whole suite, stage with `git add`. No commits.

---

### Task 12: Spring grid with embossed labels

A `Test: spring grid` tab: a grid of two-spring samples, spring thickness varying along X and base thickness along Y, each sample labelled with raised text on its two end blocks: `w0.8` on one end and `t6.0` on the other.

**Files:**
- Modify: `Package.swift` (resources for `SprueHolderModels`)
- Create: `Sources/SprueHolderModels/SpaceMono-Bold.ttf` (see below), `Sources/SprueHolderModels/SpaceMono-OFL.txt`
- Modify: `Sources/SprueHolderModels/TestPieceDesign.swift`
- Modify: `Sources/sprue-holder/main.swift`
- Modify: `Tests/SprueHolderModelsTests/TestPieceTests.swift`
- Modify: `README.md`

**Interfaces:**
- Consumes: `SpringGridLayout`, `TestPieceDesign.springSample(beam:height:)` (Task 11).
- Produces: `TestPieceDesign.springGrid(spacing: Double = 6) -> any Geometry3D` (all samples in print position, front left corner at the origin, lowest point z = 0) and `springGridColored(spacing:) -> any Geometry3D` (one part named "Spring grid (PETG)" in the base color).

**Font:** the web customizer has no system fonts, so the text needs a font file bundled as a package resource, named explicitly with `Text(...).withFont(name, style:, from: url)` (read `Cadova.docc/WebCustomizer.md`, "Resources", in `.build/checkouts/Cadova`). Use Space Mono Bold (SIL Open Font License, monospaced). Download it with `curl -L -o Sources/SprueHolderModels/SpaceMono-Bold.ttf https://github.com/google/fonts/raw/main/ofl/spacemono/SpaceMono-Bold.ttf` and its license text from `https://github.com/google/fonts/raw/main/ofl/spacemono/OFL.txt` into `SpaceMono-OFL.txt`. If the download is blocked by the sandbox, stop and report BLOCKED with the exact error; do not substitute another source. In `Package.swift` give the `SprueHolderModels` target `resources: [.copy("SpaceMono-Bold.ttf")]` and `exclude: ["SpaceMono-OFL.txt"]`, and find the font with `Bundle.module.url(forResource: "SpaceMono-Bold", withExtension: "ttf")` (no subdirectory). Add one line to the README crediting Space Mono and its licence.

**Rules:**
- Grid order: columns are the widths (increasing along X), rows are the heights (increasing along Y). Each sample is `2 * armWidth` wide and `2 * spine + springLength` deep, placed at `i * (sampleWidth + spacing)` and `j * (sampleDepth + spacing)`.
- Labels: raised 0.6 mm above the top of each end block (the top is at the sample's own height), text size 3.5 mm, centered on the block. `widthLabel` on the lower block (y near 0) and `heightLabel` on the upper block. The text must fit the block (the check below). If the font fails to load natively, the build must fail loudly, not silently drop the labels.
- Every sample keeps the page's spring length, waves, amplitude (capped per beam) and the spine thickness; only the beam thickness and the height vary.

**Tests (write them first):**
- The grid has one connected solid per sample (count = widths x heights = 9 at the defaults) when the labels are on the blocks (the text fuses to the block top).
- Bounds: min x, y and z are 0 within 1e-6; the x extent equals `n * sampleWidth + (n - 1) * spacing`; the maximum z is the tallest sample's height plus the label height (8.6 at the defaults).
- Labels exist: the geometry over a block's top face (z from the sample height + 0.01 up to + 0.6) has positive volume for every sample, and a probe over the middle of the spring region at that height is empty (positive control that the test can tell the difference).
- The labels stay on their blocks: no label volume outside the block's x and y range.
- A grid with a different height center or a 0.2 mm nozzle changes the sample count and the sizes accordingly.
- The page models: `Test: spring grid` appears on the page as a Model with the part "Spring grid (PETG)" (check `swift run sprue-holder` writes `Models/Test: spring grid.3mf`).

**Page (main.swift):** add the parameters `Nozzle size` (the `NozzleSize` choice, description "The nozzle diameter. The spring grid steps the spring thickness in whole multiples of it, so each spring wall prints as complete lines."), `Spring grid thickness center` (mm, `SprueHolderLimits.springGridWidthCenter`, step 0.1), `Base thickness center` (mm) and `Base thickness step` (mm), read into `input`, and the model `Test: spring grid` showing `pieces.springGridColored()`. Update the header comment and the Metadata description sentence about the Test tabs, and add a "Spring grid" row to the README test table.

- [ ] Download the font first (report BLOCKED if you cannot), write the failing tests, run them (RED), implement, run (GREEN), run `swift run sprue-holder` and check the new 3MF exists and its vertex extents match the expected size, run the whole suite, stage with `git add`. No commits.

---


### Task 13: Insert print-readiness (plug, relief slots, hook clearance)

The final review found three print problems in the jaw insert. All three are inside `JawInsertDesign` and the layout's plug position, so they do not depend on the base redesign.

**Files:**
- Modify: `Sources/SprueHolderModels/JawInsertDesign.swift`, `SprueHolderLayout.swift`, `SprueHolderInput.swift`, `SprueHolderLimits.swift`, `BaseDesign.swift` (slot and void only if needed)
- Modify: the tests for these files; `Sources/sprue-holder/main.swift` (two new page parameters)

**Rules (use exactly):**
1. **Plug flush with the back face.** The insert's back face is at `y = insertThickness` in the insert frame. Today the plug is centered at `insertThickness / 2`. Print orientation puts the plug at printed z = insertThickness - y, so the plug currently floats 1.5 mm above the bed. Put the plug against the back: plug Y range = `[insertThickness - plugLength, insertThickness]` (plug center `insertThickness - plugLength / 2`) and the neck Y range `[insertThickness - neckThickness, insertThickness]`. In `SprueHolderLayout.plugCenterY(of:)` use `backY(of: .a) - plugLength / 2` for half A and `backY(of: .b) + plugLength / 2` for half B, so the slot in the head lines up. With this the printed plug sits on the bed (printed z from 0). Update `validated()`'s `plugFront` rule: the plug front edge is now `insertThickness - plugLength` behind the face, so the old rule `(headGap + preload/2 + plugClearance) / plugFront` becomes `insertThickness - plugLength >= headGap + preload / 2 + plugClearance`, that is `insertThickness * (1 - plugFraction) >= headGap + preload / 2 + plugClearance`; keep `insertThickness` at least `(headGap + preload/2 + plugClearance) / (1 - plugFraction)` and re-derive the existing test.
2. **Hook clearance.** The hook's flat top is at `z = -ledgeThickness` (flush with the ledge underside). Move it to `z = -(ledgeThickness + hookClearance)` with a new input `hookClearance = 0.15` (limits `0.0...0.5`, page parameter "Hook clearance", description "Gap between the hook's locking face and the underside of the ledge. It keeps the hooks from binding on a sagging underside."). The prong keeps passing through the ledge, and `reachDown` becomes `ledgeThickness + hookClearance + hookLength` so the hook keeps its length. Update every test that used `ledgeThickness + hookLength` for the plug depth (the plug extends to `-(ledgeThickness + hookClearance + hookLength)`), including `TestPieceTests` and `FitTests`, and the head's `hookRoom` in the layout (`hookLength + hookClearance + 1`).
3. **Relief slots so the prongs can flex.** Each prong must move inward 0.4 mm at the hook; with only the ledge thickness (2 mm) as its flexing length the strain is far above PLA's limit. Cut a relief slot around each prong going up into the backbone: a new input `reliefDepth = 4.0` (limits `0.0...8.0`, page parameter "Prong relief depth", description "How far the slots beside the prongs reach up into the insert. A longer relief lets the prongs flex further without cracking."). For z from 0 up to `reliefDepth` in the insert frame, remove from the backbone the material in the plug's Y range (`[insertThickness - plugLength, insertThickness]`) over three X intervals: the outer side of each prong (width `reliefWidth = 0.8`, from the prong's outer face outward) and the V gap between the prongs (the full `prongGap`). The prongs themselves continue up to z = `reliefDepth` as cantilevers from the body. The neck (thin along Y) now sits just above the ledge, at `z in [0, neckLength]`, and the relief slots cover `z in [neckLength, reliefDepth]`; if `reliefDepth <= neckLength` there are no slots. The face layer (Y below `faceLayer`) is never cut: assert plug Y range minimum is at least `faceLayer` (`validated()` must keep `insertThickness - plugLength >= faceLayer + 0.4`; raise `insertThickness` if needed).
4. Keep the hook ramp as it is (narrowing toward the tip).

**Tests (write first, observe RED):**
- Plug flush: in the insert frame, the backbone's plug bounds have max y equal to `insertThickness`; in print orientation the lowest printed z of the plug is 0 (the plug sits on the bed) and the neck is at the back.
- Layout: `plugCenterY` for both halves equals back minus or plus half the plug length; the slot in the head still passes the plug (the existing `an insert fits its pocket and plug slot with no overlap` fit tests in `FitTests` and `TestPieceTests` must still pass, both halves, and still have positive controls).
- Hook clearance: the hook's top is `hookClearance` below the ledge underside: a seated insert translated up by `hookClearance - 0.01` does not overlap the head; translated up by `hookClearance + 0.2` it does (positive control).
- Relief: the relief slots exist (volume of the backbone is smaller with `reliefDepth = 4` than with `reliefDepth = 0` by about the slot volume), the prongs stay connected to the body (one solid), and the face layer is intact (the face part's volume is unchanged).
- Ramp direction (a deferred finding): the width of the hook at a z just below the ledge clearance plane is larger than at a z just above the tip.
- `validated()` keeps `insertThickness - plugLength >= faceLayer + 0.4`.
- Update everything that depended on the old plug position; do not weaken assertions.

- [ ] Tests first (RED), implement, GREEN, whole suite, `swift run sprue-holder` still writes all the models, stage. No commits.

---

### Task 14: Heads that straddle the opposing arm, solid pad, no wings

The base's heads, pad and wings overhang the opposite half's arms, with thin gaps, so a print without supports would fuse the two halves. Rule: anything suspended over an opposing arm is a bar along X whose two ends sit on the two adjacent arms of its own half, bridging over the opposing arm between them. A head wider than one arm cannot be centered on its own arm, so the heads are asymmetric and the jaw center is the middle of the two central slots.

**Files:**
- Modify: `SprueHolderLayout.swift`, `BaseDesign.swift`, `TestPieceDesign.swift` (snap head), `SprueHolderInput.swift`, `SprueHolderLimits.swift`, `Sources/sprue-holder/main.swift`, and the tests for these files.

**Rules (use exactly):**
- **Central slots.** Let `p = slotCount / 2 - 1` and `q = slotCount / 2` (the two slots next to the middle). One is half A's and the other half B's.
- **Jaw center and common region.** `jawCenterX = (slots[p].lower + slots[q].upper) / 2` and the common region is `[slots[p].lower, slots[q].upper]`. Use `jawCenterX` everywhere the layout used `centerX` for the jaws, the pocket, the plug slot and the exit shaft.
- **Head spans.** The half that owns slot `p` has its head over `[slots[p].lower, slots[q + 1].upper]` (legs on the arms at `p` and `q + 1`, straddling slot `q`). The half that owns slot `q` has its head over `[slots[p - 1].lower, slots[q].upper]` (legs on `p - 1` and `q`, straddling slot `p`). This holds for every arm count from 2 to 5. A leg is the part of the head whose X range lies within its own arm's slot; the middle of the head is a bridge over the opposing arm with the hook-room clearance beneath it.
- **Posts.** Two posts per head, each over the head's footprint intersected with its leg's arm slot and with the arm's Y range, from the arm top up to the head bottom, minus the plug void (as now).
- **Pocket and face.** The pocket stays centered on `jawCenterX`. The maximum face width is `(slots[q].upper - slots[p].lower) - 2 * (headWall + pocketClearance)`: `validated()` clamps `faceWidth` to that (at the defaults 17.05 mm) and the default `faceWidth` becomes 16.0 (limits `10.0...60.0` stay; the clamp does the rest). Because the heads are asymmetric the head's wall on the side of its bridge is the whole span, not `headWall`; the pocket's side walls are the pocket's own `headWall` thickness on each side, which both lie within the head's span.
- **Thumbrest pad.** The pad becomes a solid block on the half's own arm in its post slot (the half's central slot: `p` or `q`): X range the slot, Y range `[0, padFront]` for half A (mirrored for B), Z from 0 to the raised top (`height + zClearance + thumbrestHeight`). It overhangs nothing: it stands on its own arm and its spine. The stop contact is unchanged: the pad front meets the opposite head's back wall; the pad's X range must overlap the opposite head's span (assert it).
- **Wings are removed from the base** (`wing(of:x:)` stays for the guides piece in Task 15). Remove `thumbrestOverhang` and `thumbrestWidth` from the input, the limits, `validated()`, the layout, the page and the tests, since nothing uses them any more. Keep `thumbrestHeight`.
- **Z clearance default 0.4** (limits stay `0.15...0.6`). Z lock for the base is the heads' straddle (the hook room is the Z play).
- **Snap head test piece:** `snapHead()` keeps the plate and the head, which now has two legs; the plate is under the legs and the whole footprint. No part of the piece is a cantilever. `plugVoid` and the exit shaft keep working with `jawCenterX`.
- `isFeasible` must check: each head's span is inside `[0, width]`, each head overlaps both its leg arms in Y by at least 2 mm, the pad's X range overlaps the opposite head's span, and `faceWidth` fits.

**Tests (write first, observe RED):**
- Layout numbers: for N = 2, 3, 4, 5 (validated inputs) `p`, `q`, the head spans, `jawCenterX`, the max face width and feasibility, with literal expected values at the defaults (center 34.725, heads [23.05, 58.475] and [11.525, 46.4], max face width 17.05).
- Geometry, for both halves and with positive controls: the base is one solid; the halves never touch except through the springs; each head is supported at both ends (the posts exist under both legs: probes through each leg overlap, a probe through the span between the legs at post height does not); the opposite arm passes under the head with the hook-room gap (the opposite body translated up by `hookRoom - 0.01` does not overlap the head, by `hookRoom + 0.2` it does); the pad is solid from the bed (a probe from z = 0 to the top over the pad overlaps) and nothing of the pad hangs over the opposite half (the opposite body lifted by `zClearance + 0.05` does not touch the pad).
- Fit tests: the insert seats, locks and releases as before (`FitTests`, `TestPieceTests`); the squeezed fit still holds; the pad stops against the opposite head's back wall at the stroke (as before).
- `validated()` clamps `faceWidth` and produces a feasible layout for every arm count.
- Page: remove the two parameters, keep the models, regenerate all 3MF files.

- [ ] Tests first (RED), implement, GREEN, whole suite, `swift run sprue-holder`, stage. No commits.

---

### Task 15: Guides test piece with bridges

The guides piece uses wings, which cantilever over the opposing arm. Replace them with X-direction bridges.

**Files:** `TestPieceDesign.swift`, `BaseDesign.swift` (remove `wing` and `raisedPlate` if nothing else uses them), `TestPieceTests.swift`.

**Rules:** with two arms per half (slots A0 B0 A1 B1), half A gets one bridge over slot 1 (the B0 arm) with its ends on the A0 and A1 arm tops, and half B gets one bridge over slot 2 (the A1 arm) with its ends on the B0 and B1 arm tops. A bridge is a bar along X: it covers the X range from the middle of its first leg arm to the middle of its second leg arm; its Y strip is 4 mm wide, inside the zone where both halves' arms exist, and the two bridges use different strips (A's near the A spine side of the overlap zone, B's near the B spine side, at least 2 mm apart). Its legs are solid from the leg arm top (z = height) up to the bridge top (`height + zClearance + thumbrestHeight`); the span over the opposing arm has its underside at `height + zClearance`. Nothing else hangs over the other half.

**Tests:** both halves are separate solids that do not touch; X play equals the guide clearance in both directions (as now); half A can slide along Y; the bridges trap the halves in Z by the Z clearance (as now, both directions); each bridge is supported at both ends (probes through the legs overlap the bridge, the opposing arm is under the span, the gap between the arm top and the bridge underside equals `zClearance`); no volume of one half lies over the other half except the bridges' spans.

- [ ] Tests first (RED), implement, GREEN, whole suite, `swift run sprue-holder`, stage. No commits.

---


### Task 16: Orbitron labels in every weight, 50 percent larger

The owner downloaded the Orbitron font family (SIL Open Font License) into `Sources/SprueHolderModels/Orbitron/` and wants it instead of Space Mono for the spring grid labels, with all its weights embedded and selectable on the page, and the lettering about 50 percent larger.

**Files:**
- Modify: `Package.swift`, `SprueHolderInput.swift`, `SprueHolderLimits.swift` (nothing if no range is needed), `TestPieceDesign.swift`, `Sources/sprue-holder/main.swift`, `Tests/SprueHolderModelsTests/TestPieceTests.swift`, `SprueHolderInputTests.swift`, `README.md`, `docs/superpowers/specs/2026-12-09-sprue-holder-design.md`
- Create: `Sources/SprueHolderModels/FontWeight.swift`; copies of the six static fonts at the root of the target: `Orbitron-Regular.ttf`, `Orbitron-Medium.ttf`, `Orbitron-SemiBold.ttf`, `Orbitron-Bold.ttf`, `Orbitron-ExtraBold.ttf`, `Orbitron-Black.ttf` (each copied from `Orbitron/static/`)
- Delete: `Sources/SprueHolderModels/SpaceMono-Bold.ttf`, `Sources/SprueHolderModels/SpaceMono-OFL.txt`

**Interfaces:**
- `enum FontWeight: String, CaseIterable, Sendable { case regular, medium, semiBold, bold, extraBold, black }` conforming to Cadova's `ParameterChoice` (see `NozzleSize.swift` for the pattern) with `displayName` ("Regular", "Medium", "SemiBold", "Bold", "ExtraBold", "Black"), `fileName` (the resource name without extension, for example "Orbitron-SemiBold") and `styleName` (the font's style as `withFont` needs it).
- `SprueHolderInput.labelWeight: FontWeight = .bold`.
- Page parameter "Label font weight" (the `FontWeight` choice, description "The weight of the Orbitron lettering on the spring grid labels. Heavier weights print more reliably at small sizes.").

**Rules:**
- **Font files:** the web customizer finds resources only without a subdirectory, so copy the six static files to the target root and list each as `.copy("Orbitron-<Weight>.ttf")` in `resources:`. Leave the owner's `Orbitron/` folder in place and `exclude: ["Orbitron"]` it (SwiftPM currently warns that 9 files are unhandled). Remove the Space Mono entries. Do not delete anything under `Orbitron/`. The variable font is not used.
- **Font name and style:** find each static font's real family and style names (a short `python3 -I` script reading the TrueType name table, or `fc-scan`) and use those in `withFont(_:style:from:)`. Put the verified names in `FontWeight.styleName`. Do not guess.
- **Fallback check:** if a weight's name or style does not match, Cadova may silently fall back to a system font. Add a test that guards against this: for the same string at the same size, the extruded label volume must strictly increase from Regular to Black across the six weights, and the bounding-box width must differ between the lightest and the heaviest weight.
- **Size:** the label size goes from 3.5 mm to 5.25 mm (50 percent larger). Orbitron is a wide face. Measure the real extents of the widest label the grid can produce (use the widest width and height label strings over the nozzle sizes and the height limits) for the widest weight (Black) and check that the lettering fits inside the end blocks (about 22.5 x 6 mm at the defaults) with at least 0.8 mm margin on every side. If a label does not fit, do not shrink the text silently: report the numbers.
- **Credits:** the README credit line changes to Orbitron (designed by Matt McInerney, SIL Open Font License 1.1, license text in `Sources/SprueHolderModels/Orbitron/OFL.txt`); the spec's mentions of Space Mono change to Orbitron, and its Test models section notes that the label weight is a page parameter. Keep the label height 0.6 mm and the other label rules.

**Tests (write first, observe RED where it applies):** `FontWeight` cases, display names, file names and style names; every weight's resource file exists in the bundle; the label fit tests with the new size and each weight; the fallback check above; the grid still has one solid per sample for every weight; the page writes `Models/Test: spring grid.3mf` and `swift build` shows no unhandled-file warning.

- [ ] Implement, GREEN, whole suite, `swift run sprue-holder`, stage. No commits.

---


### Task 17: Range controls for the spring grid

Both axes of the spring grid are set by ranges. The base thickness axis takes a starting thickness, an ending thickness and the number of variations (instead of a center and a step). The spring thickness axis takes a minimum and a maximum number of nozzle lines, and the thickness is calculated as the line count times the nozzle diameter (instead of a center thickness).

**Files:**
- Modify: `SprueHolderInput.swift`, `SprueHolderLimits.swift`, `SpringGridLayout.swift`, `Sources/sprue-holder/main.swift`, `Tests/SprueHolderModelsTests/SpringGridLayoutTests.swift`, `SprueHolderInputTests.swift`, `TestPieceTests.swift`, `README.md`, `docs/superpowers/specs/2026-12-09-sprue-holder-design.md`

**Rules (use exactly):**

*Spring thickness axis*
- Remove `springGridWidthCenter` (input, limits, `validated()`, layout, page, tests, docs). Add `springGridMinLines = 1` and `springGridMaxLines = 3` (limits `1...8`).
- `validated()` clamps both to their limits, raises `springGridMaxLines` to at least `springGridMinLines`, and then lowers `springGridMaxLines` (never below `springGridMinLines`) so that the thickest spring `springGridMaxLines * nozzle` is at most `armWidth - 1.0` mm, where `armWidth` comes from `SprueHolderLayout` of the already validated width and arm count (a wall must fit in its arm). If even the minimum does not fit, lower `springGridMinLines` to the largest count that fits (at least 1).
- `SpringGridLayout.widthLines` is `springGridMinLines...springGridMaxLines` (one column for every line count in the range), and `widths` is each line count times the nozzle diameter, rounded to 1e-9. At the defaults and a 0.4 mm nozzle that is 0.4, 0.8 and 1.2 mm (the same grid as before).
- Page parameters: "Spring thickness minimum" and "Spring thickness maximum" (unit "lines", `SprueHolderLimits.springGridMinLines` and `springGridMaxLines`). Descriptions: minimum "The fewest nozzle lines in a spring wall. The spring thickness is the number of lines times the nozzle diameter."; maximum "The most nozzle lines in a spring wall. The grid has one column for every line count from the minimum to the maximum."

*Base thickness axis*
- Remove `springGridHeightCenter` and `springGridHeightStep` (input, limits, `validated()`, layout, page, tests, docs). Add `springGridHeightStart = 4.0`, `springGridHeightEnd = 8.0` (both limited to `SprueHolderLimits.height`, 4 to 15 mm) and `springGridHeightCount = 3` (limits `1...6`). The defaults give the same heights as before: 4, 6 and 8 mm.
- `validated()` clamps all three to their limits and raises `springGridHeightEnd` to at least `springGridHeightStart`.
- `SpringGridLayout.heights`: with a count of 1, or when start equals end, the single value `start`. Otherwise `count` values evenly spaced from `start` to `end` inclusive, each rounded to the nearest 0.1 mm so the label shows the printed value, with duplicates removed (a very small range with many variations yields fewer values). They are in increasing order.
- Page parameters: "Base thickness start" (mm, step 0.5), "Base thickness end" (mm, step 0.5) and "Base thickness variations" (count, `1...6`) replace "Base thickness center" and "Base thickness step". Descriptions: start and end "The first and last base thickness in the spring grid, which is also the height of the blocks and the springs"; variations "How many base thicknesses the grid has, spaced evenly from the start to the end".

*Both*
- The grid's samples, labels and size follow the new ranges (columns = widths, rows = heights). The `Nozzle size` parameter stays.
- Docs: the spec's "Test: spring grid" bullet and the README's test table describe the new controls (the spring thickness axis runs from a minimum to a maximum line count at the chosen nozzle; the base thickness axis from a start to an end in the chosen number of variations).

**Tests (write first, observe RED):**
- Widths: at the defaults, nozzle 0.4 gives [0.4, 0.8, 1.2]; nozzle 0.2 gives [0.2, 0.4, 0.6]; 0.6 gives [0.6, 1.2, 1.8]; 0.8 gives [0.8, 1.6, 2.4]; min 2 and max 5 at 0.4 give [0.8, 1.2, 1.6, 2.0]; min equal to max gives one column; max below min is raised; the arm-width cap lowers the maximum on a narrow arm (use a validated narrow base and assert the thickest spring is at most `armWidth - 1.0`); all widths are whole multiples of the nozzle (assert `lines * nozzle`), strictly increasing, and labels are stable ("w0.4", "w1.2").
- Heights: defaults give [4, 6, 8]; count 1 gives [start]; count 2 gives [start, end]; 4 variations from 4 to 9 give [4.0, 5.7, 7.3, 9.0]; start equal to end gives one value; end below start is raised so the result is one value; a tiny range with many variations has no duplicates and stays increasing; all values lie within the height limits.
- `validated()` clamps the new fields, and the old fields no longer exist (the code compiles without them).
- The grid's column and row counts and size follow the ranges: with 5 line counts and 5 variations from 4 to 12 the grid has 25 samples, 5 columns and 5 rows, and its x and y extents equal the sums of the sample sizes plus the spacings; the sample count is widths times heights.
- Labels show the rounded values (`t5.7`).

- [ ] Tests first (RED), implement, GREEN, whole suite, `swift run sprue-holder`, stage. No commits.

---


### Task 18: Constant-thickness springs and line-width-based wall thickness

A slicer preview of the spring grid showed two defects. The spring beam was built with a constant horizontal thickness, so across its path the wall is thinner where the wave is steep (about 0.6 mm at 1.2 mm nominal, about 0.2 mm at 0.4 mm nominal), thick at the peaks and thin on the flanks; a one-line spring therefore prints nothing on the flanks. And the grid used "lines x nozzle diameter" for the wall thickness, but slicers print lines wider than the nozzle (Bambu Studio's default outer wall is 0.42 mm and inner wall 0.45 mm on a 0.4 mm nozzle), so the line counts did not match what the slicer produces.

**Files:**
- Modify: `Sources/SprueHolderModels/SpringDesign.swift`, `SprueHolderInput.swift`, `SprueHolderLimits.swift`, `SpringGridLayout.swift`, `TestPieceDesign.swift`, `Sources/sprue-holder/main.swift`, `README.md`, `docs/superpowers/specs/2026-12-09-sprue-holder-design.md`, and the tests that cover them (`SpringDesignTests`, `SpringGridLayoutTests`, `SprueHolderInputTests`, `TestPieceTests`, `SizeMatrixTests`, `BaseDesignTests` where they use the spring)

**Rules (use exactly):**
1. **Constant true thickness.** The spring beam is the centerline sine curve stroked with a constant width (use Cadova's curve stroke: read `Abstract Layer/Operations/Offsetting/StrokeCurve.swift` and `Stroke.swift` in `.build/checkouts/Cadova/Sources/Cadova`; if stroking a `ParametricCurve` is not suitable, build the beam as the union of per-segment rectangles with round joints, which is also constant width). The beam's thickness is measured across its path everywhere. The ends must still fuse into the arm tip and the spine: extend the centerline straight along x = 0 for a short distance beyond y = 0 and y = length and trim the result with a rectangle so the ends are flat at y = -0.02 and y = length + 0.02 as before. The local frame (centered on x = 0, y from 0 to the length, z from 0 to the height) is unchanged.
2. **Amplitude cap for a constant-width beam.** A constant-width beam self-intersects where the centerline's radius of curvature is below half the thickness. The centerline `x = A sin(2 pi w y / L)` has minimum radius `1 / (A k^2)` with `k = 2 pi w / L`. `SpringDesign` (or a helper used by `validated()` and by the per-beam cap in the grid and spring pieces) must limit the amplitude to `A <= 1 / ((thickness / 2 + 0.3) * k^2)` (keeps at least 0.3 mm of inner radius), in addition to the existing arm-width cap. `validated()` applies it to `waveAmplitude` using `beamThickness`; `springSample` and the grid apply it per beam (their beams vary). Change the default `waveAmplitude` from 2.0 to 1.3 so the default input is already inside the cap at beam 1.2, 14 mm, 2 waves (the cap there is about 1.38), and check with a test that the default input validates unchanged. The lower amplitude limit 0.5 stays; if the cap falls below it, the cap wins (state this in the spec's amplitude row).
3. **Line width.** Add `lineWidth` to the input as a fixed-point override: `lineWidth = 0.0` means automatic, limits `0.0...1.2`; the effective line width is `lineWidth` when it is above 0, otherwise `(1.05 * nozzle diameter)` rounded to 0.01 mm (0.2 gives 0.21, 0.4 gives 0.42, 0.6 gives 0.63, 0.8 gives 0.84). Expose it as `SprueHolderInput.effectiveLineWidth` or on `SpringGridLayout`. Page parameter "Line width" (unit mm, step 0.01, range `SprueHolderLimits.lineWidth`, description "The width of one printed line of a spring wall. 0 means automatic: 1.05 times the nozzle diameter, which is 0.42 mm for a 0.4 mm nozzle. Set it to your slicer's wall line width if it differs."). The page's "Nozzle size" description is updated: it now sets the automatic line width.
4. **Grid widths.** `SpringGridLayout.widths` become `lines * effectiveLineWidth` (rounded to 1e-9), so a one-line spring is one printed line wide, two lines two, and so on. At the defaults and a 0.4 mm nozzle: 0.42, 0.84, 1.26 mm. The arm-width cap (`armWidth - 1.0`) uses these widths. The grid labels show two decimals: `w0.42`, `w0.84`, `w1.26`, `t6.0` stays one decimal (`t` labels are heights). Update `widthLabel` and every test that expects one decimal. Check the labels still fit the end blocks with at least 0.8 mm margin at the widest weight (Black, 5.25 mm); report the measured widest label.
5. **Base beam thickness.** The page's "Beam thickness" parameter step becomes 0.01 (so a grid value such as 0.84 can be entered); `SprueHolderLimits.beamThickness` stays.
6. **Docs.** The spec: the spring is a constant-thickness beam along its path; the spring thickness axis of the grid is lines times the line width; the Springs table amplitude default (1.3) and note about the cap; the "Line width" parameter; the label format. The README grid row and parameters. Remove the "thickness measured along X" statements from the spec, README and the doc comments (the thickness is now the true wall thickness).

**Tests (write first, observe RED):**
- `SpringDesignTests`: the beam's width across its path is constant: sample points along the centerline and assert the local width (the distance between the two outline edges measured along the normal) is within 0.02 mm of the nominal thickness at the peak, the zero crossing and the steepest flank, for beam 0.42, 0.84 and 1.26; the beam is one solid; the spring spans its length and ends are flat at y = -0.02 and y = length + 0.02; the x extent is amplitude plus half the thickness (the beam is no longer wider at the peak than the nominal thickness: peak half-width is thickness/2); volume is within 3 percent of `thickness * path length * height` for a thin beam (a check that the thickness really is constant: with the old horizontal-thickness beam this fails); more waves make a longer beam (surface area) as before.
- Amplitude cap: the capped amplitude for a 1.2 mm beam at 14 mm and 2 waves is about 1.38 (assert within 0.01 against the formula); validated() leaves the default input's amplitude at 1.3 and lowers a requested 3.0 to the cap; a thick beam (2.4 mm) lowers it further; the cap never falls below 0.0; the spring still builds as one solid at the capped values for beam 0.42 to 2.4 mm (no self-intersection: one solid, positive volume close to thickness times path length times height within 5 percent).
- Line width: `effectiveLineWidth` for each nozzle at override 0 (0.21, 0.42, 0.63, 0.84), and an override of 0.45 wins; grid widths at the defaults are [0.42, 0.84, 1.26]; with nozzle 0.6 and lines 1 to 3 [0.63, 1.26, 1.89]; labels `w0.42`, `w0.84`, `w1.26`, `t6.0`.
- Grid: sample count and sizes follow the new widths; labels still fit their blocks at every weight and at the widest label; the existing grid-size assertions are recomputed from the layout (the grid's x extent changes only through the sample widths, which do not depend on the spring thickness, so the default grid size stays 79.65 x 90 x 8.6 mm unless the block depth changes: say what you measured).
- The base: the springs in `BaseDesign` use the same constant-width beam; the base is still one solid and the halves still never touch except through the springs (the existing tests); the exit shaft clearance from the spring root at the capped amplitude (the cap is now lower, so the earlier worry about the spring root entering the shaft shrinks: add a test for the maximum capped amplitude at the default arm width that the spring beam stays outside the exit shaft footprint at the arm tip).

- [ ] Tests first (RED), implement, GREEN, whole suite, `swift run sprue-holder`, report the grid's extents and the widest label, stage by file name (never `git add -A`, never `Package.resolved`). The controller commits.

---


### Task 19: Serpentine springs

The wavy sine spring is replaced by a serpentine (meander): straight strokes along X joined by round U-turns, like the folded springs sold for printed compression springs. Reasons: every stroke is a straight beam spanning the whole arm width, so the strain for a given squeeze is about eight times lower than the sine's (an estimate of 3 to 4 percent against about 24 percent at the defaults); the wall has a constant thickness by construction, so a one-line spring is one straight printed line; and the wall thickness maps directly to line counts.

**Files:**
- Modify: `Sources/SprueHolderModels/SpringDesign.swift`, `SprueHolderInput.swift`, `SprueHolderLimits.swift`, `BaseDesign.swift` (`springs`), `TestPieceDesign.swift` (`springSample`, `springGrid`), `SpringGridLayout.swift`, `Sources/sprue-holder/main.swift`, `README.md`, `docs/superpowers/specs/2026-12-09-sprue-holder-design.md`, and the tests that cover them (`SpringDesignTests`, `SpringGridLayoutTests`, `SprueHolderInputTests`, `TestPieceTests`, `SizeMatrixTests`, `BaseDesignTests`, `SprueHolderLayoutTests` where they use `waves`, `waveAmplitude` or the old amplitude cap)

**Rules (use exactly):**
1. **Shape.** `SpringDesign(thickness: t, length: L, width: W, folds: n, height: h)`. Local frame as before: centered on x = 0, y from 0 to `L`, z from 0 to `h`. There are `n` straight strokes of thickness `t` along X, each spanning `W` (x from `-W/2` to `W/2`), stacked along Y with equal gaps `g = (L - n * t) / (n - 1)` between them: stroke i occupies y in `[i * (t + g), i * (t + g) + t]`. Consecutive strokes are joined alternately at the right end and the left end by a U-turn of thickness `t`: a half ring whose centerline radius is half the stroke pitch (`(t + g) / 2`), so the inner radius is `g / 2` and the outer radius `g / 2 + t`; the outer edge of a turn is flush with the stroke ends at `x = +-W/2`. Build it as one 2D shape (Cadova's stroke of a centerline polyline with round joins, or strokes plus half-annuli unioned) extruded by `h`. The first stroke and the last stroke are flat at y = -0.02 and y = L + 0.02 (extend each by the fuse of 0.02 mm so they fuse into the arm tip and the spine, as before). `n` is at least 2.
2. **Parameters.** Remove `waves` and `waveAmplitude` everywhere (input, limits, `validated()`, layout and design code, the amplitude cap from Task 18, page, tests, docs). Add `folds` (default 6, limits `2...16`, page parameter "Folds", unit "folds", description "The number of straight strokes in each serpentine spring. More folds make a softer spring with more travel. The count is lowered automatically when the folds would touch before the full squeeze.") and `springMargin` (default 0.5 mm, limits `0.2...3.0`, page parameter "Spring edge margin", description "How far the spring strokes stop short of the edge of their arm"). The stroke span is `W = armWidth - 2 * springMargin`. Change the default `beamThickness` from 1.2 to 0.84 (two printed lines of 0.42 mm) and keep its limits. Keep the line width parameter and the grid rules from Task 18.
3. **No bottoming.** The gaps close as the base is squeezed: the sum of the gaps, `L - n * t`, must be at least the full squeeze (`stroke + preload`) so the folds do not touch. `validated()` lowers `folds` to the largest count with `n * t + (stroke + preload) <= L` (at least 2), and raises `springLength` (within its limit) when even two folds do not fit. Keep the existing rule that `springLength >= (stroke + preload) / 0.6`. At the defaults (beam 0.84, spring length 14, stroke 6, preload 1.5, folds 6): `L - n t = 8.96 >= 7.5` so 6 folds stay and each gap is 1.79 mm; the default input must validate unchanged (assert it). The per-beam fold cap also applies in the spring grid and the spring test piece: a sample with a thicker beam may get fewer folds; the grid reports the folds in the report text only (labels stay `w` and `t`).
4. **Squeezed springs.** `BaseDesign.springs(squeezed:)` builds each spring with length `L - squeezed` and the same fold count, so the gaps shrink and the strokes keep their thickness; at the full squeeze (`stroke + preload`) the gap is `(L - squeezed - n t) / (n - 1) >= 0` with the rule above. Keep the existing squeezed-base tests passing.
5. **Where the spring sits.** One spring per arm, centered on the arm, strokes spanning `armWidth - 2 * springMargin`; the first stroke fuses into the arm tip across its full width and the last into the spine across its full width. Check that the spring stays inside its slot (x within the slot), so it never touches the other half's arms (the guide gaps are 0.25 mm).
6. **Docs.** The spec's Springs table (remove Waves and Wave amplitude, add Folds, Spring edge margin, beam default 0.84, the no-bottoming rule), the spec text about "wavy" springs and the "sketch" (the spring is a serpentine), the README, the page descriptions and doc comments. The spec's Test models section: the spring pieces are serpentine. No em dashes, no references to earlier drafts.

**Tests (write first, observe RED):**
- `SpringDesignTests`: one solid; the bounds (x extent `W`, y from -0.02 to `L + 0.02`, z `h`); the gap formula; the number of strokes equals `folds` (slice the spring along y at each stroke's centerline and count solid runs, or probe each stroke's mid-point is solid and each gap's mid-point is empty, with `n` solid probes and `n - 1` empty ones); the stroke thickness is constant (the stroke mid-sections have width `t` within 0.01 mm; the U-turn mid-section also has thickness `t` measured across the path); the volume is within 5 percent of `(n * (W - t) + (n - 1) * pi * (t + g) / 2) * t * h`; the turns alternate sides (probe the left end between strokes 0 and 1 is empty-solid pattern: right end joined between 0 and 1, left end between 1 and 2); `folds` 2 works (one U-turn); a thick beam (2.4 mm) with 4 folds still builds as one solid.
- Compression: at squeeze `stroke + preload` the compressed spring (built with `L - squeezed`) is still one solid and its gaps are at least 0.1 mm (derive from the formula and check by a probe in the gap mid-point being empty).
- `validated()`: default input unchanged (folds 6, beam 0.84, margin 0.5); a thick beam lowers the folds as the rule says (assert the exact count from the formula); two folds that do not fit raise `springLength`; `springMargin` and `folds` are clamped; `waves` and `waveAmplitude` no longer exist (the code compiles without them).
- Grid and spring piece: still 9 samples at the defaults, the same grid size (79.65 x 90 x 8.6 mm unless the block depth changed: report), sample solids, labels unchanged; a thick beam sample has fewer folds; the two-spring piece is one solid with two springs (probes over each spring's strokes overlap, a probe between the two springs does not).
- Base: still one solid for N = 2 to 5 (the existing matrix), halves never touch except through the springs, exit shaft clear of the spring (the springs start beyond the arm tip), squeezed base is still one solid at the full squeeze.
- Strain regression: add a test `SpringDesign.estimatedStrain(...)` or a documented helper computing the estimate `3 * t * delta_per_gap / spanLength^2` (state its derivation in a comment), and assert at the defaults it is below 5 percent and for the old sine geometry estimate (compute from the same formula's sine equivalent is not required): the point is only that the default serpentine is below the PETG limit by this estimate. Put the helper where the spec can cite it.

- [ ] Tests first (RED), implement, GREEN, whole suite, `swift run sprue-holder`, report the default Base.3mf and Test plate.3mf sizes and the spring grid size, stage by file name (never `git add -A`, never `Package.resolved`). The controller commits.

---


### Task 20: Parts glossary and the overall labeled diagram

First step of the help diagrams. A single glossary of canonical part names, so every document, diagram and parameter help refers to the holder's parts the same way, and one overall diagram (an SVG sheet) that labels all of the parts with numbers matching the glossary. Later tasks add one diagram per page parameter and a `?` popover in the customizer; those reuse the glossary and the drawing code from this task.

**Files:**
- Create: `Sources/SprueHolderModels/Diagrams/Glossary.swift`, `Sources/SprueHolderModels/Diagrams/SVG.swift`, `Sources/SprueHolderModels/Diagrams/OverviewDiagram.swift`
- Create: `Sources/sprue-holder-diagrams/main.swift`; modify `Package.swift` (executable product and target `sprue-holder-diagrams`, with `SprueHolderModels` as a dependency, no Cadova needed unless the library requires it)
- Create (generated, committed): `docs/diagrams/overview.svg`, `docs/glossary.md`
- Create: `Tests/SprueHolderModelsTests/GlossaryTests.swift`, `OverviewDiagramTests.swift`
- Modify: `README.md` (a short "Diagrams and glossary" section), `docs/superpowers/specs/2026-12-09-sprue-holder-design.md` (a "Glossary" subsection naming the parts the same way)

**Glossary (`HolderPart`, an enum with `CaseIterable`):** each case has `number` (1...N, contiguous, in the order below), `name` (the canonical display name), `group`, `codeName` (the type, property or layout member it corresponds to) and `summary` (one sentence). The canonical names and groups (use these exact names):

*Base (PETG)*
1. Base: the whole PETG print, one piece.
2. Half A: one E-shaped half, spine at the front edge (low Y).
3. Half B: the other E-shaped half, spine at the back edge (high Y).
4. Spine: the bar that joins the arms of a half.
5. Arm: one of the fingers of a half; the arms of the two halves interleave.
6. Guide gap: the tight gap beside an arm that holds the halves in line along X.
7. Relief gap: the wider gap on the other side of an arm.
8. Pad: the raised thumbrest block on a half's central arm; it also stops the squeeze against the other half's jaw head.

*Spring (one per arm)*
9. Spring: the serpentine flexure between an arm tip and the opposite spine.
10. Stroke: one straight run of the serpentine, along X.
11. Turn: the round U-turn joining two strokes.
12. Fold gap: the gap between two neighbouring strokes; it closes as the base is squeezed.

*Jaw head (one per half)*
13. Jaw head: the raised bracket that holds a jaw insert.
14. Leg: the end of a jaw head that stands on an arm of its own half.
15. Bridge: the part of a jaw head that spans over the opposing arm.
16. Back wall: the wall of a jaw head behind the insert; the opposite pad stops against it.
17. Ledge: the floor of the pocket; the plug passes through it and the hooks lock under it.
18. Pocket: the space in a jaw head where the insert seats, open at the top and the front.
19. Plug slot: the slot in the ledge that the plug passes through.
20. Hook room: the clearance under a jaw head for the plug's hooks.
21. Exit shaft: the shaft through the arms under the plug slot, so a broken plug stub can fall out.

*Jaw insert (PLA with a TPU face)*
22. Jaw insert: one clamping jaw; two identical inserts per holder.
23. Backbone: the PLA body of the insert.
24. Face: the soft TPU clamping layer on the insert.
25. Groove: a vertical or horizontal groove in the face.
26. Plug: the snap fastener at the bottom of the insert.
27. Prong: one of the two flexible arms of the plug.
28. Hook: the barb at the end of a prong that locks under the ledge.
29. Neck: the thin section where an overloaded insert breaks.
30. Relief slot: the slot beside a prong that lets it flex.

*Motion*
31. Squeeze axis: the Y direction along which the halves move together.
32. Clamp gap: the gap between the two jaw faces; squeezing opens it.

`docs/glossary.md` is generated from the enum (a table: number, name, group, code name, summary) by the new executable; it begins with a one-line note that it is generated and must not be edited by hand.

**Overall diagram (`overview.svg`):** one SVG sheet, about 1400 x 1000 px, white background, system-independent fonts (use `font-family="Helvetica, Arial, sans-serif"`), with:
- a title "SprueHolder: parts of the holder";
- **View 1, top view of the base at default settings** (X right, Y up, drawn from `SprueHolderLayout` of `SprueHolderInput.defaults.validated()` at a fixed scale of 8 px per mm): the two spines and the arms of half A (blue, `#4C78C8`) and half B (orange, `#E08A2E`), the guide and relief gaps drawn to scale (exaggerate nothing: they are thin, so callouts with leader lines point at them), the springs drawn as the real serpentine (a path of the centerline with `stroke-width` equal to the beam thickness times the scale, round joins, so it is the true shape), the two jaw heads (translucent purple `#8E5CC8` over the arms with the legs darker), the pad blocks, the exit shaft footprints (dashed), the jaw faces (a thick line at the clamp gap) and a squeeze-axis arrow pair;
- **View 2, side section along X at the plug position** (section through the plug, X right, Z up, same scale): the arms, a leg on each side, the bridge with its hook room beneath, the ledge, the pocket with the insert seated, the plug passing through the slot with its hooks under the ledge, the exit shaft below;
- **View 3, the jaw insert, front (face) view and side view** at the same scale: the backbone (light gray `#C9CED6`), the face (red `#D1495B`), the grooves, the plug with its two prongs, hooks, neck and the relief slots;
- numbered callouts (a white circle with the number, a thin leader line to the part) for every glossary part that is visible in a view (at least one callout per part 1 to 32 across the sheet; put "Squeeze axis" and "Clamp gap" on the top view);
- a legend listing "number name" for all glossary parts grouped by their group, in a column at the right, using the names from the glossary only.
Every dimension in a view is computed from the layout and the input (heads, legs, bridge, pad, shaft, plug, ledge, hook room, etc.), not typed in, so the diagram follows the model if the defaults change. Text is at least 12 px. Callout labels and the legend must not overlap each other (check with simple bounding boxes in a test). Use only the colors named above plus neutral grays and black for lines and text.

**Executable `sprue-holder-diagrams`:** writes `docs/diagrams/overview.svg` and `docs/glossary.md` (the output directory is the first argument, default `docs`), logs what it wrote, and exits non-zero on any error.

**Tests (write first, observe RED):**
- Glossary: numbers are 1...32 contiguous and unique, names are unique and non-empty, every group is one of the five, `codeName` and `summary` are non-empty, and the generated glossary markdown contains every name and number.
- Overview: the SVG is well-formed XML (parse it with `XMLParser`); it contains a callout for every part number 1...32 (a `data-part="N"` attribute on each callout group); each callout's number and legend entry use the glossary's name; the legend has exactly 32 entries; callout circles and legend labels do not overlap (bounding boxes); every callout anchor lies inside the SVG canvas; the title is present; no text element has a font size below 12.
- Derived from the layout: the top view's spring path has `stroke-width` equal to `beamThickness * 8` (within 0.01), the jaw head rectangles' x and width equal the layout head spans times 8 (within 0.01), the pad and exit shaft rectangles follow the layout (assert at least the head and the pad), the plug in the section view has the prong thickness and gap from the input; changing the input (for example `faceWidth` or `springLength`) changes the corresponding SVG numbers (a control).
- Drift: the committed `docs/diagrams/overview.svg` and `docs/glossary.md` equal what the code generates now (the test finds the repository root from `#filePath` and compares; if the files are missing the test fails with the command to regenerate).
- The `sprue-holder-diagrams` executable builds and runs (`swift run sprue-holder-diagrams` writes both files; check they exist).

**Visual check (required):** render the SVG to an image and look at it: `qlmanage -t -s 1600 -o /tmp/sprue-diagram docs/diagrams/overview.svg` writes a PNG you can open with the Read tool. Look for: overlapping labels, leader lines crossing parts confusingly, a part that cannot be recognised, text too small, clipped content. Iterate until the sheet is clear, then report what you checked and attach nothing else. If `qlmanage` cannot render the SVG here, say so and say how you checked it instead (do not claim a visual check you did not make).

- [ ] Tests first (RED), implement, GREEN, whole suite, run `swift run sprue-holder-diagrams`, render and inspect, stage by file name (never `git add -A`, never `Package.resolved`). The controller commits.

---


### Task 21: Cadova fork: parameter sections, a generic `help:` popover, collapsible fields

Work happens in a separate repository, the owner's fork of Cadova, cloned at `/Users/shinohara/Downloads/3D Printing/Cadova/My Model Projects/Cadova-fork` (remote `git@github.com:XeresRazor/Cadova.git`, branch `help-and-sections`, created from `main` at the Cadova 1.3.0 commit `aac510f9`; local identity XeresRazor, signing off). The fork has no tags. The SprueHolder package keeps depending on tomasf's Cadova 1.3.0 until the fork's branch is pushed; during development the SprueHolder package is pointed at the fork with `swift package edit Cadova --path ../Cadova-fork` (a local override, not committed).

**Why:** the customizer page shows a parameter's description as plain text and has no grouping, collapsing, images or popovers. Cadova's "groups" apply to models (tab titles and menu sections), not to parameters. The page's `updateParameters` reconciliation inserts and removes fields directly in the form, so the page cannot be changed from outside; grouping and help need the template itself.

**Files (in the fork):**
- Modify: `Package.swift` (disable the prebuilt binary), `Sources/Cadova/Abstract Layer/Environment/Parameter.swift`, the file(s) that serialize a parameter for the page (find where `description`, `minimum`, `maximum`, `step`, `unit` are encoded: search Sources and Plugins for the parameter JSON), `Plugins/GenerateCustomizer/Template/customizer.js`, `Plugins/GenerateCustomizer/Template/index.html` (styles and markup), `Sources/Cadova/Cadova.docc/WebCustomizer.md`
- Create: `Plugins/GenerateCustomizer/Template/sections.js` (pure grouping and filtering logic), tests (Swift tests for the API and encoding in `Tests`, and `node --test` tests for `sections.js` next to it)

**Rules (use exactly):**
1. **Binary distribution off.** On macOS a dependent of Cadova uses tomasf's prebuilt 1.3.0 XCFramework (see the manifest's "Binary distribution" comment), which would ignore the fork's source changes. Make the fork build from source everywhere: set `binaryChecksum` to a string of zeros (the manifest's own documented placeholder: "makes this manifest fall back to a source build") and update the comment above it to say the fork builds from source because it changes the API. Do not touch the other manifest logic.
2. **API.** Add two optional arguments to every `Parameter` initializer, after `description`: `section: String? = nil` and `help: ParameterHelp? = nil`. `ParameterHelp` is a public `Sendable` struct with `text: String?`, `image: String?` (a package resource file name such as "folds.svg", or an absolute URL starting with `http://` or `https://`) and `imageAlt: String?`. It is `ExpressibleByStringLiteral` (a literal is text only) and has `static func image(_ name: String, alt: String? = nil) -> ParameterHelp` and `static func text(_ text: String) -> ParameterHelp`; and `init(text: String? = nil, image: String? = nil, alt: String? = nil)`. An empty `ParameterHelp` (no text, no image) is treated as nil. Document the API with DocC comments and an example.
3. **Encoding.** The parameter description sent to the page (the JSON the template reads as `parameter`) gets `section` (a string) and `help` (an object with `text`, `image`, `alt`, each only when set). Parameters without them encode exactly as before (no new keys), so existing customizers are unaffected. Two parameters that differ only in `section` or `help` are still the same parameter for sharing values between models (check how parameter identity is derived, `key`, and do not change it).
4. **Page sections.** In the template, fields are grouped by `parameter.section` in order of first appearance. Parameters without a section stay together in an unnamed group (no header) at the position of the first such parameter, in order. Each named section is a collapsible block with a header button (a chevron, the section name and the number of parameters), `aria-expanded`, keyboard operable, open by default. The open or closed state of each section is remembered in `localStorage` per page (key prefix `customizer.sections.`). "Expand all" and "Collapse all" controls sit above the sections. The existing reconciliation logic in `updateParameters` must keep working: fields are inserted into the right section container (created when needed, removed when empty) and nothing outside a field container breaks; fields keep their element identity so the control in use is not disturbed.
5. **Collapsible parameters.** Each field can be collapsed: clicking its label toggles a `collapsed` state hiding its description and control, leaving the label (and the `?` button) visible; this is remembered per parameter key in `localStorage` too. The label must still focus its control when the field is not collapsed (the existing `label for`); use a separate small chevron button for collapsing so the label keeps its meaning. A collapsed field still reports its value to the model.
6. **Search.** A search input above the sections filters fields by label (case-insensitive substring over label, section name and description text); matching fields are shown with their sections force-expanded, non-matching fields hidden, and a section with no matches is hidden; clearing the search restores the previous collapsed state. Pure matching logic lives in `sections.js`.
7. **Help popover.** When `parameter.help` has text or an image, a small `?` button (an accessible button with `aria-label="Help for <label>"`, `aria-expanded`) sits in the field head next to the label. Clicking it opens a popover anchored to the button (position: below the button, kept inside the viewport; on a narrow screen it may be a bottom sheet) showing the text (line breaks kept, web addresses become links as `setRichText` already does for model descriptions) above the image (an `img` with `alt` from `imageAlt`, `max-width: 100%`; plain `loading="lazy"`). It closes on a click outside, on Esc (returning focus to the button), when another popover opens, and when the model tab changes. At most one popover is open. A package resource image is found the way the page already loads resources: read how the page and runner serve and read resources (`runner.js`, `worker.js`, the plugin's resource copy in `GenerateCustomizer.swift`) and make the image URL resolve to the copied resource file; if resources are only available inside the WebAssembly runtime and not as static files, make the plugin also copy resource files that are images (`.svg`, `.png`, `.jpg`, `.jpeg`, `.webp`, `.gif`) into the output folder next to the page and resolve to those, and say in the report which approach you used and why. An absolute URL is used as is.
8. **Docs.** `WebCustomizer.md` gains a section "Organizing parameters" (sections, collapsible fields, search) and "Help for parameters" (`help:`, text, image, both, where image files come from). Keep the doc comments free of em dashes.
9. **Compatibility.** A customizer built from a model that uses none of the new options looks and behaves as before, except for the new search box and expand/collapse controls, which appear only when at least one parameter has a section or when there are more than twelve parameters (decide and document the threshold in one constant).

**Tests (write first, observe RED where possible):**
- Swift: `ParameterHelp` literal, `.image`, `.text`, `init`; an empty help is nil; the encoded parameter JSON includes `section` and `help` only when set (check the exact keys and that a parameter without them encodes byte-for-byte as before); parameter identity (`key`) is unchanged by `section` and `help`; two models sharing a parameter keep sharing its value when only the section differs.
- `node --test` for `sections.js`: grouping by first appearance with an unnamed leading group; stable order; the filter (label, section, description, case-insensitive, trims the query, empty query shows everything); force-expand while filtering; the section counts; reconciliation helper behavior (given the previous grouping and the new parameters, which containers are created, kept, removed).
- A manual checklist in the report (you cannot run a browser here): how to build the customizer locally (`swift package --allow-network-connections all:443 --allow-writing-to-package-directory generate-customizer --product <product>`, then `python3 -m http.server --directory Customizer 8000`) and exactly what to click to verify each rule above. Do not claim the page was tested in a browser unless you did.

- [ ] Work in the fork on the branch `help-and-sections`. Tests first, implement, GREEN (`swift test` where the fork's own tests run on this machine, and `node --test`), stage by file name, never `git add -A`. The controller commits; no push (the owner pushes the fork branch).

---


### Task 22: Rename "stroke", name the serpentine "run", and preview the assembly partly open

The word "stroke" meant two things: the page parameter "Stroke" (how far the jaws can open when the base is squeezed) and one straight run of the serpentine spring. The owner chose: the parameter becomes **Opening travel**, and the serpentine's straight pieces are **runs** (glossary term "Run"). The Assembly tab, which is a preview and must not be printed, now shows the base partly squeezed open instead of in its installed state, with a slider for how far.

**Files:** every file that mentions either meaning: `SprueHolderInput.swift`, `SprueHolderLimits.swift`, `SprueHolderLayout.swift`, `SpringDesign.swift`, `BaseDesign.swift`, `SprueHolderDesign.swift`, `TestPieceDesign.swift`, `SpringGridLayout.swift`, `Diagrams/Glossary.swift`, `Diagrams/OverviewDiagram.swift`, `Sources/sprue-holder/main.swift`, `README.md`, the spec, the committed `docs/glossary.md` and `docs/diagrams/overview.svg` (regenerate with `swift run sprue-holder-diagrams`), and all tests that use the old names. Find them with `grep -rn -i "stroke"` over `Sources`, `Tests`, `README.md` and `docs` (not the plan and not `.build`).

**Rules (use exactly):**
1. **Opening travel.** Rename the input field `stroke` to `openingTravel` and `SprueHolderLimits.stroke` to `SprueHolderLimits.openingTravel` (same range 2 to 15 mm, default 6). Every use in the layout (the pad stop distance), `validated()` (the no-bottoming rule, the depth floor, the spring length rule), the spring grid, the tests and the docs follows. The page parameter's label becomes "Opening travel" (unit mm, description "How far the jaws can open when you squeeze the base, measured from the installed position with the jaws touching. It also sets how far the pad stops short of the other half's jaw head."). The spec's Springs table row and every prose mention say Opening travel. The glossary gains part 33 in the group Motion: "Opening travel: how far the clamp gap can open when the base is squeezed" with `codeName` `SprueHolderInput.openingTravel`, so there are 33 parts; update the glossary tests (count 33, group sizes 8/4/9/9/3), the legend, the generated docs and the SVG.
2. **Run.** The serpentine's straight pieces are called runs everywhere: the glossary term 10 becomes "Run" (summary "One straight run of the serpentine, along X"), `HolderPart.stroke` becomes `HolderPart.run`, `SpringDesign.strokeY(_:)` becomes `runY(_:)`, doc comments, test names and descriptions ("stroke" in the serpentine sense) say run, the page description of "Spring edge margin" says "runs", the diagram legend and callout text say Run. Leave the SVG attribute names (`stroke`, `stroke-width`, `stroke-linejoin`) and Cadova's `stroked(...)` API alone. Where the word is ambiguous, read the line: a "stroke" that means squeeze travel becomes "opening travel"; a "stroke" that means a serpentine run becomes "run". Report any place where you were unsure.
3. **Assembly preview opening.** `SprueHolderDesign.assembly(opening: Double = SprueHolderDesign.defaultPreviewOpening)` squeezes the base by `preload + openingTravel * opening` where `opening` is clamped to 0...1 and `defaultPreviewOpening = 0.5`. At 0 the jaws just touch (the installed state); at 1 the pad meets the other half's jaw head back wall. The page gets a parameter "Assembly opening" (unit "%", range 0 to 100, step 5, default 50, description "How far the assembly preview is squeezed open, from the installed state (0) to the full opening travel (100). The assembly is a preview, not a part to print.") that is read ONLY inside the "Assembly" model's content, so it appears only on the Assembly tab (see the "Models share a parameter's value" section of `Cadova.docc/WebCustomizer.md`: a parameter appears on the tabs of the models that read it; do not read it in the project body). Convert the percentage to the 0...1 fraction in the model. The overview diagram's squeezed-open fraction uses the same constant `SprueHolderDesign.defaultPreviewOpening`.

**Tests (write first, observe RED for new behavior; renames are verified by the suite compiling and passing):**
- Opening 0: the two inserts touch (zero overlap volume, the faces fuse as before) and the base is squeezed by exactly `preload`; opening 1: the squeeze is `preload + openingTravel` and the pad of half A touches half B's head back wall without overlapping it, while a squeeze 0.5 mm larger overlaps (control); opening 0.5 is between; values below 0 and above 1 clamp (assert the Assembly geometry's bounds equal the clamped ones).
- The assembly's default (`assembly()` with no argument) equals `assembly(opening: 0.5)` (compare bounds and volume).
- `HolderPart` has 33 cases, `.run` is number 10 named "Run" with the new summary, number 33 is "Opening travel" in Motion; no glossary summary uses the word "stroke" except where it names the SVG attribute (none do).
- A guard test: no source file under `Sources` or `Tests` contains the identifiers `.stroke` or `stroke:` or `stroke =` as the squeeze travel (grep-style test over the source files, excluding the SVG attribute names `stroke-width`, `stroke-linejoin`, `stroke="`, `stroke:#` in SVG strings and Cadova's `stroked`); keep it simple and document the exclusions.
- The default input still validates unchanged; every test that used `stroke` passes with the renamed field and the same numbers.

- [ ] Rename first (compile, run the suite: green), then the new behavior with tests (RED then GREEN), regenerate `docs/glossary.md` and `docs/diagrams/overview.svg` with `swift run sprue-holder-diagrams`, run the whole suite and `swift run sprue-holder`, render the Assembly model with the headless viewer (`"/Applications/Cadova Viewer.app/Contents/Helpers/cadova-viewer" render Models/Assembly.3mf /tmp/asm.png --width 1200 --height 900` and a `--view top --projection orthographic` render) and look at it to check the partly open state, stage by file name (never `git add -A`, never `Package.resolved`). The controller commits.

---

### Task 23: Overview diagram corrections

Fixes from the Task 20 review, applied to the sheet and its tests after Task 22's renames.

**Files:** `Sources/SprueHolderModels/Diagrams/OverviewDiagram.swift`, `SpringDesign.swift` (only to expose the geometry the diagram needs), `Tests/SprueHolderModelsTests/OverviewDiagramTests.swift`, `README.md`, regenerated `docs/diagrams/overview.svg` and `docs/glossary.md`.

**Rules (use exactly):**
1. **Say what state is drawn.** The key (the "Colors and lines" block) gains a line: "Drawn partly squeezed open (50 percent of the opening travel, 4.5 mm of squeeze): this is not the printed rest position. At rest the inserts overlap by the 1.5 mm preload." The percentage comes from `SprueHolderDesign.defaultPreviewOpening`, the millimetres and the preload from the input (formatted with one decimal and trimmed zeros). The View 1 title reads "View 1: top view of the base, drawn partly squeezed open". The existing note "The jaws are open by 3 mm." stays, computed from the same numbers (squeeze minus preload).
2. **Spring geometry is derived, not copied.** `SpringDesign` exposes its centerline (the run y positions, the turn centers and radii, the span) through a small public or internal API (for example `SpringDesign.centerlineSegments()` returning lines and arcs, or `turnCenters`), and the diagram's spring paths and spring callout anchors use it. Remove the duplicated turn arithmetic and the hard-coded millimetre offsets from the callout anchors (-1.5, +3, -6, +5 and the 0.25/0.35 fractions): anchors are chosen from layout and spring geometry (for example the middle of the first run, the first turn's outer arc point, the middle of the first fold gap). The diagram must stay correct for fold counts 2 to 16 (test 2, 3, 4, 6 and 16 folds: valid XML, callouts inside the canvas, no overlap), not only the defaults. Remove the leftover `_ = l` lines.
3. **Leaders land on their parts.** Fix the leaders the review found wrong: 9 Spring (end on the serpentine, not the dashed bracket corner), 13 Jaw head (end on the purple), 15 Bridge (end on the bridge between the legs, not through pad B), 16 Back wall (end on the back wall, not crossing spine B), 32 Clamp gap (place the circle outside the jaw area with a short leader, so it does not cover the drawing), the "A" section marker away from callout 14. Add a top-view callout for 21 Exit shaft (the dashed footprint). Where a thin gap makes a leader ambiguous (6 Guide gap, 7 Relief gap) end the leader in the gap itself and avoid crossing other parts.
4. **Tests.**
   - Squeeze: the SVG's jaw head, pad and spring positions in the top view equal the layout shifted by the squeeze (each half moved by half the squeeze in opposite directions), derived from the same function the diagram uses; changing `openingTravel` or the preview opening changes those numbers (a control); the title and the key text contain the numbers computed from the input (change the input and the text changes).
   - Anchor on part: for every callout `data-part="N"` the test knows a region for part N in the SVG (a bounding box or a list of rectangles computed from the layout, in SVG pixel coordinates, for each view the callout is in) and asserts the leader's end point lies inside that region (with a 1.5 px tolerance), or on a thin part within 1.5 px; a control: moving an anchor outside makes the test fail (test the checker with a deliberately wrong anchor).
   - Folds 2, 3, 4, 6, 16 render valid, non-overlapping callouts.
   - Callout 21 exists in View 1 (and View 2).
5. **README.** The sentence that the diagram code uses no geometry types is corrected (it uses `SprueHolderLayout`, `SpringDesign` and `BaseDesign` for numbers, and produces plain SVG text).

**Visual check (required):** regenerate, render with the AppKit renderer or `qlmanage` (see the Task 20 report for what worked: an AppKit `NSImage` render of the SVG), look at the whole sheet and zoomed crops of View 1 and View 3, and state which callouts you checked. If a callout cannot be made unambiguous, say so with its number.

- [ ] Tests first (RED), implement, GREEN, whole suite, `swift run sprue-holder-diagrams`, inspect, stage by file name. The controller commits.

---


### Task 24: Use the Cadova fork and group the page parameters into sections

The fork (`https://github.com/XeresRazor/Cadova.git`, branch `help-and-sections`, pushed at `119db9e7`) adds `section:` and `help:` to `@Parameter` and the collapsible, searchable page. This task makes SprueHolder depend on it and assigns every page parameter to a section. The per-parameter help text and diagrams come in later tasks.

**Files:** `Package.swift`, `Package.resolved`, `Sources/sprue-holder/main.swift`, `README.md`, `.gitignore` if needed.

**Rules (use exactly):**
1. **Dependency.** In `Package.swift` replace the Cadova dependency (`.package(url: "https://github.com/tomasf/Cadova.git", from: "1.3.0")`) with `.package(url: "https://github.com/XeresRazor/Cadova.git", branch: "help-and-sections")`. Keep every other target setting.
2. **Resolve offline through a mirror.** The sandbox cannot reach GitHub over HTTPS. Configure a SwiftPM mirror to the local clone so resolution works offline and writes the correct pin: `swift package config set-mirror --original-url https://github.com/XeresRazor/Cadova.git --mirror-url "/Users/shinohara/Downloads/3D Printing/Cadova/My Model Projects/Cadova-fork"` (this writes `.swiftpm/configuration/mirrors.json`, which is git-ignored; check `.gitignore` lists `.swiftpm/`). Then `swift package resolve`. `Package.resolved` must then pin identity `cadova` with location `https://github.com/XeresRazor/Cadova.git`, branch `help-and-sections` and revision `119db9e7...` (the full hash of the fork's head, `git -C ../Cadova-fork rev-parse HEAD`); the mirror must not leak into the committed files (the location in `Package.resolved` is the GitHub URL). `Package.resolved` currently has an unstaged local modification (extra pins from a local customizer run): the resolve regenerates it; stage the regenerated file, since it belongs to this change. If the mirror approach does not work, stop and report NEEDS_CONTEXT with the exact error rather than committing a path dependency.
3. **Build from the fork.** The fork builds Cadova from source on every platform (its prebuilt binary is disabled), so the first build is slow: `swift build` then `swift test`. All 241 tests must still pass with the fork, and `swift run sprue-holder` must still write every model with the same sizes as before (compare Base.3mf, Test plate.3mf and the spring grid extents with the numbers in the last reports: Base 70 x 57 x 21.15 mm, spring grid 79.65 x 90 x 8.6 mm; the renames of Task 22 may have changed the Assembly size: say what you got).
4. **Sections.** Add `section: "<name>"` to every `@Parameter` in `Sources/sprue-holder/main.swift`, with these names and members, and keep each parameter's order in the file consistent with its section so that sections are contiguous in declaration order (move declarations if needed; the parameter order on the page follows the declaration order; do not change any default, range or description):
   - "Base frame": Width, Depth, Height, Arms per half, Spine thickness, Guide clearance, Relief clearance, Thumbrest height, Z clearance
   - "Springs": Beam thickness, Spring length, Folds, Spring edge margin, Opening travel
   - "Jaw head and insert": Insert thickness, Preload, Face width, Jaw height, Pocket depth, Head wall thickness, Face layer thickness
   - "Jaw face grooves": Vertical grooves, Horizontal grooves, Groove width, Groove depth
   - "Snap fit": Neck thickness, Hook depth, Prong thickness, Prong gap, Ledge thickness, Hook length, Hook clearance, Prong relief depth, Plug clearance, Pocket clearance
   - "Printer": Nozzle size, Line width
   - "Test spring grid": Label font weight, Spring thickness minimum, Spring thickness maximum, Base thickness start, Base thickness end, Base thickness variations
   - "Colors": Base color, Backbone color, Face color
   - "Assembly preview": Assembly opening (it stays declared and read only inside the Assembly model)
   Check each parameter's real label in the file; if a parameter is not in the list above, put it in the closest section and report it. A guard test checks the section assignment (see below).
5. **A test for the assignment.** Add a test that parses `Sources/sprue-holder/main.swift` (find the repository root from `#filePath`) and asserts: every `@Parameter("<label>"` has a `section:` argument; the sections are exactly the nine above in this order; the labels in each section are exactly the lists above (so a new parameter fails the test until it is placed); sections are contiguous (no section appears twice). Give the test a control (a synthetic source string with a missing or non-contiguous section fails the checker).
6. **README.** A short note: the page groups parameters into collapsible sections, has a search box, and the project builds Cadova from the owner's fork branch `help-and-sections` until the changes are in a release (with the reason: sections and the help popover); how to work offline (the mirror command above).

**Verification you cannot do:** the generated page has never been opened in a browser; `generate-customizer` needs network. State that plainly. List what the owner should click first (see `.superpowers/sdd/2026-12-09-sprue-holder/task-21-report.md`, the manual checklist) and give the exact command to build and serve the customizer locally.

- [ ] Dependency and mirror first (build green), then sections and the test (RED then GREEN), whole suite, `swift run sprue-holder`, stage by file name (never `git add -A`). The controller commits.

---


### Task 25: Show the spring grid parameters only on the spring grid tab

The six parameters of the "Test spring grid" section (Label font weight, Spring thickness minimum, Spring thickness maximum, Base thickness start, Base thickness end, Base thickness variations) only affect the "Test: spring grid" model, but they are read in the project body and so appear on every tab. A parameter read only inside one model's content appears only on that model's tab (see "Models share a parameter's value" in `Cadova.docc/WebCustomizer.md`; the "Assembly opening" slider already works this way).

**Files:** `Sources/sprue-holder/main.swift`, `Tests/SprueHolderModelsTests/PageSectionTests.swift`, `README.md` (one sentence).

**Rules:**
1. Move the six `@Parameter` declarations (keeping their `section: "Test spring grid"`, labels, ranges, defaults and descriptions unchanged) into the content of `Model("Test: spring grid")`, and remove their reads (`input.labelWeight = ...`, `input.springGridMinLines = ...` and so on) from the project body. Inside the model build a local copy: `var gridInput = input` with the six values assigned, and use `TestPieceDesign(gridInput).springGridColored()` for the model. Do not change anything else: "Nozzle size" and "Line width" (the Printer section) stay project-level, and every other model keeps using `input` exactly as before.
2. Nothing else reads those six fields from `input` in `main.swift` (check: `design`, `pieces` and the other models must not depend on them). The default behavior of every other tab must be identical (same geometry): compare the sizes of Base.3mf, Test plate.3mf, the single test pieces and the Assembly with the last run (`swift run sprue-holder`; the spring grid stays 79.65 x 90 x 8.6 mm).
3. `PageSectionTests` currently asserts the section order and contiguity from the declaration order in `main.swift`. After the move the page order is: the project-level sections in their order (Base frame, Springs, Jaw head and insert, Jaw face grooves, Snap fit, Printer, Colors), then the model-local ones (Test spring grid, then Assembly preview, in the order of their models in the file). Update the test to describe exactly that (project-level sections, then each model-local section inside its model's closure, with its members), keep a control (a synthetic source where a model-local section member is declared in the project body, or where a section appears twice, fails the checker), and add an assertion that the six grid parameters and the Assembly slider are declared inside a `Model(...)` closure and the 40 others are not. The "47 declarations" total stays.
4. README: one sentence that the spring grid settings and the assembly slider appear only on their own tabs.
5. Verify by building and testing (the dependencies are already resolved, so `swift build` and `swift test` work offline): the whole suite must pass; run `swift run sprue-holder` and report the sizes. You cannot open the page: say so, and state the expected result: the grid section is absent on every tab except "Test: spring grid", and present there (as the last section, after Colors).

- [ ] Test change first (RED), then the move (GREEN), whole suite, stage by file name (never `git add -A`, never Package.resolved). The controller commits.

---


### Task 26: Help pilot for the Springs section (text and a diagram behind `?`)

Pilot of the per-parameter help for the five parameters of the "Springs" section: Beam thickness, Spring length, Folds, Spring edge margin, Opening travel. Each gets a short help text and one diagram, shown by the customizer behind a `?` button next to the label (the fork's `help:` argument: `ParameterHelp(text:image:alt:)`). The pilot settles the catalog, the diagram generator and the file layout that the remaining sections reuse.

**Files:**
- Create: `Sources/SprueHolderModels/Diagrams/HelpCatalog.swift` (entries: label, section, text, diagram id, alt text; and the lookup `HelpCatalog.help(for: String) -> ParameterHelp?` which builds the fork's `ParameterHelp` using the image resource file name), `Sources/SprueHolderModels/Diagrams/ParameterDiagrams.swift` (the five diagrams, built on `SVG.swift`, `SprueHolderLayout`, `SpringDesign`'s centerline API and the overview diagram's helpers)
- Create (generated, committed, flat in the target root so the page can find them as package resources): `Sources/SprueHolderModels/help-beam-thickness.svg`, `help-spring-length.svg`, `help-folds.svg`, `help-spring-edge-margin.svg`, `help-opening-travel.svg`
- Modify: `Sources/sprue-holder-diagrams/main.swift` (also writes the help SVGs into `Sources/SprueHolderModels/`, the first argument is still the docs directory, add an optional second argument for the resource directory), `Package.swift` (a `.copy("help-....svg")` resource for each file, in the `SprueHolderModels` target), `Sources/sprue-holder/main.swift` (`help: HelpCatalog.help(for: "<label>")` on the five parameters), `README.md` (a short "Parameter help" section: how to add help for a parameter and regenerate)
- Create: `Tests/SprueHolderModelsTests/HelpCatalogTests.swift`

**Help texts (use exactly; one paragraph each, plain text, glossary part names; no em dashes):**
- Beam thickness: "The wall thickness of the spring runs, in mm. A thicker wall makes a much stiffer spring (the force grows with the cube of the thickness) and strains the material more for the same squeeze. Choose a whole number of printed lines (see Line width): the spring grid test prints one, two and three lines side by side so you can compare."
- Spring length: "How long each spring is at rest: the gap between an arm tip and the opposite spine. A longer spring has room for more folds, so it is softer and can travel further, but it makes the base deeper. The page raises the length when the folds would touch before the full opening travel, and the base depth follows so the jaw heads stay on their arms."
- Folds: "The number of straight runs in each serpentine spring. More folds share the squeeze between more bends, so each bend flexes less: the spring is softer and strains less. Fewer folds make a stiffer spring. The page lowers the count when the fold gaps could not close without touching, or when the turns would not fit inside the arm."
- Spring edge margin: "How far the spring runs stop short of the edge of their arm, in mm. The guide gap beside an arm is only a fraction of a millimetre, so a margin keeps the spring clear of the neighbouring arm. A larger margin makes the runs shorter and the spring stiffer; the smallest margin gives the longest, softest runs."
- Opening travel: "How far the jaws can open when you squeeze the base, in mm, counted from the installed position where the jaws touch. The pad on each half stops against the other half's jaw head after this travel, which also protects the springs from being squeezed too far. More travel opens the jaws wider for thicker sprues but strains the springs more."
Diagram alt texts: "A serpentine spring run with its wall thickness marked", "The gap between an arm tip and the opposite spine, marked as the spring length", "A serpentine spring with its runs numbered and one fold gap marked", "A spring run stopping short of the edge of its arm, with the margin marked", "The clamp gap with the pad and the other half's jaw head, with the opening travel marked".

**Diagrams (SVG, about 560 x 360 px each, white background, `font-family="Helvetica, Arial, sans-serif"`, text at least 12 px, the overview sheet's colors: Half A blue `#4C78C8`, Half B orange `#E08A2E`, jaw head purple `#8E5CC8`, backbone gray `#C9CED6`, face red `#D1495B`, dimension lines and text black or dark gray). Each has a title (the parameter's label) and a one-line caption in the same words as the glossary, and shows ONE dimension clearly with a dimension line, extension lines and the value from the default input as a number with the unit ("0.84 mm"). Every dimension is computed from the layout, `SpringDesign` and the input, like the overview sheet:**
1. Beam thickness: a close-up (about 8x scale) of two runs and a turn of a serpentine in half B's orange; the wall thickness across a run marked `t = 0.84 mm`, a note "2 printed lines of 0.42 mm", the run and turn labelled "Run" and "Turn" with their glossary numbers.
2. Spring length: the end of an arm (half A, blue), the spring (orange or blue to match its half) and the opposite spine, at about 5x; the length `L = 14 mm` marked between the arm tip and the spine; labels "Arm", "Spring", "Spine".
3. Folds: a whole serpentine at about 6x with each run numbered 1 to n and `6 folds` stated; one "Fold gap" marked with its width (computed `g`).
4. Spring edge margin: an arm slot with the spring inside it (top view, about 6x): the arm edges, the run ends and the margin marked on the left and right as `0.5 mm`; the guide gap shown as a thin line beside the arm.
5. Opening travel: the top view around the jaw heads (about 4x): the pad of half A, the back wall of half B's jaw head and the gap between them marked `Opening travel = 6 mm`, with the two jaw faces and the clamp gap shown touching in the installed state.
At the default input only; one SVG per diagram, no scripting, no external references (images must render when loaded through an `img` element).

**Page:** the five parameters in `Sources/sprue-holder/main.swift` gain `help: HelpCatalog.help(for: "<label>")` (after `section:`; check the fork's argument order in `Parameter.swift`). The `description:` stays as it is (short, inline).

**Tests (write first, observe RED):**
- Catalog: exactly five entries for the labels above in the Springs section; every label equals a `@Parameter("<label>"` in `Sources/sprue-holder/main.swift` in the section "Springs" (parse the file from the repository root found via `#filePath`) and that parameter passes `help: HelpCatalog.help(for: "<same label>")`; each text equals the text above; no text contains an em dash; every diagram id maps to a resource file that exists in `Sources/SprueHolderModels/` AND is declared as `.copy("<file>")` in `Package.swift` (parse); `help(for:)` returns nil for an unknown label.
- Diagrams: each SVG parses as XML; has a `<title>` with the label; has no text smaller than 12 px; the dimension values come from the input (a control: build the diagram from a changed input and the number and the geometry change); specific geometry assertions: beam thickness diagram's wall rectangle or stroke width equals `thickness * scale` within 0.01; the spring length dimension's endpoints are `length * scale` apart; the folds diagram has exactly `folds` run elements (a `data-run` attribute on each) and one fold gap element; the margin diagram's margin lines are `springMargin * scale` apart from the arm edge; the opening travel diagram's gap is `openingTravel * scale`.
- Drift: the committed help SVGs equal what the code generates now (the test names the regenerate command).
- The executable writes the five files (run it in a temporary directory).

**Visual check (required):** render each of the five SVGs with the AppKit `NSImage` approach used for the overview sheet (see `.superpowers/sdd/2026-12-09-sprue-holder/task-23-report.md` for the script idea) and look at them; fix overlapping text, unclear dimension lines, illegible labels. Report what you checked. Also render one at the popover size the page will show (the popover is about 360 px wide, so the image is shown at about 360 px wide: check that 12 px text stays readable when scaled by 360/560; if not, enlarge the text so that it is at least 12 px after scaling, that is at least 19 px at 560 px width).

**Browser check you cannot do:** state in the report what the owner must verify: the `?` appears beside the five labels, opens a popover with the text and the diagram, closes with Esc and outside click, and the image loads from `resources/...` (browser network tab).

- [ ] Tests first (RED), implement, GREEN, whole suite, `swift run sprue-holder-diagrams`, `swift run sprue-holder`, visual check, stage by file name (never `git add -A`, never Package.resolved). The controller commits.

---


### Task 28: "Beam lines" replaces "Beam thickness" on the page

The spring grid labels show whole printed lines (`w1`, `w2`, `w3`), and the base's "Beam thickness" parameter was in millimetres, so a grid result had to be multiplied by the line width by hand. The page parameter becomes "Beam lines", an integer, and the thickness is derived: lines times the effective line width (Printer section). One control for one dimension.

**Files:** `Sources/SprueHolderModels/SprueHolderInput.swift`, `SprueHolderLimits.swift`, `Sources/SprueHolderModels/SprueHolderDesign.swift` (the description text), `Sources/sprue-holder/main.swift`, `Sources/SprueHolderModels/Diagrams/HelpCatalog.swift`, `ParameterDiagrams.swift` (the beam diagram), the generated `Sources/SprueHolderModels/help-beam-thickness.svg` (renamed `help-beam-lines.svg`, and `Package.swift` follows), `README.md`, the spec, and the tests that name the old label (`PageSectionTests`, `HelpCatalogTests`, the spring and input tests).

**Rules (use exactly):**
1. `SprueHolderInput` gains `beamLines: Int = 2` (limits `SprueHolderLimits.beamLines = 1...8`, clamped in `validated()`). `beamThickness` stays the stored field that all geometry and `validated()` use, so nothing else changes. A new function on the input, `beamThickness(forLines:)` (or a computed property used by the page), returns `Double(lines) * effectiveLineWidth` rounded to 1e-9. The default `beamThickness` stays 0.84 (2 lines times 0.42) and a test asserts `defaults.beamThickness == defaults.beamThickness(forLines: defaults.beamLines)`. `validated()` keeps clamping `beamThickness` to its range; because lines times a wide line can exceed the 3.0 mm maximum (for example 8 lines of 0.84), the clamp lowers the thickness silently as before: add a test and a sentence in the page description saying the thickness is limited to 3 mm.
2. Page: in `Sources/sprue-holder/main.swift` replace the "Beam thickness" parameter (Springs section, `section: "Springs"`) with `@Parameter("Beam lines", in: SprueHolderLimits.beamLines, unit: "lines", description: "The wall of a spring run in printed lines. The thickness is the number of lines times the line width (Printer section): 2 lines of 0.42 mm is 0.84 mm. It is limited to 3 mm.", section: "Springs", help: HelpCatalog.help(for: "Beam lines"))` and set `input.beamThickness` from it after `nozzle` and `lineWidth` have been assigned (the order of the assignments matters because the line width depends on them): `input.beamThickness = input.beamThickness(forLines: beamLines)`. Keep the declaration in the same place in the Springs section (first).
3. The model description (`SprueHolderDesign.description`, shown under the title) gains the spring wall: "Spring wall: 2 lines x 0.42 mm = 0.84 mm" (numbers from the input; the lines count comes from the input's `beamLines`, so `SprueHolderDesign` must be given it: keep `beamLines` consistent with `beamThickness` where the page sets both: set `input.beamLines = beamLines` too). One short line, one decimal rule: trim trailing zeros, two decimals for the line width.
4. Help: the catalog entry "Beam thickness" becomes "Beam lines" (section "Springs", resource `help-beam-lines.svg`, alt "A serpentine spring run with its wall thickness marked in printed lines"), text: "The wall of the spring runs, in printed lines. The thickness is the number of lines times the line width set in the Printer section, so 2 lines of 0.42 mm is 0.84 mm. A thicker wall makes a much stiffer spring (the force grows with the cube of the thickness) and strains the material more for the same squeeze. The spring grid test prints different line counts side by side, labelled w1, w2 and w3, so you can compare." and the caption (from Task 27) "The wall thickness of a run: a whole number of printed lines." The diagram's title is "Beam lines" and it shows `t = 0.84 mm` with "2 printed lines of 0.42 mm" (as now). Regenerate the SVG with `swift run sprue-holder-diagrams`, rename the file, update `Package.swift`, and remove the old file (use `git rm` for the old tracked file or `git add -u`).
5. Docs: the spec's Springs table row "Beam thickness" becomes "Beam lines" (default 2, range 1 to 8, "Wall of a spring run in printed lines; the thickness is lines times the line width, limited to 3 mm"), plus every sentence that refers to the "Beam thickness" parameter by name (the glossary row 12 text and the diagram text are about part names, not this parameter: leave them), and the README. The "Test: spring grid" bullet already says the grid varies lines.
6. Tests (first, RED): `PageSectionTests` expects "Beam lines" in Springs (the first Springs member) and not "Beam thickness"; `HelpCatalogTests` expects the label "Beam lines", the new text and resource; `beamThickness(forLines:)` for nozzles 0.2, 0.4, 0.6, 0.8 (0.21, 0.42, 0.63, 0.84 per line) and a line width override; the default equality above; clamp at 3 mm; the model description contains the spring wall line and changes when the input changes; the page assigns `input.beamThickness` after `input.nozzle` and `input.lineWidth` (a parse-order test on `main.swift` with a control).

- [ ] Tests first (RED), implement, GREEN, whole suite, `swift run sprue-holder-diagrams`, `swift run sprue-holder`, look at the regenerated diagram, stage by file name (never `git add -A`, never Package.resolved). The controller commits.

---

## Self-review

**Spec coverage**
- Parts, base, springs, guides, thumbrest pad and wings, Z constraint and maximum opening: Tasks 2 and 4 (`SprueHolderLayout.gaps`, `padFront`, `wingX`, `BaseDesign.body`), tested in Tasks 2 and 4.
- Jaw insert (PLA backbone, TPU face, grooves, print orientation): Task 5.
- Assembly and preload: the layout in Task 2, the squeezed-base tests in Task 6.
- Jaw retention (plug, ledge slot, hooks, neck, replacement): Tasks 4 to 6, including the stub-pushing test.
- Parameters, ranges and `validated()`: Tasks 1 and 2.
- Code structure, page models: Tasks 6 and 7.
- Testing section: base is one solid, halves never touch, wings and Z clearance, stop contact, preload overlap, plug fit, stub clearance, build time: Tasks 4, 6 and 8.
- Test pieces for the jaw connection, the spring and the guides, as tabs on the holder page: Tasks 9 and 10.
- Gaps: none known. The assembly preview is included as the spec describes it.

**Placeholder scan:** every step has the code or the command. Steps that depend on a Cadova spelling name the file to read for the signature.

**Type consistency:** `Interval`, `Half`, `SprueHolderLayout` members (`slots`, `slotIndices(of:)`, `armY(of:)`, `springY(of:)`, `backY(of:)`, `faceY(of:)`, `pocketX`, `headX`, `pocketY(of:)`, `headY(of:)`, `plugCenterY(of:)`, `plugLength`, `postSlot(of:)`, `padX`, `padFront`, `padY(of:)`, `wingX(of:)`, `wingY(of:)`, the z levels), `BaseDesign.body(of:)`, `.springs(squeezed:)`, `.geometry(squeezed:)`, `JawInsertDesign.backbone()`, `.face()`, `.printOrientation(_:)`, and `SprueHolderDesign.base(squeezed:)`, `.installedBackbone(of:squeezed:)`, `.installedFace(of:squeezed:)`, `.assembly()`, `.description` are used with the same names and signatures in every task and test.
