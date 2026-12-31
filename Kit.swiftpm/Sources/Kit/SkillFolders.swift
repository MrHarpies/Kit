import SwiftUI
import Foundation

struct SkillFolder: Codable, Identifiable, Hashable {
    let id: UUID
    var name: String
    var skillIDs: [String] = []
}

enum SkillFolders {
    static func decode(_ data: Data) -> [SkillFolder] {
        (try? JSONDecoder().decode([SkillFolder].self, from: data)) ?? []
    }
    static func save(_ folders: [SkillFolder], to data: inout Data) {
        if let encoded = try? JSONEncoder().encode(folders) { data = encoded }
    }
    static func move(_ skillID: String, to folderID: UUID?, in data: Data) -> Data {
        var folders = decode(data)
        for i in folders.indices {
            folders[i].skillIDs.removeAll { $0 == skillID }
            if folders[i].id == folderID { folders[i].skillIDs.append(skillID) }
        }
        var result = data
        save(folders, to: &result)
        return result
    }
    static func cleaned(_ data: Data, installed: Set<String>) -> Data {
        var folders = decode(data)
        for i in folders.indices { folders[i].skillIDs.removeAll { !installed.contains($0) } }
        var result = data
        save(folders, to: &result)
        return result
    }
}

struct FolderMoveMenu: View {
    let skillID: String
    @Binding var folderData: Data
    private var folders: [SkillFolder] { SkillFolders.decode(folderData) }
    var body: some View {
        Menu {
            Button {
                folderData = SkillFolders.move(skillID, to: nil, in: folderData)
            } label: {
                Label("Ohne Ordner", systemImage: folders.contains(where: { $0.skillIDs.contains(skillID) }) ? "folder" : "checkmark")
            }
            ForEach(folders) { folder in
                Button {
                    folderData = SkillFolders.move(skillID, to: folder.id, in: folderData)
                } label: {
                    Label(folder.name, systemImage: folder.skillIDs.contains(skillID) ? "checkmark" : "folder")
                }
            }
        } label: { Label("In Ordner verschieben", systemImage: "folder") }
    }
}

struct SkillFoldersView: View {
    @Binding var stored: Data
    @AppStorage("kit.skillFolders.v1") private var folderData = Data()
    @State private var showName = false
    @State private var editID: UUID?
    @State private var name = ""
    @State private var deleteFolder: SkillFolder?
    @State private var error = ""

    private var folders: [SkillFolder] { SkillFolders.decode(folderData) }
    private var skills: [SkillSpec] { SkillStorage.decode(stored) }

    var body: some View {
        List {
            Section {
                Button {
                    editID = nil; name = ""; error = ""; showName = true
                } label: { Label("Neuer Ordner", systemImage: "folder.badge.plus").font(.headline) }
                ErrorRow(message: error)
            }
            Section("Ordner") {
                if folders.isEmpty {
                    ContentUnavailableView("Noch keine Ordner", systemImage: "folder", description: Text("Organisiere deine installierten Skills nach Themen."))
                }
                ForEach(folders) { folder in
                    NavigationLink {
                        FolderContentsView(folderID: folder.id, stored: $stored, folderData: $folderData)
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(folder.name).font(.headline)
                                Text("\(folder.skillIDs.filter { id in skills.contains { $0.id == id } }.count) Skills").font(.subheadline).foregroundStyle(.secondary)
                            }
                        } icon: { Image(systemName: "folder.fill").foregroundStyle(.blue) }
                    }
                    .swipeActions {
                        Button(role: .destructive) { deleteFolder = folder } label: { Label("Löschen", systemImage: "trash") }
                        Button { editID = folder.id; name = folder.name; showName = true } label: { Label("Umbenennen", systemImage: "pencil") }.tint(.indigo)
                    }
                    .contextMenu {
                        Button("Umbenennen", systemImage: "pencil") { editID = folder.id; name = folder.name; showName = true }
                        Button("Ordner löschen", systemImage: "trash", role: .destructive) { deleteFolder = folder }
                    }
                }
            }
            Section("Nicht zugeordnet") {
                ForEach(skills.filter { skill in !folders.contains { $0.skillIDs.contains(skill.id) } }) { skill in
                    HStack {
                        Label(skill.title, systemImage: skill.symbol)
                        Spacer()
                        FolderMoveMenu(skillID: skill.id, folderData: $folderData).labelStyle(.iconOnly)
                    }
                }
            }
        }
        .navigationTitle("Skill-Ordner")
        .alert(editID == nil ? "Neuer Ordner" : "Ordner umbenennen", isPresented: $showName) {
            TextField("Ordnername", text: $name)
            Button("Speichern") { saveName() }
            Button("Abbrechen", role: .cancel) {}
        }
        .alert("Ordner löschen?", isPresented: Binding(get: { deleteFolder != nil }, set: { if !$0 { deleteFolder = nil } }), presenting: deleteFolder) { folder in
            Button("Ordner löschen", role: .destructive) { update(folders.filter { $0.id != folder.id }); deleteFolder = nil }
            Button("Abbrechen", role: .cancel) { deleteFolder = nil }
        } message: { _ in Text("Die Skills bleiben installiert und erscheinen wieder unter „Eigene Skills“.") }
    }

    private func update(_ next: [SkillFolder]) {
        var data = folderData
        SkillFolders.save(next, to: &data)
        folderData = data
    }

    private func saveName() {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, cleaned.count <= 60 else { error = "Ordnername: 1–60 Zeichen."; return }
        guard !folders.contains(where: { $0.id != editID && $0.name.localizedCaseInsensitiveCompare(cleaned) == .orderedSame }) else {
            error = "Dieser Ordnername existiert bereits."; return
        }
        var next = folders
        if let editID, let index = next.firstIndex(where: { $0.id == editID }) { next[index].name = cleaned }
        else { 
            guard next.count < 50 else { error = "Maximal 50 Ordner."; return }
            next.append(SkillFolder(id: UUID(), name: cleaned))
        }
        error = ""; update(next)
    }
}

private struct FolderContentsView: View {
    let folderID: UUID
    @Binding var stored: Data
    @Binding var folderData: Data
    @State private var search = ""
    private var folder: SkillFolder? { SkillFolders.decode(folderData).first { $0.id == folderID } }
    private var skills: [SkillSpec] { SkillStorage.decode(stored).filter { search.isEmpty || $0.title.localizedStandardContains(search) } }
    var body: some View {
        List {
            Section {
                ForEach(skills) { skill in
                    Toggle(isOn: Binding(get: { folder?.skillIDs.contains(skill.id) == true }, set: {
                        folderData = SkillFolders.move(skill.id, to: $0 ? folderID : nil, in: folderData)
                    })) { Label(skill.title, systemImage: skill.symbol) }
                }
            } footer: { Text("Aktiviere einen Skill, um ihn hierhin zu verschieben. Jeder Skill gehört höchstens einem Ordner.") }
        }
        .navigationTitle(folder?.name ?? "Ordner")
        .searchable(text: $search, prompt: "Installierte Skills suchen")
    }
}
