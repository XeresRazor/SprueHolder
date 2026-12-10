import Foundation

/// The package resources of the sprue holder: the Orbitron fonts and the help images. They live in
/// their own target so that the files sit flat in one directory (`Sources/Resources`), apart from the
/// source code. The customizer build copies this target's bundle next to the page like any other.
public enum SprueHolderResources {
    /// The file with this name and extension in the package resources, or nil when it is not there.
    public static func url(forResource name: String, withExtension ext: String) -> URL? {
        Bundle.module.url(forResource: name, withExtension: ext)
    }
}
