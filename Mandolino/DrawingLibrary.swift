import Foundation

/// How her own drawings are organized: names, albums, favorites, and what was recently deleted.
/// All of it lives in one small file next to the drawings, never in them: a drawing without an entry
/// (or with the whole file gone) still shows up, just without a name or an album.
@MainActor
final class DrawingLibrary: ObservableObject {
    struct Album: Codable, Identifiable, Equatable {
        var id = UUID().uuidString
        var name: String
        var symbol: String
        var color: Int
    }

    struct Entry: Codable, Equatable {
        var name: String?
        var albumID: String?
        var favorite: Bool?
        /// When she deleted it. The files stay until `keepDeleted` has passed.
        var deleted: Date?
    }

    struct Drawing: Identifiable, Equatable {
        let id: String
        let changed: Date
        var entry: Entry
        /// Changes with every save, so a preview is only read again when the drawing changed.
        var revision: Int { Int(changed.timeIntervalSince1970 * 1000) }
    }

    private struct Contents: Codable {
        var entries: [String: Entry] = [:]
        var albums: [Album] = []
    }

    static let shared = DrawingLibrary()
    static let keepDeleted: TimeInterval = 30 * 24 * 60 * 60

    /// Everything that is not deleted, most recently changed first.
    @Published private(set) var drawings: [Drawing] = []
    /// Most recently deleted first.
    @Published private(set) var deleted: [Drawing] = []
    @Published private(set) var albums: [Album] = []
    @Published var errorMessage: String?
    private var contents = Contents()
    private let url: URL

    init(url: URL? = nil) {
        self.url = url ?? URL.documentsDirectory.appendingPathComponent("library.json")
        if let data = try? Data(contentsOf: self.url) {
            do {
                contents = try JSONDecoder().decode(Contents.self, from: data)
            } catch {
                // Keep the unreadable file for a rescue instead of writing over it.
                let kept = self.url.deletingPathExtension().appendingPathExtension("unreadable.json")
                try? FileManager.default.removeItem(at: kept)
                try? FileManager.default.moveItem(at: self.url, to: kept)
            }
        }
        reload()
        removeExpired()
    }

    func reload() {
        let all = CanvasEngine.ownDrawings().map {
            Drawing(id: $0.id, changed: $0.changed, entry: contents.entries[$0.id] ?? Entry())
        }
        drawings = all.filter { $0.entry.deleted == nil }
        deleted = all.filter { $0.entry.deleted != nil }.sorted { $0.entry.deleted! > $1.entry.deleted! }
        albums = contents.albums
    }

    func name(of id: String) -> String? { contents.entries[id]?.name }

    func album(of drawing: Drawing) -> Album? { albums.first { $0.id == drawing.entry.albumID } }

    // MARK: Changing drawings

    func rename(_ id: String, to name: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        change([id]) { $0.name = name.isEmpty ? nil : name }
    }

    func setFavorite(_ favorite: Bool, _ ids: Set<String>) { change(ids) { $0.favorite = favorite ? true : nil } }

    func move(_ ids: Set<String>, to albumID: String?) { change(ids) { $0.albumID = albumID } }

    /// Moves drawings to Recently deleted. Their files are not touched.
    func delete(_ ids: Set<String>) { change(ids) { $0.deleted = Date() } }

    func restore(_ ids: Set<String>) { change(ids) { $0.deleted = nil } }

    func deleteForGood(_ ids: Set<String>) {
        for id in ids {
            CanvasEngine.removeFiles(of: id)
            contents.entries[id] = nil
        }
        save()
    }

    func duplicate(_ id: String) {
        let newID = CanvasEngine.newOwnDrawingID()
        do {
            try CanvasEngine.duplicateFiles(of: id, as: newID)
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        change([newID]) {
            $0 = self.contents.entries[id] ?? Entry()
            $0.favorite = nil
            if let name = $0.name { $0.name = "\(name) (\(L.text("copy")))" }
        }
    }

    // MARK: Albums

    /// Adds the album, or changes the one with the same ID.
    func saveAlbum(_ album: Album) {
        if let index = contents.albums.firstIndex(where: { $0.id == album.id }) {
            contents.albums[index] = album
        } else {
            contents.albums.append(album)
        }
        save()
    }

    /// Only the album goes; its drawings stay, without an album.
    func removeAlbum(_ id: String) {
        contents.albums.removeAll { $0.id == id }
        for key in contents.entries.keys where contents.entries[key]?.albumID == id {
            contents.entries[key]?.albumID = nil
        }
        save()
    }

    // MARK: Finding

    /// Drawings whose name, album, or date ("November", "2026", "24. Dezember") contains every word.
    func search(_ text: String, in drawings: [Drawing]) -> [Drawing] {
        let words = text.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return drawings }
        let formatter = Self.formatter("d MMMM yyyy")
        return drawings.filter { drawing in
            let found = [drawing.entry.name, album(of: drawing)?.name, formatter.string(from: drawing.changed)]
                .compactMap { $0 }.joined(separator: " ")
            return words.allSatisfy { found.localizedStandardContains($0) }
        }
    }

    /// Drawings under headings: the last seven days, then month by month.
    static func byDate(_ drawings: [Drawing], now: Date = Date()) -> [(title: String, drawings: [Drawing])] {
        let month = formatter("MMMM yyyy")
        let weekAgo = Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: now))!
        var groups: [(title: String, drawings: [Drawing])] = []
        for drawing in drawings {
            let title = drawing.changed >= weekAgo ? L.text("This week") : month.string(from: drawing.changed)
            if groups.last?.title == title {
                groups[groups.count - 1].drawings.append(drawing)
            } else {
                groups.append((title, [drawing]))
            }
        }
        return groups
    }

    static func formatter(_ template: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: L.isGerman ? "de" : "en")
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter
    }

    static func daysLeft(_ drawing: Drawing, now: Date = Date()) -> Int {
        let gone = (drawing.entry.deleted ?? now).addingTimeInterval(keepDeleted)
        return max(1, Int((gone.timeIntervalSince(now) / 86_400).rounded(.up)))
    }

    // MARK: Storage

    private func change(_ ids: Set<String>, _ edit: (inout Entry) -> Void) {
        for id in ids {
            var entry = contents.entries[id] ?? Entry()
            edit(&entry)
            contents.entries[id] = entry == Entry() ? nil : entry
        }
        save()
    }

    private func save() {
        do {
            try JSONEncoder().encode(contents).write(to: url, options: .atomic)
        } catch {
            errorMessage = "\(L.text("Your drawing could not be saved:")) \(error.localizedDescription)"
        }
        reload()
    }

    private func removeExpired() {
        let expired = deleted.filter { $0.entry.deleted! < Date().addingTimeInterval(-Self.keepDeleted) }
        if !expired.isEmpty { deleteForGood(Set(expired.map(\.id))) }
    }
}
