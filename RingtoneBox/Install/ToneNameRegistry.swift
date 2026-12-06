import Foundation

/// Default tone names, sanitising, and collision avoidance against names we installed before.
enum ToneNameRegistry {
    private static let key = "installedToneNames"
    static let maxLength = 40
    private static let forbidden = CharacterSet(charactersIn: "/\\:?%*|\"<>")

    static var installedNames: [String] {
        UserDefaults.standard.stringArray(forKey: key) ?? []
    }

    static func register(_ name: String) {
        var names = installedNames
        guard !names.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) else { return }
        names.append(name)
        UserDefaults.standard.set(names, forKey: key)
    }

    static func sanitize(_ raw: String) -> String {
        let cleaned = raw.components(separatedBy: forbidden).joined()
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return String(cleaned.prefix(maxLength)).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func defaultName(title: String, mode: ToneMode) -> String {
        let suffix = L(mode.nameSuffixKey)
        let base = sanitize(title)
        let room = max(1, maxLength - suffix.count)
        return sanitize(String(base.prefix(room)) + suffix)
    }

    static func isTaken(_ name: String) -> Bool {
        installedNames.contains { $0.caseInsensitiveCompare(name) == .orderedSame }
    }

    /// Returns the name unchanged when free, otherwise appends " 2", " 3", ...
    static func uniqueName(_ name: String) -> String {
        let base = sanitize(name)
        guard isTaken(base) else { return base }
        var n = 2
        while true {
            let suffix = " \(n)"
            let candidate = String(base.prefix(maxLength - suffix.count)) + suffix
            if !isTaken(candidate) { return candidate }
            n += 1
        }
    }
}
