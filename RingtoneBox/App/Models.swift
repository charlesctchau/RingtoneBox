import Foundation

/// Localized string lookup with optional printf-style arguments.
func L(_ key: String, _ args: CVarArg...) -> String {
    let format = NSLocalizedString(key, comment: "")
    return args.isEmpty ? format : String(format: format, arguments: args)
}

enum ToneMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case ringtone
    case alert

    var id: String { rawValue }

    /// Longest clip this mode allows; never above the iOS 30.000s limit.
    var maxLength: Double { self == .ringtone ? 30.0 : 3.0 }

    var nameSuffixKey: String { self == .ringtone ? "name.suffix.ringtone" : "name.suffix.alert" }
}

/// A decoded, locally readable audio source (library item or imported file).
struct SourceAudio: Equatable, Sendable {
    let url: URL
    let title: String
    let artist: String
    let duration: Double
}

struct FadeSpec: Equatable, Sendable {
    var fadeIn: Double
    var fadeOut: Double

    /// Default fades per design 4.2; short clips scale proportionally.
    static func defaults(mode: ToneMode, length: Double) -> FadeSpec {
        switch mode {
        case .ringtone:
            return FadeSpec(fadeIn: min(0.50, 0.033 * length), fadeOut: min(1.00, 0.067 * length))
        case .alert:
            return FadeSpec(fadeIn: min(0.10, 0.10 * length / 3.0), fadeOut: min(0.20, 0.20 * length / 3.0))
        }
    }

    /// Keeps both ramps inside the clip and non-overlapping.
    func clamped(to length: Double) -> FadeSpec {
        let fin = min(max(0, fadeIn), length)
        let fout = min(max(0, fadeOut), max(0, length - fin))
        return FadeSpec(fadeIn: fin, fadeOut: fout)
    }
}

struct ExportedTone: Equatable, Sendable {
    var name: String
    var url: URL
    var duration: Double
    var mode: ToneMode
}

/// Persisted summary of the most recent export, for the Stage 1 footer.
struct LastTone: Codable, Equatable, Sendable {
    var name: String
    var mode: ToneMode
    var duration: Double

    private static let key = "lastTone"

    static func load() -> LastTone? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(LastTone.self, from: data)
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }

    var fileURL: URL? {
        guard let dir = try? AppFiles.exportsDirectory() else { return nil }
        let url = dir.appendingPathComponent("\(name).m4a")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }
}

enum AppFiles {
    private static func supportSubdirectory(_ name: String) throws -> URL {
        let base = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                               appropriateFor: nil, create: true)
        let dir = base.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func exportsDirectory() throws -> URL { try supportSubdirectory("Exports") }
    static func workingDirectory() throws -> URL { try supportSubdirectory("WorkingAudio") }
}

enum TimeFormat {
    static func clock(_ seconds: Double) -> String {
        let total = Int(max(0, seconds).rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    static func seconds(_ value: Double) -> String {
        value.rounded() == value ? String(format: "%.0f", value) : String(format: "%.1f", value)
    }
}
