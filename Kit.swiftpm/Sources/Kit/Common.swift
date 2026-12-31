import SwiftUI
import UniformTypeIdentifiers
import UIKit

enum KitError: LocalizedError {
    case message(String)
    var errorDescription: String? { if case let .message(s) = self { return s }; return nil }
}

func readLocal(_ url: URL, max: Int = 100_000_000) throws -> Data {
    let access = url.startAccessingSecurityScopedResource()
    defer { if access { url.stopAccessingSecurityScopedResource() } }
    let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
    guard size <= max else { throw KitError.message("Die Datei ist zu groß.") }
    let data = try Data(contentsOf: url)
    guard data.count <= max else { throw KitError.message("Die Datei ist zu groß.") }
    return data
}

func safeName(_ name: String) -> String {
    let cleaned = name.replacingOccurrences(of: #"[^\p{L}\p{N} _.-]"#, with: "_", options: .regularExpression)
        .trimmingCharacters(in: CharacterSet(charactersIn: ". "))
    let value = cleaned.isEmpty ? "Export" : cleaned
    let extensionPart = (value as NSString).pathExtension
    if value.count <= 100 { return value }
    if !extensionPart.isEmpty && extensionPart.count < 15 { return String((value as NSString).deletingPathExtension.prefix(99-extensionPart.count)) + "." + extensionPart }
    return String(value.prefix(100))
}

struct ExportItem: Identifiable {
    let id = UUID()
    let url: URL
    init(destination name: String) throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("Kit", isDirectory: true).appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent(safeName(name))
    }
    init(_ data: Data, name: String) throws {
        try self.init(destination: name)
        try data.write(to: url, options: .atomic)
    }
}

struct ExportPanel: View {
    let item: ExportItem?
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    var body: some View {
        if let item {
            Section("Export") {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green).font(.title2)
                        .symbolEffect(.bounce, value: reduceMotion ? "" : item.id.uuidString)
                    VStack(alignment: .leading) {
                        Text(item.url.lastPathComponent).font(.headline)
                        Text("Bereit zum Teilen oder Sichern").font(.caption).foregroundStyle(.secondary)
                    }
                }
                ShareLink(item: item.url) { Label("Datei teilen", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }
                    .buttonStyle(.glassProminent)
                    .padding(.vertical, 4)
            }
        }
    }
}

struct RunButton: View {
    var title: String
    var symbol: String = "sparkle"
    var disabled = false
    var action: () -> Void
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @State private var tick = 0
    var body: some View {
        GlassEffectContainer {
            Button {
                action()
                tick += 1
            } label: {
                Label {
                    Text(title).fontWeight(.semibold)
                } icon: {
                    Image(systemName: symbol).symbolEffect(.bounce, value: reduceMotion ? 0 : tick)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .buttonStyle(.glassProminent)
            .disabled(disabled)
        }
        .padding(.vertical, 4)
        .sensoryFeedback(.selection, trigger: tick)
    }
}

struct ErrorRow: View {
    let message: String
    var body: some View {
        if !message.isEmpty {
            Label(message, systemImage: "exclamationmark.circle").font(.footnote).foregroundStyle(.red)
                .accessibilityLabel("Fehler: \(message)")
        }
    }
}

struct CopyResult: View {
    let value: String
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @State private var copied = false
    var sensitive = false
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(value.isEmpty ? "–" : value)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack {
                Button {
                    if sensitive {
                        UIPasteboard.general.setItems([[UTType.plainText.identifier: value]], options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(60)])
                    } else { UIPasteboard.general.string = value }
                    copied = true
                } label: {
                    Label(copied ? "Kopiert" : "Kopieren", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .contentTransition(reduceMotion ? .identity : .symbolEffect(.replace))
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .glassEffect(.regular.interactive(), in: .capsule)
                }.buttonStyle(.plain).disabled(value.isEmpty)
                Spacer()
                if !sensitive { ShareLink(item: value).disabled(value.isEmpty) }
            }
        }
        .onChange(of: value) { _, _ in copied = false }
        .sensoryFeedback(.success, trigger: copied)
    }
}

func escapeCalendar(_ s: String) -> String {
    s.replacingOccurrences(of: "\\", with: "\\\\")
        .replacingOccurrences(of: "\r\n", with: "\n")
        .replacingOccurrences(of: "\r", with: "\n")
        .replacingOccurrences(of: "\n", with: "\\n")
        .replacingOccurrences(of: ";", with: "\\;")
        .replacingOccurrences(of: ",", with: "\\,")
}

func foldedLines(_ lines: [String]) -> String {
    lines.map { line in
        var output = "", count = 0
        for scalar in line.unicodeScalars {
            let part = String(scalar)
            let bytes = part.utf8.count
            if count + bytes > 75 { output += "\r\n "; count = 1 }
            output += part; count += bytes
        }
        return output
    }.joined(separator: "\r\n") + "\r\n"
}

func dateString(_ date: Date, format: String, zone: TimeZone = .current) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.calendar = Calendar(identifier: .gregorian)
    f.timeZone = zone
    f.dateFormat = format
    return f.string(from: date)
}

func pruneOldExports() {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent("Kit", isDirectory: true)
    guard let urls = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.creationDateKey]) else { return }
    for url in urls {
        if let date = try? url.resourceValues(forKeys: [.creationDateKey]).creationDate, date < Date().addingTimeInterval(-86400) {
            try? FileManager.default.removeItem(at: url)
        }
    }
}
