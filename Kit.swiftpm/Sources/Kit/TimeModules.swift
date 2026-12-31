import AudioToolbox
import SwiftUI

private func durationText(_ seconds: Int) -> String {
  String(format: "%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
}

private struct RunState {
  var start: Date?
  var saved: TimeInterval = 0
  func seconds(at time: Date) -> Int { Int(saved + max(0, time.timeIntervalSince(start ?? time))) }
  mutating func toggle() {
    if let start {
      saved += max(0, Date().timeIntervalSince(start))
      self.start = nil
    } else {
      start = Date()
    }
  }
}

struct CycleClock: View {
  let module: SkillModule
  @State private var active: Int
  @State private var rest: Int
  @State private var rounds = 4
  @State private var run = RunState()
  @State private var cue = 0
  init(module: SkillModule) {
    self.module = module
    _active = State(initialValue: module.value)
    _rest = State(initialValue: module.kind == .interval ? 20 : 5)
  }
  var body: some View {
    let focus = module.kind == .pomodoro
    let work = active * (focus ? 60 : 1)
    let cycle = work + rest * (focus ? 60 : 1)
    let total = cycle * (rounds - 1) + work
    Form {
      TimelineView(.periodic(from: .now, by: 0.25)) { context in
        let t = run.seconds(at: context.date)
        let done = t >= total
        let pause = t % cycle >= work
        VStack(spacing: 12) {
          Text(
            done
              ? "Fertig"
              : "\(pause ? "Pause" : focus ? "Fokus" : "Aktiv") · \(1+t/cycle) / \(rounds)")
          Text(durationText(done ? 0 : (pause ? cycle : work) - t % cycle)).font(
            .largeTitle.monospacedDigit())
          ProgressView(value: Double(min(t, total)), total: Double(total))
          HStack {
            Button(run.start == nil ? "Start" : "Pause") { run.toggle() }.disabled(done)
            Button("Zurücksetzen") { run = RunState() }
          }.buttonStyle(.bordered)
        }.frame(maxWidth: .infinity).padding(.vertical)
          .onChange(of: done ? -1 : (t / cycle) * 2 + (pause ? 1 : 0)) { _, _ in
            if run.start != nil {
              cue += 1
              AudioServicesPlaySystemSound(1057)
            }
          }
      }
      Section("Ablauf") {
        Stepper(
          "\(focus ? "Fokus" : "Aktiv") · \(active) \(focus ? "min":"s")", value: $active,
          in: 1...module.kind.info.maximum)
        Stepper("Pause · \(rest) \(focus ? "min":"s")", value: $rest, in: 1...120)
        Stepper("Runden · \(rounds)", value: $rounds, in: 1...100)
      }.disabled(run.start != nil || run.saved > 0)
      Text("Signale nur bei geöffnetem Modul.").font(.footnote).foregroundStyle(.secondary)
    }.sensoryFeedback(.success, trigger: cue)
  }
}

struct MultiClock: View {
  private struct Clock: Identifiable {
    let id = UUID()
    var name: String
    var minutes: Int
    var run = RunState()
  }
  let minutes: Int
  @State private var clocks: [Clock] = []
  var body: some View {
    List {
      Button("Timer hinzufügen", systemImage: "plus") { add() }
      ForEach($clocks) { $clock in
        VStack(alignment: .leading) {
          TextField("Name", text: $clock.name).font(.headline)
          Stepper("\(clock.minutes) min", value: $clock.minutes, in: 1...720).disabled(
            clock.run.start != nil || clock.run.saved > 0)
          TimelineView(.periodic(from: .now, by: 0.25)) { context in
            let remaining = max(0, clock.minutes * 60 - clock.run.seconds(at: context.date))
            HStack {
              Text(durationText(remaining)).monospacedDigit().foregroundStyle(
                remaining == 0 ? Color.orange : .primary)
              Spacer()
              Button(clock.run.start == nil ? "Start" : "Pause") { clock.run.toggle() }.disabled(
                remaining == 0)
              Button("Reset") { clock.run = RunState() }
            }.buttonStyle(.bordered).onChange(of: remaining) { _, v in
              if v == 0 { AudioServicesPlaySystemSound(1057) }
            }
          }
        }.padding(.vertical, 4)
      }.onDelete { clocks.remove(atOffsets: $0) }
      Text("Timer laufen in dieser Ansicht. Zum Entfernen nach links streichen.").font(.footnote)
    }.onAppear { if clocks.isEmpty { add() } }
  }
  private func add() { clocks.append(Clock(name: "Timer \(clocks.count+1)", minutes: minutes)) }
}

struct DeadlineClock: View {
  @AppStorage private var timestamp: Double
  init(key: String, days: Int) {
    _timestamp = AppStorage(
      wrappedValue: (Calendar.current.date(byAdding: .day, value: days, to: .now) ?? .now)
        .timeIntervalSince1970, "kit.deadline." + key)
  }
  var body: some View {
    let target = Date(timeIntervalSince1970: timestamp)
    Form {
      DatePicker(
        "Ziel", selection: Binding(get: { target }, set: { timestamp = $0.timeIntervalSince1970 }))
      TimelineView(.periodic(from: .now, by: 1)) { c in
        let t = max(0, Int(target.timeIntervalSince(c.date).rounded(.up)))
        VStack {
          Text(t == 0 ? "Ziel erreicht" : "\(t/86400) Tage")
          Text(durationText(t % 86400)).font(.largeTitle.monospacedDigit())
        }.frame(maxWidth: .infinity).padding()
      }
    }.onAppear { timestamp = target.timeIntervalSince1970 }
  }
}

struct WorldClock: View {
  @AppStorage private var zones: String
  @State private var selected = "Europe/Berlin"
  @State private var date = Date.now
  @State private var live = true
  init(key: String) {
    _zones = AppStorage(
      wrappedValue: "Europe/Berlin,America/New_York,Asia/Tokyo", "kit.zones." + key)
  }
  var body: some View {
    let ids = zones.split(separator: ",").map(String.init)
    Form {
      Toggle("Aktuelle Uhrzeit", isOn: $live)
      if !live { DatePicker("Vergleichen", selection: $date) }
      Picker("Zeitzone", selection: $selected) {
        ForEach(TimeZone.knownTimeZoneIdentifiers, id: \.self) { Text($0) }
      }
      Button("Hinzufügen") { zones = (ids + [selected]).joined(separator: ",") }.disabled(
        ids.contains(selected))
      ForEach(ids, id: \.self) { id in
        TimelineView(.periodic(from: .now, by: 1)) { c in
          LabeledContent(
            id.replacingOccurrences(of: "_", with: " "),
            value: dateString(
              live ? c.date : date, format: "dd.MM. HH:mm",
              zone: TimeZone(identifier: id) ?? .current))
        }
      }.onDelete { indices in
        var values = ids
        values.remove(atOffsets: indices)
        zones = values.joined(separator: ",")
      }
    }
  }
}

private struct Tally: Identifiable, Codable, Equatable {
  var id = UUID()
  var name: String
  var value = 0
  var since: Date?
}

struct ProjectClock: View {
  let key: String
  var body: some View { CounterBoard(key: key, step: 1, tracking: true) }
}

struct CounterBoard: View {
  let step: Int
  let tracking: Bool
  @AppStorage private var data: Data
  @State private var rows: [Tally] = []
  @State private var name = ""
  init(key: String, step: Int, tracking: Bool = false) {
    self.step = step
    self.tracking = tracking
    _data = AppStorage(wrappedValue: Data(), (tracking ? "kit.projects." : "kit.counts.") + key)
  }
  var body: some View {
    List {
      Section {
        TextField(tracking ? "Projektname" : "Name", text: $name)
        Button(tracking ? "Projekt anlegen" : "Zähler hinzufügen") {
          rows.append(Tally(name: name))
          name = ""
        }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      }
      ForEach($rows) { $row in
        VStack(alignment: .leading, spacing: 10) {
          Text(row.name).font(.headline)
          HStack {
            if tracking {
              TimelineView(.periodic(from: .now, by: 1)) { c in
                Text(
                  durationText(
                    row.value + max(0, Int(c.date.timeIntervalSince(row.since ?? c.date))))
                ).monospacedDigit()
              }
              Spacer()
              Button(row.since == nil ? "Start" : "Stopp") {
                if let date = row.since {
                  row.value += max(0, Int(-date.timeIntervalSinceNow))
                  row.since = nil
                } else {
                  row.since = Date()
                }
              }
            } else {
              Button("−\(step)") { row.value -= step }
              Text("\(row.value)").font(.title2.monospacedDigit()).frame(maxWidth: .infinity)
              Button("+\(step)") { row.value += step }
            }
          }.buttonStyle(.bordered)
        }.padding(.vertical, 6)
          .swipeActions {
            Button("Löschen", role: .destructive) { rows.removeAll { $0.id == row.id } }
          }
      }
    }.onAppear { rows = (try? JSONDecoder().decode([Tally].self, from: data)) ?? [] }
      .onChange(of: rows) { _, new in
        if let encoded = try? JSONEncoder().encode(new) { data = encoded }
      }
  }
}

struct ChoiceWheel: View {
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var options = "Ja\nNein\nVielleicht"
  @State private var degrees = 0.0
  @State private var winner = ""
  @State private var spinning = false
  var body: some View {
    let items = options.split(separator: "\n").map(String.init)
    let angle = 360 / Double(max(items.count, 1))
    Form {
      Section("Eine Option pro Zeile · 2 bis 20") {
        TextEditor(text: $options).frame(minHeight: 90).disabled(spinning).onChange(of: options) {
          winner = ""
        }
      }
      if (2...20).contains(items.count) {
        VStack(spacing: 8) {
          Image(systemName: "arrowtriangle.down.fill")
          ZStack {
            ForEach(items.indices, id: \.self) { i in
              let a = Double(i) * angle
              Path { p in
                p.move(to: CGPoint(x: 120, y: 120))
                p.addArc(
                  center: CGPoint(x: 120, y: 120), radius: 119,
                  startAngle: .degrees(a - angle / 2 - 90), endAngle: .degrees(a + angle / 2 - 90),
                  clockwise: false)
                p.closeSubpath()
              }.fill(
                Color(hue: Double(i) / Double(items.count), saturation: 0.65, brightness: 0.72))
              Text(String(items[i].prefix(8))).font(.caption.bold()).foregroundStyle(.white)
                .lineLimit(1).offset(y: -80).rotationEffect(.degrees(a))
            }
          }.frame(width: 240, height: 240).rotationEffect(.degrees(degrees)).accessibilityHidden(
            true)
          Text(winner).font(.title2.bold())
          Button("Drehen") {
            let index = Int.random(in: items.indices)
            spinning = true
            winner = ""
            withAnimation(
              reduce ? nil : .easeOut(duration: 2), completionCriteria: .logicallyComplete
            ) {
              degrees = (floor(degrees / 360) + 5) * 360 - Double(index) * angle
            } completion: {
              winner = items[index]
              spinning = false
            }
          }.buttonStyle(.borderedProminent).disabled(spinning)
        }.frame(maxWidth: .infinity)
      }
    }
  }
}

struct BeatClock: View {
  @State var bpm: Int
  @State private var beats = 4
  @State private var playing = false
  @State private var tick = 0
  @State private var haptic = true
  @Environment(\.scenePhase) private var scene
  var body: some View {
    Form {
      Text("\(bpm) BPM").font(.largeTitle.monospacedDigit())
      Stepper("Tempo", value: $bpm, in: 1...240)
      Stepper("Schläge pro Takt · \(beats)", value: $beats, in: 1...12)
      Toggle("Haptik", isOn: $haptic)
      HStack {
        ForEach(0..<beats, id: \.self) { i in
          Circle().fill(
            playing && tick % beats == i ? Color.accentColor : Color.secondary.opacity(0.25)
          ).frame(maxHeight: 32)
        }
      }
      Button(playing ? "Stopp" : "Start") { playing.toggle() }
    }.task(id: playing ? bpm : 0) {
      guard playing else { return }
      var next = ContinuousClock.now
      tick = 0
      while !Task.isCancelled {
        AudioServicesPlaySystemSound(tick % beats == 0 ? 1057 : 1104)
        if haptic { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
        next += Duration.seconds(60 / Double(bpm))
        do { try await Task.sleep(until: next, clock: .continuous) } catch { return }
        tick += 1
      }
    }.onChange(of: scene) { if scene != .active { playing = false } }
  }
}

struct PromptScreen: View {
  let speed: Int
  @State private var text = ""
  @State private var presenting = false
  @State private var size = 36.0
  @State private var mirror = false
  var body: some View {
    Form {
      TextEditor(text: $text).frame(minHeight: 220)
      Slider(value: $size, in: 20...80) { Text("Schriftgröße") }
      Toggle("Spiegeln", isOn: $mirror)
      Button("Teleprompter starten") { presenting = true }.disabled(text.isEmpty)
    }.fullScreenCover(isPresented: $presenting) {
      MovingText(text: text, size: size, mirror: mirror, rate: Double(speed))
    }
  }
}
private struct MovingText: View {
  let text: String
  let size: Double
  let mirror: Bool
  @State var rate: Double
  @State private var y = 0.0
  @State private var height = 0.0
  @State private var playing = true
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    VStack {
      GeometryReader { g in
        Text(text).font(.system(size: size)).frame(width: g.size.width, alignment: .leading)
          .fixedSize(horizontal: false, vertical: true)
          .onGeometryChange(for: CGFloat.self) {
            $0.size.height
          } action: {
            height = $0
          }
          .scaleEffect(x: mirror ? -1 : 1, y: 1).offset(y: g.size.height * 0.25 - y)
      }.clipped()
      Slider(value: $rate, in: 1...180) { Text("Tempo") }
      HStack {
        Button(playing ? "Pause" : "Start") { playing.toggle() }
        Spacer()
        Button("Anfang") { y = 0 }
        Spacer()
        Button("Fertig") { dismiss() }
      }
    }.padding().preferredColorScheme(.dark)
      .task(id: playing) {
        guard playing else { return }
        while !Task.isCancelled {
          do { try await Task.sleep(for: .milliseconds(20)) } catch { return }
          y += rate / 50
          if height > 0 && y > height {
            playing = false
            return
          }
        }
      }
  }
}
