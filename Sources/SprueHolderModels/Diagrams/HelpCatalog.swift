import Foundation
import Cadova

/// The help behind the `?` button of a parameter on the customizer page: a short text and one
/// diagram. The page asks for it by the parameter's label with `HelpCatalog.help(for:)`.
///
/// To add help for another parameter, add an entry here, draw its diagram in `ParameterDiagrams`,
/// list the generated `help-<diagram>.svg` as a `.copy` resource in `Package.swift`, and pass
/// `help: HelpCatalog.help(for: "<label>")` on the parameter. Tests check that each of those
/// agrees.
public enum HelpCatalog {
    public struct Entry: Sendable {
        /// The label of the parameter on the page.
        public let label: String
        public let section: String
        /// Plain text, one paragraph.
        public let text: String
        /// The id of the diagram in `ParameterDiagrams`, such as `beam-lines`.
        public let diagram: String
        /// The caption under the diagram: one sentence written for this parameter.
        public let caption: String
        /// A description of the diagram for people who cannot see it.
        public let alt: String

        /// The diagram's file name in the package resources: flat, in the root of the target.
        public var file: String { "help-\(diagram).svg" }
    }

    public static let entries: [Entry] = [
        Entry(
            label: "Beam lines", section: "Springs",
            text: "The wall of the spring runs, in printed lines. The thickness is the number of lines times the line width set in the Printer section, so 2 lines of 0.42 mm is 0.84 mm. A thicker wall makes a much stiffer spring (the force grows with the cube of the thickness) and strains the material more for the same squeeze. The spring grid test prints different line counts side by side, labelled w1, w2 and w3, so you can compare.",
            diagram: "beam-lines",
            caption: "The wall thickness of a run: a whole number of printed lines.",
            alt: "A serpentine spring run with its wall thickness marked in printed lines"),
        Entry(
            label: "Spring length", section: "Springs",
            text: "How long each spring is at rest: the gap between an arm tip and the opposite spine. A longer spring has room for more folds, so it is softer and can travel further, but it makes the base deeper. The page raises the length when the folds would touch before the full opening travel, and the base depth follows so the jaw heads stay on their arms.",
            diagram: "spring-length",
            caption: "The length of a spring at rest, from arm tip to opposite spine.",
            alt: "The gap between an arm tip and the opposite spine, marked as the spring length"),
        Entry(
            label: "Folds", section: "Springs",
            text: "The number of straight runs in each serpentine spring. More folds share the squeeze between more bends, so each bend flexes less: the spring is softer and strains less. Fewer folds make a stiffer spring. The page lowers the count when the fold gaps could not close without touching, or when the turns would not fit inside the arm.",
            diagram: "folds",
            caption: "How many runs the spring has; the gaps between them close as the base is squeezed.",
            alt: "A serpentine spring with its runs numbered and one fold gap marked"),
        Entry(
            label: "Spring edge margin", section: "Springs",
            text: "How far the spring runs stop short of the edge of their arm, in mm. The guide gap beside an arm is only a fraction of a millimetre, so a margin keeps the spring clear of the neighbouring arm. A larger margin makes the runs shorter and the spring stiffer; the smallest margin gives the longest, softest runs.",
            diagram: "spring-edge-margin",
            caption: "How far the runs stop short of the edge of their arm.",
            alt: "A spring run stopping short of the edge of its arm, with the margin marked"),
        Entry(
            label: "Opening travel", section: "Springs",
            text: "How far the jaws can open when you squeeze the base, in mm, counted from the installed position where the jaws touch. The pad on each half stops against the other half's jaw head after this travel, which also protects the springs from being squeezed too far. More travel opens the jaws wider for thicker sprues but strains the springs more.",
            diagram: "opening-travel",
            caption: "How far the jaws can open from the installed position.",
            alt: "The clamp gap with the pad and the other half's jaw head, with the opening travel marked"),
    ]

    /// The help for the parameter with this label, or nil when there is none. The image is the
    /// diagram's resource file name; the page finds it in the package resources by that name.
    public static func help(for label: String) -> ParameterHelp? {
        guard let entry = entries.first(where: { $0.label == label }) else { return nil }
        return ParameterHelp(text: entry.text, image: entry.file, alt: entry.alt)
    }

    /// The file in the package resources of this module, or nil when it is not there.
    static func resourceURL(of file: String) -> URL? {
        let name = (file as NSString).deletingPathExtension
        let ext = (file as NSString).pathExtension
        return Bundle.module.url(forResource: name, withExtension: ext)
    }
}
