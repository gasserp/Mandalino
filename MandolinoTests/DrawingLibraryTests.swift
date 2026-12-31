import XCTest
@testable import Mandolino

@MainActor
final class DrawingLibraryTests: XCTestCase {
    private var url: URL!
    private var ids: [String] = []

    override func setUp() async throws {
        url = FileManager.default.temporaryDirectory.appendingPathComponent("library-\(UUID().uuidString).json")
        ids = []
    }

    override func tearDown() async throws {
        ids.forEach { CanvasEngine.removeFiles(of: $0) }
        try? FileManager.default.removeItem(at: url)
        try? FileManager.default.removeItem(at: url.deletingPathExtension().appendingPathExtension("unreadable.json"))
    }

    private func newDrawing() -> String {
        let id = CanvasEngine.newOwnDrawingID()
        ids.append(id)
        let engine = CanvasEngine(template: nil, documentID: id, restore: false)
        engine.beginStroke()
        engine.draw(from: CGPoint(x: 0.2, y: 0.2), to: CGPoint(x: 0.8, y: 0.8), tool: .square, width: 6)
        engine.endStroke()
        engine.save()
        return id
    }

    private func savedData(_ id: String) throws -> Data {
        try Data(contentsOf: CanvasEngine.thumbnailURL(for: id).deletingPathExtension().appendingPathExtension("mandolino"))
    }

    func testOrganizingNeverTouchesTheDrawingAndIsKept() throws {
        let id = newDrawing(), before = try savedData(id)
        let library = DrawingLibrary(url: url)
        XCTAssertTrue(library.drawings.contains { $0.id == id }, "Drawings from before the library show up")
        let album = DrawingLibrary.Album(name: "Unicorns", symbol: "🦄", color: 0)
        library.saveAlbum(album)
        library.move([id], to: album.id)
        library.rename(id, to: "  Rainbow ")
        library.setFavorite(true, [id])
        let reopened = DrawingLibrary(url: url)
        let drawing = try XCTUnwrap(reopened.drawings.first { $0.id == id })
        XCTAssertEqual(drawing.entry, .init(name: "Rainbow", albumID: album.id, favorite: true))
        XCTAssertEqual(reopened.album(of: drawing), album)
        XCTAssertEqual(try savedData(id), before)
        reopened.removeAlbum(album.id)
        XCTAssertNil(try XCTUnwrap(reopened.drawings.first { $0.id == id }).entry.albumID, "Its drawings stay")
    }

    func testDeletedDrawingsCanBeBroughtBackForThirtyDays() throws {
        let id = newDrawing(), before = try savedData(id)
        let library = DrawingLibrary(url: url)
        library.rename(id, to: "Castle")
        library.delete([id])
        XCTAssertFalse(library.drawings.contains { $0.id == id })
        XCTAssertEqual(DrawingLibrary.daysLeft(try XCTUnwrap(library.deleted.first { $0.id == id })), 30)
        XCTAssertEqual(try savedData(id), before, "Its files are still there")
        XCTAssertTrue(DrawingLibrary(url: url).deleted.contains { $0.id == id }, "Still kept after a restart")
        library.restore([id])
        XCTAssertEqual(library.drawings.first { $0.id == id }?.entry.name, "Castle")

        // 29 days later it is still there; after 31 days it is gone.
        for (days, kept) in [(29, true), (31, false)] {
            let date = Date().addingTimeInterval(-Double(days) * 86_400).timeIntervalSinceReferenceDate
            try Data(#"{"entries":{"\#(id)":{"deleted":\#(date)}},"albums":[]}"#.utf8).write(to: url)
            XCTAssertEqual(DrawingLibrary(url: url).deleted.contains { $0.id == id }, kept, "\(days) days")
            XCTAssertEqual(CanvasEngine.ownDrawingIDs().contains(id), kept, "\(days) days")
        }
    }

    func testUnreadableLibraryFileLosesNoDrawing() throws {
        let id = newDrawing()
        try Data("not json".utf8).write(to: url)
        let library = DrawingLibrary(url: url)
        XCTAssertTrue(library.drawings.contains { $0.id == id })
        library.rename(id, to: "New name")
        let kept = url.deletingPathExtension().appendingPathExtension("unreadable.json")
        XCTAssertEqual(try Data(contentsOf: kept), Data("not json".utf8))
    }

    func testDuplicateIsIndependentOfTheOriginal() throws {
        let id = newDrawing()
        let library = DrawingLibrary(url: url), known = Set(CanvasEngine.ownDrawingIDs())
        library.rename(id, to: "Cat")
        library.duplicate(id)
        let copy = try XCTUnwrap(library.drawings.first { !known.contains($0.id) })
        ids.append(copy.id)
        XCTAssertEqual(library.drawings.first?.id, copy.id, "The copy is the newest drawing")
        XCTAssertTrue(try XCTUnwrap(copy.entry.name).hasPrefix("Cat ("))
        let before = try savedData(id)
        XCTAssertEqual(try savedData(copy.id), before)
        let engine = CanvasEngine(template: nil, documentID: copy.id)
        engine.fill(at: CGPoint(x: 0.5, y: 0.5), color: PaintColor.palette[1], glitterStyle: .none)
        engine.save()
        XCTAssertNotEqual(try savedData(copy.id), before)
        XCTAssertEqual(try savedData(id), before)
    }

    func testSearchFindsNamesAlbumsAndMonths() {
        let language = UserDefaults.standard.string(forKey: "appLanguage")
        defer { UserDefaults.standard.set(language, forKey: "appLanguage") }
        UserDefaults.standard.set("de", forKey: "appLanguage")
        let library = DrawingLibrary(url: url)
        let album = DrawingLibrary.Album(name: "Einhörner", symbol: "🦄", color: 0)
        library.saveAlbum(album)
        func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
            Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
        }
        let drawings = [
            DrawingLibrary.Drawing(id: "a", changed: date(2026, 12, 30), entry: .init(name: "Schloss")),
            DrawingLibrary.Drawing(id: "b", changed: date(2026, 12, 3), entry: .init(albumID: album.id)),
            DrawingLibrary.Drawing(id: "c", changed: date(2026, 11, 24), entry: .init())
        ]
        func found(_ text: String) -> [String] { library.search(text, in: drawings).map(\.id) }
        XCTAssertEqual(found("schlo"), ["a"])
        XCTAssertEqual(found("einhorner"), ["b"], "Umlauts don't matter")
        XCTAssertEqual(found("dezember"), ["a", "b"])
        XCTAssertEqual(found("24 november"), ["c"])
        XCTAssertEqual(found("schloss november"), [])
        XCTAssertEqual(found("  "), ["a", "b", "c"])
        let groups = DrawingLibrary.byDate(drawings, now: date(2026, 12, 31))
        XCTAssertEqual(groups.map(\.title), ["Diese Woche", "Dezember 2026", "November 2026"])
        XCTAssertEqual(groups.map { $0.drawings.map(\.id) }, [["a"], ["b"], ["c"]])
    }
}
