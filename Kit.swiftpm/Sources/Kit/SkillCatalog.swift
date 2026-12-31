import SwiftUI
import Foundation

struct CatalogSkill: Codable, Identifiable {
    let category: String
    let skill: SkillSpec
    var id: String { skill.id }
}

enum SkillCatalog {
    static let entries: [CatalogSkill] = {
        guard let decoded = try? JSONDecoder().decode([CatalogSkill].self, from: Data(CatalogData.json.utf8)) else { return [] }
        return decoded.filter { (try? $0.skill.validate()) != nil }
    }()
    static var categories: [String] { Array(Set(entries.map(\.category))).sorted() }
    static func label(_ category: String) -> String { String(category.dropFirst(3)) }
    static func icon(_ category: String) -> String {
        entries.first { $0.category == category }?.skill.symbol ?? "folder"
    }
}

struct SkillCatalogView: View {
    @Binding var stored: Data
    @State private var search = ""
    @State private var wizard: SkillInstallRequest?
    private var installed: Set<String> { Set(SkillStorage.decode(stored).map(\.id)) }
    private var results: [CatalogSkill] {
        SkillCatalog.entries.filter { ($0.skill.title + " " + $0.skill.summary + " " + $0.category).localizedStandardContains(search) }
    }
    var body: some View {
        List {
            if search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Section {
                    VStack(alignment: .leading, spacing: 9) {
                        Image(systemName: "square.grid.3x3.fill").font(.largeTitle).foregroundStyle(.tint)
                        Text("Skill-Katalog").font(.largeTitle.bold())
                        Text("\(SkillCatalog.entries.count) optionale Werkzeuge · \(installed.intersection(Set(SkillCatalog.entries.map(\.id))).count) installiert")
                            .foregroundStyle(.secondary)
                        Text("Alle Katalog-Skills funktionieren offline. Installiere nur, was du brauchst.").font(.subheadline).foregroundStyle(.secondary)
                    }.padding(.vertical, 12)
                }
                Section("Kategorien") {
                    ForEach(SkillCatalog.categories, id: \.self) { category in
                        NavigationLink {
                            CatalogCategoryView(category: category, stored: $stored)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: SkillCatalog.icon(category)).font(.title2).foregroundStyle(.tint)
                                    .frame(width: 42, height: 42)
                                    .background(Color.accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
                                Text(SkillCatalog.label(category)).font(.headline)
                                Spacer()
                                Text(SkillCatalog.entries.filter { $0.category == category }.count.formatted()).foregroundStyle(.secondary)
                            }.padding(.vertical, 4)
                        }
                    }
                }
            } else {
                Section("Suchergebnisse") {
                    ForEach(results) { entry in
                        Button { open(entry.skill) } label: { CatalogRow(skill: entry.skill, installed: installed.contains(entry.id)) }
                            .buttonStyle(.plain)
                    }
                    if results.isEmpty { ContentUnavailableView.search(text: search) }
                }
            }
        }
        .navigationTitle("Skill-Katalog")
        .searchable(text: $search, prompt: "Skills entdecken")
        .sheet(item: $wizard) { SkillInstallWizard(stored: $stored, request: $0) }
    }

    private func open(_ skill: SkillSpec) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(skill) else { return }
        wizard = SkillInstallRequest(json: String(decoding: data, as: UTF8.self))
    }
}

private struct CatalogCategoryView: View {
    let category: String
    @Binding var stored: Data
    @State private var wizard: SkillInstallRequest?
    private var entries: [CatalogSkill] { SkillCatalog.entries.filter { $0.category == category } }
    private var installed: Set<String> { Set(SkillStorage.decode(stored).map(\.id)) }
    var body: some View {
        List {
            Section {
                Button {
                    wizard = SkillInstallRequest(catalogBatch: entries.map(\.skill))
                } label: { Label("Skills gesammelt auswählen", systemImage: "checklist").font(.headline) }
            }
            Section("Werkzeuge") {
                ForEach(entries) { entry in
                    Button {
                        let encoder = JSONEncoder()
                        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                        if let data = try? encoder.encode(entry.skill) {
                            wizard = SkillInstallRequest(json: String(decoding: data, as: UTF8.self))
                        }
                    } label: { CatalogRow(skill: entry.skill, installed: installed.contains(entry.id)) }
                    .buttonStyle(.plain)
                }
            }
        }
        .navigationTitle(SkillCatalog.label(category))
        .sheet(item: $wizard) { SkillInstallWizard(stored: $stored, request: $0) }
    }
}

private struct CatalogRow: View {
    let skill: SkillSpec
    let installed: Bool
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: skill.symbol).font(.title2).foregroundStyle(.indigo).frame(width: 38)
            VStack(alignment: .leading, spacing: 4) {
                Text(skill.title).font(.headline)
                Text(skill.summary).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Image(systemName: installed ? "checkmark.circle.fill" : "arrow.down.circle")
                .font(.title2).foregroundStyle(installed ? Color.green : Color.accentColor)
                .accessibilityLabel(installed ? "Installiert" : "Installieren")
        }.padding(.vertical, 5)
    }
}
