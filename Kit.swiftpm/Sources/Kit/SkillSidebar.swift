import SwiftUI
import CoreTransferable
import UniformTypeIdentifiers

private struct SidebarDrag: Codable, Transferable {
    let nodeID: String
    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: UTType(exportedAs: "local.utility.kit.sidebar-node"))
    }
}

// One model for actual drag-and-drop, context menus and native reorder handles.
struct SkillSidebarSection: View {
    @Binding var folderData: Data
    @Binding var rootOrderData: Data
    @Binding var expandedData: Data
    @Binding var editMode: EditMode
    let tools: [LibraryItem]
    let search: String
    let selectionID: String?
    let onOpen: (LibraryItem) -> Void
    @State private var dialog: SidebarDialog?
    @State private var name = ""
    @State private var error = ""

    private var folders: [SkillFolder] { SkillFolders.decode(folderData) }
    private var rootOrder: [String] { (try? JSONDecoder().decode([String].self, from: rootOrderData)) ?? [] }
    private var collapsed: Set<UUID> { Set((try? JSONDecoder().decode([UUID].self, from: expandedData)) ?? []) }
    private var filtered: Bool { !search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private var known: [String] { tools.map { String($0.id.dropFirst(6)) } }

    var body: some View {
        Section {
            branches(parent: nil)
            if tools.isEmpty && folders.isEmpty && !filtered {
                Button("Ordner erstellen", systemImage: "folder.badge.plus") { startCreate(parent: nil) }
            }
            if !error.isEmpty { Text(error).font(.footnote).foregroundStyle(.secondary) }
        } header: {
            HStack {
                Text("Eigene Skills")
                Spacer()
                Menu {
                    Button("Neuer Ordner", systemImage: "folder.badge.plus") { startCreate(parent: nil) }
                    Button(editMode.isEditing ? "Fertig" : "Reihenfolge bearbeiten", systemImage: "arrow.up.arrow.down") {
                        editMode = editMode.isEditing ? .inactive : .active
                    }
                } label: { Image(systemName: "ellipsis.circle").font(.body) }
                .accessibilityLabel("Skill-Ordner bearbeiten")
            }
            .dropDestination(for: SidebarDrag.self) { values, _ in
                guard !filtered, let item = values.first else { return false }
                return move(item.nodeID, into: nil)
            }
        }
        .alert(dialog?.title ?? "Ordner", isPresented: Binding(get: { dialog != nil }, set: { if !$0 { dialog = nil } }), presenting: dialog) { action in
            if action.kind != .delete {
                TextField("Ordnername", text: $name)
                Button("Speichern") { save(action) }
            } else {
                Button("Ordner löschen", role: .destructive) { if let id = action.id { folderData = SkillFolders.removingFolder(id, in: folderData) } }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: { action in
            if action.kind == .delete { Text("Skills und Unterordner bleiben erhalten und werden eine Ebene nach oben verschoben.") }
        }
    }

    private func branches(parent: UUID?) -> some View {
        SidebarBranch(
            parent: parent, folders: folders, tools: tools, rootOrder: rootOrder,
            collapsed: collapsed, query: search, selectionID: selectionID,
            editing: editMode.isEditing, searching: filtered,
            onOpen: onOpen, onCollapse: toggle, onMove: reorder, onDrop: drop,
            onMoveToRoot: { id in _ = move(id, into: nil) },
            onCreate: startCreate, onRename: startRename, onDelete: startDelete,
            onEdit: { editMode = .active }
        )
    }

    private func toggle(_ id: UUID) {
        var next = collapsed
        if next.contains(id) { next.remove(id) } else { next.insert(id) }
        expandedData = (try? JSONEncoder().encode(Array(next))) ?? expandedData
    }

    private func reorder(parent: UUID?, from offsets: IndexSet, to index: Int) {
        guard !filtered else { return }
        var ids = SkillFolders.nodeIDs(parent: parent, installed: known, data: folderData, rootOrder: rootOrder)
        ids.move(fromOffsets: offsets, toOffset: index)
        let updated = SkillFolders.setOrder(ids, parent: parent, data: folderData, rootOrder: rootOrder)
        folderData = updated.0
        rootOrderData = (try? JSONEncoder().encode(updated.1)) ?? rootOrderData
    }

    private func move(_ source: String, into folder: UUID?) -> Bool {
        guard !filtered else { return false }
        if source.hasPrefix("skill:"), known.contains(String(source.dropFirst(6))) {
            folderData = SkillFolders.move(String(source.dropFirst(6)), to: folder, in: folderData)
            error = ""; return true
        }
        if source.hasPrefix("folder:"), let id = UUID(uuidString: String(source.dropFirst(7))),
           let updated = SkillFolders.movingFolder(id, into: folder, in: folderData) {
            folderData = updated; error = ""; return true
        }
        error = "Dieser Ordner kann hier nicht abgelegt werden."
        return false
    }

    private func drop(_ source: String, onto target: String) -> Bool {
        guard !filtered, source != target else { return false }
        if target.hasPrefix("folder:"), let id = UUID(uuidString: String(target.dropFirst(7))), folders.contains(where: { $0.id == id }) {
            return move(source, into: id)
        }
        guard target.hasPrefix("skill:"), source.hasPrefix("skill:") else { return false }
        let a = String(source.dropFirst(6)), b = String(target.dropFirst(6))
        guard known.contains(a), known.contains(b), let (newData, id) = SkillFolders.grouping(a, with: b, in: folderData) else {
            error = "Kein neuer Ordner möglich."; return false
        }
        folderData = newData
        error = ""
        startRename(id)
        return true
    }

    private func startCreate(parent: UUID?) { name = ""; error = ""; dialog = SidebarDialog(kind: .create, id: parent) }
    private func startRename(_ id: UUID) { name = folders.first { $0.id == id }?.name ?? ""; dialog = SidebarDialog(kind: .rename, id: id) }
    private func startDelete(_ id: UUID) { dialog = SidebarDialog(kind: .delete, id: id) }
    private func save(_ action: SidebarDialog) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if action.kind == .create {
            if let (newData, _) = SkillFolders.creating(name: clean, parent: action.id, in: folderData) { folderData = newData; error = "" }
            else { error = "Ordnername bereits vorhanden, ungültig oder Ordnergrenze erreicht." }
        } else if let id = action.id, let index = folders.firstIndex(where: { $0.id == id }) {
            guard !clean.isEmpty, clean.count <= 60, !folders.contains(where: { $0.id != id && $0.parentID == folders[index].parentID && $0.name.localizedCaseInsensitiveCompare(clean) == .orderedSame }) else {
                error = "Ordnername bereits vorhanden oder ungültig."; return
            }
            var next = folders
            next[index].name = clean
            var data = folderData
            SkillFolders.save(next, to: &data)
            folderData = data; error = ""
        }
    }
}

private struct SidebarDialog: Identifiable {
    enum Kind { case create, rename, delete }
    let kind: Kind
    let id: UUID?
    var title: String { switch kind { case .create: "Neuer Ordner"; case .rename: "Ordner umbenennen"; case .delete: "Ordner löschen?" } }
}

private struct SidebarBranch: View {
    let parent: UUID?
    let folders: [SkillFolder]
    let tools: [LibraryItem]
    let rootOrder: [String]
    let collapsed: Set<UUID>
    let query: String
    let selectionID: String?
    let editing: Bool
    let searching: Bool
    let onOpen: (LibraryItem) -> Void
    let onCollapse: (UUID) -> Void
    let onMove: (UUID?, IndexSet, Int) -> Void
    let onDrop: (String, String) -> Bool
    let onMoveToRoot: (String) -> Void
    let onCreate: (UUID?) -> Void
    let onRename: (UUID) -> Void
    let onDelete: (UUID) -> Void
    let onEdit: () -> Void

    private var filtered: Bool { !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private var data: Data { (try? JSONEncoder().encode(folders)) ?? Data() }
    private var ids: [String] {
        SkillFolders.nodeIDs(parent: parent, installed: tools.map { String($0.id.dropFirst(6)) }, data: data, rootOrder: rootOrder)
            .filter { id in !filtered || matches(id) }
    }
    private func matches(_ id: String) -> Bool {
        if let item = tools.first(where: { $0.id == id }) {
            return (item.name + " " + item.subtitle).localizedStandardContains(query)
        }
        if id.hasPrefix("folder:"), let uuid = UUID(uuidString: String(id.dropFirst(7))) {
            let descendants = SkillFolders.descendants(of: uuid, in: folders)
            let local = folders.filter { descendants.contains($0.id) }
            let members = Set(local.flatMap(\.skillIDs))
            return local.contains { $0.name.localizedStandardContains(query) } ||
                tools.contains { members.contains(String($0.id.dropFirst(6))) &&
                    ($0.name + " " + $0.subtitle).localizedStandardContains(query) }
        }
        return false
    }

    var body: some View {
        ForEach(ids, id: \.self) { id in
            if id.hasPrefix("folder:"), let uuid = UUID(uuidString: String(id.dropFirst(7))),
               let folder = folders.first(where: { $0.id == uuid }) {
                DisclosureGroup(isExpanded: Binding(get: { searching || !collapsed.contains(uuid) }, set: { expanded in
                    if !searching && expanded == collapsed.contains(uuid) { onCollapse(uuid) }
                })) {
                    SidebarBranch(parent: uuid, folders: folders, tools: tools, rootOrder: rootOrder, collapsed: collapsed,
                                  query: folder.name.localizedStandardContains(query) && filtered ? "" : query,
                                  selectionID: selectionID, editing: editing, searching: searching,
                                  onOpen: onOpen, onCollapse: onCollapse, onMove: onMove, onDrop: onDrop,
                                  onMoveToRoot: onMoveToRoot, onCreate: onCreate, onRename: onRename, onDelete: onDelete, onEdit: onEdit)
                } label: {
                    SidebarDropLabel(nodeID: id, disabled: searching || editing, onDrop: onDrop) {
                        Label(folder.name, systemImage: collapsed.contains(uuid) ? "folder" : "folder.fill")
                            .foregroundStyle(.primary)
                    }
                    .contextMenu {
                        Button("Umbenennen", systemImage: "pencil") { onRename(uuid) }
                        Button("Unterordner anlegen", systemImage: "folder.badge.plus") { onCreate(uuid) }
                        if parent != nil && !searching { Button("Auf oberste Ebene verschieben", systemImage: "arrow.up.to.line") { onMoveToRoot(id) } }
                        orderActions(id)
                        if !searching { Button("Reihenfolge bearbeiten", systemImage: "arrow.up.arrow.down") { onEdit() } }
                        Button("Ordner löschen", systemImage: "trash", role: .destructive) { onDelete(uuid) }
                    }
                }
            } else if let item = tools.first(where: { $0.id == id }) {
                Button { onOpen(item) } label: {
                    SidebarDropLabel(nodeID: id, disabled: searching || editing, onDrop: onDrop) {
                        Label(item.name, systemImage: item.symbol)
                            .foregroundStyle(selectionID == item.id ? Color.accentColor : Color.primary)
                    }
                }
                .accessibilityAddTraits(selectionID == item.id ? .isSelected : [])
                .contextMenu {
                    if parent != nil && !searching { Button("Aus Ordner verschieben", systemImage: "arrow.up.to.line") { onMoveToRoot(id) } }
                    orderActions(id)
                    if !searching { Button("Reihenfolge bearbeiten", systemImage: "arrow.up.arrow.down") { onEdit() } }
                }
            }
        }
        .onMove(perform: searching ? nil : { offsets, index in onMove(parent, offsets, index) })
    }

    @ViewBuilder private func orderActions(_ id: String) -> some View {
        if !searching, let index = ids.firstIndex(of: id) {
            if index > 0 { Button("Nach oben", systemImage: "arrow.up") { onMove(parent, IndexSet(integer: index), index - 1) } }
            if index < ids.count - 1 { Button("Nach unten", systemImage: "arrow.down") { onMove(parent, IndexSet(integer: index), index + 2) } }
        }
    }
}

private struct SidebarDropLabel<Content: View>: View {
    let nodeID: String
    let disabled: Bool
    let onDrop: (String, String) -> Bool
    @ViewBuilder var content: () -> Content
    @State private var targeted = false

    var body: some View {
        if disabled { content() }
        else {
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .background(targeted ? Color.accentColor.opacity(0.13) : Color.clear, in: RoundedRectangle(cornerRadius: 9))
                .draggable(SidebarDrag(nodeID: nodeID))
                .dropDestination(for: SidebarDrag.self) { values, _ in
                    guard let drag = values.first else { return false }
                    return onDrop(drag.nodeID, nodeID)
                } isTargeted: { targeted = $0 }
        }
    }
}
