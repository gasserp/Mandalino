import UIKit
import Combine

struct PaintColor: Identifiable {
    let id: Int
    let name: String
    let red: UInt8
    let green: UInt8
    let blue: UInt8

    var uiColor: UIColor {
        UIColor(red: CGFloat(red) / 255, green: CGFloat(green) / 255,
                blue: CGFloat(blue) / 255, alpha: 1)
    }

    private static let paletteValues: [(UInt8, UInt8, UInt8, String)] = [
        (255, 89, 105, "Watermelon"), (239, 59, 68, "Red"),
        (255, 139, 66, "Orange"), (255, 189, 69, "Mango"),
        (255, 222, 85, "Sunshine"), (190, 222, 80, "Lime"),
        (91, 192, 116, "Grass"), (26, 151, 121, "Emerald"),
        (61, 203, 191, "Mint"), (53, 179, 217, "Sky"),
        (68, 124, 221, "Ocean"), (67, 76, 161, "Midnight"),
        (137, 101, 212, "Violet"), (192, 137, 231, "Lavender"),
        (238, 109, 178, "Pink"), (255, 176, 204, "Rose"),
        (173, 113, 76, "Cocoa"), (221, 179, 135, "Sand"),
        (117, 130, 145, "Slate"), (255, 255, 255, "Snow"),
        (24, 24, 32, "Black"), (122, 29, 53, "Burgundy"),
        (255, 112, 115, "Coral"), (255, 206, 179, "Peach"),
        (255, 239, 166, "Butter"), (181, 137, 37, "Gold"),
        (125, 143, 45, "Olive"), (30, 91, 65, "Forest"),
        (178, 235, 195, "Seafoam"), (0, 115, 133, "Teal"),
        (28, 220, 227, "Turquoise"), (169, 221, 255, "Ice"),
        (30, 51, 107, "Navy"), (95, 57, 155, "Plum"),
        (210, 52, 157, "Magenta"), (249, 200, 235, "Blush"),
        (96, 57, 38, "Chocolate"), (191, 156, 118, "Caramel"),
        (192, 200, 210, "Silver"), (255, 248, 229, "Ivory"),
        (218, 170, 40, "Shiny gold"), (196, 201, 212, "Shiny silver")
    ]
    static let palette: [PaintColor] = paletteValues.enumerated().map {
        PaintColor(id: $0.offset, name: $0.element.3, red: $0.element.0,
                   green: $0.element.1, blue: $0.element.2)
    }

    /// Shiny gold and shiny silver paint with a metal sheen instead of a flat color.
    var isMetallic: Bool { id == 40 || id == 41 }

    static func mix(_ a: PaintColor, _ b: PaintColor) -> PaintColor {
        mix([(a, 1), (b, 1)])
    }

    static func mix(_ ingredients: [(color: PaintColor, amount: Double)]) -> PaintColor {
        precondition(!ingredients.isEmpty && ingredients.allSatisfy { $0.amount.isFinite && $0.amount > 0 },
                     "A mixture needs colors with positive amounts")
        let total = ingredients.reduce(0) { $0 + $1.amount }
        precondition(total.isFinite, "Mixture amounts must have a finite total")
        if ingredients.allSatisfy({
            $0.color.red == ingredients[0].color.red &&
            $0.color.green == ingredients[0].color.green &&
            $0.color.blue == ingredients[0].color.blue
        }) {
            let first = ingredients[0].color
            return PaintColor(id: 100, name: "Mixed color", red: first.red, green: first.green, blue: first.blue)
        }
        let rgbWheel: [CGFloat] = [0, 60, 120, 240, 360]
        let paintWheel: [CGFloat] = [0, 120, 180, 240, 360]
        func interpolate(_ value: CGFloat, from: [CGFloat], to: [CGFloat]) -> CGFloat {
            for i in 0..<(from.count - 1) where value <= from[i + 1] {
                return to[i] + (value - from[i]) / (from[i + 1] - from[i]) * (to[i + 1] - to[i])
            }
            return to.last!
        }
        var x: CGFloat = 0, y: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0
        var hasNeutral = false
        for ingredient in ingredients {
            let weight = CGFloat(ingredient.amount / total)
            var hue: CGFloat = 0, sat: CGFloat = 0, value: CGFloat = 0
            ingredient.color.uiColor.getHue(&hue, saturation: &sat, brightness: &value, alpha: nil)
            let angle = interpolate(hue * 360, from: rgbWheel, to: paintWheel) * .pi / 180
            x += cos(angle) * weight
            y += sin(angle) * weight
            saturation += sat * weight
            brightness += value * weight
            red += CGFloat(ingredient.color.red) / 255 * weight
            green += CGFloat(ingredient.color.green) / 255 * weight
            blue += CGFloat(ingredient.color.blue) / 255 * weight
            hasNeutral = hasNeutral || sat < 0.05
        }
        let color: UIColor
        if hasNeutral {
            color = UIColor(red: red, green: green, blue: blue, alpha: 1)
        } else {
            // A red-yellow-blue wheel makes familiar paint mixtures: yellow + blue becomes green.
            let strength = hypot(x, y)
            if strength < 0.12 {
                color = UIColor(red: 0.55, green: 0.40, blue: 0.25, alpha: 1)
            } else {
                var angle = atan2(y, x) * 180 / .pi
                if angle < 0 { angle += 360 }
                let hue = interpolate(angle, from: paintWheel, to: rgbWheel) / 360
                color = UIColor(hue: hue, saturation: saturation * (0.65 + 0.35 * strength),
                                brightness: brightness, alpha: 1)
            }
        }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: nil)
        return PaintColor(id: 100, name: "Mixed color", red: UInt8((r * 255).rounded()),
                          green: UInt8((g * 255).rounded()), blue: UInt8((b * 255).rounded()))
    }
}

enum GlitterStyle: UInt8, CaseIterable, Identifiable {
    case none = 0, fine, diamond, ruby, emerald, amethyst
    var id: UInt8 { rawValue }
    var title: String {
        switch self {
        case .none: return L.text("No glitter")
        case .fine: return L.text("Fine glitter")
        case .diamond: return L.text("Diamond")
        case .ruby: return L.text("Ruby")
        case .emerald: return L.text("Emerald")
        case .amethyst: return L.text("Amethyst")
        }
    }
}

enum PaintEffect: String, CaseIterable, Identifiable {
    case solid, gradient, stripes, dots, checkerboard, chevron
    var id: String { rawValue }
    var title: String { L.text(rawValue.capitalized) }
}

enum GradientDirection: String, CaseIterable, Identifiable {
    case horizontal, vertical, diagonal
    var id: String { rawValue }
    var title: String { L.text(rawValue.capitalized) }
}

struct PaintOptions {
    var effect: PaintEffect = .solid
    var secondColor = PaintColor.palette[19]
    var direction: GradientDirection = .horizontal

    func sample(color: PaintColor, x: Int, y: Int, size: Int, bounds: CGRect) -> (UInt8, UInt8, UInt8) {
        if effect == .solid { return (color.red, color.green, color.blue) }
        let amount: Double
        let px = x * 1000 / size, py = y * 1000 / size
        switch effect {
        case .solid: amount = 0
        case .gradient:
            let tx = (Double(x) - bounds.minX) / max(bounds.width - 1, 1)
            let ty = (Double(y) - bounds.minY) / max(bounds.height - 1, 1)
            switch direction {
            case .horizontal: amount = tx
            case .vertical: amount = ty
            case .diagonal: amount = (tx + ty) / 2
            }
        case .stripes: amount = (px + py) / 18 % 2 == 0 ? 0 : 1
        case .dots:
            let dx = px % 36 - 18, dy = py % 36 - 18
            amount = dx * dx + dy * dy < 64 ? 1 : 0
        case .checkerboard: amount = (px / 24 + py / 24) % 2 == 0 ? 0 : 1
        case .chevron: amount = (py + abs(px % 72 - 36)) / 18 % 2 == 0 ? 0 : 1
        }
        let t = min(max(amount, 0), 1)
        func channel(_ a: UInt8, _ b: UInt8) -> UInt8 {
            UInt8((Double(a) + (Double(b) - Double(a)) * t).rounded())
        }
        return (channel(color.red, secondColor.red), channel(color.green, secondColor.green),
                channel(color.blue, secondColor.blue))
    }
}

enum DrawingTool: String, CaseIterable, Identifiable {
    case fill, brush, pencil, ruler, circle, square, triangle, star, lineStar, eraser
    var id: String { rawValue }
    var title: String {
        switch self {
        case .lineStar: return L.text("Line star")
        default: return L.text(rawValue.capitalized)
        }
    }
    var isPaintTool: Bool { self == .fill || self == .eraser }
    var symbol: String {
        switch self {
        case .fill: return "drop.fill"
        case .brush: return "paintbrush.pointed.fill"
        case .pencil: return "pencil.tip"
        case .circle: return "circle"
        case .square: return "square"
        case .triangle: return "triangle"
        case .ruler: return "ruler"
        case .star: return "star"
        case .lineStar: return ToolIcon.pentagram
        case .eraser: return "eraser.fill"
        }
    }
}

struct CanvasSnapshot: Codable {
    let size: Int
    let lines: Data
    let paint: Data
    let glitter: Data?
    /// Where brush strokes are (not 0), which fills don't cross. Missing in drawings saved before.
    var brush: Data? = nil
    /// Where she colored a space herself (1), not along with the space next to it. Missing in drawings
    /// saved before.
    var own: Data? = nil
}

enum CanvasStorageError: LocalizedError {
    case invalidDrawing
    var errorDescription: String? { L.text("This saved drawing could not be read. The original page is still available.") }
}

struct PageProgress: Equatable {
    let done: Int
    let total: Int
    var finished: Bool { total > 0 && done >= total }
}

/// The spaces of a coloring page that are big enough to color, found once from its outline.
/// Spaces touching the page edge (the background) and specks too small to tap don't count.
final class SpaceMap {
    let labels: [Int32]
    let sizes: [Int]

    init(lines: [UInt8], size: Int) {
        let count = size * size
        var labels = [Int32](repeating: -1, count: count)
        var sizes: [Int] = []
        var seen = [Bool](repeating: false, count: count)
        var queue = [Int32](repeating: 0, count: count)
        let minimum = max(1, count / 5000)
        lines.withUnsafeBufferPointer { line in
            seen.withUnsafeMutableBufferPointer { seen in
                queue.withUnsafeMutableBufferPointer { q in
                    labels.withUnsafeMutableBufferPointer { label in
                        for seed in 0..<count where !seen[seed] && line[seed] >= 200 {
                            q[0] = Int32(seed); seen[seed] = true
                            var found = 1, cursor = 0, touchesEdge = false
                            while cursor < found {
                                let index = Int(q[cursor]); cursor += 1
                                let x = index % size, y = index / size
                                if x == 0 || y == 0 || x == size - 1 || y == size - 1 { touchesEdge = true }
                                for (valid, next) in [(x > 0, index - 1), (x + 1 < size, index + 1),
                                                      (y > 0, index - size), (y + 1 < size, index + size)]
                                    where valid && !seen[next] && line[next] >= 200 {
                                    seen[next] = true; q[found] = Int32(next); found += 1
                                }
                            }
                            guard !touchesEdge && found >= minimum else { continue }
                            let number = Int32(sizes.count)
                            for i in 0..<found { label[Int(q[i])] = number }
                            sizes.append(found)
                        }
                    }
                }
            }
        }
        self.labels = labels
        self.sizes = sizes
    }

    /// A space counts as colored once a tenth of it is not white, so dotted patterns on white and
    /// a brush stroke through it count too, while white paint (like erasing) does not.
    func progress(paint: [UInt8]) -> PageProgress {
        var colored = [Int](repeating: 0, count: sizes.count)
        paint.withUnsafeBufferPointer { p in
            labels.withUnsafeBufferPointer { l in
                for i in 0..<l.count where l[i] >= 0 {
                    let o = i * 4
                    if p[o] != 255 || p[o + 1] != 255 || p[o + 2] != 255 { colored[Int(l[i])] += 1 }
                }
            }
        }
        return PageProgress(done: zip(colored, sizes).filter { $0 * 10 >= $1 }.count, total: sizes.count)
    }
}

final class CanvasEngine: ObservableObject {
    static let resolution = 1000
    let size: Int
    let documentID: String
    let template: MandalaTemplate?
    // Not @Published: strokes replace it every frame, and re-rendering the whole editor each time
    // made the brush lag. The canvas view receives it through onRender instead.
    private(set) var image: UIImage = UIImage()
    var onRender: (() -> Void)?
    @Published private(set) var undoCount = 0
    @Published private(set) var redoCount = 0
    @Published var errorMessage: String?
    @Published var hint = "Choose a color, then tap a white space."
    /// How many of the page's spaces are colored; nil until counted, and always nil for own drawings.
    @Published private(set) var progress: PageProgress?
    private var spaceMap: SpaceMap?
    private static let progressQueue = DispatchQueue(label: "Mandolino.progress", qos: .userInitiated)
    private(set) var lines: [UInt8]
    private(set) var paint: [UInt8]
    private(set) var glitterMask: [UInt8]
    /// Pixels painted with the brush. A fill stops at them like at a black outline, so a shape drawn
    /// with the brush can be filled inside. Strokes made one after another in the same paint share a
    /// number from 1 to 255, which tells them apart from the strokes they cross.
    private(set) var brushMask: [UInt8]
    /// Pixels she colored herself, by tapping their own space or with the brush. A sliver colored this
    /// way keeps its color when the space next to it is filled.
    private var ownMask: [UInt8]
    private(set) var sparklePoints: [CGPoint] = []
    private var originalLines: [UInt8]
    private var outlineImage: CGImage?
    private var undoStack: [CanvasSnapshot] = []
    private var redoStack: [CanvasSnapshot] = []
    private var strokeBase: CanvasSnapshot?
    /// The paint of the last brush stroke and its number in `brushMask`.
    private var brushPaint: (key: String, number: UInt8)?
    /// Whether the stroke being drawn left paint.
    private var brushed = false
    /// The points of the pencil or ruler line being drawn, so its ends can be joined when it is finished.
    private var pencilStroke: (points: [CGPoint], width: CGFloat, symmetry: Int)?
    private var saveTask: Task<Void, Never>?
    // Shared by all pages so the old-format conversion and a page's own saves never interleave.
    private static let saveQueue = DispatchQueue(label: "Mandolino.drawing-save", qos: .utility)
    private var revision = 0
    private var dirty = false

    /// Own drawings have no template; each one is told apart by its `documentID` (see `ownDrawingIDs`).
    init(template: MandalaTemplate?, documentID: String? = nil, size: Int = CanvasEngine.resolution,
         restore: Bool = true) {
        self.template = template
        self.documentID = documentID ?? template?.id ?? Self.firstOwnDrawingID
        self.size = size
        lines = [UInt8](repeating: 255, count: size * size)
        originalLines = lines
        paint = [UInt8](repeating: 255, count: size * size * 4)
        glitterMask = [UInt8](repeating: 0, count: size * size)
        brushMask = [UInt8](repeating: 0, count: size * size)
        ownMask = brushMask
        renderOriginal()
        if restore {
            do {
                let url = try Self.fileURL(self.documentID, "mandolino")
                let legacyURL = try Self.fileURL(self.documentID, "json")
                let saved: CanvasSnapshot?
                if FileManager.default.fileExists(atPath: url.path) {
                    saved = try Self.decode(Data(contentsOf: url))
                } else if FileManager.default.fileExists(atPath: legacyURL.path) {
                    saved = try JSONDecoder().decode(CanvasSnapshot.self, from: Data(contentsOf: legacyURL))
                } else {
                    saved = nil
                }
                if let saved {
                    guard saved.size == size, saved.lines.count == size * size,
                          saved.paint.count == size * size * 4,
                          saved.glitter == nil || saved.glitter?.count == size * size,
                          saved.brush == nil || saved.brush?.count == size * size,
                          saved.own == nil || saved.own?.count == size * size else {
                        throw CanvasStorageError.invalidDrawing
                    }
                    apply(saved)
                    addMissingOutlines()
                    splitStrokesByColor()
                }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
        refresh()
    }

    private var snapshot: CanvasSnapshot {
        CanvasSnapshot(size: size, lines: Data(lines), paint: Data(paint), glitter: Data(glitterMask),
                       brush: Data(brushMask), own: Data(ownMask))
    }

    private func apply(_ state: CanvasSnapshot) {
        lines = Array(state.lines)
        outlineImage = nil
        paint = Array(state.paint)
        glitterMask = state.glitter.map(Array.init) ?? [UInt8](repeating: 0, count: size * size)
        brushMask = state.brush.map(Array.init) ?? [UInt8](repeating: 0, count: size * size)
        // Slivers were only ever colored by tapping them when drawings didn't keep track of it yet.
        ownMask = state.own.map(Array.init) ?? (0..<size * size).map { i in
            paint[i * 4] == 255 && paint[i * 4 + 1] == 255 && paint[i * 4 + 2] == 255 ? 0 : 1
        }
    }

    /// A page saved before a small gap in its outline was closed gets the missing piece of line, or
    /// fills would still run through the gap. Pages whose whole design has changed since stay as saved.
    private func addMissingOutlines() {
        let missing = lines.indices.filter { originalLines[$0] < 200 && lines[$0] >= 200 }
        guard !missing.isEmpty, missing.count <= size * size / 1000 else { return }
        for index in lines.indices { lines[index] = min(lines[index], originalLines[index]) }
        outlineImage = nil
    }

    /// White paint on white paper is invisible, so it is no wall for a fill and clears one instead.
    private static func paintsWhite(_ color: PaintColor, _ options: PaintOptions) -> Bool {
        func white(_ c: PaintColor) -> Bool { c.red == 255 && c.green == 255 && c.blue == 255 }
        return white(color) && (options.effect == .solid || white(options.secondColor))
    }

    private func withLineContext(_ draw: (CGContext) -> Void) {
        outlineImage = nil
        lines.withUnsafeMutableBytes { bytes in
            guard let context = CGContext(data: bytes.baseAddress, width: size, height: size,
                                          bitsPerComponent: 8, bytesPerRow: size,
                                          space: CGColorSpaceCreateDeviceGray(),
                                          bitmapInfo: CGImageAlphaInfo.none.rawValue) else {
                preconditionFailure("Cannot allocate drawing context")
            }
            context.translateBy(x: 0, y: CGFloat(size))
            context.scaleBy(x: 1, y: -1)
            draw(context)
        }
    }

    private func renderOriginal() {
        lines = [UInt8](repeating: 255, count: size * size)
        if let template {
            withLineContext { template.draw(in: $0, size: size) }
        }
        originalLines = lines
        outlineImage = nil
    }

    private func checkpoint(_ state: CanvasSnapshot? = nil) {
        undoStack.append(state ?? snapshot)
        if undoStack.count > 12 { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    @discardableResult
    func fill(at point: CGPoint, color: PaintColor, glitter: Bool) -> Bool {
        fill(at: point, color: color, glitterStyle: glitter ? .fine : .none)
    }

    /// The kaleidoscope copies for mirror drawing: each of `symmetry` turns around the page's center,
    /// plus its mirror image. Off (0 or 1) is just the identity. `side` is the page width in the
    /// coordinates being transformed (1 for normalized points).
    static func symmetryTransforms(_ symmetry: Int, side: CGFloat) -> [CGAffineTransform] {
        guard symmetry > 1 else { return [.identity] }
        let center = side / 2
        return (0..<symmetry).flatMap { turn -> [CGAffineTransform] in
            let rotated = CGAffineTransform(translationX: center, y: center)
                .rotated(by: CGFloat(turn) * 2 * .pi / CGFloat(symmetry))
            return [rotated.translatedBy(x: -center, y: -center),
                    rotated.scaledBy(x: -1, y: 1).translatedBy(x: -center, y: -center)]
        }
    }

    @discardableResult
    func fill(at point: CGPoint, color: PaintColor, glitterStyle: GlitterStyle,
              options: PaintOptions = PaintOptions(), symmetry: Int = 0) -> Bool {
        guard point.x >= 0, point.y >= 0, point.x < 1, point.y < 1 else { return false }
        let x = Int(point.x * CGFloat(size)), y = Int(point.y * CGFloat(size))
        guard lines[y * size + x] >= 200 else {
            hint = "Tap inside a space, not on its black outline."
            return false
        }
        checkpoint()
        let size = self.size
        // With mirror drawing, the matching spaces around the circle are filled too, in the same undo step.
        let seeds = Self.symmetryTransforms(symmetry, side: 1).compactMap { transform -> Int? in
            let p = point.applying(transform)
            guard p.x >= 0, p.y >= 0, p.x < 1, p.y < 1 else { return nil }
            let seed = Int(p.y * CGFloat(size)) * size + Int(p.x * CGFloat(size))
            return lines[seed] >= 200 ? seed : nil
        }
        var queue = [Int32](repeating: 0, count: size * size)
        var visited = [Bool](repeating: false, count: size * size)
        // For the pixels around a space: how far each is from it (0 = not reached), how far from another
        // space next to it (0 = not reached, 1 = that space itself), and for white pixels cut off from
        // it, whether they are a speck (1) or another space (2).
        var distance = [UInt8](repeating: 0, count: size * size)
        var rivalDistance = [UInt8](repeating: 0, count: size * size)
        var speck = [UInt8](repeating: 0, count: size * size)
        let line = lines
        for seed in seeds where !visited[seed] {
            var count = 0
            var edge: [Int32] = []
            var minX = seed % size, maxX = minX, minY = seed / size, maxY = minY
            // Connectivity comes from outlines and brush strokes, not from other paint: filled and glitter
            // regions remain recolorable. A fill started on a brush stroke recolors that stroke, also where
            // others cross it, and leaves those as they are.
            let onBrush = brushMask[seed]
            let brush = brushMask
            lines.withUnsafeBufferPointer { lineBuffer in
                visited.withUnsafeMutableBufferPointer { seen in
                    queue.withUnsafeMutableBufferPointer { q in
                        q[0] = Int32(seed); seen[seed] = true; count = 1
                        var cursor = 0
                        func visit(_ next: Int) {
                            guard !seen[next], onBrush == 0 ? brush[next] == 0 : brush[next] != 0 else { return }
                            if lineBuffer[next] >= 200 {
                                seen[next] = true
                                q[count] = Int32(next); count += 1
                            } else if distance[next] == 0 && brush[next] == onBrush {
                                distance[next] = 1
                                edge.append(Int32(next))
                            }
                        }
                        while cursor < count {
                            let index = Int(q[cursor]); cursor += 1
                            let px = index % size, py = index / size
                            if brush[index] == onBrush {
                                if px < minX { minX = px } else if px > maxX { maxX = px }
                                if py < minY { minY = py } else if py > maxY { maxY = py }
                            }
                            if px > 0 { visit(index - 1) }
                            if px + 1 < size { visit(index + 1) }
                            if py > 0 { visit(index - size) }
                            if py + 1 < size { visit(index + size) }
                        }
                    }
                }
            }
            let space = queue[..<count].filter { brush[Int($0)] == onBrush }
            // The background never takes slivers: they belong to the shape they were cut off from.
            let background = minX == 0 || minY == 0 || maxX == size - 1 || maxY == size - 1
            let roomy = !background && space.contains { Self.fitsFinger(Int($0), line: line, size: size) }
            edge = Self.surroundings(edge, size: size, line: line, original: originalLines, brush: brush,
                                 onBrush: onBrush, own: ownMask, sliverLimit: roomy ? Self.sliverLimit(size: size) : 0, inSpace: visited,
                                 distance: &distance, rivalDistance: &rivalDistance, speck: &speck)
            let bounds = CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
            let style = glitterStyle.rawValue
            paint.withUnsafeMutableBufferPointer { paintBuffer in
                glitterMask.withUnsafeMutableBufferPointer { mask in
                    func paintPixel(_ index: Int) {
                        let px = index % size, py = index / size
                        let base = Self.shine(options.sample(color: color, x: px, y: py, size: size, bounds: bounds),
                                              metallic: color.isMetallic, x: px, y: py)
                        let rgb = Self.texture(base, style: glitterStyle, x: px, y: py)
                        mask[index] = style
                        let offset = index * 4
                        paintBuffer[offset] = rgb.0; paintBuffer[offset + 1] = rgb.1
                        paintBuffer[offset + 2] = rgb.2; paintBuffer[offset + 3] = 255
                    }
                    for index in space { paintPixel(Int(index)) }
                    for index in edge { paintPixel(Int(index)) }
                }
            }
            let own: UInt8 = Self.paintsWhite(color, options) ? 0 : 1
            for index in space { ownMask[Int(index)] = own }
            for index in edge { ownMask[Int(index)] = 0 }
            if onBrush != 0 { cleanEdge(of: space, onBrush: onBrush) }
            if onBrush != 0 && Self.paintsWhite(color, options) {
                for index in space { brushMask[Int(index)] = 0 }
                for index in edge { brushMask[Int(index)] = 0 }
            }
        }
        hint = glitterStyle != .none ? "A little sparkle! Tap another space to keep coloring." : "Lovely! Keep adding your colors."
        changed()
        return true
    }

    /// The soft edge of a brush stroke lies on the pixels next to it, mixed with what is there. When the
    /// stroke gets another color, those pixels take the color behind them, so no rim of the old one stays.
    private func cleanEdge(of stroke: [Int32], onBrush: UInt8) {
        func neighbors(_ index: Int) -> [Int] {
            let x = index % size, y = index / size
            return [x > 0 ? index - 1 : -1, x + 1 < size ? index + 1 : -1,
                    y > 0 ? index - size : -1, y + 1 < size ? index + size : -1].filter { $0 >= 0 }
        }
        // The pixels around the stroke, each with a pixel of the stroke next to it.
        var rims: [Int: Int] = [:]
        for index in stroke {
            let i = Int(index)
            // Most pixels lie inside the stroke.
            if i >= size && i < brushMask.count - size && brushMask[i - 1] == onBrush && brushMask[i + 1] == onBrush
                && brushMask[i - size] == onBrush && brushMask[i + size] == onBrush { continue }
            for rim in neighbors(i) where brushMask[rim] != onBrush && lines[rim] >= 200 { rims[rim] = i }
        }
        // Pixels with clean paint behind them first, then the ones next to those.
        for _ in 0..<3 {
            let cleaned = rims.compactMap { rim, _ in
                neighbors(rim).first { brushMask[$0] == brushMask[rim] && lines[$0] >= 200 && rims[$0] == nil }
                    .map { (rim, $0) }
            }
            for (rim, behind) in cleaned {
                copyPaint(from: behind, to: rim)
                rims[rim] = nil
            }
        }
        // What is left is walled in by strokes, so it goes with this one.
        for (rim, index) in rims {
            copyPaint(from: index, to: rim)
            brushMask[rim] = onBrush
        }
    }

    private func copyPaint(from source: Int, to index: Int) {
        for channel in 0..<3 { paint[index * 4 + channel] = paint[source * 4 + channel] }
        glitterMask[index] = glitterMask[source]
        ownMask[index] = ownMask[source]
    }

    /// Where two brush strokes just touch, specks and hairlines between them stay unpainted, too small to
    /// ever tap. They become part of the stroke next to them.
    private func closeSpecksBetweenStrokes() {
        let limit = Self.speckLimit(size: size)
        // Which area each pixel was reached from (its first pixel, plus 1).
        var reached = [Int32](repeating: 0, count: size * size)
        var area: [Int] = []
        for start in 0..<size * size where reached[start] == 0 && brushMask[start] == 0 && lines[start] >= 200 {
            area.removeAll(keepingCapacity: true)
            area.append(start)
            let number = Int32(start + 1)
            var cursor = 0, open = false, next: Int?
            reached[start] = number
            while cursor < area.count && area.count < limit && !open {
                let index = area[cursor]; cursor += 1
                let x = index % size, y = index / size
                for (inside, neighbor) in [(x > 0, index - 1), (x + 1 < size, index + 1),
                                           (y > 0, index - size), (y + 1 < size, index + size)] where inside {
                    if brushMask[neighbor] != 0 {
                        next = next ?? neighbor
                    } else if lines[neighbor] >= 200 && reached[neighbor] == 0 {
                        reached[neighbor] = number
                        area.append(neighbor)
                    } else if reached[neighbor] != number {
                        // A line, or the rest of a bigger space: not only strokes around it.
                        open = true
                    }
                }
            }
            guard !open, area.count < limit, let next else { continue }
            for index in area {
                copyPaint(from: next, to: index)
                brushMask[index] = brushMask[next]
            }
        }
    }

    /// Drawings saved before strokes were told apart have 1 for all of them. Gives the strokes in each
    /// color, and each kind of glitter, a number of their own. What she sees does not change.
    private func splitStrokesByColor() {
        guard brushMask.contains(1), !brushMask.contains(where: { $0 > 1 }) else { return }
        func color(_ index: Int) -> Int {
            Int(paint[index * 4]) << 16 | Int(paint[index * 4 + 1]) << 8 | Int(paint[index * 4 + 2])
        }
        let strokes = brushMask.indices.filter { brushMask[$0] != 0 }
        var counts: [Int: Int] = [:]
        for index in strokes where glitterMask[index] == 0 { counts[color(index), default: 0] += 1 }
        // Colors only found along the edges, where two strokes mix, are too rare to be a stroke.
        let colors = counts.filter { $0.value >= size * size / 10_000 }.sorted { $0.value > $1.value }.prefix(200)
        let numbers = Dictionary(uniqueKeysWithValues: colors.enumerated().map { ($1.key, UInt8($0 + 2)) })
        var mixed: [Int] = []
        for index in strokes {
            if glitterMask[index] != 0 {
                brushMask[index] = 240 + glitterMask[index]
            } else if let number = numbers[color(index)] {
                brushMask[index] = number
            } else {
                mixed.append(index)
            }
        }
        // An edge goes with the stroke next to it.
        for _ in 0..<3 {
            mixed = mixed.filter { index in
                let x = index % size, y = index / size
                for (inside, next) in [(x > 0, index - 1), (x + 1 < size, index + 1),
                                       (y > 0, index - size), (y + 1 < size, index + size)]
                    where inside && brushMask[next] > 1 {
                    brushMask[index] = brushMask[next]
                    return false
                }
                return true
            }
        }
    }

    /// The number for a stroke in this paint: the last stroke's if the paint is the same, else one that
    /// no stroke on the page has.
    private func brushNumber(_ color: PaintColor, _ glitter: GlitterStyle, _ options: PaintOptions) -> UInt8 {
        let second = options.secondColor
        let key = "\(color.red),\(color.green),\(color.blue)|\(color.isMetallic)|\(glitter.rawValue)|\(options.effect.rawValue)"
            + (options.effect == .solid ? "" : "|\(second.red),\(second.green),\(second.blue)|\(options.direction.rawValue)")
        if let brushPaint, brushPaint.key == key { return brushPaint.number }
        var used = [Bool](repeating: false, count: 256)
        for number in brushMask { used[Int(number)] = true }
        // With all numbers taken, sharing one only matters for strokes that touch.
        let number = (1...255).first { !used[$0] }.map { UInt8($0) } ?? (brushPaint.map { $0.number % 255 + 1 } ?? 1)
        brushPaint = (key, number)
        return number
    }

    /// How far, in pixels, a fill goes on past its space into the lines and specks around it.
    static let edgeReach = 32

    /// White areas smaller than this (40 pixels on a page) are specks, too small to tap, that go with
    /// the space nearest to them.
    static func speckLimit(size: Int) -> Int { max(1, size * size / 25_000) }

    /// White areas up to this size that are nowhere wide enough for a finger are slivers when a line she drew
    /// cut them off, like the piece a line cuts off a circle. They go with the space nearest to them too,
    /// unless she colored them herself. The page's own small shapes, like the petals of a tiny flower, are
    /// meant to be colored, so they are never slivers: color would spill into them from outside. Only a space
    /// that is neither a sliver itself nor the background brings slivers along, and longer thin spaces, like
    /// a narrow ring, stay spaces of their own.
    static func sliverLimit(size: Int) -> Int { max(1, size * size / 1000) }

    /// Whether the white around a pixel is wide enough for a finger: 5 pixels on a page in every direction.
    private static func fitsFinger(_ index: Int, line: [UInt8], size: Int) -> Bool {
        let reach = max(1, size / 200), x = index % size, y = index / size
        guard x >= reach, y >= reach, x + reach < size, y + reach < size else { return false }
        return (1...reach).allSatisfy {
            line[index - $0] >= 200 && line[index + $0] >= 200
                && line[index - $0 * size] >= 200 && line[index + $0 * size] >= 200
        }
    }

    /// The pixels past a filled space that take its color too, so no white is left between the colors:
    /// - A line's soft edge pixels are part of the line, so the fill stops before them; left white, they
    ///   make a light ring between the color and the line.
    /// - Where two lines meet at a narrow angle, the corner between them is all soft edge, and the last
    ///   white pixels before its tip are cut off from the space, so the color stopped short of the corner.
    /// - Specks of white walled in by lines, like the middle of a tiny ring or a chink where lines cross,
    ///   could never be filled, and some have no white pixel to tap at all.
    /// So each pixel around the space (line or speck, a speck as a whole) goes to the space nearest to
    /// it: where two spaces meet, the line between them is split down the middle. A line's far side is
    /// always nearer to the space there, so color never shows across a line. A speck as near to two spaces
    /// goes to the one filled last. Slivers count as specks here.
    /// `ring` is the pixels next to the space, each with a `distance` of 1.
    private static func surroundings(_ ring: [Int32], size: Int, line: [UInt8], original: [UInt8],
                                     brush: [UInt8], onBrush: UInt8, own: [UInt8], sliverLimit: Int, inSpace: [Bool], distance: inout [UInt8], rivalDistance: inout [UInt8],
                                     speck: inout [UInt8]) -> [Int32] {
        let reach = UInt8(edgeReach), limit = speckLimit(size: size)
        var band = ring, rivals: [Int32] = [], touched: [Int32] = []
        var specks: [[Int32]] = [], speckOf: [Int32: Int] = [:]
        func forEachNeighbor(_ index: Int, _ body: (Int) -> Void) {
            let x = index % size, y = index / size
            if x > 0 { body(index - 1) }
            if x + 1 < size { body(index + 1) }
            if y > 0 { body(index - size) }
            if y + 1 < size { body(index + size) }
        }
        // Whether a line she drew, not only the page's own outline, runs along an area.
        func cutByHerLine(_ area: [Int32]) -> Bool {
            area.contains { index in
                var found = false
                forEachNeighbor(Int(index)) { if line[$0] < 200 && original[$0] >= 200 { found = true } }
                return found
            }
        }
        // Tells a speck or sliver (1) from another space (2), looking no further than the limit.
        func classify(_ start: Int) {
            var area = [Int32(start)]
            speck[start] = 3
            // Reaching a part already known to be another space means this is the rest of that space.
            var cursor = 0, partOfSpace = false
            while cursor < area.count && area.count < max(limit, sliverLimit) && !partOfSpace {
                forEachNeighbor(Int(area[cursor])) { next in
                    if speck[next] == 2 {
                        partOfSpace = true
                    } else if speck[next] == 0 && !inSpace[next] && line[next] >= 200 && brush[next] == onBrush {
                        speck[next] = 3
                        area.append(Int32(next))
                    }
                }
                cursor += 1
            }
            touched += area
            let small = !partOfSpace && (area.count < limit || area.count < sliverLimit
                && !area.contains { own[Int($0)] != 0 || fitsFinger(Int($0), line: line, size: size) }
                && cutByHerLine(area))
            if small {
                for index in area { speck[Int(index)] = 1; speckOf[index] = specks.count }
                specks.append(area)
            } else {
                for index in area { speck[Int(index)] = 2 }
            }
        }
        // Outward from the space, twice the reach, so a nearer space next to it is always found.
        var cursor = 0
        while cursor < band.count {
            let index = Int(band[cursor]); cursor += 1
            let d = distance[index]
            guard d < reach * 2 else { continue }
            forEachNeighbor(index) { next in
                guard distance[next] == 0, !inSpace[next], brush[next] == onBrush else { return }
                if line[next] < 200 {
                    distance[next] = d + 1
                    band.append(Int32(next))
                    return
                }
                if speck[next] == 0 { classify(next) }
                if speck[next] == 2 {
                    if rivalDistance[next] == 0 {
                        rivalDistance[next] = 1
                        rivals.append(Int32(next))
                    }
                } else {
                    // A speck is reached all at once.
                    for pixel in specks[speckOf[Int32(next)]!] {
                        distance[Int(pixel)] = d + 1
                        band.append(pixel)
                    }
                }
            }
        }
        // And outward from the other spaces it met, through the same pixels.
        cursor = 0
        while cursor < rivals.count {
            let index = Int(rivals[cursor]); cursor += 1
            let d = rivalDistance[index]
            guard d <= reach else { continue }
            forEachNeighbor(index) { next in
                guard distance[next] != 0, rivalDistance[next] == 0 else { return }
                if speck[next] == 1 {
                    for pixel in specks[speckOf[Int32(next)]!] {
                        rivalDistance[Int(pixel)] = d + 1
                        rivals.append(pixel)
                    }
                } else {
                    rivalDistance[next] = d + 1
                    rivals.append(Int32(next))
                }
            }
        }
        // A line's dark core looks black in any color, so it is not painted.
        var claimed: [Int32] = []
        for index in band where line[Int(index)] > 40 {
            let d = distance[Int(index)], rival = rivalDistance[Int(index)]
            if d <= reach && (rival == 0 || d < rival || d == rival && speck[Int(index)] == 1) { claimed.append(index) }
        }
        for index in band + rivals + touched {
            distance[Int(index)] = 0; rivalDistance[Int(index)] = 0; speck[Int(index)] = 0
        }
        return claimed
    }

    private static let swatchCache = NSCache<NSString, UIImage>()

    /// A small sample of how a paint looks on the page, at the page's own scale, for the glitter and
    /// pattern buttons.
    static func swatch(color: PaintColor, glitter: GlitterStyle, options: PaintOptions) -> UIImage {
        let second = options.secondColor
        let key = "\(color.red),\(color.green),\(color.blue)|\(glitter.rawValue)|\(options.effect.rawValue)|\(second.red),\(second.green),\(second.blue)|\(options.direction.rawValue)" as NSString
        if let cached = swatchCache.object(forKey: key) { return cached }
        let side = 72
        var pixels = [UInt8](repeating: 255, count: side * side * 4)
        let bounds = CGRect(x: 0, y: 0, width: side, height: side)
        for y in 0..<side {
            for x in 0..<side {
                let base = shine(options.sample(color: color, x: x, y: y, size: resolution, bounds: bounds),
                                 metallic: color.isMetallic, x: x, y: y)
                let rgb = texture(base, style: glitter, x: x, y: y)
                let offset = (y * side + x) * 4
                pixels[offset] = rgb.0; pixels[offset + 1] = rgb.1; pixels[offset + 2] = rgb.2
            }
        }
        let image = pixels.withUnsafeMutableBytes { bytes -> UIImage in
            guard let context = CGContext(data: bytes.baseAddress, width: side, height: side,
                                          bitsPerComponent: 8, bytesPerRow: side * 4,
                                          space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
                  let cgImage = context.makeImage() else {
                preconditionFailure("Cannot render swatch")
            }
            return UIImage(cgImage: cgImage)
        }
        swatchCache.setObject(image, forKey: key)
        return image
    }

    private static func noise(x: Int, y: Int) -> UInt32 {
        var value = UInt32(truncatingIfNeeded: x) &* 374_761_393
            &+ UInt32(truncatingIfNeeded: y) &* 668_265_263
        value = (value ^ (value >> 13)) &* 1_274_126_177
        return value ^ (value >> 16)
    }

    /// A smooth random value between 0 and 1 that changes gently from pixel to pixel.
    private static func smoothNoise(_ x: Double, _ y: Double) -> Double {
        let x0 = Int(floor(x)), y0 = Int(floor(y))
        let fx = x - floor(x), fy = y - floor(y)
        func corner(_ i: Int, _ j: Int) -> Double { Double(noise(x: i, y: j) & 1023) / 1023 }
        let sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy)
        let top = corner(x0, y0) + (corner(x0 + 1, y0) - corner(x0, y0)) * sx
        let bottom = corner(x0, y0 + 1) + (corner(x0 + 1, y0 + 1) - corner(x0, y0 + 1)) * sx
        return top + (bottom - top) * sy
    }

    /// Metal paint: wavy bands of shadow and bright highlight, like gold or silver foil, with a fine
    /// brushed grain. Other colors pass through unchanged.
    static func shine(_ color: (UInt8, UInt8, UInt8), metallic: Bool, x: Int, y: Int) -> (UInt8, UInt8, UInt8) {
        guard metallic else { return color }
        let warp = smoothNoise(Double(x) / 90, Double(y) / 90) * 2.6
        var t = 0.5 + 0.5 * sin((Double(x) + Double(y) * 0.6) / 20 + warp)
        t = t * t * (3 - 2 * t) + (Double(noise(x: x, y: y) & 31) - 15.5) / 400
        func channel(_ value: UInt8) -> UInt8 {
            let v = Double(value)
            let shaded = t < 0.5 ? v * (0.5 + t) : v + (255 - v) * (t - 0.5) * 1.5
            return UInt8(min(max(shaded, 0), 254))
        }
        return (channel(color.0), channel(color.1), channel(color.2))
    }

    private static func texture(_ color: (UInt8, UInt8, UInt8), style: GlitterStyle,
                                x: Int, y: Int) -> (UInt8, UInt8, UInt8) {
        guard style != .none else { return color }
        var r = Double(color.0), g = Double(color.1), b = Double(color.2)
        let grain: Int
        if style == .fine {
            grain = Int(noise(x: x, y: y) & 255)
        } else {
            // Larger tiled facets distinguish crystals from fine-grained glitter at export resolution.
            let cell = Int(noise(x: x / 12, y: y / 12) & 255)
            grain = (cell + (x % 12 + y % 12 < 12 ? 48 : 160)) % 256
            switch style {
            case .ruby: r = r * 0.8 + 51; g = g * 0.8 + 8; b = b * 0.8 + 19
            case .emerald: r = r * 0.8 + 6; g = g * 0.8 + 44; b = b * 0.8 + 26
            case .amethyst: r = r * 0.8 + 36; g = g * 0.8 + 19; b = b * 0.8 + 51
            default: break
            }
        }
        if grain < 18 { return (255, 255, 255) }
        if grain < 110 {
            let highlight = Double(grain - 18) / 92 * 0.8
            r += (255 - r) * highlight; g += (255 - g) * highlight; b += (255 - b) * highlight
        } else if grain > 130 {
            let shade = 0.48 + Double(grain - 130) / 125 * 0.47
            r *= shade; g *= shade; b *= shade
        }
        return (UInt8(r), UInt8(g), UInt8(b))
    }

    /// The five tips of a star filling `rect` (point up) and the five corners between them.
    static func starPoints(in rect: CGRect) -> (outer: [CGPoint], inner: [CGPoint]) {
        func point(_ i: Int, _ scale: CGFloat) -> CGPoint {
            let angle = -CGFloat.pi / 2 + CGFloat(i) * .pi / 5
            return CGPoint(x: rect.midX + cos(angle) * rect.width / 2 * scale,
                           y: rect.midY + sin(angle) * rect.height / 2 * scale)
        }
        return ((0..<5).map { point($0 * 2, 1) }, (0..<5).map { point($0 * 2 + 1, 0.4) })
    }

    func beginStroke() {
        strokeBase = snapshot
        pencilStroke = nil
        brushed = false
    }

    func draw(from start: CGPoint, to end: CGPoint, tool: DrawingTool, width: CGFloat,
              color: PaintColor = PaintColor.palette[0], glitterStyle: GlitterStyle = .none,
              options: PaintOptions = PaintOptions(), symmetry: Int = 0, render: Bool = true) {
        guard tool != .fill else { return }
        if tool == .brush || tool == .eraser {
            // A round-capped segment stays a round-capped segment when turned or mirrored.
            for transform in Self.symmetryTransforms(symmetry, side: 1) {
                drawBrush(from: start.applying(transform), to: end.applying(transform), width: width,
                          color: color, glitterStyle: glitterStyle, options: options, erasing: tool == .eraser)
            }
            if render { refresh() }
            return
        }
        if tool != .pencil, let strokeBase {
            lines = Array(strokeBase.lines)
            outlineImage = nil
        }
        if tool == .ruler, strokeBase != nil { pencilStroke = ([start, end], width, symmetry) }
        if tool == .pencil, strokeBase != nil {
            var stroke = pencilStroke ?? ([start], width, symmetry)
            stroke.points.append(end)
            pencilStroke = stroke
        }
        withLineContext { context in
            context.setStrokeColor(UIColor.black.cgColor)
            context.setLineWidth(width * CGFloat(size) / 1000)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            let a = CGPoint(x: start.x * CGFloat(size), y: start.y * CGFloat(size))
            let b = CGPoint(x: end.x * CGFloat(size), y: end.y * CGFloat(size))
            let rect = CGRect(x: min(a.x, b.x), y: min(a.y, b.y),
                              width: abs(a.x - b.x), height: abs(a.y - b.y))
            // Shapes are turned with the context, since a turned square is no longer an axis-aligned rect.
            for transform in Self.symmetryTransforms(symmetry, side: CGFloat(size)) {
                context.saveGState()
                context.concatenate(transform)
                switch tool {
                case .pencil:
                    context.move(to: a)
                    context.addLine(to: b)
                    context.strokePath()
                case .circle:
                    context.strokeEllipse(in: rect)
                case .square:
                    context.stroke(rect)
                case .ruler:
                    context.move(to: a)
                    context.addLine(to: b)
                    context.strokePath()
                case .triangle:
                    context.move(to: CGPoint(x: rect.midX, y: rect.minY))
                    context.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
                    context.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
                    context.closePath()
                    context.strokePath()
                case .star:
                    // A five-point star outline: one closed shape to color.
                    let points = Self.starPoints(in: rect)
                    context.addLines(between: (0..<10).map { i in
                        i.isMultiple(of: 2) ? points.outer[i / 2] : points.inner[i / 2]
                    })
                    context.closePath()
                    context.strokePath()
                case .lineStar:
                    // A star drawn only with five straight lines; where they cross, a pentagon and
                    // five points become six spaces to color.
                    let outer = Self.starPoints(in: rect).outer
                    context.addLines(between: [0, 2, 4, 1, 3].map { outer[$0] })
                    context.closePath()
                    context.strokePath()
                case .fill, .eraser, .brush: break
                }
                context.restoreGState()
            }
        }
        if render { refresh() }
    }

    private func drawBrush(from start: CGPoint, to end: CGPoint, width: CGFloat,
                           color: PaintColor, glitterStyle: GlitterStyle, options: PaintOptions,
                           erasing: Bool) {
        let a = CGPoint(x: start.x * CGFloat(size), y: start.y * CGFloat(size))
        let b = CGPoint(x: end.x * CGFloat(size), y: end.y * CGFloat(size))
        let diameter = width * CGFloat(size) / 1000
        let radius = diameter / 2 + 1
        let minX = max(0, Int(floor(min(a.x, b.x) - radius)))
        let maxX = min(size - 1, Int(ceil(max(a.x, b.x) + radius)))
        let minY = max(0, Int(floor(min(a.y, b.y) - radius)))
        let maxY = min(size - 1, Int(ceil(max(a.y, b.y) + radius)))
        guard minX <= maxX, minY <= maxY else { return }
        let maskWidth = maxX - minX + 1, maskHeight = maxY - minY + 1
        var coverage = [UInt8](repeating: 0, count: maskWidth * maskHeight)
        coverage.withUnsafeMutableBytes { bytes in
            guard let context = CGContext(data: bytes.baseAddress, width: maskWidth, height: maskHeight,
                                          bitsPerComponent: 8, bytesPerRow: maskWidth,
                                          space: CGColorSpaceCreateDeviceGray(),
                                          bitmapInfo: CGImageAlphaInfo.none.rawValue) else {
                preconditionFailure("Cannot allocate brush context")
            }
            context.translateBy(x: 0, y: CGFloat(maskHeight))
            context.scaleBy(x: 1, y: -1)
            context.translateBy(x: -CGFloat(minX), y: -CGFloat(minY))
            context.setStrokeColor(UIColor.white.cgColor)
            context.setFillColor(UIColor.white.cgColor)
            context.setLineWidth(diameter)
            context.setLineCap(.round)
            context.move(to: a)
            context.addLine(to: b)
            context.strokePath()
            context.fillEllipse(in: CGRect(x: b.x - diameter / 2, y: b.y - diameter / 2,
                                           width: diameter, height: diameter))
        }
        let bounds = CGRect(x: 0, y: 0, width: size, height: size)
        let number = erasing || Self.paintsWhite(color, options) ? 0 : brushNumber(color, glitterStyle, options)
        if erasing { outlineImage = nil } else if number != 0 { brushed = true }
        for y in minY...maxY {
            for x in minX...maxX {
                let index = y * size + x
                let amount = coverage[(y - minY) * maskWidth + x - minX]
                guard amount > 0 else { continue }
                if erasing {
                    lines[index] = originalLines[index]
                    paint[index * 4] = 255; paint[index * 4 + 1] = 255; paint[index * 4 + 2] = 255
                    glitterMask[index] = 0
                    brushMask[index] = 0
                    ownMask[index] = 0
                    continue
                }
                let base = Self.shine(options.sample(color: color, x: x, y: y, size: size, bounds: bounds),
                                      metallic: color.isMetallic, x: x, y: y)
                let rgb = Self.texture(base, style: glitterStyle, x: x, y: y)
                let alpha = Double(amount) / 255
                func blend(_ value: UInt8, channel: Int) {
                    let offset = index * 4 + channel
                    paint[offset] = UInt8((Double(value) * alpha + Double(paint[offset]) * (1 - alpha)).rounded())
                }
                blend(rgb.0, channel: 0); blend(rgb.1, channel: 1); blend(rgb.2, channel: 2)
                glitterMask[index] = glitterStyle.rawValue
                ownMask[index] = number == 0 ? 0 : 1
                // Only the stroke's solid middle: a fill still reaches into its soft edge.
                if amount >= 128 { brushMask[index] = number }
            }
        }
    }

    func renderStroke() {
        // Sparkles are rebuilt once the stroke ends instead of on every frame.
        refresh(sparkles: false)
    }

    func erase(at point: CGPoint, width: CGFloat, symmetry: Int = 0) {
        guard point.x >= 0, point.y >= 0, point.x < 1, point.y < 1 else { return }
        let index = Int(point.y * CGFloat(size)) * size + Int(point.x * CGFloat(size))
        if lines[index] < 200 {
            beginStroke()
            draw(from: point, to: point, tool: .eraser, width: width, symmetry: symmetry)
            endStroke()
        } else {
            fill(at: point, color: PaintColor.palette[19], glitterStyle: .none, symmetry: symmetry)
        }
    }

    func endStroke() {
        guard let strokeBase else { return }
        if let stroke = pencilStroke {
            pencilStroke = nil
            joinPencilEnds(stroke.points, width: stroke.width, symmetry: stroke.symmetry, before: strokeBase.lines)
        }
        self.strokeBase = nil
        if brushed { closeSpecksBetweenStrokes() }
        guard Data(lines) != strokeBase.lines || Data(paint) != strokeBase.paint ||
              Data(glitterMask) != strokeBase.glitter else { return }
        checkpoint(strokeBase)
        hint = Data(lines) != strokeBase.lines ? "Close your lines, then use Fill to color inside." :
            "Lovely! Keep adding your colors."
        changed()
    }

    /// A hand-drawn shape is rarely closed exactly, and through a gap of a few pixels a fill ran out over
    /// the whole page. So a pencil line that ends close to where it started is closed, and an end that
    /// stops just short of another line, or of its own line further back, is joined to it. The joins
    /// are part of the same stroke, so one Undo removes them with it.
    private func joinPencilEnds(_ points: [CGPoint], width: CGFloat, symmetry: Int, before: Data) {
        var along: [CGFloat] = [0]
        for (a, b) in zip(points, points.dropFirst()) { along.append(along.last! + hypot(b.x - a.x, b.y - a.y)) }
        let length = along.last!
        // A tap or a tiny tick is left as it is.
        guard length > 0.03 else { return }
        let first = points[0], last = points[points.count - 1]
        let gap = hypot(last.x - first.x, last.y - first.y)
        var joins: [(CGPoint, CGPoint)] = []
        // A loop with a small opening, not a letter C or a bow: the gap is short next to the line.
        if gap < 0.05 && gap < length * 0.12 {
            joins.append((last, first))
        } else {
            let reach: CGFloat = 0.02
            let base = Array(before)
            for (end, atStart) in [(last, false), (first, true)] {
                let px = min(Int(end.x * CGFloat(size)), size - 1), py = min(Int(end.y * CGFloat(size)), size - 1)
                // Already touching another line: nothing to join.
                if base[py * size + px] < 200 { continue }
                var best: (point: CGPoint, distance: CGFloat)?
                // Its own line, leaving out the part right next to this end, and with mirror drawing
                // its copies too: half a petal is closed by its mirror image, and an end that stops
                // short of the mirror line leaves twice that gap, so copies are joined from further.
                for (copy, transform) in Self.symmetryTransforms(symmetry, side: 1).enumerated() {
                    let limit = copy == 0 ? reach : reach * 2
                    for i in 0..<(points.count - 1) {
                        let away = atStart ? along[i] : length - along[i + 1]
                        guard copy > 0 || away > reach * 4 else { continue }
                        let a = points[i].applying(transform), b = points[i + 1].applying(transform)
                        let dx = b.x - a.x, dy = b.y - a.y
                        let t = dx == 0 && dy == 0 ? 0 : min(max(((end.x - a.x) * dx + (end.y - a.y) * dy) / (dx * dx + dy * dy), 0), 1)
                        let p = CGPoint(x: a.x + dx * t, y: a.y + dy * t)
                        let d = hypot(p.x - end.x, p.y - end.y)
                        if d < limit && d < (best?.distance ?? .infinity) { best = (p, d) }
                    }
                }
                // Lines that were there before this one.
                let r = Int(reach * CGFloat(size))
                for y in max(0, py - r)...min(size - 1, py + r) {
                    for x in max(0, px - r)...min(size - 1, px + r) where base[y * size + x] < 128 {
                        let p = CGPoint(x: (CGFloat(x) + 0.5) / CGFloat(size), y: (CGFloat(y) + 0.5) / CGFloat(size))
                        let d = hypot(p.x - end.x, p.y - end.y)
                        if d < reach && d < (best?.distance ?? .infinity) { best = (p, d) }
                    }
                }
                if let best { joins.append((end, best.point)) }
            }
        }
        for join in joins {
            draw(from: join.0, to: join.1, tool: .pencil, width: width, symmetry: symmetry, render: false)
        }
        pencilStroke = nil
    }

    /// Takes back a line that turned out to be the first finger of a pinch or a two-finger move.
    func cancelStroke() {
        guard let strokeBase else { return }
        self.strokeBase = nil
        pencilStroke = nil
        apply(strokeBase)
        refresh()
    }

    func undo() {
        guard let state = undoStack.popLast() else { return }
        redoStack.append(snapshot)
        apply(state)
        changed()
    }

    func redo() {
        guard let state = redoStack.popLast() else { return }
        undoStack.append(snapshot)
        apply(state)
        changed()
    }

    func reset() {
        checkpoint()
        paint = [UInt8](repeating: 255, count: size * size * 4)
        glitterMask = [UInt8](repeating: 0, count: size * size)
        brushMask = [UInt8](repeating: 0, count: size * size)
        ownMask = brushMask
        renderOriginal()
        changed()
    }

    /// Counts colored spaces in the background, so the editor never waits for it.
    func updateProgress() {
        guard let pageID = template?.id else { return }
        let paint = self.paint, lines = originalLines, size = self.size, known = spaceMap
        Self.progressQueue.async { [weak self] in
            let map = known ?? SpaceMap(lines: lines, size: size)
            let progress = map.progress(paint: paint)
            DispatchQueue.main.async {
                // Recorded even when she already left the page right after the last fill.
                Self.recordFinished(pageID, progress.finished)
                guard let self else { return }
                self.spaceMap = map
                if self.progress != progress { self.progress = progress }
            }
        }
    }

    static let finishedPagesKey = "finishedPages"

    /// The gallery marks finished pages with a star; erasing a space takes the star away again.
    static func recordFinished(_ pageID: String, _ finished: Bool) {
        let defaults = UserDefaults.standard
        let raw = defaults.string(forKey: finishedPagesKey) ?? ""
        var ids = Set(raw.split(separator: ",").map(String.init))
        if finished { ids.insert(pageID) } else { ids.remove(pageID) }
        let joined = ids.sorted().joined(separator: ",")
        if joined != raw { defaults.set(joined, forKey: finishedPagesKey) }
    }

    /// Pages finished before there were stars never got one, since a page is only counted while it is
    /// open. Checks every saved page once and stars the finished ones. Call it off the main thread.
    static func starFinishedPages() {
        let checkedKey = "finishedPagesChecked"
        guard !UserDefaults.standard.bool(forKey: checkedKey),
              let folder = try? drawingsFolder(),
              let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        else { return }
        var finished: [String] = []
        for file in files where file.pathExtension == "mandolino" {
            let id = file.deletingPathExtension().lastPathComponent
            guard let template = MandalaTemplate.all.first(where: { $0.id == id }) else { continue }
            let engine = CanvasEngine(template: template, documentID: id)
            guard engine.errorMessage == nil else { continue }
            if SpaceMap(lines: engine.originalLines, size: engine.size).progress(paint: engine.paint).finished {
                finished.append(id)
            }
        }
        DispatchQueue.main.async {
            for id in finished { recordFinished(id, true) }
            UserDefaults.standard.set(true, forKey: checkedKey)
        }
    }

    private func changed() {
        refresh()
        updateProgress()
        dirty = true
        revision += 1
        saveTask?.cancel()
        saveTask = Task { @MainActor [weak self] in
            do {
                try await Task.sleep(nanoseconds: 600_000_000)
            } catch { return }
            self?.saveInBackground()
        }
    }

    /// An own drawing with nothing on it. It is removed instead of saved, so a cleared drawing
    /// disappears from the gallery instead of staying there as a white card.
    private var isEmptyOwnDrawing: Bool {
        template == nil && lines == originalLines && !paint.contains { $0 != 255 } && !glitterMask.contains { $0 != 0 }
    }

    /// Copies a saved drawing's files, so the copy can be changed without touching the original.
    static func duplicateFiles(of documentID: String, as newID: String) throws {
        try saveQueue.sync {
            for pathExtension in fileExtensions {
                let source = try fileURL(documentID, pathExtension)
                guard FileManager.default.fileExists(atPath: source.path) else { continue }
                let copy = try fileURL(newID, pathExtension)
                try FileManager.default.copyItem(at: source, to: copy)
                // A copy keeps the original's date; as a new drawing it belongs at the top.
                try FileManager.default.setAttributes([.modificationDate: Date()], ofItemAtPath: copy.path)
            }
        }
    }

    private static let fileExtensions = ["mandolino", "json", "png"]

    /// Removes a drawing for good.
    static func removeFiles(of documentID: String) {
        for pathExtension in fileExtensions {
            if let url = try? fileURL(documentID, pathExtension) { try? FileManager.default.removeItem(at: url) }
        }
    }

    private func saveInBackground() {
        guard dirty else { return }
        let state = snapshot, image = image, documentID = documentID, savingRevision = revision
        let empty = isEmptyOwnDrawing
        Self.saveQueue.async { [weak self] in
            let result = Result {
                if empty { Self.removeFiles(of: documentID) } else { try Self.write(state, image: image, documentID: documentID) }
            }
            Task { @MainActor [weak self] in
                guard let self, self.revision == savingRevision, self.dirty else { return }
                switch result {
                case .success: self.dirty = false
                case .failure(let error):
                    self.errorMessage = "\(L.text("Your drawing could not be saved:")) \(error.localizedDescription)"
                }
            }
        }
    }

    func save() {
        guard dirty else { return }
        do {
            let state = snapshot, image = image, empty = isEmptyOwnDrawing
            try Self.saveQueue.sync {
                if empty { Self.removeFiles(of: documentID) } else { try Self.write(state, image: image, documentID: documentID) }
            }
            dirty = false
        } catch {
            errorMessage = "\(L.text("Your drawing could not be saved:")) \(error.localizedDescription)"
        }
    }

    // A binary plist keeps the pixel buffers as raw bytes (JSON stored them as escaped base64,
    // about 14 MB a page), and LZFSE shrinks the mostly white buffers to a small file.
    private static func write(_ state: CanvasSnapshot, image: UIImage, documentID: String) throws {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        let data = try (encoder.encode(state) as NSData).compressed(using: .lzfse) as Data
        // The gallery shows this thumbnail, or rebuilds the preview from the drawing when it is missing.
        // Removing it first means an app stopped mid-save never leaves an outdated thumbnail behind.
        let thumbnailURL = try fileURL(documentID, "png")
        try? FileManager.default.removeItem(at: thumbnailURL)
        try data.write(to: fileURL(documentID, "mandolino"), options: .atomic)
        try? FileManager.default.removeItem(at: fileURL(documentID, "json"))
        try? thumbnail(of: image).pngData()?.write(to: thumbnailURL, options: .atomic)
    }

    private static func decode(_ data: Data) throws -> CanvasSnapshot {
        try PropertyListDecoder().decode(CanvasSnapshot.self,
                                         from: (data as NSData).decompressed(using: .lzfse) as Data)
    }

    /// Rewrites drawings saved by older versions (about 14 MB of JSON each) in the compact format with a
    /// gallery thumbnail. Call it off the main thread. Each page is loaded and rewritten in one save-queue
    /// block, so a page being colored at the same time is never overwritten with an older version.
    static func convertLegacyDrawings() {
        guard let folder = try? drawingsFolder(),
              let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        else { return }
        for file in files where file.pathExtension == "json" {
            let id = file.deletingPathExtension().lastPathComponent
            let template = MandalaTemplate.all.first { $0.id == id }
            guard template != nil || id.hasPrefix(firstOwnDrawingID) else { continue }
            saveQueue.sync {
                let engine = CanvasEngine(template: template, documentID: id)
                // An unreadable drawing stays as it is, so opening the page still reports the problem.
                guard engine.errorMessage == nil else { return }
                try? write(engine.snapshot, image: engine.image, documentID: id)
            }
        }
    }

    private static func drawingsFolder() throws -> URL {
        let folder = try FileManager.default.url(for: .documentDirectory, in: .userDomainMask,
                                                appropriateFor: nil, create: true)
            .appendingPathComponent("Drawings", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private static func fileURL(_ documentID: String, _ pathExtension: String) throws -> URL {
        try drawingsFolder().appendingPathComponent(documentID).appendingPathExtension(pathExtension)
    }

    static func thumbnailURL(for documentID: String) throws -> URL {
        try fileURL(documentID, "png")
    }

    /// The first own drawing keeps the ID it always had, so drawings saved before there could be
    /// several still open; later ones get this prefix plus a unique suffix.
    static let firstOwnDrawingID = "free-draw"

    static func newOwnDrawingID() -> String {
        "\(firstOwnDrawingID)-\(UUID().uuidString)"
    }

    /// Saved own drawings, most recently changed first. A new drawing she leaves empty is never saved,
    /// so it does not show up here.
    static func ownDrawingIDs() -> [String] { ownDrawings().map(\.id) }

    /// Saved own drawings with the time each was last changed, newest first.
    static func ownDrawings() -> [(id: String, changed: Date)] {
        guard let folder = try? drawingsFolder(),
              let files = try? FileManager.default.contentsOfDirectory(
                  at: folder, includingPropertiesForKeys: [.contentModificationDateKey]) else { return [] }
        var newest: [String: Date] = [:]
        for file in files where ["mandolino", "json"].contains(file.pathExtension) {
            let id = file.deletingPathExtension().lastPathComponent
            guard id.hasPrefix(firstOwnDrawingID) else { continue }
            let date = (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
            newest[id] = max(newest[id] ?? .distantPast, date ?? .distantPast)
        }
        return newest.sorted { $0.value > $1.value }.map { (id: $0.key, changed: $0.value) }
    }

    static func preview(template: MandalaTemplate?, documentID: String? = nil, side: CGFloat = 300) throws -> UIImage {
        let engine = CanvasEngine(template: template, documentID: documentID)
        if let error = engine.errorMessage {
            throw NSError(domain: "CanvasPreview", code: 1, userInfo: [NSLocalizedDescriptionKey: error])
        }
        return thumbnail(of: engine.image, side: side)
    }

    private static func thumbnail(of image: UIImage, side: CGFloat = 300) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            image.draw(in: CGRect(x: 0, y: 0, width: side, height: side))
        }
    }

    private func refresh(sparkles: Bool = true) {
        if sparkles {
            var candidates: [CGPoint] = []
            for y in stride(from: 12, to: size, by: max(8, size / 30)) {
                for x in stride(from: 12, to: size, by: max(8, size / 30)) {
                    let jitter = Int(Self.noise(x: x, y: y) % 13) - 6
                    let px = min(max(x + jitter, 0), size - 1)
                    let py = min(max(y - jitter, 0), size - 1)
                    let index = py * size + px
                    if glitterMask[index] != 0 && lines[index] >= 240 {
                        candidates.append(CGPoint(x: CGFloat(px) / CGFloat(size), y: CGFloat(py) / CGFloat(size)))
                    }
                }
            }
            if candidates.count > 140 {
                let step = Double(candidates.count) / 140
                sparklePoints = (0..<140).map { candidates[Int(Double($0) * step)] }
            } else {
                sparklePoints = candidates
            }
        }
        var composite = paint
        if outlineImage == nil {
            let lineData = Data(lines)
            guard let provider = CGDataProvider(data: lineData as CFData),
                  let outline = CGImage(width: size, height: size, bitsPerComponent: 8,
                                    bitsPerPixel: 8, bytesPerRow: size,
                                    space: CGColorSpaceCreateDeviceGray(), bitmapInfo: [],
                                    provider: provider, decode: nil, shouldInterpolate: false,
                                    intent: .defaultIntent) else {
                preconditionFailure("Cannot render drawing")
            }
            outlineImage = outline
        }
        composite.withUnsafeMutableBytes { bytes in
            guard let context = CGContext(data: bytes.baseAddress, width: size, height: size,
                                          bitsPerComponent: 8, bytesPerRow: size * 4,
                                          space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
                preconditionFailure("Cannot allocate color context")
            }
            context.setBlendMode(.multiply)
            context.draw(outlineImage!, in: CGRect(x: 0, y: 0, width: size, height: size))
            guard let result = context.makeImage() else { preconditionFailure("Cannot render drawing") }
            image = UIImage(cgImage: result)
        }
        // Assigning a @Published value re-renders the editor even when it is unchanged.
        if undoCount != undoStack.count { undoCount = undoStack.count }
        if redoCount != redoStack.count { redoCount = redoStack.count }
        onRender?()
    }
}
