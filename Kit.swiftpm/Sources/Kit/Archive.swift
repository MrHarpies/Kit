import Foundation
import SwiftUI
import UniformTypeIdentifiers
import Compression

struct ZipEntry {
    let name: String
    let data: Data
}

// ZIP32, UTF-8 filenames, stored or raw DEFLATE.
enum ZipCodec {
    static let maxBytes = 100_000_000
    static func crc(_ data: Data) -> UInt32 {
        var c: UInt32 = 0xffffffff
        for b in data { c = (c >> 8) ^ table[Int((c ^ UInt32(b)) & 255)] }
        return c ^ 0xffffffff
    }
    static let table: [UInt32] = (0..<256).map { n in
        var c = UInt32(n)
        for _ in 0..<8 { c = c & 1 == 1 ? 0xedb88320 ^ (c >> 1) : c >> 1 }
        return c
    }
    static func encode(_ entries: [ZipEntry]) throws -> Data {
        guard !entries.isEmpty, entries.count <= 1000, entries.reduce(0, { $0 + $1.data.count }) <= maxBytes else { throw KitError.message("ZIP-Grenze überschritten.") }
        var result = Data(), central = Data(), used = Set<String>()
        for entry in entries {
            var name = safeName(entry.name), count = 2
            let original = name
            while used.contains(name) { name = "\(count)-\(original)"; count += 1 }
            used.insert(name)
            let bytes = Data(name.utf8), size = UInt32(entry.data.count), checksum = crc(entry.data), offset = UInt32(result.count)
            let packed = deflate(entry.data) ?? entry.data
            let method: UInt16 = packed.count < entry.data.count ? 8 : 0
            let payload = method == 8 ? packed : entry.data
            let compressedSize = UInt32(payload.count)
            result.u32(0x04034b50); result.u16(20); result.u16(0x800); result.u16(method); result.u16(0); result.u16(0x21)
            result.u32(checksum); result.u32(compressedSize); result.u32(size); result.u16(UInt16(bytes.count)); result.u16(0)
            result.append(bytes); result.append(payload)
            central.u32(0x02014b50); central.u16(20); central.u16(20); central.u16(0x800); central.u16(method); central.u16(0); central.u16(0x21)
            central.u32(checksum); central.u32(compressedSize); central.u32(size); central.u16(UInt16(bytes.count)); central.u16(0); central.u16(0)
            central.u16(0); central.u16(0); central.u32(0); central.u32(offset); central.append(bytes)
        }
        let offset = UInt32(result.count)
        result.append(central)
        result.u32(0x06054b50); result.u16(0); result.u16(0); result.u16(UInt16(entries.count)); result.u16(UInt16(entries.count))
        result.u32(UInt32(central.count)); result.u32(offset); result.u16(0)
        return result
    }
    static func deflate(_ data: Data) -> Data? {
        guard data.count > 16 else { return nil }
        var result = Data(count: data.count)
        let size = result.withUnsafeMutableBytes { destination in
            data.withUnsafeBytes { source in
                compression_encode_buffer(destination.bindMemory(to:UInt8.self).baseAddress!, data.count, source.bindMemory(to:UInt8.self).baseAddress!, data.count, nil, COMPRESSION_ZLIB)
            }
        }
        guard size > 0, size < data.count else { return nil }
        return result.prefix(size)
    }
    static func decode(_ data: Data) throws -> [ZipEntry] {
        func fail(_ message: String = "Ungültiges oder nicht unterstütztes ZIP.") -> KitError { .message(message) }
        guard data.count >= 22 else { throw fail() }
        var end: Int?
        for i in stride(from: data.count-22, through: max(0,data.count-65557), by:-1) {
            if data.r32(i) == 0x06054b50, i+22+Int(data.r16(i+20)) == data.count { end = i; break }
        }
        guard let e = end, data.r16(e+4) == 0, data.r16(e+6) == 0, data.r16(e+8) == data.r16(e+10) else { throw fail() }
        let count = Int(data.r16(e+10)), directorySize = Int(data.r32(e+12))
        var cursor = Int(data.r32(e+16)), total = 0, result: [ZipEntry] = []
        guard count <= 1000, cursor + directorySize <= e else { throw fail() }
        let directoryEnd = cursor + directorySize
        for _ in 0..<count {
            guard cursor+46 <= directoryEnd, data.r32(cursor) == 0x02014b50 else { throw fail() }
            let flags = data.r16(cursor+8), method = data.r16(cursor+10), checksum = data.r32(cursor+16)
            let packed = Int(data.r32(cursor+20)), size = Int(data.r32(cursor+24)), length = Int(data.r16(cursor+28))
            let extra = Int(data.r16(cursor+30)), comment = Int(data.r16(cursor+32)), local = Int(data.r32(cursor+42))
            let nameStart = cursor+46
            guard nameStart+length+extra+comment <= directoryEnd, flags & 1 == 0, data.r16(cursor+34) == 0 else { throw fail("Verschlüsselte oder mehrteilige ZIP-Datei nicht unterstützt.") }
            let nameData = data.subdata(in:nameStart..<(nameStart+length))
            guard let name = String(data:nameData,encoding:.utf8) else { throw fail("Dateiname ist nicht UTF-8.") }
            cursor = nameStart+length+extra+comment
            if name.hasSuffix("/") { continue }
            let pieces = name.split(separator:"/",omittingEmptySubsequences:false)
            guard !name.contains("\\"), !name.hasPrefix("/"), !pieces.contains(".."), !pieces.contains("."), let leaf = pieces.last, !leaf.isEmpty else { throw fail("Unsicherer Dateipfad im Archiv.") }
            total += size
            guard size <= maxBytes, total <= maxBytes, local+30 <= data.count, data.r32(local) == 0x04034b50 else { throw fail("Archiv zu groß oder beschädigt.") }
            let start = local+30+Int(data.r16(local+26))+Int(data.r16(local+28))
            guard start+packed <= data.count else { throw fail() }
            let compressed = data.subdata(in:start..<(start+packed))
            let decoded: Data
            if method == 0 { guard packed == size else { throw fail() }; decoded = compressed }
            else if method == 8 {
                if size == 0 { decoded = Data() }
                else {
                    guard packed > 0 else { throw fail() }
                    var output = Data(count:size)
                    let actual = output.withUnsafeMutableBytes { dest in
                        compressed.withUnsafeBytes { source in
                            compression_decode_buffer(dest.bindMemory(to:UInt8.self).baseAddress!, size, source.bindMemory(to:UInt8.self).baseAddress!, packed, nil, COMPRESSION_ZLIB)
                        }
                    }
                    guard actual == size else { throw fail("DEFLATE-Entpacken fehlgeschlagen.") }
                    decoded = output
                }
            } else { throw fail("Kompressionsmethode \(method) nicht unterstützt.") }
            guard crc(decoded) == checksum else { throw fail("CRC-Prüfsumme stimmt nicht.") }
            result.append(ZipEntry(name:safeName(String(leaf)),data:decoded))
        }
        return result
    }
}
private extension Data {
    mutating func u16(_ n: UInt16) { append(UInt8(truncatingIfNeeded:n)); append(UInt8(truncatingIfNeeded:n>>8)) }
    mutating func u32(_ n: UInt32) { u16(UInt16(truncatingIfNeeded:n)); u16(UInt16(truncatingIfNeeded:n>>16)) }
    func r16(_ i: Int) -> UInt16 { UInt16(self[i]) | UInt16(self[i+1])<<8 }
    func r32(_ i: Int) -> UInt32 { UInt32(r16(i)) | UInt32(r16(i+2))<<16 }
}
struct ArchiveTool: View {
    @State private var mode = "Erstellen"
    @State private var files: [ZipEntry] = []
    @State private var extracted: [ExportItem] = []
    @State private var importing = false
    @State private var item: ExportItem?
    @State private var error = ""
    var body: some View {
        Form {
            Section {
                Picker("Aktion", selection:$mode) { Text("Erstellen").tag("Erstellen"); Text("Entpacken").tag("Entpacken") }
                    .pickerStyle(.segmented).onChange(of:mode) { _,_ in files = []; item = nil; extracted = []; error = "" }
                Button(mode == "Erstellen" ? "Dateien hinzufügen" : "ZIP auswählen",systemImage:"folder") { importing = true }
                ForEach(files.indices,id:\.self) { i in
                    HStack { Text(files[i].name).lineLimit(1); Spacer(); Button("Entfernen",systemImage:"minus.circle") { files.remove(at:i) }.labelStyle(.iconOnly).buttonStyle(.borderless).tint(.red) }
                }
            }
            Section {
                RunButton(title:mode == "Erstellen" ? "ZIP erstellen" : "ZIP entpacken",symbol:"archivebox",disabled:files.isEmpty) { run() }
                ErrorRow(message:error)
            } footer: { Text("ZIP32, unverschlüsselt; komprimiert mit DEFLATE, sofern sinnvoll. Entpackte Dateien werden einzeln bereitgestellt, Ordnerpfade werden nicht übernommen.") }
            ExportPanel(item:item)
            if !extracted.isEmpty {
                Section("Entpackte Dateien") {
                    ForEach(extracted) { entry in ShareLink(item:entry.url) { Label(entry.url.lastPathComponent,systemImage:"square.and.arrow.up") } }
                }
            }
        }
        .fileImporter(isPresented:$importing,allowedContentTypes:mode == "Erstellen" ? [.data] : [.zip],allowsMultipleSelection:mode == "Erstellen") { selection in
            do {
                let urls = try selection.get()
                let entries = try urls.map { ZipEntry(name:$0.lastPathComponent,data:try readLocal($0,max:ZipCodec.maxBytes)) }
                let combined = mode == "Erstellen" ? files+entries : entries
                guard combined.reduce(0,{$0+$1.data.count}) <= ZipCodec.maxBytes, combined.count <= 1000 else { throw KitError.message("Maximal 100 MB bzw. 1000 Dateien.") }
                files = combined; error = ""
            } catch { self.error = error.localizedDescription }
        }
    }
    func run() {
        item = nil; extracted = []; error = ""
        do {
            if mode == "Erstellen" { item = try ExportItem(ZipCodec.encode(files),name:"Archiv.zip") }
            else if let archive = files.first {
                extracted = try ZipCodec.decode(archive.data).map { try ExportItem($0.data,name:$0.name) }
                if extracted.isEmpty { error = "Das Archiv enthält keine Dateien." }
            }
        } catch { self.error = error.localizedDescription }
    }
}
