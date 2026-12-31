#!/usr/bin/env python3
"""Compile the actual Foundation-only Kit engine and run catalog smoke fixtures on macOS."""
from pathlib import Path
import tempfile, subprocess
ROOT=Path(__file__).resolve().parents[1]
src=ROOT/'Kit.swiftpm/Sources/Kit'
def section(file,start,end):
    return file.read_text().split(start,1)[1].split(end,1)[0]
# Same production definitions, not a duplicate implementation.
common=src/'Common.swift'
engine='import Foundation\nimport CryptoKit\n'
engine+='enum KitError:'+section(common,'enum KitError:','\nfunc readLocal')
engine+='\nfunc escapeCalendar('+section(common,'func escapeCalendar(','\nfunc foldedLines')
engine+='\nstruct SkillModule:'+section(src/'SkillModules.swift','struct SkillModule:','\nstruct SkillModuleView')
engine+='\nenum SpeedProfile:'+section(src/'SpeedTest.swift','enum SpeedProfile:','\nprivate struct SpeedResult')
engine+='\nstruct SkillField:'+section(src/'Skills.swift','struct SkillField:','\nstruct SkillInstallRequest')
engine+='\nstruct SkillFolder:'+section(src/'SkillFolders.swift','struct SkillFolder:','\nstruct FolderMoveMenu')

main=r'''
import Foundation
struct CatalogEntry: Codable { let category: String; let skill: SkillSpec }
func require(_ condition: Bool, _ message: String) throws {
    if !condition { throw KitError.message(message) }
}
for kind in SkillModule.Kind.allCases {
    let info = kind.info
    let module = SkillModule(kind: kind, parameter: info.setting == nil ? nil : info.initial)
    let skill = SkillSpec(version: 2, id: "native_" + kind.rawValue, title: info.title, summary: kind.disclosure, icon: info.icon, fields: [], steps: nil, output: "", filename: nil, module: module)
    let parsed = try SkillSpec.parse(JSONEncoder().encode(skill))
    try require(parsed.module == module && parsed.symbol == info.icon, kind.rawValue)
    for invalid in [0, info.maximum + 1] {
        let bad = SkillModule(kind: kind, parameter: invalid)
        try require((try? bad.validate()) == nil, "Out-of-range parameter")
    }
}
print("PASS: module manifests and bounds", SkillModule.Kind.allCases.count)
let catalog = try JSONDecoder().decode([CatalogEntry].self, from: Data(CatalogData.json.utf8))
let base = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent("Skill-Katalog")
let fixtures = try JSONDecoder().decode([String:String].self, from: Data(contentsOf: base.appendingPathComponent("reference-fixtures.json")))
try require(catalog.count == 100 && Set(catalog.map { $0.skill.id }).count == 100, "Catalog IDs/count")
try require(fixtures.count == 100, "Fixture count")
let grouped = Dictionary(grouping: catalog, by: \.category)
try require(grouped.count == 10 && grouped.values.allSatisfy { $0.count == 10 }, "Catalog categories")
var storage = Data()
for group in grouped.values {
    for entry in group {
        let item = entry.skill
        let folder = String(entry.category.prefix(2))
        let file = base.appendingPathComponent(folder).appendingPathComponent(item.id + ".json")
        let parsed = try SkillSpec.parse(Data(contentsOf: file))
        try require(parsed == item, "Manifest mismatch: " + item.id)
        let defaults = Dictionary(uniqueKeysWithValues: item.fields.map { ($0.id, $0.initial ?? "") })
        let result = try item.render(defaults)
        try require(result.contains(fixtures[item.id] ?? "missing"), "Result mismatch: \(item.id) / \(result)")
    }
    storage = try SkillStorage.installBatch(group.map(\.skill), in: storage)
}
try require(SkillStorage.decode(storage).count == 100, "Batch storage count")

let legacy = Data("[{\"id\":\"00000000-0000-0000-0000-000000000001\",\"name\":\"Legacy\",\"skillIDs\":[\"old\"]}]".utf8)
try require(SkillFolders.decode(legacy).first?.name == "Legacy" && SkillFolders.decode(legacy).first?.parentID == nil, "Legacy folder migration")
let (rootData, rootID) = SkillFolders.creating(name: "Root", parent: nil, in: Data())!
let (nestedData, nestedID) = SkillFolders.creating(name: "Nested", parent: rootID, in: rootData)!
try require(SkillFolders.movingFolder(rootID, into: nestedID, in: nestedData) == nil, "Folder cycle rejected")
let assigned = SkillFolders.move("first", to: rootID, in: SkillFolders.move("second", to: nestedID, in: nestedData))
try require(SkillFolders.path(for: nestedID, in: SkillFolders.decode(assigned)) == "Root / Nested", "Folder path")
try require(SkillFolders.move("first", to: UUID(), in: assigned) == assigned, "Invalid destination preserves assignment")
let removed = SkillFolders.removingFolder(rootID, in: assigned)
try require(SkillFolders.decode(removed).first?.parentID == nil && SkillFolders.decode(removed).first?.skillIDs == ["second"], "Delete parent preserves nested folder")
let (groupedData, groupID) = SkillFolders.grouping("first", with: "second", in: assigned)!
let group = SkillFolders.decode(groupedData).first { $0.id == groupID }!
try require(group.parentID == nestedID && Set(group.skillIDs) == ["first", "second"], "Grouping and nested membership")
let firstOrder = SkillFolders.nodeIDs(parent: groupID, installed: ["first","second"], data: groupedData, rootOrder: [])
let reordered = SkillFolders.setOrder(Array(firstOrder.reversed()), parent: groupID, data: groupedData, rootOrder: [])
try require(SkillFolders.nodeIDs(parent: groupID, installed: ["first","second"], data: reordered.0, rootOrder: []) == Array(firstOrder.reversed()), "Persisted reorder")
let sample = catalog[0].skill
storage = try SkillStorage.install(sample, in: storage, editing: sample.id)
try require(SkillStorage.decode(storage).count == 100, "Replace not duplicate")
var folderData = Data()
let a = SkillFolder(id: UUID(), name: "A")
let b = SkillFolder(id: UUID(), name: "B")
SkillFolders.save([a,b], to: &folderData)
folderData = SkillFolders.move(sample.id, to: a.id, in: folderData)
folderData = SkillFolders.move(sample.id, to: b.id, in: folderData)
try require(SkillFolders.decode(folderData)[0].skillIDs.isEmpty && SkillFolders.decode(folderData)[1].skillIDs == [sample.id], "Folder move")
folderData = SkillFolders.cleaned(folderData, installed: [])
try require(SkillFolders.decode(folderData).allSatisfy { $0.skillIDs.isEmpty }, "Folder deletion cleanup")
let zero = catalog.first { $0.skill.id == "kit_unit_price" }!.skill
do {
    _ = try zero.render(["total":"12","count":"0"])
    throw KitError.message("Expected division-by-zero rejection")
} catch let e as KitError {
    try require(e.localizedDescription.contains("Division durch null"), "Wrong division-by-zero behavior: " + e.localizedDescription)
}
let timeSkill = catalog.first { $0.skill.id == "kit_hours_minutes" }!.skill
let timeResult = try timeSkill.render(["hours":"1.2"])
try require(timeResult == "1 h 12 min", "Decimal-hour regression: " + timeResult)
let secondSkill = catalog.first { $0.skill.id == "kit_seconds_duration" }!.skill
let secondResult = try secondSkill.render(["seconds":"59.9"])
try require(secondResult == "1 min 0 s", "Seconds rollover regression: " + secondResult)
let lineSkill = catalog.first { $0.skill.id == "kit_linecount" }!.skill
let lines = try lineSkill.render(["source":"A\r\nB"])
try require(lines == "2", "CRLF line count regression: " + lines)
print("PASS: actual Swift engine executed 100 catalog fixtures, checked parity, batch storage, folder movement/cleanup, and zero divisor")
'''
with tempfile.TemporaryDirectory() as tmp:
    path=Path(tmp); (path/'Engine.swift').write_text(engine); (path/'main.swift').write_text(main)
    executable=path/'test'
    subprocess.run(['swiftc','-swift-version','5',str(path/'Engine.swift'),str(src/'CatalogData.swift'),str(path/'main.swift'),'-o',str(executable)],check=True)
    subprocess.run([str(executable),str(ROOT)],check=True)
