import Foundation

enum GitHubImport {
    static func publicURL(_ text: String) throws -> URL {
        guard let url = URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)),
              url.scheme == "https", url.user == nil, url.password == nil, url.port == nil,
              url.query == nil, url.fragment == nil,
              ["github.com", "raw.githubusercontent.com"].contains(url.host ?? "")
        else { throw KitError.message("Verwende einen öffentlichen HTTPS-GitHub-Link ohne Token, Parameter oder Zugangsdaten.") }
        return url
    }

    static func single(_ text: String) async throws -> String {
        let url = try publicURL(text)
        let raw: URL
        if url.host == "raw.githubusercontent.com" { raw = url }
        else {
            let parts = url.pathComponents.filter { $0 != "/" }
            guard parts.count >= 5, parts[2] == "blob" else {
                throw KitError.message("Kopiere den Link zu einer einzelnen GitHub-JSON-Datei.")
            }
            var components = URLComponents()
            components.scheme = "https"; components.host = "raw.githubusercontent.com"
            components.path = "/" + ([parts[0],parts[1]] + Array(parts.dropFirst(3))).joined(separator: "/")
            guard let converted = components.url else { throw KitError.message("Ungültiger GitHub-Link.") }
            raw = converted
        }
        guard raw.pathExtension.lowercased() == "json" else { throw KitError.message("Der Link muss zu einer JSON-Datei führen.") }
        let data = try await download(raw, limit: 65536)
        guard let json = String(data: data, encoding: .utf8) else { throw KitError.message("Die Datei ist kein UTF-8-Text.") }
        return json
    }

    static func download(_ url: URL, limit: Int) async throws -> Data {
        guard url.scheme == "https", ["raw.githubusercontent.com", "api.github.com"].contains(url.host ?? "") else {
            throw KitError.message("Nicht unterstützter Download.")
        }
        let config = URLSessionConfiguration.ephemeral
        config.httpShouldSetCookies = false; config.urlCache = nil
        config.urlCredentialStorage = nil
        config.timeoutIntervalForRequest = 20; config.timeoutIntervalForResource = 35
        let session = URLSession(configuration: config, delegate: NoSkillRedirect(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (bytes, response) = try await session.bytes(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              response.url?.host == url.host else {
            throw KitError.message("GitHub-Inhalt nicht verfügbar. Verwende einen öffentlichen Link (HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0)).")
        }
        if response.expectedContentLength > Int64(limit) { throw KitError.message("GitHub-Datei zu groß.") }
        var data = Data()
        for try await byte in bytes {
            guard data.count < limit else { throw KitError.message("GitHub-Datei zu groß.") }
            data.append(byte)
        }
        return data
    }
}

struct SkillImportEntry: Identifiable {
    let id = UUID()
    let filename: String
    var skill: SkillSpec?
    var problem: String?
    
    static func checked(filename: String, data: Data) -> Self {
        do { return Self(filename: filename, skill: try SkillSpec.parse(data)) }
        catch { return Self(filename: filename, problem: error.localizedDescription) }
    }
    
    static func withoutDuplicates(_ entries: [Self]) -> [Self] {
        let counts = Dictionary(grouping: entries.compactMap(\.skill), by: \.id)
        return entries.map { entry in
            guard let skill = entry.skill, (counts[skill.id]?.count ?? 0) > 1 else { return entry }
            var invalid = entry
            invalid.skill = nil; invalid.problem = "Doppelte Skill-ID: \(skill.id)"
            return invalid
        }
    }
}

extension GitHubImport {
    private struct DirectoryEntry: Decodable {
        let name: String
        let type: String
        let size: Int
        let download_url: String?
    }
    
    // Direct files only. Bound the total transfer and number of public API requests.
    static func folder(_ text: String) async throws -> [SkillImportEntry] {
        let url = try publicURL(text)
        let parts = url.pathComponents.filter { $0 != "/" }
        guard url.host == "github.com", parts.count == 2 || (parts.count >= 4 && parts[2] == "tree"),
              parts[0].range(of: #"^[A-Za-z0-9-]+$"#, options: .regularExpression) != nil,
              parts[1].range(of: #"^[A-Za-z0-9_.-]+$"#, options: .regularExpression) != nil
        else { throw KitError.message("Verwende einen öffentlichen GitHub-Ordnerlink (…/tree/main/Ordner) oder einen Repository-Link.") }
        var api = URLComponents()
        api.scheme = "https"; api.host = "api.github.com"
        api.path = "/repos/\(parts[0])/\(parts[1])/contents/" + parts.dropFirst(4).joined(separator: "/")
        if parts.count >= 4 { api.queryItems = [URLQueryItem(name: "ref", value: parts[3])] }
        guard let address = api.url else { throw KitError.message("Ungültiger Ordnerlink.") }
        let listing = try await download(address, limit: 1_048_576)
        let items: [DirectoryEntry]
        do { items = try JSONDecoder().decode([DirectoryEntry].self, from: listing) }
        catch { throw KitError.message("Dieser Link führt nicht zu einem GitHub-Ordner.") }
        guard items.count < 1000 else { throw KitError.message("Ordner zu groß; wähle einen kleineren Skill-Ordner.") }
        let candidates = items.filter { $0.type == "file" && $0.name.lowercased().hasSuffix(".json") }.sorted { $0.name < $1.name }
        guard !candidates.isEmpty else { throw KitError.message("Keine JSON-Dateien direkt in diesem Ordner gefunden.") }
        guard candidates.count <= 30 else { throw KitError.message("Maximal 30 JSON-Dateien pro Import; wähle einen kleineren Ordner.") }
        var result: [SkillImportEntry] = []
        for file in candidates {
            try Task.checkCancellation()
            do {
                guard file.size >= 0, file.size <= 65536, let raw = file.download_url else {
                    throw KitError.message("Datei ist zu groß oder nicht verfügbar.")
                }
                let address = try publicURL(raw)
                guard address.host == "raw.githubusercontent.com" else { throw KitError.message("Ungültige Download-Adresse.") }
                let data = try await download(address, limit: 65536)
                result.append(.checked(filename: file.name, data: data))
            } catch is CancellationError { throw CancellationError() } catch {
                try Task.checkCancellation()
                result.append(SkillImportEntry(filename: file.name, problem: error.localizedDescription))
            }
        }
        return SkillImportEntry.withoutDuplicates(result)
    }
}
