import SwiftUI

/// All of her own drawings on one page: albums and favorites on top, then large pictures by date.
struct DrawingsView: View {
    enum Shelf: Hashable {
        case all, favorites, album(String), deleted
    }

    @ObservedObject private var library = DrawingLibrary.shared
    @Environment(\.dismiss) private var dismiss
    @State private var shelf = Shelf.all
    @State private var searchText = ""
    @State private var selecting = false
    @State private var selected: Set<String> = []
    @State private var opened: OpenedDrawing?
    @State private var renaming: DrawingLibrary.Drawing?
    @State private var newName = ""
    @State private var editingAlbum: DrawingLibrary.Album?
    @State private var deletedDrawing: DrawingLibrary.Drawing?

    private struct OpenedDrawing: Identifiable { let id: String }

    private var shown: [DrawingLibrary.Drawing] {
        let onShelf: [DrawingLibrary.Drawing]
        switch shelf {
        case .all: onShelf = library.drawings
        case .favorites: onShelf = library.drawings.filter { $0.entry.favorite == true }
        case .album(let id): onShelf = library.drawings.filter { $0.entry.albumID == id }
        case .deleted: onShelf = library.deleted
        }
        return library.search(searchText, in: onShelf)
    }

    private var currentAlbum: DrawingLibrary.Album? {
        guard case .album(let id) = shelf else { return nil }
        return library.albums.first { $0.id == id }
    }

    var body: some View {
        VStack(spacing: 0) {
            header.padding([.horizontal, .top], 24).padding(.bottom, 16)
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    shelves
                    if let currentAlbum { albumHeading(currentAlbum) }
                    if shelf == .deleted {
                        Text(L.text("Deleted drawings stay here for 30 days. Tap one to bring it back."))
                            .font(.system(size: 17, design: .rounded))
                    }
                    pictures
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.immediately)
            if selecting { selectionBar }
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.cream)
        .onAppear { library.reload() }
        .fullScreenCover(item: $opened, onDismiss: { library.reload() }) { drawing in
            ColoringView(template: nil, documentID: drawing.id)
        }
        .sheet(item: $editingAlbum) { album in
            AlbumEditor(album: album, isNew: !library.albums.contains { $0.id == album.id }) { library.saveAlbum($0) }
                delete: {
                    shelf = .all
                    library.removeAlbum(album.id)
                }
        }
        .alert(L.text("Name this drawing"), isPresented: isPresent($renaming), presenting: renaming) { drawing in
            TextField(L.text("Name"), text: $newName)
            Button(L.text("Save")) { library.rename(drawing.id, to: newName) }
            Button(L.text("Cancel"), role: .cancel) {}
        }
        .alert(L.text("Bring this drawing back?"), isPresented: isPresent($deletedDrawing),
               presenting: deletedDrawing) { drawing in
            Button(L.text("Bring back")) { library.restore([drawing.id]) }
            Button(L.text("Delete for good"), role: .destructive) { library.deleteForGood([drawing.id]) }
            Button(L.text("Cancel"), role: .cancel) {}
        } message: { _ in
            Text(L.text("Delete for good can't be undone."))
        }
        .alert(L.text("Drawing needs attention"), isPresented: isPresent($library.errorMessage)) {
            Button("OK") {}
        } message: {
            Text(library.errorMessage ?? "")
        }
    }

    private func isPresent<Value>(_ value: Binding<Value?>) -> Binding<Bool> {
        Binding(get: { value.wrappedValue != nil }, set: { if !$0 { value.wrappedValue = nil } })
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 12) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .semibold))
                    .frame(width: 48, height: 48)
                    .background(.white, in: RoundedRectangle(cornerRadius: 15))
            }
            .foregroundStyle(Theme.teal)
            .accessibilityLabel(L.text("Pages"))
            .accessibilityIdentifier("library-back")
            Text(L.text("My drawings"))
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .lineLimit(1)
                .layoutPriority(1)
            Spacer(minLength: 8)
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.teal)
                TextField(L.text("Name, album or month"), text: $searchText)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("library-search")
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.ink.opacity(0.4))
                    }
                    .accessibilityLabel(L.text("Clear search"))
                }
            }
            .font(.system(size: 17, design: .rounded))
            .padding(.horizontal, 14)
            .frame(maxWidth: 320, minHeight: 48)
            .background(.white, in: RoundedRectangle(cornerRadius: 15))
            if shelf != .deleted {
                Button(L.text(selecting ? "Done" : "Select")) {
                    selecting.toggle()
                    selected = []
                }
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.teal)
                .padding(.horizontal, 16)
                .frame(height: 48)
                .background(.white, in: RoundedRectangle(cornerRadius: 15))
                .accessibilityIdentifier("library-select")
            }
        }
    }

    // MARK: Shelves

    private var shelves: some View {
        FlowLayout(spacing: 10) {
            chip(.all, L.text("All"), color: Theme.teal, id: "shelf-all") { Image(systemName: "square.grid.2x2.fill") }
            chip(.favorites, L.text("Favorites"), color: Self.heartColor, id: "shelf-favorites") {
                Image(systemName: "heart.fill")
            }
            ForEach(library.albums) { album in
                chip(.album(album.id), album.name, color: Self.albumColor(album.color), id: "album-\(album.name)") {
                    Text(album.symbol)
                }
            }
            Button { editNewAlbum() } label: {
                Label(L.text("New album"), systemImage: "plus")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.teal)
                    .padding(.horizontal, 16)
                    .frame(height: 48)
                    .overlay { Capsule().strokeBorder(Theme.teal, style: StrokeStyle(lineWidth: 2, dash: [6, 4])) }
            }
            .accessibilityIdentifier("new-album")
            if !library.deleted.isEmpty || shelf == .deleted {
                chip(.deleted, L.text("Recently deleted"), color: .gray, id: "shelf-deleted") {
                    Image(systemName: "trash.fill")
                }
            }
        }
    }

    private func chip(_ target: Shelf, _ title: String, color: Color, id: String,
                      @ViewBuilder icon: () -> some View) -> some View {
        let isSelected = shelf == target
        return Button {
            shelf = target
            selecting = false
            selected = []
        } label: {
            HStack(spacing: 8) {
                icon()
                Text(title).lineLimit(1)
            }
            .font(.system(size: 17, weight: .bold, design: .rounded))
            .foregroundStyle(isSelected ? .white : color)
            .padding(.horizontal, 16)
            .frame(height: 48)
            .background(isSelected ? color : .white, in: Capsule())
        }
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private func albumHeading(_ album: DrawingLibrary.Album) -> some View {
        HStack(spacing: 12) {
            Text("\(album.symbol) \(album.name)").font(.system(size: 25, weight: .bold, design: .rounded))
            Button { editingAlbum = album } label: {
                Label(L.text("Change album"), systemImage: "pencil")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.teal)
                    .frame(minHeight: 44)
            }
            .accessibilityIdentifier("change-album")
        }
    }

    private func editNewAlbum() {
        editingAlbum = DrawingLibrary.Album(name: "", symbol: AlbumEditor.symbols[library.albums.count % AlbumEditor.symbols.count],
                                            color: library.albums.count % Self.albumColors.count)
    }

    static let heartColor = Color(red: 0.86, green: 0.25, blue: 0.42)
    static let albumColors = [
        Theme.violet, Color(red: 0.72, green: 0.27, blue: 0.47), Color(red: 0.80, green: 0.38, blue: 0.13),
        Color(red: 0.25, green: 0.53, blue: 0.31), Color(red: 0.16, green: 0.44, blue: 0.74),
        Color(red: 0.50, green: 0.35, blue: 0.24)
    ]
    static func albumColor(_ index: Int) -> Color { albumColors[index % albumColors.count] }

    // MARK: Pictures

    @ViewBuilder private var pictures: some View {
        let columns = [GridItem(.adaptive(minimum: 170, maximum: 260), spacing: 18, alignment: .top)]
        // A new drawing starts on the shelf she is looking at.
        let canStart = searchText.isEmpty && !selecting && shelf != .deleted && shelf != .favorites
        if shown.isEmpty && !canStart {
            Text(L.text(searchText.isEmpty ? "Nothing here yet." : "No drawing found."))
                .font(.system(size: 19, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.ink.opacity(0.65))
                .padding(.top, 24)
        } else {
            ForEach(sections(canStart: canStart), id: \.title) { group in
                VStack(alignment: .leading, spacing: 12) {
                    if !group.title.isEmpty {
                        Text(group.title).font(.system(size: 21, weight: .bold, design: .rounded))
                    }
                    LazyVGrid(columns: columns, spacing: 18) {
                        if canStart && group.title == L.text("This week") { newDrawingTile }
                        ForEach(group.drawings) { card($0) }
                    }
                }
            }
        }
    }

    private func sections(canStart: Bool) -> [(title: String, drawings: [DrawingLibrary.Drawing])] {
        if shelf == .deleted { return [("", shown)] }
        let groups = DrawingLibrary.byDate(shown), thisWeek = L.text("This week")
        return canStart && groups.first?.title != thisWeek ? [(thisWeek, [])] + groups : groups
    }

    private var newDrawingTile: some View {
        Button {
            let id = CanvasEngine.newOwnDrawingID()
            if case .album(let album) = shelf { library.move([id], to: album) }
            opened = OpenedDrawing(id: id)
        } label: {
            VStack(spacing: 8) {
                Image(systemName: "plus").font(.system(size: 44, weight: .bold))
                Text(L.text("New drawing")).font(.system(size: 17, weight: .bold, design: .rounded))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .aspectRatio(1, contentMode: .fit)
            .background(Theme.teal.gradient, in: RoundedRectangle(cornerRadius: 20))
        }
        .accessibilityIdentifier("library-new-drawing")
    }

    private func card(_ drawing: DrawingLibrary.Drawing) -> some View {
        let isSelected = selected.contains(drawing.id)
        return VStack(spacing: 4) {
            Button { tap(drawing) } label: {
                ArtworkPreview(template: nil, documentID: drawing.id, revision: drawing.revision)
                    .aspectRatio(1, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .padding(6)
                    .background(.white, in: RoundedRectangle(cornerRadius: 20))
                    .overlay {
                        RoundedRectangle(cornerRadius: 20)
                            .strokeBorder(isSelected ? Theme.teal : Theme.ink.opacity(0.08), lineWidth: isSelected ? 5 : 1)
                    }
                    .overlay(alignment: .topTrailing) { badges(drawing).padding(12) }
                    .overlay(alignment: .topLeading) {
                        if selecting {
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 30, weight: .bold))
                                .foregroundStyle(isSelected ? Theme.teal : Theme.ink.opacity(0.4))
                                .background(.white, in: Circle())
                                .padding(12)
                        }
                    }
            }
            .buttonStyle(.plain)
            .contextMenu { if !selecting && shelf != .deleted { actions(drawing) } }
            .accessibilityLabel(title(of: drawing))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityIdentifier("drawing-\(drawing.id)")
            HStack(spacing: 0) {
                Text(title(of: drawing))
                    .font(.system(size: 16, weight: drawing.entry.name == nil ? .medium : .bold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(drawing.entry.name == nil ? 0.65 : 1))
                    .lineLimit(1)
                Spacer(minLength: 4)
                if !selecting && shelf != .deleted {
                    Menu { actions(drawing) } label: {
                        Image(systemName: "ellipsis.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(Theme.teal)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("\(L.text("More")): \(title(of: drawing))")
                    .accessibilityIdentifier("actions-\(drawing.id)")
                }
            }
            .padding(.leading, 8)
            .frame(minHeight: 44)
        }
    }

    private func badges(_ drawing: DrawingLibrary.Drawing) -> some View {
        HStack(spacing: 6) {
            if let album = library.album(of: drawing) {
                Text(album.symbol)
                    .font(.system(size: 17))
                    .frame(width: 32, height: 32)
                    .background(Self.albumColor(album.color), in: Circle())
            }
            if drawing.entry.favorite == true {
                Image(systemName: "heart.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(Self.heartColor, in: Circle())
                    .accessibilityLabel(L.text("Favorites"))
            }
        }
    }

    /// Its name, or the day she last worked on it; for a deleted one, how long it is still kept.
    private func title(of drawing: DrawingLibrary.Drawing) -> String {
        if shelf == .deleted {
            let days = DrawingLibrary.daysLeft(drawing)
            return "\(days) \(L.text(days == 1 ? "day left" : "days left"))"
        }
        return drawing.entry.name ?? DrawingLibrary.formatter("d MMMM").string(from: drawing.changed)
    }

    private func tap(_ drawing: DrawingLibrary.Drawing) {
        if selecting {
            selected.formSymmetricDifference([drawing.id])
        } else if shelf == .deleted {
            deletedDrawing = drawing
        } else {
            opened = OpenedDrawing(id: drawing.id)
        }
    }

    @ViewBuilder private func actions(_ drawing: DrawingLibrary.Drawing) -> some View {
        let favorite = drawing.entry.favorite == true
        Button {
            newName = drawing.entry.name ?? ""
            renaming = drawing
        } label: { Label(L.text("Name"), systemImage: "pencil") }
        Button { library.setFavorite(!favorite, [drawing.id]) } label: {
            Label(L.text(favorite ? "Remove from favorites" : "Add to favorites"),
                  systemImage: favorite ? "heart.slash" : "heart")
        }
        albumMenu([drawing.id], current: drawing.entry.albumID)
        Button { library.duplicate(drawing.id) } label: {
            Label(L.text("Duplicate"), systemImage: "plus.square.on.square")
        }
        Button(role: .destructive) { library.delete([drawing.id]) } label: {
            Label(L.text("Delete"), systemImage: "trash")
        }
    }

    private func albumMenu(_ ids: Set<String>, current: String?) -> some View {
        Menu {
            ForEach(library.albums) { album in
                Button { finish { library.move(ids, to: album.id) } } label: {
                    if album.id == current {
                        Label("\(album.symbol) \(album.name)", systemImage: "checkmark")
                    } else {
                        Text("\(album.symbol) \(album.name)")
                    }
                }
            }
            Button(L.text("No album")) { finish { library.move(ids, to: nil) } }
        } label: {
            Label(L.text("Album"), systemImage: "folder")
        }
        .disabled(library.albums.isEmpty)
    }

    // MARK: Several at once

    private var selectionBar: some View {
        HStack(spacing: 20) {
            Text("\(selected.count) \(L.text("selected"))")
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .accessibilityIdentifier("selected-count")
            Spacer()
            Group {
                Button { finish { library.setFavorite(true, selected) } } label: {
                    Label(L.text("Favorites"), systemImage: "heart")
                }
                .accessibilityIdentifier("selected-favorite")
                albumMenu(selected, current: nil).accessibilityIdentifier("selected-album")
                Button { finish { library.delete(selected) } } label: {
                    Label(L.text("Delete"), systemImage: "trash").foregroundStyle(.red)
                }
                .accessibilityIdentifier("selected-delete")
            }
            .disabled(selected.isEmpty)
            .font(.system(size: 17, weight: .bold, design: .rounded))
            .frame(minHeight: 48)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 10)
        .background(.white)
    }

    private func finish(_ change: () -> Void) {
        change()
        selecting = false
        selected = []
    }
}

/// Name, picture and color of an album.
private struct AlbumEditor: View {
    static let symbols = ["🦄", "🌸", "🐶", "🐱", "👑", "🏰", "🏠", "👨‍👩‍👧", "🌈", "⭐️", "🦋", "🐟",
                          "🚀", "🚗", "⚽️", "🎂", "🎄", "🎃", "🌳", "☀️", "❤️", "🎨", "🦖", "🧚"]
    @State var album: DrawingLibrary.Album
    let isNew: Bool
    let save: (DrawingLibrary.Album) -> Void
    let delete: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingDelete = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text(L.text(isNew ? "New album" : "Change album"))
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                TextField(L.text("Album name"), text: $album.name)
                    .font(.system(size: 21, weight: .medium, design: .rounded))
                    .padding(14)
                    .background(.white, in: RoundedRectangle(cornerRadius: 15))
                    .accessibilityIdentifier("album-name")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 58), spacing: 8)], spacing: 8) {
                    ForEach(Self.symbols, id: \.self) { symbol in
                        Button { album.symbol = symbol } label: {
                            Text(symbol)
                                .font(.system(size: 32))
                                .frame(width: 58, height: 58)
                                .background(.white, in: RoundedRectangle(cornerRadius: 15))
                                .overlay {
                                    if album.symbol == symbol {
                                        RoundedRectangle(cornerRadius: 15)
                                            .strokeBorder(DrawingsView.albumColor(album.color), lineWidth: 4)
                                    }
                                }
                        }
                        .accessibilityAddTraits(album.symbol == symbol ? .isSelected : [])
                    }
                }
                HStack(spacing: 14) {
                    ForEach(DrawingsView.albumColors.indices, id: \.self) { index in
                        Button { album.color = index } label: {
                            Circle()
                                .fill(DrawingsView.albumColor(index))
                                .frame(width: 46, height: 46)
                                .overlay {
                                    if album.color == index {
                                        Image(systemName: "checkmark").font(.system(size: 20, weight: .bold)).foregroundStyle(.white)
                                    }
                                }
                        }
                        .accessibilityLabel("\(L.text("Color")) \(index + 1)")
                        .accessibilityAddTraits(album.color == index ? .isSelected : [])
                    }
                }
                HStack(spacing: 12) {
                    Button(L.text("Cancel")) { dismiss() }.buttonStyle(.bordered)
                    Button(L.text("Save")) {
                        album.name = album.name.trimmingCharacters(in: .whitespacesAndNewlines)
                        save(album)
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(album.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier("save-album")
                    Spacer()
                    if !isNew {
                        Button(L.text("Delete album"), role: .destructive) { confirmingDelete = true }
                            .accessibilityIdentifier("delete-album")
                    }
                }
                .controlSize(.large)
                .font(.system(size: 17, weight: .bold, design: .rounded))
            }
            .padding(28)
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.cream)
        .alert(L.text("Delete this album?"), isPresented: $confirmingDelete) {
            Button(L.text("Delete album"), role: .destructive) {
                dismiss()
                delete()
            }
            Button(L.text("Cancel"), role: .cancel) {}
        } message: {
            Text(L.text("The drawings in it stay in My drawings."))
        }
    }
}

/// Lays its views out in rows, starting a new row when one is full.
private struct FlowLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let frames = frames(for: subviews, width: width)
        return CGSize(width: proposal.width ?? frames.map(\.maxX).max() ?? 0, height: frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, frame) in zip(subviews, frames(for: subviews, width: bounds.width)) {
            view.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                       proposal: ProposedViewSize(frame.size))
        }
    }

    private func frames(for subviews: Subviews, width: CGFloat) -> [CGRect] {
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        return subviews.map { view in
            var size = view.sizeThatFits(.unspecified)
            size.width = min(size.width, width)
            if x > 0 && x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            defer { x += size.width + spacing; rowHeight = max(rowHeight, size.height) }
            return CGRect(origin: CGPoint(x: x, y: y), size: size)
        }
    }
}
