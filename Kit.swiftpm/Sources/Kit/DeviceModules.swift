import AVFoundation
import Charts
import CoreMotion
import CoreNFC
import SwiftUI
import Vision

struct DeviceWorkbench: View {
  let kind: SkillModule.Kind
  @StateObject private var meter = DeviceMeter()
  @Environment(\.scenePhase) private var phase
  @State private var reference = 0.0
  var body: some View {
    Form {
      Section {
        Label(kind.disclosure, systemImage: kind.info.icon)
        if kind == .dropper || kind == .barcode {
          Text(
            "Die Kamera wird nur während der Messung ausgewertet. Es werden keine Aufnahmen gespeichert."
          )
        } else if kind == .noise {
          Text(
            "Der Pegel bezieht sich auf das digitale Maximum. Es werden keine Audiodateien gespeichert."
          )
        } else if kind == .nfc {
          Text("Halte die Oberkante des iPhones an den Tag. Links werden nur angezeigt.")
        }
        Button(meter.active ? "Stopp" : "Start") {
          if meter.active {
            meter.stop()
          } else {
            reference = 0
            meter.start(kind)
          }
        }.buttonStyle(.borderedProminent)
      }
      if !meter.error.isEmpty { Text(meter.error).foregroundStyle(.secondary) }
      if let frame = meter.preview {
        Image(uiImage: frame).resizable().scaledToFit()
          .overlay {
            if kind == .dropper {
              Circle().stroke(.black, lineWidth: 4).stroke(.white, lineWidth: 2).frame(
                width: 24, height: 24)
            }
          }
      }
      if !meter.text.isEmpty {
        HStack {
          if let tint = meter.tint {
            RoundedRectangle(cornerRadius: 12).fill(tint).frame(width: 50, height: 50)
          }
          CopyResult(value: meter.text)
        }
      }
      if meter.ready {
        Section {
          switch kind {
          case .angle:
            measurement(meter.x - reference, "°")
            Button("Als Nullpunkt setzen") { reference = meter.x }
          case .level:
            ZStack {
              Circle().stroke(.secondary, lineWidth: 1)
              Circle().stroke(.secondary).frame(width: 44, height: 44)
              Circle().fill(hypot(meter.x, meter.y) < 1 ? Color.green : Color.accentColor)
                .frame(width: 30, height: 30).offset(x: -meter.x, y: meter.y)
            }.frame(width: 220, height: 220).frame(maxWidth: .infinity)
            Text(String(format: "X %.1f°    Y %.1f°", meter.x, meter.y)).monospacedDigit()
            if meter.z > 0 { Text("Lege das Gerät mit dem Display nach oben ab.") }
          case .altitude: measurement(meter.x, "m")
          case .compass:
            Image(systemName: "location.north.fill").font(.system(size: 72)).foregroundStyle(.tint)
              .rotationEffect(.degrees(-meter.x)).frame(maxWidth: .infinity).padding()
            measurement(meter.x, "°")
            Text("Magnetisch Nord · Halte das Gerät flach und fern von Metall.")
          case .motion:
            Text(String(format: "X %.2f   Y %.2f   Z %.2f g", meter.x, meter.y, meter.z))
              .monospacedDigit()
            plot
          case .noise:
            measurement(meter.x, "dBFS")
            plot
          default: EmptyView()
          }
        }
      }
    }
    .onDisappear { meter.stop() }.onChange(of: phase) {
      if phase == .background {
        meter.stop()
      }
    }
  }
  private func measurement(_ value: Double, _ unit: String) -> some View {
    Text(String(format: "%.1f %@", value, unit)).font(.largeTitle.monospacedDigit()).frame(
      maxWidth: .infinity)
  }
  private var plot: some View {
    Chart(meter.history) { sample in
      LineMark(x: .value("Zeit", sample.date), y: .value("Wert", sample.value)).foregroundStyle(
        by: .value("Achse", sample.axis))
    }.chartXAxis(.hidden).frame(height: 180)
  }
}

private struct Sample: Identifiable {
  let id = UUID()
  let date: Date
  let axis: String
  let value: Double
}

private final class DeviceMeter: NSObject, ObservableObject, NFCNDEFReaderSessionDelegate {
  @Published var active = false
  @Published var ready = false
  @Published var error = ""
  @Published var text = ""
  @Published var preview: UIImage?
  @Published var tint: Color?
  @Published var history: [Sample] = []
  @Published var x = 0.0
  @Published var y = 0.0
  @Published var z = 0.0
  private let motion = CMMotionManager()
  private let altimeter = CMAltimeter()
  private var reader: NFCNDEFReaderSession?
  private var engine: AVAudioEngine?
  private var camera: ModuleCamera?
  private var token = UUID()
  private func fail(_ message: String) {
    stop()
    error = message
  }
  func stop() {
    token = UUID()
    active = false
    motion.stopDeviceMotionUpdates()
    motion.stopAccelerometerUpdates()
    altimeter.stopRelativeAltitudeUpdates()
    if let engine {
      engine.inputNode.removeTap(onBus: 0)
      engine.stop()
      try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
      self.engine = nil
    }
    camera?.stop()
    camera = nil
    preview = nil
    let session = reader
    reader = nil
    session?.invalidate()
  }
  func start(_ kind: SkillModule.Kind) {
    stop()
    let ticket = token
    error = ""
    text = ""
    tint = nil
    history = []
    ready = false
    active = true
    let unavailable = "Dieser Sensor ist auf diesem Gerät nicht verfügbar."
    switch kind {
    case .dropper, .barcode:
      Task { @MainActor [self] in
        let granted = await AVCaptureDevice.requestAccess(for: .video)
        guard token == ticket else { return }
        guard granted else { return fail("Erlaube den Kamerazugriff in den Systemeinstellungen.") }
        let source = ModuleCamera(barcode: kind == .barcode)
        camera = source
        source.start { [weak self] frame, result, color, problem in
          guard let self, self.token == ticket else { return }
          if let problem {
            self.fail(problem)
            return
          }
          self.preview = frame
          if let result {
            self.text = result
            self.tint = color
          }
        }
      }
    case .nfc:
      #if KIT_NFC
      guard NFCNDEFReaderSession.readingAvailable else {
        return fail("NFC benötigt ein unterstütztes iPhone mit NFC-Freigabe.")
      }
      reader = NFCNDEFReaderSession(delegate: self, queue: .main, invalidateAfterFirstRead: true)
      reader?.alertMessage = "Halte das iPhone an den NDEF-Tag."
      reader?.begin()
      #else
      fail("Diese Kit-Version ist ohne NFC-Berechtigung signiert. Zum Lesen brauchst du einen NFC-fähigen Build auf einem unterstützten iPhone.")
      #endif
    case .noise:
      Task { @MainActor in
        let granted = await AVAudioApplication.requestRecordPermission()
        guard token == ticket else { return }
        guard granted else {
          return fail("Erlaube den Mikrofonzugriff in den Systemeinstellungen.")
        }
        do { try listen(ticket) } catch { fail(error.localizedDescription) }
      }
    case .altitude:
      guard CMAltimeter.isRelativeAltitudeAvailable() else { return fail(unavailable) }
      altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] sample, err in
        guard let self, self.token == ticket else { return }
        guard let sample else { return self.fail(err?.localizedDescription ?? unavailable) }
        self.x = sample.relativeAltitude.doubleValue
        self.ready = true
      }
    case .motion:
      guard motion.isAccelerometerAvailable else { return fail(unavailable) }
      motion.accelerometerUpdateInterval = 0.1
      motion.startAccelerometerUpdates(to: .main) { [weak self] sample, err in
        guard let self, self.token == ticket else { return }
        guard let a = sample?.acceleration else {
          return self.fail(err?.localizedDescription ?? unavailable)
        }
        self.x = a.x
        self.y = a.y
        self.z = a.z
        self.ready = true
        self.append([("X", a.x), ("Y", a.y), ("Z", a.z)])
      }
    default:
      let frame: CMAttitudeReferenceFrame =
        kind == .compass ? .xMagneticNorthZVertical : .xArbitraryZVertical
      guard motion.isDeviceMotionAvailable,
        CMMotionManager.availableAttitudeReferenceFrames().contains(frame)
      else { return fail(unavailable) }
      motion.deviceMotionUpdateInterval = 0.08
      motion.startDeviceMotionUpdates(using: frame, to: .main) { [weak self] sample, err in
        guard let self, self.token == ticket else { return }
        guard let sample else { return self.fail(err?.localizedDescription ?? unavailable) }
        let g = sample.gravity
        if kind == .compass {
          guard sample.heading >= 0 else {
            self.error = "Bewege das Gerät zur Kalibrierung langsam in einer Acht."
            return
          }
          self.error = ""
          self.x = sample.heading
        } else if kind == .angle {
          self.x = acos(min(1, max(-1, -g.z))) * 180 / .pi
        } else {
          self.x = asin(min(1, max(-1, g.x))) * 180 / .pi
          self.y = asin(min(1, max(-1, g.y))) * 180 / .pi
          self.z = g.z
        }
        self.ready = true
      }
    }
  }
  private func append(_ values: [(String, Double)]) {
    let now = Date.now
    history += values.map { Sample(date: now, axis: $0.0, value: $0.1) }
    if history.count > values.count * 80 { history.removeFirst(values.count) }
  }
  private func listen(_ ticket: UUID) throws {
    let session = AVAudioSession.sharedInstance()
    try session.setCategory(.playAndRecord, mode: .measurement, options: [.mixWithOthers])
    try session.setActive(true)
    let audio = AVAudioEngine()
    let input = audio.inputNode
    let format = input.outputFormat(forBus: 0)
    guard format.channelCount > 0, format.sampleRate > 0 else {
      try? session.setActive(false)
      throw KitError.message("Kein Mikrofon verfügbar.")
    }
    input.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] buffer, _ in
      guard let channel = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return }
      let count = Int(buffer.frameLength)
      var sum = 0.0
      for i in 0..<count {
        let v = Double(channel[i])
        sum += v * v
      }
      let db = 10 * log10(max(1e-12, sum / Double(count)))
      DispatchQueue.main.async {
        guard let self, self.token == ticket else { return }
        self.x = db
        self.ready = true
        self.append([("dBFS", db)])
      }
    }
    engine = audio
    try audio.start()
  }
  func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
    guard reader === session else { return }
    reader = nil
    active = false
    if text.isEmpty {
      let code = (error as NSError).code
      self.error =
        code == NFCReaderError.readerSessionInvalidationErrorUserCanceled.rawValue
        ? ""
        : "NFC nicht verfügbar. Prüfe die NFC-Berechtigung des Builds. "
          + error.localizedDescription
    }
  }
  func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
    guard reader === session else { return }
    text = messages.flatMap(\.records).map { record in
      if let url = record.wellKnownTypeURIPayload() { return url.absoluteString }
      if let content = record.wellKnownTypeTextPayload().0 { return content }
      return record.payload.base64EncodedString()
    }.joined(separator: "\n")
  }
}

private final class ModuleCamera: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
  private let session = AVCaptureSession()
  private let queue = DispatchQueue(label: "kit.camera")
  private let context = CIContext()
  private let barcode: Bool
  private var last = 0.0
  private var receive: ((UIImage?, String?, Color?, String?) -> Void)?
  init(barcode: Bool) { self.barcode = barcode }
  func start(_ receive: @escaping (UIImage?, String?, Color?, String?) -> Void) {
    queue.async {
      self.receive = receive
      do {
        guard let device = AVCaptureDevice.default(for: .video) else {
          throw KitError.message("Keine Kamera verfügbar.")
        }
        let input = try AVCaptureDeviceInput(device: device)
        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        guard self.session.canAddInput(input) else { throw KitError.message("Kamera belegt.") }
        self.session.addInput(input)
        guard self.session.canAddOutput(output) else {
          throw KitError.message("Kein Kamerabild verfügbar.")
        }
        self.session.addOutput(output)
        if self.session.canSetSessionPreset(.hd1280x720) {
          self.session.sessionPreset = .hd1280x720
        }
        output.setSampleBufferDelegate(self, queue: self.queue)
        if let c = output.connection(with: .video), c.isVideoRotationAngleSupported(90) {
          c.videoRotationAngle = 90
        }
        self.session.startRunning()
        if !self.session.isRunning {
          throw KitError.message("Kamera konnte nicht gestartet werden.")
        }
      } catch { DispatchQueue.main.async { receive(nil, nil, nil, error.localizedDescription) } }
    }
  }
  func stop() {
    queue.async {
      self.receive = nil
      self.session.stopRunning()
    }
  }
  func captureOutput(
    _ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
    from connection: AVCaptureConnection
  ) {
    let now = ProcessInfo.processInfo.systemUptime
    guard now - last > 0.1, let pixel = CMSampleBufferGetImageBuffer(sampleBuffer), let receive
    else { return }
    last = now
    let image = CIImage(cvPixelBuffer: pixel)
    guard let cg = context.createCGImage(image, from: image.extent) else { return }
    let frame = UIImage(cgImage: cg)
    var result: String?
    var color: Color?
    if barcode {
      let scan = VNDetectBarcodesRequest()
      do {
        try VNImageRequestHandler(cgImage: cg).perform([scan])
        result = scan.results?.first?.payloadStringValue
      } catch {
        DispatchQueue.main.async { receive(nil, nil, nil, error.localizedDescription) }
        return
      }
    } else {
      let box = CGRect(x: image.extent.midX - 5, y: image.extent.midY - 5, width: 10, height: 10)
      let avg = image.applyingFilter(
        "CIAreaAverage", parameters: [kCIInputExtentKey: CIVector(cgRect: box)])
      var rgb = [UInt8](repeating: 0, count: 4)
      context.render(
        avg, toBitmap: &rgb, rowBytes: 4, bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
        format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
      result = String(format: "#%02X%02X%02X", rgb[0], rgb[1], rgb[2])
      color = Color(
        red: Double(rgb[0]) / 255, green: Double(rgb[1]) / 255, blue: Double(rgb[2]) / 255)
    }
    DispatchQueue.main.async { [result, color] in receive(frame, result, color, nil) }
  }
}
