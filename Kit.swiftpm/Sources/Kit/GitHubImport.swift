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
