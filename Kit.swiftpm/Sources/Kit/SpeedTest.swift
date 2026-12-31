import SwiftUI
import Foundation
import Security

enum SpeedProfile: String, Codable, Hashable, CaseIterable, Identifiable {
    case quick, standard
    var id: String { rawValue }
    var title: String { self == .quick ? "Schnell" : "Ausführlich" }
    var downloadSize: Int { self == .quick ? 2_000_000 : 20_000_000 }
    var uploadSize: Int { self == .quick ? 1_000_000 : 5_000_000 }
    func dataLabel(upload: Bool) -> String {
        "ca. \((downloadSize + (upload ? uploadSize : 0)) / 1_000_000) MB + Protokolldaten"
    }
}

private struct SpeedResult {
    let latency: Double
    let jitter: Double
    let download: Double
    let upload: Double?
}

// A download is streamed to a temporary file; terminate if a server exceeds the expected body.
private final class SpeedDownloadLimit: NSObject, URLSessionDownloadDelegate {
    let limit: Int
    init(limit: Int) { self.limit = limit }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        if totalBytesWritten > Int64(limit) || totalBytesExpectedToWrite > Int64(limit) {
            downloadTask.cancel()
        }
    }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didFinishDownloadingTo location: URL) {}
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

private enum SpeedTestService {
    static let host = "speed.cloudflare.com"

    static func run(profile: SpeedProfile, upload: Bool, cellular: Bool,
                    progress: @MainActor (String, Double) -> Void) async throws -> SpeedResult {
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil; config.httpCookieStorage = nil; config.httpShouldSetCookies = false
        config.urlCredentialStorage = nil; config.allowsCellularAccess = cellular
        config.timeoutIntervalForRequest = 25; config.timeoutIntervalForResource = 45
        let delegate = SpeedDownloadLimit(limit: profile.downloadSize)
        let session = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
        defer { session.invalidateAndCancel() }

        func download(_ count: Int) async throws -> Double {
            var c = URLComponents()
            c.scheme = "https"; c.host = host; c.path = "/__down"
            c.queryItems = [URLQueryItem(name: "bytes", value: String(count))]
            guard let url = c.url else { throw KitError.message("Ungültige Testadresse.") }
            var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
            req.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
            req.setValue("identity", forHTTPHeaderField: "Accept-Encoding")
            let start = ProcessInfo.processInfo.systemUptime
            let (temp, response) = try await session.download(for: req)
            let duration = max(0.001, ProcessInfo.processInfo.systemUptime - start)
            defer { try? FileManager.default.removeItem(at: temp) }
            try validate(response)
            let size = (try FileManager.default.attributesOfItem(atPath: temp.path)[.size] as? NSNumber)?.intValue
            guard size == count else { throw KitError.message("Der Testserver lieferte nicht die angeforderte Datenmenge.") }
            return duration
        }

        await progress("Latenz messen", 0.10)
        _ = try await download(1) // Warm-up; not included in the HTTP response-time estimate.
        var samples: [Double] = []
        for i in 0..<4 {
            try Task.checkCancellation()
            samples.append(try await download(1) * 1000)
            await progress("Latenz messen", 0.10 + Double(i + 1) * 0.065)
        }
        let sorted = samples.sorted()
        let median = (sorted[1] + sorted[2]) / 2
        let variation = zip(samples.dropFirst(), samples).map { abs($0.0 - $0.1) }.reduce(0, +) / 3

        await progress("Download messen", 0.40)
        let downSeconds = try await download(profile.downloadSize)
        let downSpeed = Double(profile.downloadSize) * 8 / downSeconds / 1_000_000
        try Task.checkCancellation()

        var upSpeed: Double?
        if upload {
            await progress("Upload messen", 0.78)
            guard let url = URL(string: "https://speed.cloudflare.com/__up") else { throw KitError.message("Ungültige Testadresse.") }
            var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
            req.httpMethod = "POST"
            req.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
            // Random test data only, no user information.
            var payload = Data(count: profile.uploadSize)
            let status = payload.withUnsafeMutableBytes { (bytes: UnsafeMutableRawBufferPointer) -> OSStatus in
                guard let base = bytes.baseAddress else { return errSecParam }
                return SecRandomCopyBytes(kSecRandomDefault, bytes.count, base)
            }
            guard status == errSecSuccess else { throw KitError.message("Testdaten konnten nicht erzeugt werden.") }
            try Task.checkCancellation()
            let start = ProcessInfo.processInfo.systemUptime
            let (_, response) = try await session.upload(for: req, from: payload)
            let duration = max(0.001, ProcessInfo.processInfo.systemUptime - start)
            try validate(response)
            upSpeed = Double(payload.count) * 8 / duration / 1_000_000
        }
        try Task.checkCancellation()
        await progress("Messung abgeschlossen", 1)
        return SpeedResult(latency: median, jitter: variation, download: downSpeed, upload: upSpeed)
    }

    private static func validate(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
              response.url?.scheme == "https", response.url?.host == host else {
            throw KitError.message("Testserver nicht verfügbar oder unerwartete Antwort.")
        }
    }
}

struct SpeedTestView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var profile: SpeedProfile
    @State private var cellular = false
    @State private var upload: Bool
    @State private var task: Task<Void, Never>?
    @State private var phase = "Bereit"
    @State private var progress = 0.0
    @State private var result: SpeedResult?
    @State private var error = ""

    init(profile: SpeedProfile, upload: Bool) {
        _profile = State(initialValue: profile)
        _upload = State(initialValue: upload)
    }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 20) {
                    ZStack {
                        Circle().stroke(Color.accentColor.opacity(0.13), lineWidth: 9)
                        Circle().trim(from: 0, to: progress)
                            .stroke(Color.accentColor.gradient, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Image(systemName: "speedometer")
                            .font(.system(size: 51, weight: .light)).foregroundStyle(.tint)
                            .symbolEffect(.bounce, value: reduceMotion ? false : result != nil)
                    }
                    .frame(width: 124, height: 124)
                    .accessibilityHidden(true)
                    Text(result.map { $0.download.formatted(.number.precision(.fractionLength(1))) } ?? "–")
                        .font(.system(.largeTitle, design: .rounded).bold()).monospacedDigit()
                        .contentTransition(reduceMotion ? .identity : .numericText())
                    Text("Download · Mbit/s").foregroundStyle(.secondary)
                    ProgressView(value: progress).accessibilityLabel("Messfortschritt")
                    Text(phase).font(.subheadline).foregroundStyle(.secondary)
                    if task != nil { Text("Messphase · \(Int(progress * 100)) %").font(.caption.monospacedDigit()).foregroundStyle(.secondary) }
                }
                .padding(.vertical, 28).frame(maxWidth: .infinity)
                if let result {
                    metric("Upload", result.upload, unit: "Mbit/s", icon: "arrow.up")
                    metric("HTTP-Latenz", result.latency, unit: "ms", icon: "timer")
                    metric("Latenzschwankung", result.jitter, unit: "ms", icon: "waveform.path")
                    ShareLink(item: report(result)) { Label("Ergebnis teilen", systemImage: "square.and.arrow.up") }
                }
            }
            Section("Test konfigurieren") {
                Picker("Messung", selection: $profile) {
                    ForEach(SpeedProfile.allCases) { Text($0.title).tag($0) }
                }
                Toggle("Upload messen", isOn: $upload)
                Toggle("Mobilfunk zulassen", isOn: $cellular)
            }.disabled(task != nil)
            Section {
                if task == nil {
                    Button { start() } label: {
                        Label("Speedtest starten", systemImage: "play.fill").frame(maxWidth: .infinity, minHeight: 50)
                    }.buttonStyle(.glassProminent)
                } else {
                    Button { task?.cancel(); phase = "Test wird abgebrochen …" } label: {
                        Label("Test abbrechen", systemImage: "stop.fill").frame(maxWidth: .infinity, minHeight: 50)
                    }.buttonStyle(.glass)
                }
                ErrorRow(message: error)
            } footer: {
                Text("Testdaten: \(profile.dataLabel(upload: upload)). Bei Teststart wird speed.cloudflare.com kontaktiert; der Server erfährt deine IP-Adresse. Keine Konten, keine App-Analyse, kein automatischer Test. Ergebnisse sind eine Schätzung über HTTP, kein ICMP-Ping und keine garantierte Leitungsrate.")
            }
        }
        .onDisappear { task?.cancel() }
        .onChange(of: scenePhase) { _, value in if value != .active { task?.cancel() } }
        .sensoryFeedback(.success, trigger: result != nil)
    }

    private func metric(_ name: String, _ value: Double?, unit: String, icon: String) -> some View {
        LabeledContent {
            Text(value.map { "\($0.formatted(.number.precision(.fractionLength(1)))) \(unit)" } ?? "Nicht gemessen")
                .monospacedDigit()
        } label: { Label(name, systemImage: icon) }
    }

    private func report(_ value: SpeedResult) -> String {
        let uploadText = value.upload.map { String(format: "%.1f Mbit/s", $0) } ?? "Nicht gemessen"
        return String(format: "Kit Speedtest (HTTP)\nDownload: %.1f Mbit/s\nUpload: %@\nHTTP-Latenz: %.1f ms\nLatenzschwankung: %.1f ms", value.download, uploadText, value.latency, value.jitter)
    }

    @MainActor private func start() {
        guard task == nil else { return }
        result = nil; error = ""; progress = 0; phase = "Messung wird vorbereitet"
        let selected = profile, send = upload, mobile = cellular
        task = Task { @MainActor in
            defer { task = nil }
            do {
                let measured = try await SpeedTestService.run(profile: selected, upload: send, cellular: mobile) { label, fraction in
                    phase = label
                    withAnimation(reduceMotion ? nil : .spring(response: 0.35)) { progress = fraction }
                }
                try Task.checkCancellation()
                result = measured
            } catch let failure {
                if Task.isCancelled { phase = "Abgebrochen"; progress = 0 }
                else { phase = "Messung fehlgeschlagen"; error = failure.localizedDescription; progress = 0 }
            }
        }
    }
}
