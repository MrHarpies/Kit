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
    private var running: Bool { anchor != nil }
    private var durations: [TimeInterval] { laps.indices.map { laps[$0] - ($0 == 0 ? 0 : laps[$0 - 1]) } }

    private func current() -> TimeInterval {
        elapsed + (anchor.map { max(0, ProcessInfo.processInfo.systemUptime - $0) } ?? 0)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                TimelineView(.animation(minimumInterval: 0.05, paused: !running)) { _ in
                    dial(time: current())
                }
                controls
                if !laps.isEmpty { lapTable }
                else {
                    ContentUnavailableView("Noch keine Runden", systemImage: "flag.checkered",
                        description: Text("Tippe während der Messung auf „Runde“, um eine Zwischenzeit zu erfassen."))
                }
            }
            .padding(22).frame(maxWidth: 680).frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85), value: laps.count)
        .sensoryFeedback(.selection, trigger: running)
        .sensoryFeedback(.impact, trigger: laps.count)
    }

    private func dial(time: TimeInterval) -> some View {
        VStack(spacing: 17) {
            ZStack {
                Circle().strokeBorder(Color.secondary.opacity(0.13), lineWidth: 1)
                ForEach(0..<60) { index in
                    Capsule()
                        .fill(index.isMultiple(of: 5) ? Color.secondary.opacity(0.65) : Color.secondary.opacity(0.23))
                        .frame(width: index.isMultiple(of: 5) ? 2 : 1, height: index.isMultiple(of: 5) ? 11 : 5)
                        .offset(y: -104)
                        .rotationEffect(.degrees(Double(index) * 6))
                }
                Circle().trim(from: 0, to: time.truncatingRemainder(dividingBy: 60) / 60)
                    .stroke(Color.accentColor.gradient, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90)).padding(11)
                VStack(spacing: 8) {
                    Image(systemName: "stopwatch").font(.title2).foregroundStyle(.secondary)
                    Text(format(time))
                        .font(.system(size: 38, weight: .light, design: .monospaced))
                        .monospacedDigit().minimumScaleFactor(0.5).lineLimit(1)
                    Text(running ? "Läuft" : time > 0 ? "Pausiert" : "Bereit")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(running ? Color.accentColor : Color.secondary)
                }.padding(16)
            }
            .frame(width: 232, height: 232)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Verstrichene Zeit")
            .accessibilityValue(format(time))
            if running || time > 0 {
                LabeledContent("Aktuelle Runde", value: format(time - (laps.last ?? 0)))
                    .monospacedDigit().font(.subheadline).padding(.horizontal, 22)
            }
        }
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 28))
    }

    private var controls: some View {
        HStack(spacing: 14) {
            Button {
                if running { elapsed = current(); anchor = nil }
                else { anchor = ProcessInfo.processInfo.systemUptime }
            } label: {
                Label(running ? "Stopp" : elapsed > 0 ? "Fortsetzen" : "Start", systemImage: running ? "pause.fill" : "play.fill")
                    .font(.headline).frame(maxWidth: .infinity, minHeight: 52)
            }.buttonStyle(.glassProminent).tint(running ? .orange : .accentColor)
            Button {
                if running { laps.append(current()) }
                else { elapsed = 0; laps = [] }
            } label: {
                Label(running ? "Runde" : "Reset", systemImage: running ? "flag" : "arrow.counterclockwise")
                    .font(.headline).frame(maxWidth: .infinity, minHeight: 52)
            }.buttonStyle(.glass).disabled(running ? laps.count >= limit : elapsed == 0)
        }
    }

    private var lapTable: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text("Runden").font(.title2.bold()); Spacer(); Text("\(laps.count) / \(limit)").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary) }
            VStack(spacing: 0) {
                ForEach(Array(laps.indices.reversed()), id: \.self) { i in
                    let duration = durations[i]
                    let fastest = durations.count > 1 && duration == durations.min()
                    let slowest = durations.count > 1 && !fastest && duration == durations.max()
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Runde \(i + 1)").font(.headline)
                            if fastest || slowest {
                                Text(fastest ? "Schnellste" : "Langsamste").font(.caption)
                                    .foregroundStyle(fastest ? Color.green : Color.orange)
                            }
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 3) {
                            Text(format(duration)).font(.body.monospacedDigit().weight(.medium))
                            Text("Gesamt " + format(laps[i])).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }.padding(14)
                    if i != 0 { Divider().padding(.leading, 14) }
                }
            }.background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private func format(_ time: TimeInterval) -> String {
        let cs = Int(max(0, time) * 100)
        return String(format: "%02d:%02d.%02d", cs / 6000, (cs / 100) % 60, cs % 100)
    }
}
