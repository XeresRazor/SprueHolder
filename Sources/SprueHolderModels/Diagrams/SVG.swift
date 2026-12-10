import Foundation

/// Small helpers for writing SVG text. Plain Foundation, no geometry types.
enum SVG {
    /// A number with at most two decimals and no trailing zeros, the same on every machine.
    static func num(_ value: Double) -> String {
        var text = String(format: "%.2f", value)
        if text.contains(".") {
            while text.hasSuffix("0") { text.removeLast() }
            if text.hasSuffix(".") { text.removeLast() }
        }
        return text == "-0" ? "0" : text
    }

    static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    /// An element. Attribute order is kept as given so the output is stable.
    static func element(_ name: String, _ attributes: [(String, String)], _ content: String? = nil) -> String {
        let list = attributes.map { " \($0.0)=\"\(escape($0.1))\"" }.joined()
        guard let content else { return "<\(name)\(list)/>" }
        return "<\(name)\(list)>\(content)</\(name)>"
    }

    static func rect(_ x: Double, _ y: Double, _ width: Double, _ height: Double, _ attributes: [(String, String)] = []) -> String {
        element("rect", [("x", num(x)), ("y", num(y)), ("width", num(width)), ("height", num(height))] + attributes)
    }

    static func line(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, _ attributes: [(String, String)] = []) -> String {
        element("line", [("x1", num(x1)), ("y1", num(y1)), ("x2", num(x2)), ("y2", num(y2))] + attributes)
    }

    static func circle(_ cx: Double, _ cy: Double, _ r: Double, _ attributes: [(String, String)] = []) -> String {
        element("circle", [("cx", num(cx)), ("cy", num(cy)), ("r", num(r))] + attributes)
    }

    /// A closed polygon through the points.
    static func polygon(_ points: [(Double, Double)], _ attributes: [(String, String)] = []) -> String {
        let list = points.map { "\(num($0.0)),\(num($0.1))" }.joined(separator: " ")
        return element("polygon", [("points", list)] + attributes)
    }

    static func text(_ x: Double, _ y: Double, size: Double, _ content: String, bold: Bool = false,
                     anchor: String = "start", fill: String = "#222222", _ attributes: [(String, String)] = []) -> String {
        var list: [(String, String)] = [("x", num(x)), ("y", num(y)), ("font-size", num(size))]
        if bold { list.append(("font-weight", "bold")) }
        if anchor != "start" { list.append(("text-anchor", anchor)) }
        list.append(("fill", fill))
        return element("text", list + attributes, escape(content))
    }

    /// An estimate of the width of a line of Helvetica text, used to keep labels apart. It errs on
    /// the wide side.
    static func estimatedWidth(of text: String, size: Double) -> Double {
        Double(text.count) * size * 0.58
    }
}
