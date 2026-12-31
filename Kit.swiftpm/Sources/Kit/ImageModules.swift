import CoreImage
import PhotosUI
import SwiftUI
import Vision

struct ImageWorkbench: View {
  let module: SkillModule
  @State private var photo: PhotosPickerItem?
  @State private var second: PhotosPickerItem?
  @State private var image: UIImage?
  @State private var other: UIImage?
  @State private var preview: UIImage?
  @State private var colors: [Int] = []
  @State private var split = 0.5
  @State private var selection: CGRect?
  @State private var boxes: [CGRect] = []
  @State private var points: [CGPoint] = []
  @State private var result: ExportItem?
  @State private var error = ""
  @State private var busy = false
  private var kind: SkillModule.Kind { module.kind }
  var body: some View {
    Form {
      Section {
        PhotosPicker(selection: $photo, matching: .images) {
          Label("Bild auswählen", systemImage: "photo")
        }
        if kind == .compare {
          PhotosPicker(selection: $second, matching: .images) {
            Label("Vergleichsbild", systemImage: "photo.on.rectangle")
          }
        }
      }.disabled(busy)
      if let image {
        Section {
          canvas(image)
          switch kind {
          case .compare:
            Slider(value: $split) { Text("Trennlinie") }
            Text("Das zweite Bild wird auf das Format des ersten skaliert.").font(.caption)
          case .redact:
            Text(
              "Ziehe mit dem Finger Rechtecke über private Stellen. Prüfe die Flächen vor dem Teilen."
            )
            Button("Letzte Fläche entfernen") {
              boxes.removeLast()
              result = nil
            }.disabled(boxes.isEmpty)
            Button("Geschwärzte Kopie erstellen") { export(image) }.disabled(boxes.isEmpty || busy)
          case .ruler:
            Text("Tippe zwei Punkte im Bild an. Ein dritter Tipp startet eine neue Messung.")
            if points.count == 2 {
              let x = (points[0].x - points[1].x) * image.size.width
              let y = (points[0].y - points[1].y) * image.size.height
              CopyResult(
                value: String(format: "%.1f px · Δx %.1f · Δy %.1f", hypot(x, y), abs(x), abs(y)))
            }
          case .cutout: Button("Motiv freistellen") { export(image) }.disabled(busy)
          case .palette:
            ForEach(colors, id: \.self) { rgb in
              HStack {
                RoundedRectangle(cornerRadius: 8).fill(
                  Color(
                    red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255,
                    blue: Double(rgb & 255) / 255)
                ).frame(width: 40, height: 36)
                CopyResult(value: String(format: "#%06X", rgb))
              }
            }
          default: EmptyView()
          }
        }
      }
      if busy { ProgressView() }
      if let preview { Image(uiImage: preview).resizable().scaledToFit() }
      if !error.isEmpty { Text(error).foregroundStyle(.red) }
      ExportPanel(item: result)
    }
    .task(id: photo) { await load(photo, comparison: false) }
    .task(id: second) { await load(second, comparison: true) }
  }
  private func canvas(_ image: UIImage) -> some View {
    Image(uiImage: image).resizable().scaledToFit()
      .overlay {
        GeometryReader { g in
          let size = g.size
          ZStack(alignment: .topLeading) {
            Color.clear
            if kind == .compare, let other {
              Image(uiImage: other).resizable().frame(width: size.width, height: size.height)
                .mask(alignment: .leading) { Rectangle().frame(width: size.width * split) }
              Rectangle().fill(.white).frame(width: 2).offset(x: size.width * split)
            }
            ForEach(boxes + (selection.map { [$0] } ?? []), id: \.self) { box in
              Rectangle().fill(.black).frame(
                width: box.width * size.width, height: box.height * size.height
              ).offset(x: box.minX * size.width, y: box.minY * size.height)
            }
            if points.count == 2 {
              Path { path in
                path.move(to: CGPoint(x: points[0].x * size.width, y: points[0].y * size.height))
                path.addLine(to: CGPoint(x: points[1].x * size.width, y: points[1].y * size.height))
              }.stroke(.orange, lineWidth: 2)
            }
            ForEach(points.indices, id: \.self) { i in
              Circle().fill(.orange).stroke(.white, lineWidth: 2).frame(width: 12, height: 12)
                .position(x: points[i].x * size.width, y: points[i].y * size.height)
            }
          }.contentShape(Rectangle())
            .gesture(
              DragGesture(minimumDistance: 0).onChanged { v in
                guard !busy else { return }
                let a = unit(v.startLocation, size)
                let b = unit(v.location, size)
                if kind == .compare { split = b.x }
                if kind == .redact {
                  selection =
                    CGRect(x: a.x, y: a.y, width: b.x - a.x, height: b.y - a.y).standardized
                  result = nil
                }
              }.onEnded { v in
                if let selection, !selection.isEmpty { boxes.append(selection) }
                selection = nil
                if kind == .ruler {
                  if points.count == 2 { points = [] }
                  points.append(unit(v.location, size))
                }
              }, isEnabled: kind == .redact || kind == .ruler || kind == .compare)
        }
      }.clipped()
  }
  private func unit(_ p: CGPoint, _ s: CGSize) -> CGPoint {
    CGPoint(x: min(1, max(0, p.x / max(1, s.width))), y: min(1, max(0, p.y / max(1, s.height))))
  }
  private func load(_ item: PhotosPickerItem?, comparison: Bool) async {
    guard let item else { return }
    if comparison {
      other = nil
    } else {
      image = nil
      preview = nil
      boxes = []
      selection = nil
      points = []
      result = nil
      colors = []
    }
    error = ""
    do {
      guard let data = try await item.loadTransferable(type: Data.self) else {
        throw KitError.message("Bild nicht verfügbar.")
      }
      let limit = kind == .ruler || kind == .redact ? 16384 : 4096
      let picture = try await Task.detached {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
          let properties = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [String: Any],
          let w = properties[kCGImagePropertyPixelWidth as String] as? Int,
          let h = properties[kCGImagePropertyPixelHeight as String] as? Int,
          w > 0, h > 0,
          limit == 4096 || (max(w, h) <= limit && Double(w) * Double(h) <= 25_000_000),
          let decoded = thumbnail(data, maxPixel: min(limit, max(w, h)))
        else {
          throw KitError.message("Bild ungültig oder zu groß. Für Originalpixel maximal 25 MP.")
        }
        return decoded
      }.value
      try Task.checkCancellation()
      if comparison {
        other = picture
      } else {
        image = picture
        if kind == .palette, let cg = picture.cgImage {
          colors = Self.palette(cg, count: module.value)
        }
      }
    } catch { if !Task.isCancelled { self.error = error.localizedDescription } }
  }
  private func export(_ image: UIImage) {
    busy = true
    result = nil
    error = ""
    preview = nil
    let rectangles = boxes
    Task {
      defer { busy = false }
      do {
        let output = try await Task.detached { try Self.render(image, rectangles) }.value
        preview = output.0
        result = output.1
      } catch { self.error = error.localizedDescription }
    }
  }
  nonisolated static func render(_ image: UIImage, _ boxes: [CGRect]) throws -> (
    UIImage, ExportItem
  ) {
    let rendered: UIImage
    if boxes.isEmpty {
      guard let cg = image.cgImage else { throw KitError.message("Bild nicht lesbar.") }
      let request = VNGenerateForegroundInstanceMaskRequest()
      let handler = VNImageRequestHandler(cgImage: cg)
      try handler.perform([request])
      guard let mask = request.results?.first, !mask.allInstances.isEmpty else {
        throw KitError.message("Kein Motiv erkannt.")
      }
      let buffer = try mask.generateMaskedImage(
        ofInstances: mask.allInstances, from: handler, croppedToInstancesExtent: false)
      let ci = CIImage(cvPixelBuffer: buffer)
      guard let output = CIContext().createCGImage(ci, from: ci.extent) else {
        throw KitError.message("Freistellung fehlgeschlagen.")
      }
      rendered = UIImage(cgImage: output)
    } else {
      let format = UIGraphicsImageRendererFormat()
      format.scale = 1
      rendered = UIGraphicsImageRenderer(size: image.size, format: format).image { ctx in
        image.draw(at: .zero)
        ctx.cgContext.setFillColor(UIColor.black.cgColor)
        for box in boxes {
          ctx.cgContext.fill(
            box.applying(CGAffineTransform(scaleX: image.size.width, y: image.size.height)).integral
          )
        }
      }
    }
    guard let data = rendered.pngData() else {
      throw KitError.message("PNG konnte nicht erstellt werden.")
    }
    return (rendered, try ExportItem(data, name: boxes.isEmpty ? "Motiv.png" : "Geschwärzt.png"))
  }
  nonisolated static func palette(_ image: CGImage, count: Int) -> [Int] {
    var bytes = [UInt8](repeating: 0, count: 64 * 64 * 4)
    return bytes.withUnsafeMutableBytes { raw in
      guard
        let ctx = CGContext(
          data: raw.baseAddress, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 256,
          space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
      else { return [] }
      ctx.draw(image, in: CGRect(x: 0, y: 0, width: 64, height: 64))
      var buckets = [Int: (n: Int, r: Int, g: Int, b: Int)]()
      for i in stride(from: 0, to: raw.count, by: 4) where raw[i + 3] > 16 {
        let a = Int(raw[i + 3])
        let r = Int(raw[i]) * 255 / a
        let g = Int(raw[i + 1]) * 255 / a
        let b = Int(raw[i + 2]) * 255 / a
        let key = (r / 32) * 64 + (g / 32) * 8 + b / 32
        let v = buckets[key] ?? (0, 0, 0, 0)
        buckets[key] = (v.0 + 1, v.1 + r, v.2 + g, v.3 + b)
      }
      return buckets.values.sorted { $0.n > $1.n }.prefix(count).map { v in
        let r = v.r / v.n
        let g = v.g / v.n
        let b = v.b / v.n
        return r * 65536 + g * 256 + b
      }
    }
  }
}
