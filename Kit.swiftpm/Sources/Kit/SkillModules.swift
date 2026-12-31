import SwiftUI
import Foundation

// An imported manifest selects a capability compiled into Kit, not downloaded executable code.
struct SkillModule: Codable, Hashable {
    enum Kind: String, Codable, Hashable {
        case speedTest, stopwatch
        var title: String { self == .speedTest ? "Internet-Speedtest" : "Stoppuhr" }
        var disclosure: String {
            switch self {
            case .speedTest: "Kontaktiert Cloudflare erst nach Teststart; nutzt Testdaten und übermittelt deine IP-Adresse."
            case .stopwatch: "Zeitmessung und Runden bleiben vollständig auf diesem Gerät."
            }
        }
    }
    let kind: Kind
    var profile: SpeedProfile? = nil
    var upload: Bool? = nil
    var lapLimit: Int? = nil

    func validate() throws {
        switch kind {
        case .speedTest:
            guard lapLimit == nil else { throw KitError.message("Speedtest unterstützt kein Rundenlimit.") }
        case .stopwatch:
            guard profile == nil, upload == nil, (1...100).contains(lapLimit ?? 30) else {
                throw KitError.message("Stoppuhr erwartet ein Rundenlimit von 1 bis 100.")
            }
        }
    }
}

struct SkillModuleView: View {
    let skill: SkillSpec
    let module: SkillModule
    var body: some View {
        switch module.kind {
        case .speedTest: SpeedTestView(profile: module.profile ?? .quick, upload: module.upload ?? true)
        case .stopwatch: StopwatchModuleView(limit: module.lapLimit ?? 30)
        }
    }
}

private struct StopwatchModuleView: View {
    let limit: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var anchor: TimeInterval?
    @State private var elapsed: TimeInterval = 0
    @State private var laps: [TimeInterval] = []

    private func current() -> TimeInterval {
        elapsed + (anchor.map { max(0, ProcessInfo.processInfo.systemUptime - $0) } ?? 0)
    }

    var body: some View {
        Form {
            Section {
                TimelineView(.periodic(from: .now, by: 0.05)) { _ in
                    Text(format(current())).font(.system(.largeTitle, design: .monospaced).weight(.medium))
                        .monospacedDigit().contentTransition(.numericText())
                        .frame(maxWidth: .infinity).padding(.vertical, 30)
                        .accessibilityLabel("Verstrichene Zeit")
                }
                HStack {
                    Button {
                        if anchor != nil { elapsed = current(); anchor = nil }
                        else { anchor = ProcessInfo.processInfo.systemUptime }
                    } label: {
                        Label(anchor == nil ? "Start" : "Stopp", systemImage: anchor == nil ? "play.fill" : "pause.fill")
                            .frame(maxWidth: .infinity, minHeight: 46)
                    }.buttonStyle(.glassProminent)
                    Button {
                        if anchor != nil { laps.append(current()) }
                        else { elapsed = 0; laps = [] }
                    } label: {
                        Text(anchor == nil ? "Zurücksetzen" : "Runde").frame(maxWidth: .infinity, minHeight: 46)
                    }.buttonStyle(.glass).disabled(anchor != nil && laps.count >= limit)
                }
            }
            if !laps.isEmpty {
                Section("Runden") {
                    ForEach(Array(laps.indices.reversed()), id: \.self) { i in
                        LabeledContent("Runde \(i + 1)", value: format(laps[i] - (i == 0 ? 0 : laps[i - 1])))
                            .monospacedDigit()
                    }
                }
            }
        }.animation(reduceMotion ? nil : .spring(response: 0.3), value: laps.count)
    }

    private func format(_ time: TimeInterval) -> String {
        let cs = Int(max(0, time) * 100)
        return String(format: "%02d:%02d.%02d", cs / 6000, (cs / 100) % 60, cs % 100)
    }
}
