import Foundation
import Cadova

/// The text of a label: Orbitron Bold at the font size that makes capital letters
/// `capHeight` tall, so lowercase letters, digits and punctuation keep their natural proportions,
/// centered by its bounding box. A text wider than `maxWidth` is narrowed along X only, so every
/// label keeps the same cap height.
public enum LabelText {
    /// The weight of the label font.
    public static let weight = FontWeight.bold
    /// The cap height of a label's text.
    public static let capHeight = 11.0
    /// The font size the outlines are read at before they are scaled to the cap height.
    static let referenceSize = 10.0
    /// The capital that sets the cap height: flat at its top and bottom.
    static let capitalReference = "H"

    /// The outline of `text` with capitals `capHeight` tall and at most `maxWidth` wide (nil for no
    /// cap), centered on the origin by its bounding box.
    public static func outline(_ text: String, capHeight: Double = capHeight, maxWidth: Double? = SprueHolderLimits.labelWidthCap) -> any Geometry2D {
        TestPieceDesign.labelOutline(capitalReference, weight: weight, size: referenceSize)
            .measuringBounds { _, capital -> any Geometry2D in
                let scale = capHeight / capital.size.y
                return TestPieceDesign.labelOutline(text, weight: weight, size: referenceSize)
                    .measuringBounds { outline, box -> any Geometry2D in
                        let width = box.size.x * scale
                        let x = maxWidth.map { width > $0 ? $0 / box.size.x : scale } ?? scale
                        return outline
                            .translated(-box.center)
                            .scaled(x: x, y: scale)
                    }
            }
    }
}
