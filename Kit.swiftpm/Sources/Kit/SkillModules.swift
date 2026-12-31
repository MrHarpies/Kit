import Foundation
import SwiftUI

// An imported manifest selects a capability compiled into Kit, not downloaded executable code.
struct SkillModule: Codable, Hashable {
  enum Kind: String, Codable, Hashable, CaseIterable {
    case speedTest, stopwatch
    case pomodoro
    case interval
    case multiTimer
    case track
    case countdown
    case world
    case wheel
    case counter
    case metronome
    case prompter
    case cutout
    case redact
    case palette
    case compare
    case ruler
    case split
    case compressPDF
    case audio
    case video
    case gif
    case rename
    case dropper
    case barcode
    case level
    case angle
    case compass
    case altitude
    case noise
    case motion
    case nfc
    var info:
      (title: String, icon: String, detail: String, setting: String?, initial: Int, maximum: Int)
    {
      switch self {
      case .speedTest:
        return (
          "Internet-Speedtest", "speedometer",
          "Kontaktiert Cloudflare nach Teststart und übermittelt deine IP-Adresse.", nil, 0, 0
        )
      case .stopwatch: return ("Stoppuhr", "stopwatch", "Zeit und Runden lokal messen.", nil, 0, 0)
      case .pomodoro:
        return ("Pomodoro", "timer", "Fokus und Pausen abwechseln.", "Fokus in Minuten", 25, 120)
      case .interval:
        return (
          "Intervalltimer", "repeat", "Belastung und Erholung in Runden.", "Aktive Sekunden", 40,
          3600
        )
      case .multiTimer:
        return (
          "Multitimer", "timer.square", "Mehrere Timer unabhängig starten.", "Minuten", 5, 720
        )
      case .track:
        return (
          "Zeiterfassung", "clock.badge.checkmark", "Projektzeiten auf diesem Gerät speichern.",
          nil, 0, 0
        )
      case .countdown:
        return (
          "Countdown", "calendar.badge.clock", "Zeit bis zu einem Termin anzeigen.",
          "Tage bis zum Ziel", 7, 3650
        )
      case .world: return ("Weltzeituhr", "globe", "Ortszeiten im Vergleich.", nil, 0, 0)
      case .wheel:
        return ("Zufallsrad", "circle.hexagongrid", "Eigene Optionen auslosen.", nil, 0, 0)
      case .counter:
        return (
          "Klickzähler", "plusminus.circle", "Benannte Zähler lokal speichern.", "Schrittweite", 1,
          1000
        )
      case .metronome:
        return (
          "Metronom", "metronome", "Tempo und Takt hören und fühlen.", "Schläge pro Minute", 100,
          240
        )
      case .prompter:
        return (
          "Teleprompter", "text.alignleft", "Text automatisch laufen lassen.", "Punkte pro Sekunde",
          30, 180
        )
      case .cutout:
        return (
          "Hintergrund entfernen", "person.crop.rectangle",
          "Ein Motiv als transparentes PNG freistellen.", nil, 0, 0
        )
      case .redact:
        return (
          "Schwärzen", "rectangle.fill", "Bereiche eines Bildes dauerhaft in einer Kopie abdecken.",
          nil, 0, 0
        )
      case .palette:
        return (
          "Farbpalette", "swatchpalette", "Häufige Bildfarben als HEX-Werte kopieren.", "Farben", 6,
          16
        )
      case .compare:
        return (
          "Bildvergleich", "rectangle.split.2x1",
          "Zwei Bilder mit einem Schieberegler vergleichen.", nil, 0, 0
        )
      case .ruler: return ("Pixel-Lineal", "ruler", "Abstände in Originalpixeln messen.", nil, 0, 0)
      case .split:
        return ("PDF-Splitter", "doc.on.doc", "Einen Seitenbereich als PDF sichern.", nil, 0, 0)
      case .compressPDF:
        return (
          "PDF-Kompressor", "doc.zipper", "Eine verkleinerte Bildkopie des PDFs erstellen.",
          "JPEG-Qualität in Prozent", 65, 100
        )
      case .audio:
        return (
          "Audioextraktion", "waveform", "Die Tonspur eines Videos als M4A sichern.", nil, 0, 0
        )
      case .video:
        return ("Videokompressor", "film", "Videos verkleinern und als MP4 teilen.", nil, 0, 0)
      case .gif:
        return (
          "GIF-Ersteller", "photo.stack", "Einen kurzen Videoausschnitt animieren.",
          "Bilder pro Sekunde", 8, 15
        )
      case .rename:
        return (
          "Stapelumbenennung", "textformat.123", "Mehrere Dateien als nummerierte Kopien teilen.",
          nil, 0, 0
        )
      case .dropper:
        return (
          "Farbpipette", "eyedropper", "Mit der Kamera die Farbe in der Bildmitte messen.", nil, 0,
          0
        )
      case .barcode:
        return (
          "Barcode-Scanner", "barcode.viewfinder", "Codes live mit der Kamera auslesen.", nil, 0, 0
        )
      case .level:
        return ("Wasserwaage", "level", "Die Neigung auf zwei Achsen ausrichten.", nil, 0, 0)
      case .angle:
        return ("Winkelmesser", "angle", "Neigung relativ zu einer Referenz messen.", nil, 0, 0)
      case .compass:
        return (
          "Kompass", "location.north", "Magnetische Richtung ohne Standortbestimmung anzeigen.",
          nil, 0, 0
        )
      case .altitude:
        return (
          "Höhenmesser", "mountain.2", "Höhenänderung ab dem Start per Barometer messen.", nil, 0, 0
        )
      case .noise:
        return (
          "Geräuschpegel", "waveform.circle",
          "Mikrofonpegel in dBFS messen. Keine kalibrierte Schallmessung.", nil, 0, 0
        )
      case .motion:
        return (
          "Bewegungssensor", "move.3d", "Beschleunigung auf drei Achsen darstellen.", nil, 0, 0
        )
      case .nfc:
        return (
          "NFC-Leser", "wave.3.right", "NDEF-Tags lesen. Erfordert ein unterstütztes iPhone und einen Build mit NFC-Berechtigung.", nil, 0, 0
        )
      }
    }
    var title: String { info.title }
    var disclosure: String { info.detail }
  }
  let kind: Kind
  var profile: SpeedProfile? = nil
  var upload: Bool? = nil
  var lapLimit: Int? = nil

  var parameter: Int? = nil
  var value: Int { parameter ?? kind.info.initial }
  func validate() throws {
    if let parameter, parameter < 1 || parameter > kind.info.maximum {
      throw KitError.message("Ungültige Modul-Einstellung.")
    }
    switch kind {
    case .speedTest:
      guard lapLimit == nil else {
        throw KitError.message("Speedtest unterstützt kein Rundenlimit.")
      }
    case .stopwatch:
      guard profile == nil, upload == nil, (1...100).contains(lapLimit ?? 30) else {
        throw KitError.message("Stoppuhr erwartet ein Rundenlimit von 1 bis 100.")
      }
    default:
      guard profile == nil, upload == nil, lapLimit == nil else {
        throw KitError.message("Diese Einstellungen gehören zu einem anderen Modul.")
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
    case .pomodoro: CycleClock(module: module)
    case .interval: CycleClock(module: module)
    case .multiTimer: MultiClock(minutes: module.value)
    case .track: ProjectClock(key: skill.id)
    case .countdown: DeadlineClock(key: skill.id, days: module.value)
    case .world: WorldClock(key: skill.id)
    case .wheel: ChoiceWheel()
    case .counter: CounterBoard(key: skill.id, step: module.value)
    case .metronome: BeatClock(bpm: module.value)
    case .prompter: PromptScreen(speed: module.value)
    case .cutout: ImageWorkbench(module: module)
    case .redact: ImageWorkbench(module: module)
    case .palette: ImageWorkbench(module: module)
    case .compare: ImageWorkbench(module: module)
    case .ruler: ImageWorkbench(module: module)
    case .split: FileWorkbench(module: module)
    case .compressPDF: FileWorkbench(module: module)
    case .audio: FileWorkbench(module: module)
    case .video: FileWorkbench(module: module)
    case .gif: FileWorkbench(module: module)
    case .rename: FileWorkbench(module: module)
    case .dropper: DeviceWorkbench(kind: module.kind)
    case .barcode: DeviceWorkbench(kind: module.kind)
    case .level: DeviceWorkbench(kind: module.kind)
    case .angle: DeviceWorkbench(kind: module.kind)
    case .compass: DeviceWorkbench(kind: module.kind)
    case .altitude: DeviceWorkbench(kind: module.kind)
    case .noise: DeviceWorkbench(kind: module.kind)
    case .motion: DeviceWorkbench(kind: module.kind)
    case .nfc: DeviceWorkbench(kind: module.kind)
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
  private var durations: [TimeInterval] {
    laps.indices.map { laps[$0] - ($0 == 0 ? 0 : laps[$0 - 1]) }
  }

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
        if !laps.isEmpty {
          lapTable
        } else {
          ContentUnavailableView(
            "Noch keine Runden", systemImage: "flag.checkered",
            description: Text(
              "Tippe während der Messung auf „Runde“, um eine Zwischenzeit zu erfassen."))
        }
      }
      .padding(22).frame(maxWidth: 680).frame(maxWidth: .infinity)
    }
    .background(Color(uiColor: .systemGroupedBackground))
    .animation(
      reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85), value: laps.count
    )
    .sensoryFeedback(.selection, trigger: running)
    .sensoryFeedback(.impact, trigger: laps.count)
  }

  private func dial(time: TimeInterval) -> some View {
    VStack(spacing: 17) {
      ZStack {
        Circle().strokeBorder(Color.secondary.opacity(0.13), lineWidth: 1)
        ForEach(0..<60) { index in
          Capsule()
            .fill(
              index.isMultiple(of: 5)
                ? Color.secondary.opacity(0.65) : Color.secondary.opacity(0.23)
            )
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
    .background(
      Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 28))
  }

  private var controls: some View {
    HStack(spacing: 14) {
      Button {
        if running {
          elapsed = current()
          anchor = nil
        } else {
          anchor = ProcessInfo.processInfo.systemUptime
        }
      } label: {
        Label(
          running ? "Stopp" : elapsed > 0 ? "Fortsetzen" : "Start",
          systemImage: running ? "pause.fill" : "play.fill"
        )
        .font(.headline).frame(maxWidth: .infinity, minHeight: 52)
      }.buttonStyle(.glassProminent).tint(running ? .orange : .accentColor)
      Button {
        if running {
          laps.append(current())
        } else {
          elapsed = 0
          laps = []
        }
      } label: {
        Label(running ? "Runde" : "Reset", systemImage: running ? "flag" : "arrow.counterclockwise")
          .font(.headline).frame(maxWidth: .infinity, minHeight: 52)
      }.buttonStyle(.glass).disabled(running ? laps.count >= limit : elapsed == 0)
    }
  }

  private var lapTable: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Text("Runden").font(.title2.bold())
        Spacer()
        Text("\(laps.count) / \(limit)").font(.subheadline.monospacedDigit()).foregroundStyle(
          .secondary)
      }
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
              Text("Gesamt " + format(laps[i])).font(.caption.monospacedDigit()).foregroundStyle(
                .secondary)
            }
          }.padding(14)
          if i != 0 { Divider().padding(.leading, 14) }
        }
      }.background(
        Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }
  }

  private func format(_ time: TimeInterval) -> String {
    let cs = Int(max(0, time) * 100)
    return String(format: "%02d:%02d.%02d", cs / 6000, (cs / 100) % 60, cs % 100)
  }
}
