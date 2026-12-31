import AVFoundation
import ImageIO
import PDFKit
import SwiftUI
import UniformTypeIdentifiers

struct FileWorkbench: View {
  let module: SkillModule
  @State private var choosing = false
  @State private var sources: [URL] = []
  @State private var error = ""
  @State private var result: ExportItem?
  @State private var busy = false
  @State private var pages = 1
  @State private var options = MediaOptions()
  @State private var size = 0
  @State private var thumbnailImage: UIImage?
  private var kind: SkillModule.Kind { module.kind }
  private var pdf: Bool { kind == .split || kind == .compressPDF }
  var body: some View {
    Form {
      Section {
        Button(kind == .rename ? "Dateien auswählen" : "Datei auswählen", systemImage: "folder") {
          choosing = true
        }
        if !sources.isEmpty {
          Text(kind == .rename ? "\(sources.count) Dateien" : sources[0].lastPathComponent)
          Text(ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file))
            .foregroundStyle(.secondary)
        }
      }
      if !sources.isEmpty {
        Section("Optionen") {
          switch kind {
          case .split:
            Stepper("Von Seite \(options.first)", value: $options.first, in: 1...options.last)
            Stepper("Bis Seite \(options.last)", value: $options.last, in: options.first...pages)
          case .compressPDF:
            Stepper("JPEG-Qualität · \(options.quality) %", value: $options.quality, in: 1...100)
            Text(
              "Die Seiten werden zu Bildern. Textsuche, Links und Formularfelder gehen in der Kopie verloren. Die Datei kann größer werden."
            ).font(.footnote)
          case .rename:
            TextField("Basisname", text: $options.prefix)
            Stepper("Startnummer · \(options.number)", value: $options.number, in: 0...9999)
            ForEach(sources.indices.prefix(10), id: \.self) { i in
              LabeledContent(sources[i].lastPathComponent, value: options.name(i, sources[i]))
            }
            Text("Die nummerierten Kopien werden in einem ZIP gesichert.").font(.footnote)
          case .gif:
            Stepper("Start · \(options.offset) s", value: $options.offset, in: 0...86400)
            Stepper("Länge · \(options.length) s", value: $options.length, in: 1...10)
            Text("Bis zu 480 Pixel · \(module.value) Bilder/s")
          case .video:
            Picker("Auflösung", selection: $options.preset) {
              Text("480p").tag(AVAssetExportPreset640x480)
              Text("720p").tag(AVAssetExportPreset1280x720)
              Text("1080p").tag(AVAssetExportPreset1920x1080)
            }
          default: Text("Tonspur als M4A speichern")
          }
        }
        Button(kind == .rename ? "ZIP erstellen" : "Kopie erstellen") { run() }.disabled(
          kind == .rename && options.prefix.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      }
      if busy { ProgressView("Verarbeitung …") }
      if !error.isEmpty { Text(error).foregroundStyle(.red) }
      if let thumbnailImage {
        Section("Erste Seite der Kopie") {
          Image(uiImage: thumbnailImage).resizable().scaledToFit()
        }
      }
      if let result, let bytes = try? result.url.resourceValues(forKeys: [.fileSizeKey]).fileSize {
        LabeledContent(
          "Ausgabe",
          value: ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file))
      }
      ExportPanel(item: result)
    }.disabled(busy)
      .onChange(of: options) {
        result = nil
        thumbnailImage = nil
      }
      .fileImporter(
        isPresented: $choosing,
        allowedContentTypes: kind == .rename ? [.data] : pdf ? [.pdf] : [.movie],
        allowsMultipleSelection: kind == .rename
      ) { response in
        do {
          let urls = try response.get()
          guard !urls.isEmpty, urls.count <= 200 else {
            throw KitError.message("Wähle bis zu 200 Dateien.")
          }
          let isPDF = pdf
          let limit = kind == .rename || pdf ? 100_000_000 : 1_000_000_000
          busy = true
          sources = []
          error = ""
          result = nil
          thumbnailImage = nil
          Task {
            defer { busy = false }
            do {
              let info = try await Task.detached {
                var total = 0
                var count = 1
                for url in urls {
                  let access = url.startAccessingSecurityScopedResource()
                  defer { if access { url.stopAccessingSecurityScopedResource() } }
                  guard let bytes = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
                    bytes <= limit - total
                  else {
                    throw KitError.message("Dateigrenze überschritten (\(limit/1_000_000) MB).")
                  }
                  total += bytes
                  if isPDF {
                    guard let doc = PDFDocument(url: url), !doc.isLocked, doc.pageCount > 0 else {
                      throw KitError.message("PDF ist gesperrt oder ungültig.")
                    }
                    count = doc.pageCount
                  }
                }
                return (total, count)
              }.value
              size = info.0
              pages = info.1
              options = MediaOptions(last: pages, quality: kind == .compressPDF ? module.value : 65)
              sources = urls
            } catch { self.error = error.localizedDescription }
          }
        } catch { self.error = error.localizedDescription }
      }
  }
  private func run() {
    let files = sources
    let settings = options
    let config = module
    error = ""
    result = nil
    thumbnailImage = nil
    busy = true
    Task {
      defer { busy = false }
      do {
        let item = try await Task.detached { try await settings.process(files, config) }.value
        if pdf {
          thumbnailImage = PDFDocument(url: item.url)?.page(at: 0)?.thumbnail(
            of: CGSize(width: 400, height: 500), for: .mediaBox)
        }
        result = item
      } catch { self.error = error.localizedDescription }
    }
  }
}

private struct MediaOptions: Equatable {
  var first = 1, last = 1, quality = 65, number = 1, offset = 0, length = 3
  var prefix = "Kit"
  var preset = AVAssetExportPreset1280x720
  func name(_ index: Int, _ url: URL) -> String {
    safeName(
      String(prefix.prefix(60)) + "-" + String(format: "%03d", index + number)
        + (url.pathExtension.isEmpty ? "" : "." + url.pathExtension))
  }
  func process(_ files: [URL], _ config: SkillModule) async throws -> ExportItem {
    let kind = config.kind
    if kind == .rename {
      var entries = [ZipEntry]()
      var remaining = ZipCodec.maxBytes
      for (i, url) in files.enumerated() {
        let bytes = try readLocal(url, max: remaining)
        remaining -= bytes.count
        entries.append(ZipEntry(name: name(i, url), data: bytes))
      }
      return try ExportItem(ZipCodec.encode(entries), name: "Umbenannt.zip")
    }
    guard let url = files.first else { throw KitError.message("Keine Datei gewählt.") }
    let access = url.startAccessingSecurityScopedResource()
    defer { if access { url.stopAccessingSecurityScopedResource() } }
    if kind == .compressPDF || kind == .split { return try document(url, split: kind == .split) }
    let asset = AVURLAsset(url: url)
    if kind == .gif { return try await gif(asset, fps: config.value) }
    let audio = kind == .audio
    if audio, try await asset.loadTracks(withMediaType: .audio).isEmpty {
      throw KitError.message("Das Video hat keine Tonspur.")
    }
    let type: AVFileType = audio ? .m4a : .mp4
    guard
      let session = AVAssetExportSession(
        asset: asset, presetName: audio ? AVAssetExportPresetAppleM4A : preset),
      session.supportedFileTypes.contains(type)
    else {
      throw KitError.message("Dieses Format wird für die gewählte Ausgabe nicht unterstützt.")
    }
    let item = try ExportItem(destination: audio ? "Tonspur.m4a" : "Video.mp4")
    try await session.export(to: item.url, as: type)
    return item
  }
  private func document(_ url: URL, split: Bool) throws -> ExportItem {
    guard let doc = PDFDocument(url: url), !doc.isLocked, first >= 1, last <= doc.pageCount,
      first <= last
    else { throw KitError.message("Bitte PDF erneut auswählen.") }
    let item = try ExportItem(destination: split ? "Seiten.pdf" : "Komprimiert.pdf")
    if split {
      let out = PDFDocument()
      for idx in (first - 1)..<last {
        guard let page = doc.page(at: idx)?.copy() as? PDFPage else {
          throw KitError.message("Seite nicht lesbar.")
        }
        out.insert(page, at: out.pageCount)
      }
      guard out.write(to: item.url) else {
        throw KitError.message("PDF konnte nicht geschrieben werden.")
      }
    } else {
      guard doc.pageCount <= 200 else {
        throw KitError.message("Maximal 200 Seiten pro Komprimierung.")
      }
      var failed = false
      try UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595, height: 842)).writePDF(
        to: item.url
      ) { ctx in
        for idx in 0..<doc.pageCount {
          autoreleasepool {
            guard let page = doc.page(at: idx) else {
              failed = true
              return
            }
            let bounds = page.bounds(for: .mediaBox)
            let rotated = page.rotation % 180 != 0
            let size = rotated ? CGSize(width: bounds.height, height: bounds.width) : bounds.size
            guard size.width > 0, size.height > 0, max(size.width, size.height) <= 20000 else {
              failed = true
              return
            }
            let factor = min(2, 1440 / max(size.width, size.height))
            let thumb = page.thumbnail(
              of: CGSize(width: size.width * factor, height: size.height * factor), for: .mediaBox)
            guard let jpeg = thumb.jpegData(compressionQuality: Double(quality) / 100),
              let image = UIImage(data: jpeg)
            else {
              failed = true
              return
            }
            let frame = CGRect(origin: .zero, size: size)
            ctx.beginPage(withBounds: frame, pageInfo: [:])
            image.draw(in: frame)
          }
          if failed { break }
        }
      }
      if failed { throw KitError.message("Eine PDF-Seite ist nicht lesbar.") }
    }
    return item
  }
  private func gif(_ asset: AVAsset, fps: Int) async throws -> ExportItem {
    let duration = try await asset.load(.duration).seconds
    guard duration.isFinite, duration > Double(offset) else {
      throw KitError.message("Der Start muss innerhalb des Videos liegen.")
    }
    let generator = AVAssetImageGenerator(asset: asset)
    generator.appliesPreferredTrackTransform = true
    generator.maximumSize = CGSize(width: 480, height: 480)
    generator.requestedTimeToleranceBefore = .zero
    generator.requestedTimeToleranceAfter = CMTime(
      seconds: 1 / Double(fps), preferredTimescale: 600)
    let frames = max(1, Int(min(Double(length), duration - Double(offset)) * Double(fps)))
    let item = try ExportItem(destination: "Ausschnitt.gif")
    guard
      let dest = CGImageDestinationCreateWithURL(
        item.url as CFURL, UTType.gif.identifier as CFString, frames, nil)
    else { throw KitError.message("GIF nicht verfügbar.") }
    CGImageDestinationSetProperties(
      dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
    for i in 0..<frames {
      let time = CMTime(seconds: Double(offset) + Double(i) / Double(fps), preferredTimescale: 600)
      let image = try await generator.image(at: time).image
      CGImageDestinationAddImage(
        dest, image,
        [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 1 / Double(fps)]]
          as CFDictionary)
    }
    guard CGImageDestinationFinalize(dest) else {
      throw KitError.message("GIF-Export fehlgeschlagen.")
    }
    return item
  }
}
