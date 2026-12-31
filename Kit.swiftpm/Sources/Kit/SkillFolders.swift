import SwiftUI
import Foundation

struct SkillFolder: Codable, Identifiable, Hashable {
    let id: UUID
    var name: String
    var skillIDs: [String] = []
    var parentID: UUID? = nil
    var childOrder: [String]? = nil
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
        guard folderID == nil || folders.contains(where: { $0.id == folderID }) else { return data }
        for i in folders.indices {
            folders[i].skillIDs.removeAll { $0 == skillID }
            if folders[i].id == folderID { folders[i].skillIDs.append(skillID) }
        }
        var result = data
        save(folders, to: &result)
        return result
    }
    static func parent(of folderID: UUID, in folders: [SkillFolder]) -> UUID? {
        folders.first { $0.id == folderID }?.parentID
    }

    static func path(for folderID: UUID, in folders: [SkillFolder]) -> String {
        var names: [String] = []
        var visited = Set<UUID>()
        var current: UUID? = folderID
        while let id = current, visited.insert(id).inserted, let folder = folders.first(where: { $0.id == id }) {
            names.insert(folder.name, at: 0)
            current = folder.parentID
        }
        return names.joined(separator: " / ")
    }

    static func depth(_ folderID: UUID?, in folders: [SkillFolder]) -> Int {
        var current = folderID
        var visited = Set<UUID>()
        while let id = current {
            guard visited.insert(id).inserted else { return 100 }
            current = parent(of: id, in: folders)
        }
        return visited.count
    }

    static func descendants(of id: UUID, in folders: [SkillFolder]) -> Set<UUID> {
        var found: Set<UUID> = [id]
        var pending = [id]
        while let next = pending.popLast() {
            for child in folders where child.parentID == next && found.insert(child.id).inserted {
                pending.append(child.id)
            }
        }
        return found
    }

    static func movingFolder(_ id: UUID, into target: UUID?, in data: Data) -> Data? {
        var folders = decode(data)
        guard let index = folders.firstIndex(where: { $0.id == id }),
              target == nil || folders.contains(where: { $0.id == target }) else { return nil }
        let subtree = descendants(of: id, in: folders)
        if let target, subtree.contains(target) { return nil }
        let subtreeDepth = subtree.map { depth($0, in: folders) - depth(id, in: folders) }.max() ?? 0
        guard depth(target, in: folders) + 1 + subtreeDepth <= 5 else { return nil }
        folders[index].parentID = target
        var result = data
        save(folders, to: &result)
        return result
    }

    static func creating(name: String, parent: UUID?, in data: Data) -> (Data, UUID)? {
        var folders = decode(data)
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, clean.count <= 60, folders.count < 50,
              depth(parent, in: folders) < 5,
              parent == nil || folders.contains(where: { $0.id == parent }),
              !folders.contains(where: { $0.parentID == parent && $0.name.localizedCaseInsensitiveCompare(clean) == .orderedSame }) else { return nil }
        let id = UUID()
        folders.append(SkillFolder(id: id, name: clean, parentID: parent))
        var result = data
        save(folders, to: &result)
        return (result, id)
    }

    static func grouping(_ source: String, with target: String, in data: Data) -> (Data, UUID)? {
        guard source != target else { return nil }
        let folders = decode(data)
        let parent = folders.first { $0.skillIDs.contains(target) }?.id
        var name = "Neuer Ordner"
        var suffix = 2
        while folders.contains(where: { $0.parentID == parent && $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame }) {
            name = "Neuer Ordner \(suffix)"; suffix += 1
        }
        guard let (created, id) = creating(name: name, parent: parent, in: data) else { return nil }
        return (move(source, to: id, in: move(target, to: id, in: created)), id)
    }

    static func removingFolder(_ id: UUID, in data: Data) -> Data {
        var folders = decode(data)
        guard let removed = folders.first(where: { $0.id == id }) else { return data }
        folders.removeAll { $0.id == id }
        for i in folders.indices {
            if folders[i].parentID == id { folders[i].parentID = removed.parentID }
            if folders[i].id == removed.parentID {
                for skill in removed.skillIDs where !folders[i].skillIDs.contains(skill) {
                    folders[i].skillIDs.append(skill)
                }
            }
        }
        var result = data
        save(folders, to: &result)
        return result
    }

    static func ordered(_ ids: [String], preferred: [String]) -> [String] {
        let eligible = Set(ids)
        var seen = Set<String>()
        return (preferred + ids).filter { eligible.contains($0) && seen.insert($0).inserted }
    }

    static func nodeIDs(parent: UUID?, installed: [String], data: Data, rootOrder: [String]) -> [String] {
        let folders = decode(data)
        let folderIDs = folders.filter { $0.parentID == parent }.map { "folder:" + $0.id.uuidString }
        let owners = Set(folders.flatMap(\.skillIDs))
        let folder = folders.first { $0.id == parent }
        let skillIDs = (parent == nil ? installed.filter { !owners.contains($0) } : (folder?.skillIDs ?? []).filter { installed.contains($0) }).map { "skill:" + $0 }
        return ordered(folderIDs + skillIDs, preferred: parent == nil ? rootOrder : folder?.childOrder ?? [])
    }

    static func setOrder(_ ids: [String], parent: UUID?, data: Data, rootOrder: [String]) -> (Data, [String]) {
        guard let parent else { return (data, ids) }
        var folders = decode(data)
        guard let index = folders.firstIndex(where: { $0.id == parent }) else { return (data, rootOrder) }
        folders[index].childOrder = ids
        var result = data
        save(folders, to: &result)
        return (result, rootOrder)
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
                    Label(SkillFolders.path(for: folder.id, in: folders), systemImage: folder.skillIDs.contains(skillID) ? "checkmark" : "folder")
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
                                Text(SkillFolders.path(for: folder.id, in: folders)).font(.headline)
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
            Button("Ordner löschen", role: .destructive) { folderData = SkillFolders.removingFolder(folder.id, in: folderData); deleteFolder = nil }
            Button("Abbrechen", role: .cancel) { deleteFolder = nil }
        } message: { _ in Text("Die Skills bleiben installiert. Inhalte und Unterordner werden eine Ebene nach oben verschoben.") }
    }

    private func update(_ next: [SkillFolder]) {
        var data = folderData
        SkillFolders.save(next, to: &data)
        folderData = data
    }

    private func saveName() {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, cleaned.count <= 60 else { error = "Ordnername: 1–60 Zeichen."; return }
        let parentID = folders.first { $0.id == editID }?.parentID
        guard !folders.contains(where: { $0.id != editID && $0.parentID == parentID && $0.name.localizedCaseInsensitiveCompare(cleaned) == .orderedSame }) else {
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
