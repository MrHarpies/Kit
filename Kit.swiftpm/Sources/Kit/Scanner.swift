import SwiftUI
import Vision
import VisionKit
import UIKit
import UniformTypeIdentifiers

struct ScannerTool: View {
    @State private var scanner = false
    @State private var importing = false
    @State private var images: [UIImage] = []
    @State private var result = ""
    @State private var item: ExportItem?
    @State private var error = ""
    @State private var working = false

    var body: some View {
        Form {
            Section("Dokument") {
                Button("Mit Kamera scannen", systemImage: "document.viewfinder") { scanner = true }
                    .disabled(!VNDocumentCameraViewController.isSupported)
                Button("Bilder importieren", systemImage: "photo.on.rectangle") { importing = true }
                if !images.isEmpty { LabeledContent("Seiten", value: "\(images.count)"); Button("Seiten entfernen", role:.destructive) { images = []; result = ""; item = nil } }
                if let first = images.first { Image(uiImage:first).resizable().scaledToFit().frame(maxHeight:180).frame(maxWidth:.infinity).accessibilityLabel("Erste Dokumentseite") }
            }
            Section {
                RunButton(title: "Text erkennen", symbol: "text.viewfinder", disabled: images.isEmpty || working) { recognize() }
                if working { ProgressView("Erkenne Text …") }
                RunButton(title: "Als PDF erstellen", symbol: "doc.badge.plus", disabled: images.isEmpty || working) {
                    do { item = try ExportItem(pdfFromImages(images), name:"Scan.pdf"); error = "" } catch { self.error = error.localizedDescription }
                }
                ErrorRow(message: error)
            }
            if !result.isEmpty {
                Section("Erkannter Text") {
                    CopyResult(value: result)
                    Button("Textdatei erstellen", systemImage: "doc.text") {
                        do { item = try ExportItem(Data(result.utf8),name:"Scan.txt") } catch { self.error = error.localizedDescription }
                    }
                }
            }
            ExportPanel(item:item)
        }
        .sheet(isPresented:$scanner) {
            DocumentScanner { output in
                scanner = false
                switch output {
                case .success(let pages): images = pages; result = ""; item = nil; error = ""
                case .failure(let failure): error = failure.localizedDescription
                }
            } onCancel: { scanner = false }
        }
        .fileImporter(isPresented:$importing, allowedContentTypes:[.image],allowsMultipleSelection:true) { selection in
            do {
                let urls = try selection.get()
                guard urls.count <= 30 else { throw KitError.message("Bitte höchstens 30 Seiten importieren.") }
                images = try urls.map { url in
                    guard let image = thumbnail(try readLocal(url,max:30_000_000),maxPixel:2400) else { throw KitError.message("Bild konnte nicht geladen werden.") }; return image
                }
                result = ""; item = nil; error = ""
            } catch { self.error = error.localizedDescription }
        }
    }
    func recognize() {
        let pages = images.compactMap(\.cgImage)
        guard !pages.isEmpty else { return }
        working = true; error = ""; result = ""
        DispatchQueue.global(qos:.userInitiated).async {
            do {
                var texts: [String] = []
                for page in pages {
                    let request = VNRecognizeTextRequest()
                    request.recognitionLevel = .accurate
                    request.automaticallyDetectsLanguage = true
                    request.usesLanguageCorrection = true
                    try VNImageRequestHandler(cgImage:page,options:[:]).perform([request])
                    texts.append((request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator:"\n"))
                }
                let recognized = texts.joined(separator:"\n\n")
                DispatchQueue.main.async { result = recognized; working = false; if recognized.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty { error = "Kein Text erkannt." } }
            } catch {
                let message = error.localizedDescription
                DispatchQueue.main.async { self.error = message; working = false }
            }
        }
    }
}

struct DocumentScanner: UIViewControllerRepresentable {
    let onResult: (Result<[UIImage],Error>) -> Void
    let onCancel: () -> Void
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController(); controller.delegate = context.coordinator; return controller
    }
    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {}
    class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let parent: DocumentScanner
        init(_ parent: DocumentScanner) { self.parent = parent }
        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) { parent.onCancel() }
        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) { parent.onResult(.failure(error)) }
        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            guard scan.pageCount <= 30 else { parent.onResult(.failure(KitError.message("Bitte höchstens 30 Seiten scannen."))); return }
            let pages = (0..<scan.pageCount).map { i -> UIImage in
                let page = scan.imageOfPage(at:i)
                let scale = min(1,2400/max(page.size.width,page.size.height))
                let size = CGSize(width:page.size.width*scale,height:page.size.height*scale)
                let format = UIGraphicsImageRendererFormat(); format.scale = 1
                return UIGraphicsImageRenderer(size:size,format:format).image { _ in page.draw(in:CGRect(origin:.zero,size:size)) }
            }
            parent.onResult(.success(pages))
        }
    }
}
