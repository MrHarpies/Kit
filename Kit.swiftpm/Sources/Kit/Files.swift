import SwiftUI
import PDFKit
import UIKit
import UniformTypeIdentifiers
import ImageIO

struct PDFTool: View {
    @State private var documents: [(String, Data)] = []
    @State private var mode = "Zusammenführen"
    @State private var rotation = 90
    @State private var first = 1
    @State private var last = 1
    @State private var importing = false
    @State private var item: ExportItem?
    @State private var error = ""
    var body: some View {
        Form {
            Section("Dokumente") {
                Picker("Aktion", selection: $mode) {
                    ForEach(["Zusammenführen","Seitenbereich","Einzelseiten als ZIP","Drehen","Bilder in PDF"], id: \.self) { Text($0) }
                }.onChange(of: mode) { _,_ in documents = []; item = nil; error = "" }
                Button("Dateien auswählen", systemImage: "folder") { importing = true }
                ForEach(documents.indices, id: \.self) { i in
                    HStack { Text(documents[i].0).lineLimit(1); Spacer()
                        Button("Nach oben", systemImage: "arrow.up") { if i > 0 { documents.swapAt(i,i-1) } }.labelStyle(.iconOnly).buttonStyle(.borderless).disabled(i == 0)
                        Button("Entfernen", systemImage: "minus.circle") { documents.remove(at: i) }.labelStyle(.iconOnly).buttonStyle(.borderless).tint(.red)
                    }
                }
                if mode == "Seitenbereich" {
                    Stepper("Erste Seite: \(first)", value: $first, in: 1...10000)
                    Stepper("Letzte Seite: \(last)", value: $last, in: 1...10000)
                }
                if mode == "Drehen" { Picker("Drehung", selection: $rotation) { Text("90°").tag(90); Text("180°").tag(180); Text("270°").tag(270) } }
            }
            Section {
                RunButton(title: "PDF verarbeiten", symbol: "doc.badge.gearshape", disabled: documents.isEmpty) { run() }
                ErrorRow(message: error)
            }
            ExportPanel(item: item)
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: mode == "Bilder in PDF" ? [.image] : [.pdf], allowsMultipleSelection: true) { result in
            do {
                let urls = try result.get()
                var new: [(String, Data)] = []
                for url in urls { new.append((url.lastPathComponent, try readLocal(url, max: 40_000_000))) }
                guard documents.reduce(0, { $0 + $1.1.count }) + new.reduce(0, { $0 + $1.1.count }) <= 80_000_000 else { throw KitError.message("Es können höchstens 80 MB gleichzeitig verarbeitet werden.") }
                documents += new; error = ""
            } catch { self.error = error.localizedDescription }
        }
    }
    func run() {
        item = nil; error = ""
        do {
            if mode == "Bilder in PDF" {
                let images = try documents.map { entry -> UIImage in
                    guard let image = thumbnail(entry.1, maxPixel: 2400) else { throw KitError.message("Bild konnte nicht geöffnet werden.") }; return image
                }
                item = try ExportItem(pdfFromImages(images), name: "Bilder.pdf"); return
            }
            let docs = try documents.map { entry -> PDFDocument in
                guard let doc = PDFDocument(data: entry.1), !doc.isLocked, doc.pageCount > 0 else { throw KitError.message("Ungültiges oder gesperrtes PDF: \(entry.0)") }; return doc
            }
            let pages = docs.flatMap { doc in (0..<doc.pageCount).compactMap { doc.page(at: $0) } }
            if mode == "Einzelseiten als ZIP" {
                var files: [ZipEntry] = []
                for (i,page) in pages.enumerated() {
                    let doc = PDFDocument()
                    guard let copy = page.copy() as? PDFPage else { throw KitError.message("Seite kann nicht kopiert werden.") }
                    doc.insert(copy, at: 0)
                    guard let data = doc.dataRepresentation() else { throw KitError.message("Seitenexport fehlgeschlagen.") }
                    files.append(ZipEntry(name: "Seite-\(i+1).pdf", data: data))
                }
                item = try ExportItem(ZipCodec.encode(files), name: "PDF-Seiten.zip"); return
            }
            let selected: [PDFPage]
            if mode == "Seitenbereich" {
                guard first <= last, last <= pages.count else { throw KitError.message("Wähle einen gültigen Bereich von 1 bis \(pages.count).") }
                selected = Array(pages[(first-1)..<last])
            } else { selected = pages }
            let result = PDFDocument()
            for page in selected {
                guard let copy = page.copy() as? PDFPage else { throw KitError.message("Seite kann nicht kopiert werden.") }
                if mode == "Drehen" { copy.rotation = (copy.rotation + rotation) % 360 }
                result.insert(copy, at: result.pageCount)
            }
            guard let data = result.dataRepresentation() else { throw KitError.message("PDF-Export fehlgeschlagen.") }
            item = try ExportItem(data, name: "Dokument.pdf")
        } catch { self.error = error.localizedDescription }
    }
}

func thumbnail(_ data: Data, maxPixel: Int) -> UIImage? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
          let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: maxPixel] as CFDictionary) else { return nil }
    return UIImage(cgImage: cg)
}

func pdfFromImages(_ images: [UIImage]) -> Data {
    let bounds = CGRect(x: 0, y: 0, width: 595.28, height: 841.89)
    return UIGraphicsPDFRenderer(bounds: bounds).pdfData { context in
        for image in images {
            context.beginPage()
            let area = bounds.insetBy(dx: 24, dy: 24)
            let scale = min(area.width/image.size.width, area.height/image.size.height)
            let size = CGSize(width: image.size.width*scale,height: image.size.height*scale)
            image.draw(in: CGRect(x: bounds.midX-size.width/2,y: bounds.midY-size.height/2,width: size.width,height: size.height))
        }
    }
}

struct ImageTool: View {
    let metadataOnly: Bool
    @State private var data: Data?
    @State private var preview: UIImage?
    @State private var filename = ""
    @State private var metadata = ""
    @State private var format = "JPEG"
    @State private var limit = 2048.0
    @State private var quality = 0.85
    @State private var importing = false
    @State private var item: ExportItem?
    @State private var error = ""
    var body: some View {
        Form {
            Section("Bild") {
                Button("Bild auswählen", systemImage: "photo.on.rectangle") { importing = true }
                if let preview { Image(uiImage: preview).resizable().scaledToFit().frame(maxHeight: 250).frame(maxWidth: .infinity).accessibilityLabel("Bildvorschau") }
                if let data { LabeledContent(filename, value: ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file)) }
            }
            if metadataOnly && data != nil {
                Section("Metadaten") {
                    Text(metadata).font(.system(.footnote, design: .monospaced)).textSelection(.enabled)
                    Text("Der Export rendert das Bild neu und entfernt ursprüngliche EXIF-, GPS- und IPTC-Daten. Er ist keine verlustfreie Metadatenbearbeitung.").font(.footnote).foregroundStyle(.secondary)
                }
            }
            Section("Exportformat") {
                Picker("Format", selection: $format) { ForEach(["JPEG","PNG","HEIC"], id: \.self) { Text($0) } }
                if !metadataOnly {
                    LabeledContent("Maximale Kantenlänge", value: "\(Int(limit)) px")
                    Slider(value: $limit, in: 256...8192, step: 128)
                }
                if format != "PNG" {
                    LabeledContent("Qualität", value: quality.formatted(.percent.precision(.fractionLength(0))))
                    Slider(value: $quality, in: 0.1...1)
                }
                RunButton(title: metadataOnly ? "Metadaten entfernen" : "Bild konvertieren", symbol: "photo.badge.arrow.down", disabled: data == nil) { run() }
                ErrorRow(message: error)
            }
            ExportPanel(item: item)
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.image]) { result in
            do {
                let url = try result.get()
                let bytes = try readLocal(url, max: 50_000_000)
                guard let source = CGImageSourceCreateWithData(bytes as CFData,nil), let image = thumbnail(bytes, maxPixel: 900) else { throw KitError.message("Nicht unterstütztes Bild.") }
                data = bytes; preview = image; filename = url.lastPathComponent; item = nil; error = ""
                let props = CGImageSourceCopyPropertiesAtIndex(source,0,nil) as? [String:Any] ?? [:]
                metadata = props.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }.joined(separator:"\n")
            } catch { self.error = error.localizedDescription }
        }
    }
    func run() {
        item = nil; error = ""
        guard let data else { return }
        do {
            let maxPixel: Int
            if metadataOnly, let source = CGImageSourceCreateWithData(data as CFData,nil), let props = CGImageSourceCopyPropertiesAtIndex(source,0,nil) as? [String:Any] {
                let w = props[kCGImagePropertyPixelWidth as String] as? Int ?? 8192
                let h = props[kCGImagePropertyPixelHeight as String] as? Int ?? 8192
                guard w <= 12000, h <= 12000, Double(w)*Double(h) <= 48_000_000 else { throw KitError.message("Bild ist zu groß für den Metadatenexport.") }
                maxPixel = max(w,h)
            } else { maxPixel = Int(limit) }
            guard let cg = thumbnail(data, maxPixel: maxPixel)?.cgImage else { throw KitError.message("Bild konnte nicht gerendert werden.") }
            let type: UTType = format == "PNG" ? .png : format == "HEIC" ? .heic : .jpeg
            let mutable = NSMutableData()
            guard let destination = CGImageDestinationCreateWithData(mutable as CFMutableData, type.identifier as CFString, 1, nil) else { throw KitError.message("Dieses Exportformat ist auf dem Gerät nicht verfügbar.") }
            CGImageDestinationAddImage(destination,cg,[kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
            guard CGImageDestinationFinalize(destination) else { throw KitError.message("Bildexport fehlgeschlagen.") }
            let name = (filename as NSString).deletingPathExtension + (format == "PNG" ? ".png" : format == "HEIC" ? ".heic" : ".jpg")
            item = try ExportItem(mutable as Data,name: name)
        } catch { self.error = error.localizedDescription }
    }
}
