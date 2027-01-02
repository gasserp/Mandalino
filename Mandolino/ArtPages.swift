import UIKit

// The larger part of the Art tab: animals, fantasy, and nature and things. Each is built from a few
// clear shapes, and every shape is filled with one of the patterns below.

/// Patterns that fill a shape with spaces big enough for a finger. The number is the size of a space.
enum ArtPattern {
    case scales(CGFloat), honeycomb(CGFloat), diamonds(CGFloat), bricks(CGFloat), waves(CGFloat)
    case stripes(CGFloat, angle: CGFloat), flowers(CGFloat), dots(CGFloat), lattice(CGFloat)
    case hearts(CGFloat), web(CGPoint, rays: Int, step: CGFloat), rings(CGPoint, step: CGFloat)
    case feathers(CGFloat)
}

/// A closed smooth shape through `points`.
private func blob(_ points: [CGPoint]) -> CGPath {
    let path = CGMutablePath(), n = points.count
    path.move(to: points[0])
    for i in 0..<n {
        let p0 = points[(i + n - 1) % n], p1 = points[i], p2 = points[(i + 1) % n], p3 = points[(i + 2) % n]
        path.addCurve(to: p2, control1: p(p1.x + (p2.x - p0.x) / 6, p1.y + (p2.y - p0.y) / 6),
                      control2: p(p2.x - (p3.x - p1.x) / 6, p2.y - (p3.y - p1.y) / 6))
    }
    path.closeSubpath()
    return path
}

/// A closed smooth shape that is the same left and right of x = 0, from its right side, top to bottom.
/// The first and last points lie on the middle line.
private func even(_ right: [CGPoint]) -> CGPath {
    blob(right + right.dropFirst().dropLast().reversed().map { p(-$0.x, $0.y) })
}

private func polygon(_ points: [CGPoint]) -> CGPath {
    let path = CGMutablePath()
    path.addLines(between: points)
    path.closeSubpath()
    return path
}

private func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
    CGPath(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2), transform: nil)
}

private func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, corner: CGFloat = 0) -> CGPath {
    CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: corner, cornerHeight: corner, transform: nil)
}

private func curve(_ points: [CGPoint]) -> CGPath {
    let path = CGMutablePath()
    smooth(path, points)
    return path
}

private func star(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> CGPath {
    polygon((0..<10).map { i in
        let a = -CGFloat.pi / 2 + CGFloat(i) * .pi / 5, s = i.isMultiple(of: 2) ? r : r * 0.5
        return p(x + cos(a) * s, y + sin(a) * s)
    })
}

private extension CGContext {
    /// A shape with a bold outline, filled with a pattern.
    func patch(_ path: CGPath, _ pattern: ArtPattern) {
        shape(path, width: bold)
        inside(path, width: bold) { fill(pattern, in: path.boundingBox) }
    }

    /// Draws with the origin at (x, y), turned by `angle`.
    func placed(_ x: CGFloat, _ y: CGFloat, angle: CGFloat = 0, scale: CGFloat = 1, _ drawing: () -> Void) {
        saveGState()
        translateBy(x: x, y: y)
        rotate(by: angle)
        scaleBy(x: scale, y: scale)
        drawing()
        restoreGState()
    }

    /// A simple flower with round petals.
    func bloom(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, petals: Int = 6) {
        around(petals, at: p(x, y)) {
            shape(petal(r * 0.2, r, width: r * 2.1 / CGFloat(petals), round: 0.9))
        }
        dot(x, y, r * 0.3)
    }

    /// A round friendly eye: a black disc with a glint.
    func roundEye(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        dot(x, y, r * 1.5, width: bold)
        ink(oval(x, y, r, r))
        dot(x + r * 0.3, y - r * 0.35, r * 0.28, width: 1)
    }

    /// Small stars or bubbles in the empty corners of a page.
    func sprinkle(_ spots: [(CGFloat, CGFloat, CGFloat)], stars: Bool = false) {
        for (x, y, r) in spots {
            if stars { shape(star(x, y, r)) } else { dot(x, y, r); dot(x - r * 0.25, y - r * 0.25, r * 0.4) }
        }
    }

    /// A strip of ground with tufts of grass.
    func meadow(_ y: CGFloat) {
        // On to the page's edges, so the sky and the ground are two spaces.
        for (inner, edge) in [(CGFloat(30), CGFloat(-10)), (970, 1010)] { segment(p(inner, y + 20), p(edge, y + 25), width: bold) }
        shape(curve([p(30, y + 20), p(250, y - 8), p(500, y + 8), p(750, y - 8), p(970, y + 20)]), width: bold)
        for x in stride(from: CGFloat(70), to: 960, by: 110) {
            for lean: CGFloat in [-0.45, 0, 0.45] {
                placed(x, y + 40, angle: lean) { shape(petal(0, 52, width: 12)) }
            }
        }
    }

    func fill(_ pattern: ArtPattern, in box: CGRect) {
        /// Every cell of a grid over the box, every other row moved by half a cell.
        func grid(_ dx: CGFloat, _ dy: CGFloat, staggered: Bool = true, _ cell: (CGFloat, CGFloat) -> Void) {
            let rows = Int(box.height / dy) + 3, columns = Int(box.width / dx) + 3
            for row in (0..<rows).reversed() {
                for column in 0..<columns {
                    let shift = staggered && row % 2 == 1 ? dx / 2 : 0
                    cell(box.midX + (CGFloat(column) - CGFloat(columns / 2)) * dx + shift,
                         box.minY + (CGFloat(row) - 0.5) * dy)
                }
            }
        }
        switch pattern {
        case .scales(let s):
            grid(s, s * 0.62) { x, y in dot(x, y, s * 0.56) }
        case .feathers(let s):
            grid(s, s * 0.8) { x, y in
                placed(x, y, angle: .pi) {
                    shape(petal(-s * 0.5, s * 0.95, width: s * 0.52, round: 0.6))
                    segment(p(0, 0), p(0, -s * 0.62))
                }
            }
        case .honeycomb(let s):
            let r = s / sqrt(3)
            grid(s, r * 1.5) { x, y in
                shape(polygon((0..<6).map { p(x + cos(CGFloat($0) * .pi / 3 + .pi / 6) * r, y + sin(CGFloat($0) * .pi / 3 + .pi / 6) * r) }))
            }
        case .diamonds(let s):
            grid(s, s * 0.65) { x, y in
                shape(polygon([p(x, y - s * 0.65), p(x + s / 2, y), p(x, y + s * 0.65), p(x - s / 2, y)]))
            }
        case .bricks(let s):
            grid(s * 1.5, s * 0.8) { x, y in shape(CGPath(rect: CGRect(x: x - s * 0.75, y: y - s * 0.4, width: s * 1.5, height: s * 0.8), transform: nil)) }
        case .waves(let s):
            var y = box.minY - s / 2
            while y < box.maxY + s {
                let line = CGMutablePath()
                var x = box.minX - s
                line.move(to: p(x, y))
                while x < box.maxX + s {
                    line.addCurve(to: p(x + s * 2, y), control1: p(x + s * 0.7, y - s * 0.55), control2: p(x + s * 1.3, y + s * 0.55))
                    x += s * 2
                }
                lines(line)
                y += s
            }
        case .stripes(let s, let angle):
            let reach = hypot(box.width, box.height) / 2
            placed(box.midX, box.midY, angle: angle) {
                var x = -(reach / s).rounded(.up) * s + s / 2
                while x < reach { segment(p(x, -reach), p(x, reach)); x += s }
            }
        case .flowers(let s):
            grid(s, s * 0.88) { x, y in bloom(x, y, s * 0.44, petals: 5) }
        case .dots(let s):
            grid(s, s * 0.85) { x, y in dot(x, y, s * 0.3) }
        case .hearts(let s):
            grid(s, s * 0.9) { x, y in placed(x, y) { shape(heart(-s * 0.36, s * 0.32, width: s * 0.36)) } }
        case .lattice(let s):
            grid(s, s, staggered: false) { x, y in ring(s * 0.707, at: p(x, y)) }
        case .rings(let point, let step):
            let reach = hypot(box.width, box.height)
            for i in 1...max(1, Int(reach / step)) { ring(CGFloat(i) * step, at: point) }
        case .web(let point, let rays, let step):
            let reach = hypot(box.width, box.height)
            for i in 1...max(1, Int(reach / step)) { ring(CGFloat(i) * step, at: point) }
            around(rays, at: point) { segment(p(0, -step), p(0, -reach)) }
        }
    }
}

extension ArtPage {
    static let fantasy = "art-fantasy"
    static let nature = "art-nature"

    typealias Page = (id: String, title: String, draw: (CGContext) -> Void)

    static let fantasyPages: [Page] = [
        ("art-unicorn", "Unicorn", unicorn), ("art-dragon", "Dragon", dragon), ("art-mermaid", "Mermaid", mermaid),
        ("art-fairy", "Fairy", fairy), ("art-castle", "Castle", castle), ("art-crown", "Crown", crown),
        ("art-moon", "Moon", moon), ("art-rainbow", "Rainbow", rainbow), ("art-narwhal", "Narwhal", narwhal),
        ("art-potion", "Magic potion", potion), ("art-crystal-ball", "Crystal ball", crystalBall),
        ("art-treasure", "Treasure chest", treasure), ("art-fairy-house", "Fairy house", fairyHouse),
        ("art-rocket", "Rocket", rocket), ("art-robot", "Robot", robot), ("art-wizard-hat", "Wizard hat", wizardHat)
    ]

    static let naturePages: [Page] = [
        ("art-rose", "Rose", rose), ("art-tulips", "Tulips", tulips), ("art-tree", "Tree", tree),
        ("art-mushrooms", "Mushrooms", mushrooms), ("art-cactus", "Cactus", cactus), ("art-leaf", "Leaf", leaf),
        ("art-sunflower", "Sunflower", sunflower), ("art-shell", "Shell", shell), ("art-cupcake", "Cupcake", cupcake),
        ("art-ice-cream", "Ice cream", iceCream), ("art-balloon", "Hot-air balloon", balloon), ("art-house", "House", house),
        ("art-teapot", "Teapot", teapot), ("art-umbrella", "Umbrella", umbrella), ("art-guitar", "Guitar", guitar),
        ("art-snow-globe", "Snow globe", snowGlobe)
    ]

    static let morePages = moreAnimals + fantasyPages + naturePages

    static let moreAnimals: [Page] = [
        ("art-cat", "Cat", cat), ("art-fox", "Fox", fox), ("art-turtle", "Turtle", turtle), ("art-fish", "Fish", fish),
        ("art-swan", "Swan", swan), ("art-rabbit", "Rabbit", rabbit), ("art-hedgehog", "Hedgehog", hedgehog),
        ("art-snail", "Snail", snail), ("art-dolphin", "Dolphin", dolphin), ("art-bear", "Bear", bear),
        ("art-deer", "Deer", deer), ("art-penguin", "Penguin", penguin), ("art-octopus", "Octopus", octopus),
        ("art-giraffe", "Giraffe", giraffe), ("art-ladybug", "Ladybug", ladybug), ("art-parrot", "Parrot", parrot)
    ]
}

// MARK: Animals

private func cat(_ c: CGContext) {
    c.centered {
        // A curled tail, the sitting body, and a big round head.
        c.patch(blob([p(120, 850), p(250, 860), p(330, 770), p(320, 640), p(250, 590), p(235, 640), p(275, 690), p(262, 770), p(190, 800), p(110, 790)]),
                .stripes(38, angle: 1.0))
        c.patch(even([p(0, 440), p(120, 470), p(190, 640), p(200, 820), p(150, 905), p(0, 915)]), .flowers(92))
        c.patch(even([p(0, 560), p(62, 600), p(82, 700), p(60, 790), p(0, 815)]), .scales(46))
        for side: CGFloat in [1, -1] {
            c.shape(oval(side * 82, 892, 66, 34), width: bold)
            for toe: CGFloat in [-20, 20] { c.segment(p(side * 82 + toe, 888), p(side * 82 + toe, 922)) }
        }
    }
    c.bothSides {
        c.shape(polygon([p(70, 200), p(205, 70), p(232, 300)]), width: bold)
        c.shape(polygon([p(112, 200), p(188, 124), p(204, 260)]))
    }
    c.centered {
        let head = even([p(0, 175), p(130, 190), p(240, 290), p(240, 400), p(150, 490), p(0, 515)])
        c.shape(head, width: bold)
        c.inside(head, width: bold) {
            for i in -2...2 { c.placed(CGFloat(i) * 42, 165) { c.shape(petal(-115 + abs(CGFloat(i)) * 24, 20, width: 20, round: 0.4)) } }
            for side: CGFloat in [1, -1] {
                for i in 0..<3 { c.placed(side * 250, 340 + CGFloat(i) * 48, angle: side * -1.5) { c.shape(petal(0, 84, width: 17)) } }
            }
        }
        for side: CGFloat in [1, -1] {
            c.eye(side * 98, 335, width: 54, height: 34, tilt: side * -0.12)
            c.dot(side * 36, 440, 38, width: bold)
        }
        c.ink(heart(-425, -385, width: 24).copy(using: [CGAffineTransform(scaleX: 1, y: 1)])!)
        // A collar with a bell.
        c.shape(polygon([p(-125, 490), p(0, 520), p(125, 490), p(130, 525), p(0, 558), p(-130, 525)]), width: bold)
        for x: CGFloat in [-90, -50, 50, 90] { c.dot(x, 526 - abs(x) * 0.14, 9) }
        c.dot(0, 556, 28, width: bold)
        c.segment(p(-26, 556), p(26, 556))
    }
}

private func fox(_ c: CGContext) {
    // A big bushy tail behind the sitting fox.
    c.patch(blob([p(610, 880), p(800, 850), p(905, 700), p(900, 520), p(820, 400), p(760, 520), p(720, 660), p(620, 760)]), .feathers(62))
    c.shape(blob([p(820, 400), p(905, 520), p(850, 560), p(800, 530), p(765, 560), p(768, 500)]), width: bold)
    c.centered {
        c.patch(even([p(0, 440), p(110, 500), p(165, 690), p(175, 850), p(110, 905), p(0, 905)]), .diamonds(62))
        c.patch(even([p(0, 500), p(74, 560), p(66, 700), p(0, 790)]), .feathers(46))
        for side: CGFloat in [1, -1] { c.shape(oval(side * 78, 888, 62, 32), width: bold) }
    }
    c.bothSides {
        c.shape(polygon([p(70, 230), p(215, 60), p(248, 330)]), width: bold)
        c.shape(polygon([p(122, 220), p(200, 122), p(218, 285)]))
        c.segment(p(170, 170), p(180, 250))
    }
    c.centered {
        let head = symmetric(p(0, 205), [(p(120, 200), p(230, 250), p(290, 380)), (p(190, 420), p(110, 520), p(0, 560))])
        c.shape(head, width: bold)
        c.inside(head, width: bold) {
            for side: CGFloat in [1, -1] {
                c.lines(curve([p(side * 300, 372), p(side * 180, 372), p(side * 90, 440), p(side * 36, 560)]), width: bold)
                for i in 0..<4 { c.segment(p(side * (240 - CGFloat(i) * 45), 370 + CGFloat(i) * 16), p(side * (215 - CGFloat(i) * 40), 470 + CGFloat(i) * 20)) }
            }
            c.placed(0, 325) {
                for i in -2...2 { c.placed(0, 0, angle: CGFloat(i) * 0.42) { c.shape(petal(20, 116, width: 24, round: 0.3)) } }
                c.dot(0, 0, 24)
            }
        }
        for side: CGFloat in [1, -1] { c.eye(side * 105, 352, width: 44, height: 24, tilt: side * -0.2) }
        c.ink(oval(0, 535, 30, 22))
    }
    c.sprinkle([(130, 640, 40), (90, 780, 26), (210, 800, 32)], stars: true)
}

private func turtle(_ c: CGContext) {
    // Swimming, seen from above: flippers, head, and a shell of rings and spokes.
    for (x, y, angle, length) in [(300, 360, -0.95, 250), (700, 360, 0.95, 250), (340, 720, -2.3, 170), (660, 720, 2.3, 170)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
        c.placed(x, y, angle: angle) { c.patch(petal(-40, length, width: 78, round: 0.7), .honeycomb(50)) }
    }
    c.placed(500, 800, angle: .pi) { c.shape(petal(0, 110, width: 30), width: bold) }
    c.centered {
        c.patch(even([p(0, 90), p(70, 110), p(88, 190), p(60, 290), p(0, 310)]), .scales(48))
        for side: CGFloat in [1, -1] { c.roundEye(side * 52, 165, 12) }
    }
    c.shape(oval(500, 540, 262, 290), width: bold)
    c.inside(oval(500, 540, 262, 290), width: bold) { c.fill(.web(p(500, 540), rays: 18, step: 1000), in: CGRect(x: 238, y: 250, width: 524, height: 580)) }
    c.shape(oval(500, 540, 214, 240), width: bold)
    c.inside(oval(500, 540, 214, 240), width: bold) {
        c.fill(.honeycomb(118), in: CGRect(x: 286, y: 300, width: 428, height: 480))
        for (x, y) in [(500, 543), (382, 543), (618, 543), (441, 441), (559, 441), (441, 645), (559, 645)] as [(CGFloat, CGFloat)] { c.bloom(x, y, 42) }
    }
    c.sprinkle([(120, 190, 34), (190, 110, 22), (880, 170, 40), (810, 90, 22), (130, 860, 38), (880, 850, 34), (820, 920, 20)])
}

private func fish(_ c: CGContext) {
    // Flowing fins and tail, then the scaled body and the face.
    c.patch(blob([p(700, 500), p(800, 380), p(930, 260), p(950, 400), p(890, 500), p(950, 610), p(930, 750), p(800, 630)]), .web(p(690, 503), rays: 34, step: 72))
    c.patch(blob([p(330, 330), p(420, 170), p(590, 150), p(690, 240), p(660, 380), p(480, 360)]), .stripes(44, angle: 0.35))
    c.patch(blob([p(430, 690), p(520, 850), p(640, 870), p(650, 740), p(580, 650)]), .stripes(40, angle: -0.4))
    let body = blob([p(90, 520), p(190, 370), p(400, 295), p(600, 350), p(745, 500), p(600, 655), p(400, 715), p(190, 660)])
    c.patch(body, .scales(76))
    c.inside(body, width: bold) { c.shape(oval(130, 512, 190, 260), width: bold) }
    c.inside(body, width: bold) {
        for (x, y) in [(258, 430), (270, 510), (258, 590)] as [(CGFloat, CGFloat)] { c.dot(x, y, 24) }
        c.lines(curve([p(80, 580), p(130, 600), p(180, 580)]), width: bold)
    }
    c.placed(420, 530, angle: 1.9) { c.patch(petal(0, 150, width: 58, round: 0.5), .stripes(26, angle: 0)) }
    c.roundEye(188, 470, 26)
    c.sprinkle([(90, 330, 26), (140, 240, 36), (70, 160, 22), (230, 130, 28), (150, 820, 30), (250, 890, 22), (820, 890, 36), (850, 130, 30)])
}

private func swan(_ c: CGContext) {
    // Resting on the water, the wing raised in three rows of feathers.
    for i in 0..<7 {
        c.placed(520, 660, angle: 0.25 + CGFloat(i) * 0.2) { c.veinedLeaf(120, 440 - CGFloat(i) * 16, width: 46, veins: 4) }
    }
    let body = blob([p(200, 640), p(330, 560), p(560, 560), p(760, 590), p(890, 540), p(850, 690), p(700, 800), p(450, 820), p(270, 770)])
    c.patch(body, .scales(70))
    for i in 0..<6 { c.placed(470, 690, angle: 0.55 + CGFloat(i) * 0.24) { c.shape(petal(60, 300 - CGFloat(i) * 8, width: 34, round: 0.3), width: bold); c.lines(petal(90, 250, width: 14, round: 0.3)) } }
    // The long curved neck and the head.
    let neck = blob([p(195, 690), p(190, 560), p(265, 440), p(275, 330), p(225, 285), p(175, 300), p(110, 300), p(105, 240), p(180, 195), p(280, 200), p(355, 290), p(365, 420), p(320, 540), p(350, 650), p(290, 740)])
    c.patch(neck, .feathers(50))
    c.shape(blob([p(175, 215), p(130, 250), p(40, 300), p(60, 325), p(150, 310), p(190, 290)]), width: bold)
    c.roundEye(222, 245, 11)
    c.placed(250, 200) { for i in -1...1 { c.placed(CGFloat(i) * 26, 0, angle: CGFloat(i) * 0.4) { c.shape(petal(-4, 58, width: 14)) ; c.dot(0, -68, 9) } } }
    // Water with lilies.
    let water = blob([p(40, 850), p(250, 800), p(500, 830), p(750, 800), p(960, 850), p(900, 940), p(500, 960), p(100, 940)])
    c.patch(water, .waves(44))
    c.bloom(170, 870, 52, petals: 8)
    c.bloom(820, 875, 46, petals: 8)
}

private func rabbit(_ c: CGContext) {
    c.bothSides {
        c.placed(75, 330, angle: 0.16) {
            c.patch(petal(0, 290, width: 74, round: 0.9), .feathers(50))
            c.shape(petal(40, 250, width: 40, round: 0.9), width: bold)
            c.segment(p(0, -60), p(0, -230))
        }
    }
    c.centered {
        c.patch(even([p(0, 540), p(150, 580), p(215, 740), p(180, 890), p(0, 920)]), .hearts(84))
        c.shape(even([p(0, 640), p(90, 680), p(100, 800), p(0, 870)]), width: bold)
        c.inside(even([p(0, 640), p(90, 680), p(100, 800), p(0, 870)]), width: bold) { c.fill(.waves(40), in: CGRect(x: -100, y: 640, width: 200, height: 240)) }
        let head = even([p(0, 300), p(120, 315), p(205, 420), p(185, 530), p(90, 600), p(0, 610)])
        c.shape(head, width: bold)
        c.inside(head, width: bold) {
            c.placed(0, 390) { for i in -2...2 { c.placed(0, 0, angle: CGFloat(i) * 0.5) { c.shape(petal(16, 84, width: 22, round: 0.7)) } } ; c.dot(0, 0, 20) }
        }
        for side: CGFloat in [1, -1] {
            c.roundEye(side * 98, 430, 22)
            c.bloom(side * 130, 520, 34, petals: 5)
            c.dot(side * 32, 528, 36, width: bold)
            c.shape(oval(side * 125, 900, 90, 44), width: bold)
            for toe: CGFloat in [-32, 0, 32] { c.dot(side * 125 + toe, 892, 13) }
        }
        c.ink(oval(0, 494, 20, 14))
        c.shape(box(-20, 556, 40, 34, corner: 8))
        c.segment(p(0, 556), p(0, 590))
    }
    c.bloom(130, 830, 66); c.bloom(870, 830, 66); c.bloom(110, 640, 44); c.bloom(890, 640, 44)
}

private func hedgehog(_ c: CGContext) {
    // Three rows of leaf-shaped spines fanning out from the back.
    let middle = p(560, 640)
    for (row, count) in [(0, 17), (1, 15), (2, 12)] {
        for i in 0..<count {
            let t = CGFloat(i) / CGFloat(count - 1)
            c.placed(middle.x, middle.y, angle: -1.35 + t * 3.0) {
                let far: CGFloat = [390, 310, 230][row]
                c.shape(petal(60, far, width: [44, 42, 40][row], round: 0.15), width: bold)
                c.lines(petal(far - 120, far - 22, width: 15))
            }
        }
    }
    // The body in front with a pointed snout to the left.
    let body = blob([p(70, 720), p(180, 640), p(290, 550), p(400, 530), p(520, 600), p(700, 640), p(860, 730), p(820, 830), p(560, 870), p(330, 850), p(190, 780), p(90, 760)])
    c.patch(body, .dots(64))
    c.shape(blob([p(70, 720), p(180, 640), p(290, 550), p(390, 560), p(400, 680), p(320, 790), p(190, 780), p(90, 760)]), width: bold)
    c.dot(345, 590, 44, width: bold); c.dot(345, 590, 24)
    c.roundEye(235, 668, 17)
    c.ink(oval(72, 735, 28, 24))
    c.bloom(300, 730, 34, petals: 5)
    for x: CGFloat in [330, 440, 660, 770] { c.shape(oval(x, 872, 42, 24), width: bold) }
    c.meadow(895)
    c.placed(840, 330) { c.dot(0, 0, 58, width: bold); c.placed(0, -50, angle: 0.5) { c.veinedLeaf(0, 70, width: 18, veins: 2, outline: fine) } }
}

private func snail(_ c: CGContext) {
    let body = blob([p(95, 520), p(130, 440), p(205, 430), p(250, 510), p(270, 650), p(380, 760), p(600, 790), p(800, 800), p(935, 860), p(800, 885), p(400, 890), p(220, 840), p(140, 700)])
    c.patch(body, .honeycomb(58))
    for (x, tip) in [(140, 90), (205, 230)] as [(CGFloat, CGFloat)] {
        c.lines(curve([p(x, 440), p(x + (tip - x) * 0.5, 350), p(tip, 270)]), width: bold)
        c.dot(tip, 250, 26, width: bold); c.dot(tip, 250, 11)
    }
    c.roundEye(165, 520, 14)
    c.lines(curve([p(115, 590), p(150, 612), p(190, 595)]), width: bold)
    // The shell: rings split into spaces, tighter toward the middle.
    let shell = p(590, 520)
    c.disc(292, width: bold, at: shell)
    c.around(26, at: shell) { c.shape(petal(226, 288, width: 30, round: 0.9)) }
    c.disc(226, width: bold, at: shell)
    c.around(16, at: shell) { c.shape(petal(140, 222, width: 38, round: 0.3)); c.shape(petal(160, 200, width: 14, round: 0.3)) }
    c.disc(142, width: bold, at: shell)
    c.around(10, at: shell) { c.shape(teardrop(66, 138, width: 22)) }
    c.disc(64, width: bold, at: shell)
    c.around(6, at: shell) { c.shape(petal(12, 60, width: 18, round: 0.8)) }
    c.disc(16, at: shell)
    c.meadow(905)
    c.bloom(930, 700, 46); c.bloom(890, 150, 60, petals: 8); c.bloom(300, 160, 48)
}

private func dolphin(_ c: CGContext) {
    // Leaping over the waves in a high arc.
    c.patch(blob([p(700, 640), p(800, 680), p(930, 660), p(890, 740), p(800, 770), p(770, 880), p(700, 850), p(680, 740)]), .stripes(36, angle: 0.8))
    c.shape(blob([p(470, 230), p(560, 90), p(650, 80), p(620, 180), p(640, 290)]), width: bold)
    c.inside(blob([p(470, 230), p(560, 90), p(650, 80), p(620, 180), p(640, 290)]), width: bold) { c.fill(.stripes(36, angle: 0.6), in: CGRect(x: 470, y: 80, width: 180, height: 210)) }
    let body = blob([p(60, 500), p(150, 440), p(210, 340), p(340, 240), p(520, 215), p(680, 300), p(780, 470), p(770, 690), p(700, 740), p(640, 600), p(540, 510), p(400, 500), p(280, 540), p(170, 540), p(80, 535)])
    c.patch(body, .flowers(98))
    c.inside(body, width: bold) {
        c.shape(blob([p(60, 540), p(200, 480), p(340, 430), p(520, 420), p(640, 520), p(720, 700), p(640, 700), p(500, 620), p(250, 620)]), width: bold)
        c.inside(blob([p(60, 540), p(200, 480), p(340, 430), p(520, 420), p(640, 520), p(720, 700), p(640, 700), p(500, 620), p(250, 620)]), width: bold) {
            c.fill(.stripes(44, angle: 0.15), in: CGRect(x: 60, y: 420, width: 680, height: 290))
        }
        c.shape(oval(150, 430, 130, 105), width: bold)
    }
    c.placed(400, 500, angle: 2.7) { c.patch(petal(0, 200, width: 56, round: 0.2), .scales(44)) }
    c.roundEye(225, 425, 16)
    c.lines(curve([p(68, 512), p(140, 500), p(200, 478)]), width: bold)
    c.patch(blob([p(30, 870), p(180, 800), p(330, 860), p(500, 800), p(660, 865), p(830, 800), p(970, 870), p(960, 960), p(500, 970), p(40, 960)]), .waves(48))
    c.sprinkle([(110, 210, 34), (220, 130, 24), (860, 200, 42), (880, 360, 24), (170, 690, 28), (300, 730, 20), (560, 710, 26)])
}

private func bear(_ c: CGContext) {
    c.centered {
        c.patch(even([p(0, 480), p(180, 530), p(250, 700), p(210, 870), p(0, 910)]), .diamonds(74))
        for side: CGFloat in [1, -1] {
            c.placed(side * 185, 570, angle: side * 2.75) { c.patch(petal(-30, 240, width: 66, round: 1), .feathers(52)) }
            c.dot(side * 150, 868, 74, width: bold)
            c.dot(side * 150, 884, 30)
            for toe: CGFloat in [-40, 0, 40] { c.dot(side * 150 + toe, 830 - (toe == 0 ? 14 : 0), 14) }
            c.dot(side * 190, 215, 78, width: bold); c.dot(side * 190, 215, 44)
        }
        // A tummy with a big heart, and a round mandala face.
        c.shape(oval(0, 715, 125, 140), width: bold)
        c.placed(0, 790) { c.shape(heart(0, 150, width: 84), width: bold); c.shape(heart(30, 122, width: 54)); c.shape(heart(56, 98, width: 26)) }
        let head = even([p(0, 160), p(150, 180), p(245, 310), p(215, 440), p(100, 515), p(0, 525)])
        c.shape(head, width: bold)
        c.inside(head, width: bold) {
            c.around(14, offset: 0.5, at: p(0, 270)) { c.shape(petal(28, 105, width: 20, round: 0.3)) }
            c.dot(0, 270, 28); c.dot(0, 270, 12)
        }
        c.shape(oval(0, 432, 92, 72), width: bold)
        for side: CGFloat in [1, -1] { c.roundEye(side * 112, 340, 20); c.bloom(side * 165, 425, 32, petals: 5) }
        c.ink(oval(0, 400, 32, 22))
        c.segment(p(0, 420), p(0, 448), width: bold)
        c.lines(curve([p(-34, 450), p(0, 470), p(34, 450)]), width: bold)
    }
}

private func deer(_ c: CGContext) {
    // Branching antlers that carry leaves and flowers.
    c.bothSides {
        c.lines(curve([p(55, 330), p(120, 230), p(230, 180), p(300, 60)]), width: 14)
        c.lines(curve([p(120, 230), p(110, 140), p(140, 60)]), width: 14)
        c.lines(curve([p(230, 180), p(330, 180), p(400, 120)]), width: 14)
        for (x, y, a) in [(300, 70, 0.3), (140, 70, 0.1), (395, 128, 0.9), (180, 195, -0.4), (110, 150, -0.9), (285, 185, 2.0)] as [(CGFloat, CGFloat, CGFloat)] {
            c.placed(x, y, angle: a) { c.shape(petal(0, 66, width: 22), width: bold); c.segment(p(0, 0), p(0, -48)) }
        }
        c.bloom(228, 190, 44, petals: 6)
        c.placed(150, 375, angle: 1.25) { c.shape(petal(0, 170, width: 60, round: 0.4), width: bold); c.shape(petal(30, 135, width: 32, round: 0.4)) }
    }
    c.centered {
        c.patch(even([p(0, 640), p(110, 660), p(190, 820), p(230, 950), p(0, 965)]), .feathers(64))
        let head = even([p(0, 290), p(100, 310), p(150, 420), p(110, 580), p(72, 720), p(0, 760)])
        c.shape(head, width: bold)
        c.inside(head, width: bold) {
            c.placed(0, 480) {
                for i in -3...3 { c.placed(0, 0, angle: CGFloat(i) * 0.36) { c.shape(petal(40, 175, width: 26, round: 0.3)); c.shape(petal(80, 145, width: 10, round: 0.3)) } }
                c.dot(0, 0, 38); c.bloom(0, 0, 34)
            }
            for i in 0..<4 { c.lines(curve([p(-120, 560 + CGFloat(i) * 34), p(0, 590 + CGFloat(i) * 34), p(120, 560 + CGFloat(i) * 34)])) }
        }
        for side: CGFloat in [1, -1] { c.eye(side * 98, 468, width: 38, height: 24, tilt: side * 0.35) }
        c.shape(oval(0, 715, 74, 52), width: bold)
        c.ink(oval(0, 696, 34, 22))
        c.lines(curve([p(-26, 740), p(0, 750), p(26, 740)]), width: bold)
    }
}

private func penguin(_ c: CGContext) {
    c.centered {
        for side: CGFloat in [1, -1] {
            c.placed(side * 190, 400, angle: side * 2.75) { c.patch(petal(-20, 340, width: 70, round: 0.4), .feathers(56)) }
            c.shape(blob([p(side * 40, 880), p(side * 130, 870), p(side * 185, 915), p(side * 110, 940), p(side * 30, 925)]), width: bold)
            for i in 0..<2 { c.segment(p(side * (85 + CGFloat(i) * 42), 885), p(side * (75 + CGFloat(i) * 42), 936)) }
        }
        c.patch(even([p(0, 80), p(130, 110), p(195, 240), p(230, 480), p(235, 720), p(150, 890), p(0, 910)]), .diamonds(60))
        let front = even([p(0, 410), p(120, 440), p(168, 640), p(120, 820), p(0, 868)])
        c.patch(front, .scales(68))
        // A heart-shaped face and a striped scarf.
        c.shape(even([p(0, 215), p(75, 170), p(140, 215), p(130, 310), p(60, 375), p(0, 390)]), width: bold)
        for side: CGFloat in [1, -1] { c.roundEye(side * 66, 252, 20); c.dot(side * 92, 322, 18) }
        c.shape(polygon([p(-36, 296), p(36, 296), p(0, 352)]), width: bold)
        c.segment(p(-32, 308), p(32, 308))
        let scarf = polygon([p(-205, 385), p(0, 425), p(205, 385), p(215, 445), p(0, 490), p(-215, 445)])
        c.patch(scarf, .stripes(42, angle: 0))
        c.patch(polygon([p(80, 465), p(150, 450), p(175, 650), p(105, 665)]), .stripes(36, angle: .pi / 2 - 0.1))
    }
    for (x, y, r) in [(140, 190, 62), (860, 170, 72), (110, 760, 56), (890, 740, 62), (180, 440, 34), (830, 420, 36)] as [(CGFloat, CGFloat, CGFloat)] {
        c.around(6, at: p(x, y)) { c.shape(petal(r * 0.25, r, width: r * 0.24)) }
        c.dot(x, y, r * 0.22)
    }
}

private func octopus(_ c: CGContext) {
    c.bothSides {
        // Four arms on each side, the outer ones behind, with suckers along them.
        for (points, width) in [
            ([p(150, 420), p(300, 400), p(400, 290), p(380, 190), p(310, 220)], 62),
            ([p(150, 480), p(320, 520), p(440, 480), p(450, 380), p(390, 400)], 60),
            ([p(120, 520), p(260, 650), p(400, 670), p(430, 770), p(360, 790)], 60),
            ([p(60, 540), p(130, 720), p(240, 800), p(230, 910), p(150, 900)], 60)
        ] as [([CGPoint], CGFloat)] {
            let arm = curve(points).copy(strokingWithWidth: width, lineCap: .round, lineJoin: .round, miterLimit: 1)
            c.saveGState(); c.setLineWidth(bold * 2); c.addPath(arm); c.strokePath(); c.setFillColor(UIColor.white.cgColor); c.addPath(arm); c.fillPath(); c.restoreGState()
            var spots: [CGPoint] = []
            for (a, b) in zip(points, points.dropFirst()) { spots += [a, p((a.x + b.x) / 2, (a.y + b.y) / 2)] }
            for s in spots.dropFirst(2) + [points.last!] { c.dot(s.x, s.y, 17); c.dot(s.x, s.y, 7) }
        }
    }
    c.centered {
        let head = even([p(0, 80), p(140, 110), p(215, 260), p(180, 420), p(150, 540), p(0, 580)])
        c.patch(head, .flowers(98))
        c.shape(even([p(0, 330), p(130, 340), p(150, 440), p(110, 530), p(0, 550)]), width: bold)
        for side: CGFloat in [1, -1] { c.dot(side * 66, 400, 46, width: bold); c.roundEye(side * 60, 404, 19); c.dot(side * 105, 480, 18) }
        c.lines(curve([p(-42, 480), p(0, 512), p(42, 480)]), width: bold)
    }
    c.sprinkle([(80, 80, 36), (170, 60, 20), (900, 80, 40), (810, 60, 20), (60, 600, 24), (940, 600, 24), (500, 760, 34), (460, 850, 20), (550, 870, 26)])
}

private func giraffe(_ c: CGContext) {
    // Head and long neck, with leaves on both sides.
    for (x, y, a) in [(90, 960, 0.1), (190, 970, 0.35), (820, 970, -0.35), (910, 960, -0.1)] as [(CGFloat, CGFloat, CGFloat)] {
        c.placed(x, y, angle: a) { c.veinedLeaf(0, 330, width: 62, veins: 6) }
    }
    c.centered {
        c.patch(even([p(0, 420), p(95, 460), p(115, 640), p(150, 820), p(210, 960), p(0, 985)]), .honeycomb(82))
        for side: CGFloat in [1, -1] {
            c.shape(polygon([p(side * 38, 200), p(side * 52, 90), p(side * 84, 90), p(side * 84, 210)]), width: bold)
            c.dot(side * 68, 74, 34, width: bold); c.dot(side * 68, 74, 15)
            c.placed(side * 135, 250, angle: side * 1.25) { c.shape(petal(0, 165, width: 54, round: 0.4), width: bold); c.shape(petal(30, 130, width: 28, round: 0.4)) }
        }
        let head = even([p(0, 160), p(110, 185), p(150, 290), p(115, 410), p(110, 510), p(0, 560)])
        c.shape(head, width: bold)
        c.inside(head, width: bold) {
            c.around(9, at: p(0, 275)) { c.shape(petal(22, 84, width: 24, round: 0.5)) }
            c.dot(0, 275, 24); c.dot(0, 275, 9)
        }
        for side: CGFloat in [1, -1] { c.eye(side * 108, 305, width: 36, height: 26, tilt: side * 0.2) }
        c.shape(oval(0, 480, 128, 76), width: bold)
        for side: CGFloat in [1, -1] { c.ink(oval(side * 48, 458, 12, 17)); c.dot(side * 92, 492, 13) }
        c.lines(curve([p(-52, 512), p(0, 530), p(52, 512)]), width: bold)
    }
    c.bloom(150, 420, 58, petals: 8); c.bloom(850, 420, 58, petals: 8)
}

private func ladybug(_ c: CGContext) {
    // Seen from above on a big veined leaf, the wings half open.
    c.placed(500, 990) { c.veinedLeaf(0, 975, width: 420, veins: 9) }
    c.centered {
        for side: CGFloat in [1, -1] {
            for (y, dy) in [(400, -50), (520, 0), (640, 60)] as [(CGFloat, CGFloat)] {
                c.lines(curve([p(side * 180, y), p(side * 270, y + dy * 0.4), p(side * 320, y + dy + 30)]), width: 16)
            }
            c.lines(curve([p(side * 40, 210), p(side * 70, 140), p(side * 130, 110)]), width: bold)
            c.dot(side * 138, 106, 18, width: bold)
        }
        c.shape(even([p(0, 175), p(100, 200), p(130, 290), p(0, 330)]), width: bold)
        c.shape(oval(0, 545, 215, 270), width: bold)
        for side: CGFloat in [1, -1] {
            c.dot(side * 72, 242, 28, width: bold); c.ink(oval(side * 72, 242, 11, 11))
            let wing = blob([p(side * 6, 300), p(side * 150, 330), p(side * 232, 500), p(side * 215, 700), p(side * 100, 815), p(side * 34, 700)])
            c.shape(wing, width: bold)
            c.inside(wing, width: bold) {
                for (x, y, r) in [(95, 420, 48), (165, 560, 50), (78, 600, 40), (130, 715, 44)] as [(CGFloat, CGFloat, CGFloat)] {
                    c.dot(side * x, y, r, width: bold)
                    c.bloom(side * x, y, r * 0.8, petals: 6)
                }
            }
        }
    }
}

private func parrot(_ c: CGContext) {
    // Long tail feathers below the branch, a folded wing, and a curved beak.
    for (i, length) in [360, 410, 380, 330].enumerated() {
        c.placed(560, 590, angle: .pi - 0.5 + CGFloat(i) * 0.17) { c.veinedLeaf(40, CGFloat(length), width: 38, veins: 5) }
    }
    let branch = blob([p(40, 740), p(300, 700), p(600, 690), p(960, 640), p(965, 690), p(620, 748), p(300, 765), p(45, 790)])
    c.patch(branch, .stripes(60, angle: 0.5))
    let body = blob([p(330, 230), p(420, 120), p(550, 120), p(640, 230), p(690, 430), p(660, 600), p(560, 690), p(430, 660), p(350, 520), p(330, 380)])
    c.patch(body, .scales(62))
    c.shape(blob([p(330, 230), p(420, 120), p(550, 120), p(630, 215), p(600, 330), p(470, 370), p(350, 330)]), width: bold)
    c.placed(560, 125) { for i in -1...1 { c.placed(CGFloat(i) * -30, 0, angle: 0.45 + CGFloat(i) * 0.45) { c.shape(petal(-10, 105, width: 24, round: 0.3), width: bold) } } }
    c.shape(blob([p(345, 205), p(290, 220), p(255, 290), p(285, 360), p(310, 310), p(360, 300)]), width: bold)
    c.lines(curve([p(355, 268), p(320, 262), p(275, 330)]))
    c.dot(455, 225, 52, width: bold); c.roundEye(455, 225, 19)
    c.placed(620, 350, angle: .pi + 0.02) {
        for (a, l) in [(-0.35, 300), (-0.12, 340), (0.12, 330), (0.35, 270)] as [(CGFloat, CGFloat)] { c.placed(0, 0, angle: a) { c.shape(petal(0, l, width: 48, round: 0.4), width: bold); c.lines(petal(120, l - 30, width: 20, round: 0.4)) } }
        c.patch(oval(0, -60, 92, 110), .scales(52))
    }
    for x: CGFloat in [470, 550] { for toe: CGFloat in [-18, 6, 30] { c.shape(oval(x + toe, 716, 13, 34), width: bold) } }
    for (x, y, a) in [(130, 730, -0.5), (200, 780, 2.7), (840, 660, 0.3), (900, 690, 2.4), (90, 770, -2.6)] as [(CGFloat, CGFloat, CGFloat)] {
        c.placed(x, y, angle: a) { c.veinedLeaf(0, 150, width: 38, veins: 3) }
    }
    c.bloom(170, 480, 66, petals: 8); c.bloom(860, 380, 72, petals: 8)
}

// MARK: Fantasy

private func cloud(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat) -> CGPath {
    let path = CGMutablePath(), s = w / 200
    path.move(to: p(x - 100 * s, y + 40 * s))
    path.addCurve(to: p(x - 62 * s, y - 22 * s), control1: p(x - 140 * s, y + 20 * s), control2: p(x - 112 * s, y - 34 * s))
    path.addCurve(to: p(x + 34 * s, y - 36 * s), control1: p(x - 52 * s, y - 88 * s), control2: p(x + 20 * s, y - 92 * s))
    path.addCurve(to: p(x + 100 * s, y + 40 * s), control1: p(x + 98 * s, y - 60 * s), control2: p(x + 146 * s, y + 12 * s))
    path.closeSubpath()
    return path
}

private func unicorn(_ c: CGContext) {
    // Flowing locks behind the neck, then the head, the horn and a flower garland.
    for (i, y) in [150, 260, 380, 510, 640, 770].enumerated() {
        let y = CGFloat(y), x = 560 + CGFloat(i) * 22
        let lock = blob([p(x - 20, y - 20), p(x + 120, y - 40), p(x + 230, y + 40), p(x + 280, y + 150), p(x + 220, y + 200), p(x + 215, y + 130), p(x + 130, y + 90), p(x, y + 110)])
        c.shape(lock, width: bold)
        c.inside(lock, width: bold) {
            c.lines(curve([p(x - 20, y + 15), p(x + 110, y - 5), p(x + 215, y + 75), p(x + 262, y + 190)]))
            c.lines(curve([p(x - 20, y + 60), p(x + 110, y + 40), p(x + 205, y + 105), p(x + 235, y + 195)]))
        }
    }
    let neck = blob([p(400, 200), p(520, 170), p(600, 260), p(660, 450), p(720, 700), p(790, 950), p(560, 975), p(330, 955), p(390, 800), p(420, 660), p(400, 560), p(330, 560), p(220, 640), p(140, 640), p(110, 570), p(170, 470), p(270, 330)])
    c.patch(neck, .flowers(100))
    let face = blob([p(400, 205), p(500, 215), p(520, 330), p(480, 470), p(400, 560), p(330, 560), p(220, 640), p(140, 640), p(110, 570), p(170, 470), p(270, 330)])
    c.shape(face, width: bold)
    c.placed(455, 205, angle: 0.2) { c.shape(petal(-20, 130, width: 40, round: 0.1), width: bold); c.shape(petal(10, 100, width: 20, round: 0.1)) }
    let horn = polygon([p(300, 300), p(190, 30), p(375, 240)])
    c.shape(horn, width: bold)
    c.inside(horn, width: bold) { for i in 0..<6 { let t = CGFloat(i) * 42; c.segment(p(170 + t * 0.2, 110 + t), p(360 + t * 0.2, 30 + t)) } }
    c.eye(345, 395, width: 44, height: 28, tilt: 0.35)
    c.ink(oval(160, 560, 11, 15))
    c.lines(curve([p(135, 612), p(185, 604), p(225, 580)]), width: bold)
    c.dot(300, 500, 30); c.dot(300, 500, 15)
    for (x, y, r) in [(330, 285, 44), (400, 232, 50), (478, 268, 44)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r * 1.02, width: bold); c.bloom(x, y, r * 0.9) }
    c.sprinkle([(90, 200, 44), (80, 380, 28), (180, 770, 50), (90, 890, 34), (260, 870, 28), (900, 110, 44), (790, 80, 26)], stars: true)
}

private func dragon(_ c: CGContext) {
    // A friendly dragon sitting with spread wings and a tail curling round.
    c.bothSides {
        let wing = CGMutablePath()
        wing.move(to: p(110, 480))
        wing.addQuadCurve(to: p(430, 130), control: p(200, 160))
        for (to, control) in [(p(455, 350), p(400, 240)), (p(390, 500), p(400, 420)), (p(280, 600), p(310, 510)), (p(130, 640), p(200, 570))] { wing.addQuadCurve(to: to, control: control) }
        wing.closeSubpath()
        c.shape(wing, width: bold)
        c.inside(wing, width: bold) {
            for to in [p(455, 350), p(390, 500), p(280, 600)] { c.lines(curve([p(430, 130), p((430 + to.x) / 2 - 60, (130 + to.y) / 2 + 10), to]), width: bold) }
            for step in 1...6 { c.ring(CGFloat(step) * 72, at: p(430, 130)) }
        }
        c.dot(425, 125, 16, width: bold)
    }
    c.patch(blob([p(560, 800), p(720, 830), p(850, 790), p(900, 690), p(860, 640), p(940, 620), p(965, 720), p(910, 860), p(760, 935), p(560, 925)]), .diamonds(56))
    c.placed(905, 630, angle: -0.15) { c.shape(heart(0, 90, width: 48), width: bold) }
    c.centered {
        c.patch(even([p(0, 430), p(110, 470), p(175, 650), p(175, 820), p(100, 910), p(0, 920)]), .scales(58))
        let belly = even([p(0, 500), p(78, 560), p(100, 700), p(70, 850), p(0, 885)])
        c.shape(belly, width: bold)
        c.inside(belly, width: bold) { for i in 0..<8 { let y = 545 + CGFloat(i) * 44; c.lines(curve([p(-120, y), p(0, y + 16), p(120, y)])) } }
        for side: CGFloat in [1, -1] {
            c.placed(side * 142, 610, angle: side * 2.6) { c.shape(petal(-20, 130, width: 38, round: 1), width: bold) }
            c.shape(oval(side * 125, 885, 88, 46), width: bold)
            for toe: CGFloat in [-46, 0, 46] { c.shape(teardrop(-6, 34, width: 13).copy(using: [CGAffineTransform(translationX: side * 125 + toe, y: 908)])!) }
            c.placed(side * 92, 190, angle: side * 0.45) { c.shape(petal(-20, 130, width: 30, round: 0.1), width: bold); for i in 0..<3 { c.segment(p(-24, -20 - CGFloat(i) * 30), p(24, -28 - CGFloat(i) * 30)) } }
            c.placed(side * 150, 300, angle: side * 1.2) { c.shape(petal(0, 105, width: 42, round: 0.2), width: bold); c.shape(petal(22, 82, width: 20, round: 0.2)) }
        }
        c.placed(0, 185) { c.shape(petal(-20, 80, width: 28), width: bold) }
        let head = even([p(0, 165), p(110, 190), p(165, 300), p(150, 400), p(95, 480), p(0, 500)])
        c.shape(head, width: bold)
        c.inside(head, width: bold) { for (x, y, r) in [(0, 220, 20), (-44, 206, 13), (44, 206, 13), (0, 268, 13)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r) } }
        for side: CGFloat in [1, -1] { c.roundEye(side * 72, 310, 24); c.ink(oval(side * 30, 412, 9, 12)); c.dot(side * 112, 390, 20) }
        c.lines(curve([p(-66, 440), p(0, 468), p(66, 440)]), width: bold)
        c.shape(polygon([p(-52, 446), p(-24, 458), p(-42, 482)])); c.shape(polygon([p(52, 446), p(24, 458), p(42, 482)]))
    }
    c.sprinkle([(120, 760, 40), (200, 860, 28), (90, 900, 30), (500, 60, 30)], stars: true)
}

private func mermaid(_ c: CGContext) {
    // Long wavy hair behind, the scaled tail curving to one side.
    let hair = blob([p(500, 70), p(640, 110), p(690, 260), p(660, 400), p(720, 520), p(650, 640), p(600, 520), p(500, 480), p(400, 520), p(340, 640), p(280, 520), p(340, 400), p(310, 260), p(360, 110)])
    c.shape(hair, width: bold)
    c.inside(hair, width: bold) { for i in -5...5 { let x = 500 + CGFloat(i) * 40; c.lines(curve([p(500 + CGFloat(i) * 14, 60), p(x + CGFloat(i) * 8, 260), p(x + CGFloat(i) * 2, 400), p(x + CGFloat(i) * 12, 660)])) } }
    c.placed(330, 900, angle: -1.9) { c.veinedLeaf(-10, 230, width: 74, veins: 5) }
    c.placed(330, 900, angle: -0.7) { c.veinedLeaf(-10, 210, width: 66, veins: 5) }
    let tail = blob([p(415, 560), p(585, 560), p(640, 680), p(620, 820), p(500, 930), p(360, 950), p(300, 915), p(330, 880), p(420, 850), p(450, 760), p(410, 660)])
    c.patch(tail, .scales(56))
    c.shape(blob([p(430, 370), p(500, 360), p(570, 370), p(560, 470), p(592, 575), p(500, 600), p(408, 575), p(440, 470)]), width: bold)
    for side: CGFloat in [1, -1] {
        // Shell top and arms.
        c.placed(500 + side * 36, 456) { let top = petal(-24, 48, width: 44, round: 1); c.shape(top, width: bold); c.inside(top, width: bold) { for i in -2...2 { c.segment(p(0, 24), p(CGFloat(i) * 22, -50)) } } }
        c.shape(blob([p(500 + side * 62, 380), p(500 + side * 100, 420), p(500 + side * 165, 520), p(500 + side * 190, 560), p(500 + side * 160, 575), p(500 + side * 120, 530), p(500 + side * 66, 440)]), width: bold)
    }
    c.shape(box(478, 320, 44, 60), width: bold)
    let face = blob([p(500, 130), p(585, 160), p(595, 250), p(550, 330), p(500, 350), p(450, 330), p(405, 250), p(415, 160)])
    c.shape(face, width: bold)
    c.inside(face, width: bold) { c.shape(blob([p(380, 100), p(620, 100), p(620, 230), p(560, 180), p(500, 165), p(440, 180), p(380, 230)])) }
    for side: CGFloat in [1, -1] { c.roundEye(500 + side * 42, 245, 11); c.dot(500 + side * 62, 288, 12) }
    c.lines(curve([p(478, 300), p(500, 314), p(522, 300)]), width: bold)
    c.around(5, at: p(500, 110)) { c.shape(petal(12, 52, width: 24, round: 0.1), width: bold) }
    c.dot(500, 110, 17)
    for (x, l, a) in [(840, 330, 0.12), (900, 260, 0.3), (780, 230, -0.15)] as [(CGFloat, CGFloat, CGFloat)] { c.placed(x, 970, angle: a) { c.veinedLeaf(0, l, width: 38, veins: 5) } }
    c.sprinkle([(120, 160, 40), (190, 280, 24), (110, 440, 30), (840, 130, 44), (880, 280, 26), (800, 420, 30), (130, 620, 22)])
    c.placed(100, 780) { c.shape(star(0, 0, 66), width: bold); c.shape(star(0, 0, 36)) }
}

private func fairy(_ c: CGContext) {
    c.bothSides {
        for (angle, length, width) in [(CGFloat(0.95), CGFloat(420), CGFloat(120)), (CGFloat(1.95), CGFloat(330), CGFloat(100))] {
            c.placed(30, 480, angle: angle) {
                c.patch(petal(0, length, width: width, round: 0.8), .lattice(74))
                c.shape(petal(length * 0.42, length * 0.84, width: width * 0.45, round: 0.8), width: bold)
                c.dot(0, -length * 0.62, 26); c.dot(0, -length * 0.62, 12)
            }
        }
    }
    c.centered {
        for side: CGFloat in [1, -1] {
            c.shape(box(side * 34 - 15, 730, 30, 160), width: bold)
            c.shape(blob([p(side * 34 - 24, 880), p(side * 34 + 24, 880), p(side * 34 + 30, 925), p(side * 34, 940), p(side * 34 - 30, 925)]), width: bold)
            c.shape(blob([p(side * 48, 440), p(side * 90, 470), p(side * 175, 520), p(side * 210, 510), p(side * 215, 540), p(side * 160, 560), p(side * 80, 520)]), width: bold)
        }
        // A skirt of petals over the dress.
        for (row, count) in [(0, 7), (1, 6)] {
            for i in 0..<count { let t = CGFloat(i) - CGFloat(count - 1) / 2; c.placed(t * 12, 560, angle: .pi - t * (row == 0 ? 0.26 : 0.24)) { c.shape(petal(0, row == 0 ? 220 : 165, width: 46, round: 0.6), width: bold); c.lines(petal(60, row == 0 ? 195 : 140, width: 20, round: 0.6)) } }
        }
        c.patch(even([p(0, 415), p(60, 425), p(50, 520), p(62, 580), p(0, 600)]), .diamonds(40))
        c.shape(box(-16, 375, 32, 50), width: bold)
        c.dot(0, 160, 74, width: bold); c.around(8, at: p(0, 160)) { c.shape(petal(18, 68, width: 22, round: 0.7)) }; c.dot(0, 160, 18)
        c.shape(even([p(0, 200), p(110, 230), p(118, 350), p(70, 380), p(0, 390)]), width: bold)
        c.shape(even([p(0, 250), p(78, 262), p(86, 320), p(50, 380), p(0, 396)]), width: bold)
        for side: CGFloat in [1, -1] { c.roundEye(side * 38, 318, 11); c.dot(side * 56, 352, 10) }
        c.lines(curve([p(-20, 358), p(0, 370), p(20, 358)]), width: bold)
        c.lines(curve([p(205, 525), p(290, 400)]), width: 12)
        c.shape(star(300, 375, 62), width: bold); c.shape(star(300, 375, 30))
    }
    c.sprinkle([(110, 130, 40), (220, 70, 26), (880, 120, 40), (90, 880, 44), (190, 940, 26), (880, 890, 44), (790, 940, 24)], stars: true)
}

private func castle(_ c: CGContext) {
    c.shape(cloud(150, 170, 190), width: bold); c.shape(cloud(850, 200, 200), width: bold)
    func tower(_ x: CGFloat, _ top: CGFloat, _ w: CGFloat, roof: CGFloat, _ pattern: ArtPattern) {
        c.patch(box(x - w / 2, top, w, 880 - top), .bricks(44))
        c.shape(box(x - w / 2 - 12, top - 14, w + 24, 34), width: bold)
        c.patch(polygon([p(x, top - roof), p(x + w / 2 + 24, top - 10), p(x - w / 2 - 24, top - 10)]), pattern)
        c.segment(p(x, top - roof), p(x, top - roof - 60), width: bold)
        c.shape(polygon([p(x, top - roof - 60), p(x + 54, top - roof - 42), p(x, top - roof - 22)]), width: bold)
        let window = petal(-34, 40, width: 26, round: 1)
        c.placed(x, top + 90) { c.shape(window, width: bold); c.segment(p(0, -40), p(0, 34)); c.segment(p(-26, 0), p(26, 0)) }
    }
    tower(500, 330, 150, roof: 190, .scales(46))
    tower(330, 440, 120, roof: 160, .diamonds(46)); tower(670, 440, 120, roof: 160, .diamonds(46))
    tower(170, 540, 130, roof: 180, .scales(44)); tower(830, 540, 130, roof: 180, .scales(44))
    // The front wall with battlements and the gate.
    let wall = CGMutablePath()
    wall.move(to: p(235, 880)); wall.addLine(to: p(235, 620))
    for i in 0..<7 { let x = 235 + CGFloat(i) * 81.5; wall.addLine(to: p(x, 620)); wall.addLine(to: p(x + 41, 620)); if i < 6 { wall.addLine(to: p(x + 41, 660)); wall.addLine(to: p(x + 81.5, 660)) } }
    wall.addLine(to: p(765, 880)); wall.closeSubpath()
    c.patch(wall, .bricks(60))
    let gate = CGMutablePath()
    gate.move(to: p(410, 880)); gate.addLine(to: p(410, 760)); gate.addArc(center: p(500, 760), radius: 90, startAngle: .pi, endAngle: 0, clockwise: false); gate.addLine(to: p(590, 880)); gate.closeSubpath()
    c.shape(gate, width: 14)
    c.inside(gate, width: bold) { for x: CGFloat in [440, 470, 500, 530, 560] { c.segment(p(x, 660), p(x, 880)) }; for y: CGFloat in [720, 770, 820] { c.segment(p(400, y), p(600, y), width: bold) } }
    c.placed(320, 780) { c.shape(heart(-30, 50, width: 40), width: bold); c.shape(heart(-10, 34, width: 20)) }
    c.placed(680, 780) { c.shape(heart(-30, 50, width: 40), width: bold); c.shape(heart(-10, 34, width: 20)) }
    c.meadow(885)
}

private func crown(_ c: CGContext) {
    // Five points with jewels, over a wide decorated band.
    let top = CGMutablePath()
    top.move(to: p(130, 690)); top.addLine(to: p(80, 300)); top.addQuadCurve(to: p(290, 500), control: p(200, 440))
    top.addLine(to: p(290, 210)); top.addQuadCurve(to: p(500, 450), control: p(400, 400)); top.addQuadCurve(to: p(710, 210), control: p(600, 400))
    top.addLine(to: p(710, 500)); top.addQuadCurve(to: p(920, 300), control: p(800, 440)); top.addLine(to: p(870, 690)); top.closeSubpath()
    let middle = polygon([p(380, 690), p(500, 130), p(620, 690)])
    c.patch(top, .lattice(84))
    c.patch(middle, .diamonds(70))
    for (x, y, r) in [(80, 280, 42), (290, 185, 46), (500, 105, 56), (710, 185, 46), (920, 280, 42)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, width: bold); c.bloom(x, y, r * 0.86) }
    for (x, y, h) in [(230, 590, 62), (500, 540, 90), (770, 590, 62)] as [(CGFloat, CGFloat, CGFloat)] {
        let gem = polygon([p(x, y - h), p(x + h * 0.6, y), p(x, y + h), p(x - h * 0.6, y)])
        c.shape(gem, width: bold)
        c.shape(polygon([p(x, y - h * 0.5), p(x + h * 0.3, y), p(x, y + h * 0.5), p(x - h * 0.3, y)]))
        for (a, b) in [(p(x, y - h), p(x, y - h * 0.5)), (p(x + h * 0.6, y), p(x + h * 0.3, y)), (p(x, y + h), p(x, y + h * 0.5)), (p(x - h * 0.6, y), p(x - h * 0.3, y))] { c.segment(a, b) }
    }
    c.shape(box(110, 670, 780, 190, corner: 36), width: bold)
    for y: CGFloat in [702, 828] { for i in 0..<17 { c.dot(148 + CGFloat(i) * 44, y, 14) } }
    c.shape(box(110, 726, 780, 78), width: bold)
    for i in 0..<9 { let x = 164 + CGFloat(i) * 84; if i.isMultiple(of: 2) { c.shape(oval(x, 765, 34, 27), width: bold); c.shape(oval(x, 765, 18, 13)) } else { c.shape(polygon([p(x, 734), p(x + 30, 765), p(x, 796), p(x - 30, 765)]), width: bold) } }
    c.sprinkle([(60, 930, 34), (200, 940, 24), (500, 935, 34), (800, 940, 24), (940, 930, 34), (150, 120, 34), (850, 120, 34)], stars: true)
}

private func moon(_ c: CGContext) {
    // A sleeping crescent wearing a night cap, with hanging stars.
    let crescent = CGMutablePath()
    crescent.addArc(center: p(470, 480), radius: 350, startAngle: -.pi * 0.42, endAngle: .pi * 0.42, clockwise: true)
    crescent.addQuadCurve(to: p(470 + 350 * cos(.pi * 0.42), 480 - 350 * sin(.pi * 0.42)), control: p(270, 480))
    crescent.closeSubpath()
    c.patch(crescent, .web(p(690, 480), rays: 40, step: 74))
    c.shape(blob([p(330, 400), p(400, 430), p(440, 520), p(400, 610), p(290, 640), p(200, 560), p(210, 430)]), width: bold)
    c.lines(curve([p(290, 490), p(325, 512), p(365, 490)]), width: bold)
    for x: CGFloat in [300, 328, 354] { c.segment(p(x, 506), p(x - 6, 526)) }
    c.dot(268, 560, 26); c.lines(curve([p(320, 580), p(350, 600), p(384, 578)]), width: bold)
    let cap = blob([p(260, 260), p(330, 130), p(500, 60), p(690, 110), p(770, 240), p(740, 300), p(690, 230), p(600, 210), p(560, 250)])
    c.patch(cap, .stripes(44, angle: 0.7))
    c.shape(blob([p(225, 270), p(400, 215), p(590, 225), p(600, 275), p(410, 270), p(250, 325)]), width: bold)
    c.dot(752, 325, 40, width: bold); c.bloom(752, 325, 34)
    for (x, y, r) in [(640, 480, 62), (780, 600, 76), (660, 700, 50), (880, 440, 52), (880, 800, 60), (720, 850, 42)] as [(CGFloat, CGFloat, CGFloat)] { c.shape(star(x, y, r), width: bold); c.shape(star(x, y, r * 0.52)) }
    c.shape(cloud(180, 900, 250), width: bold); c.shape(cloud(480, 930, 220), width: bold)
    c.sprinkle([(80, 120, 38), (170, 210, 24), (900, 120, 44), (70, 740, 28)], stars: true)
}

private func rainbow(_ c: CGContext) {
    // Seven bows, each with its own pattern, ending in clouds.
    let middle = p(500, 690)
    for (i, count) in [30, 0, 26, 0, 18, 0, 10].enumerated() {
        let outer = 440 - CGFloat(i) * 50
        let bow = CGMutablePath()
        bow.addArc(center: middle, radius: outer, startAngle: .pi, endAngle: 0, clockwise: false)
        bow.addLine(to: p(middle.x + outer, 760)); bow.addLine(to: p(middle.x - outer, 760)); bow.closeSubpath()
        c.shape(bow, width: bold)
        guard count > 0 else {
            for k in 0..<(26 - i * 2) { let a = .pi + (CGFloat(k) + 0.5) * .pi / CGFloat(26 - i * 2); c.segment(p(middle.x + cos(a) * outer, middle.y + sin(a) * outer), p(middle.x + cos(a) * (outer - 50), middle.y + sin(a) * (outer - 50))) }
            continue
        }
        for k in 0..<count { let a = .pi + (CGFloat(k) + 0.5) * .pi / CGFloat(count); c.dot(middle.x + cos(a) * (outer - 25), middle.y + sin(a) * (outer - 25), 14) }
    }
    let inner = CGMutablePath()
    inner.addArc(center: middle, radius: 90, startAngle: .pi, endAngle: 0, clockwise: false); inner.addLine(to: p(590, 760)); inner.addLine(to: p(410, 760)); inner.closeSubpath()
    c.shape(inner, width: bold)
    c.placed(500, 720) { c.shape(heart(-20, 90, width: 54), width: bold); c.shape(heart(8, 66, width: 28)) }
    for x: CGFloat in [250, 750] {
        c.patch(cloud(x, 780, 380), .scales(84))
        for side: CGFloat in [1, -1] { c.roundEye(x + side * 40, 772, 12) }
        c.lines(curve([p(x - 22, 800), p(x, 814), p(x + 22, 800)]), width: bold)
    }
    c.bloom(120, 930, 48); c.bloom(310, 940, 40); c.bloom(500, 920, 52, petals: 8); c.bloom(690, 940, 40); c.bloom(880, 930, 48)
    c.sprinkle([(80, 120, 40), (190, 70, 24), (920, 120, 40), (810, 70, 24), (500, 130, 34), (80, 300, 24), (925, 300, 24)], stars: true)
}

private func narwhal(_ c: CGContext) {
    let horn = polygon([p(205, 330), p(40, 40), p(265, 275)])
    c.shape(horn, width: bold)
    c.inside(horn, width: bold) { for i in 0..<7 { let t = CGFloat(i) * 40; c.segment(p(20 + t * 0.4, 110 + t), p(170 + t * 0.4, 20 + t)) } }
    c.placed(850, 420, angle: 0.75) { c.patch(petal(-30, 200, width: 70, round: 0.4), .stripes(34, angle: 0)) }
    c.placed(850, 420, angle: -0.35) { c.patch(petal(-30, 200, width: 70, round: 0.4), .stripes(34, angle: 0)) }
    let body = blob([p(110, 520), p(170, 370), p(330, 280), p(520, 300), p(690, 400), p(800, 440), p(890, 380), p(910, 450), p(840, 590), p(690, 720), p(470, 780), p(250, 740), p(140, 650)])
    c.patch(body, .honeycomb(76))
    c.inside(body, width: bold) {
        let belly = blob([p(80, 610), p(250, 640), p(450, 650), p(650, 600), p(860, 480), p(900, 700), p(500, 850), p(100, 800)])
        c.shape(belly, width: bold)
        c.inside(belly, width: bold) { c.fill(.waves(42), in: CGRect(x: 90, y: 500, width: 800, height: 320)) }
        c.shape(blob([p(60, 480), p(180, 330), p(300, 360), p(350, 480), p(330, 610), p(200, 640), p(80, 620)]), width: bold)
    }
    c.roundEye(240, 490, 25); c.dot(290, 560, 24)
    c.lines(curve([p(125, 565), p(170, 590), p(220, 570)]), width: bold)
    c.placed(450, 650, angle: 2.6) { c.patch(petal(-10, 200, width: 62, round: 0.5), .feathers(46)) }
    c.patch(blob([p(60, 870), p(180, 820), p(330, 870), p(500, 820), p(660, 875), p(820, 820), p(940, 870), p(925, 950), p(500, 960), p(75, 950)]), .waves(44))
    c.sprinkle([(420, 160, 40), (520, 100, 24), (640, 180, 34), (760, 110, 40), (900, 160, 26), (300, 120, 24)])
}

private func potion(_ c: CGContext) {
    // A round bottle: glass, liquid with bubbles and hearts, and a cork.
    let bottle = CGMutablePath()
    bottle.move(to: p(430, 210)); bottle.addLine(to: p(430, 370))
    bottle.addCurve(to: p(500, 900), control1: p(130, 440), control2: p(120, 900))
    bottle.addCurve(to: p(570, 370), control1: p(880, 900), control2: p(870, 440))
    bottle.addLine(to: p(570, 210)); bottle.closeSubpath()
    c.shape(bottle, width: 10)
    c.inside(bottle, width: 10) {
        let liquid = blob([p(150, 590), p(300, 560), p(420, 600), p(560, 560), p(700, 600), p(850, 570), p(860, 920), p(500, 960), p(140, 920)])
        c.shape(liquid, width: bold)
        c.inside(liquid, width: bold) { c.fill(.waves(66), in: CGRect(x: 150, y: 560, width: 700, height: 380)) }
        for (x, y, r) in [(330, 680, 40), (620, 690, 50), (690, 800, 30), (400, 830, 44), (540, 800, 28), (290, 790, 24), (480, 480, 26), (560, 440, 18), (420, 420, 20)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, width: bold); c.dot(x - r * 0.3, y - r * 0.3, r * 0.34) }
        c.placed(480, 760) { c.shape(heart(-10, 92, width: 56), width: bold); c.shape(heart(18, 68, width: 28)) }
    }
    c.shape(box(400, 185, 200, 46, corner: 20), width: bold)
    c.patch(polygon([p(440, 185), p(425, 90), p(575, 90), p(560, 185)]), .dots(46))
    c.patch(blob([p(425, 300), p(500, 312), p(575, 300), p(578, 345), p(500, 358), p(422, 345)]), .stripes(30, angle: 0))
    c.placed(600, 330, angle: 1.9) { c.shape(petal(0, 120, width: 38, round: 0.3), width: bold); c.segment(p(0, 0), p(0, -80)) }
    c.placed(600, 330, angle: 2.7) { c.shape(petal(0, 120, width: 38, round: 0.3), width: bold); c.segment(p(0, 0), p(0, -80)) }
    c.dot(600, 330, 24, width: bold)
    for (x, y, r) in [(140, 220, 60), (240, 110, 34), (110, 400, 36), (860, 210, 64), (760, 100, 34), (900, 400, 38), (90, 820, 44), (910, 820, 44)] as [(CGFloat, CGFloat, CGFloat)] { c.shape(star(x, y, r), width: bold); c.shape(star(x, y, r * 0.5)) }
}

private func crystalBall(_ c: CGContext) {
    c.shape(oval(500, 430, 330, 330), width: 10)
    c.shape(oval(500, 430, 296, 296), width: bold)
    c.inside(oval(500, 430, 296, 296), width: bold) {
        c.around(16, at: p(500, 430)) { c.shape(petal(150, 300, width: 40, round: 0.5)); c.shape(petal(180, 270, width: 16, round: 0.5)) }
        c.dot(500, 430, 164, width: bold)
        let hills = blob([p(300, 520), p(420, 460), p(520, 520), p(620, 470), p(720, 540), p(700, 640), p(300, 640)])
        c.inside(oval(500, 430, 164, 164), width: bold) {
            c.shape(hills, width: bold)
            c.shape(star(470, 370, 56), width: bold); c.shape(star(470, 370, 28)); c.shape(star(570, 340, 28)); c.shape(star(560, 430, 22)); c.shape(star(390, 420, 22))
            c.inside(hills) { c.fill(.scales(52), in: CGRect(x: 320, y: 460, width: 360, height: 160)) }
        }
    }
    // The stand: a jeweled ring on curled feet, on a cloth.
    c.patch(blob([p(90, 880), p(250, 810), p(500, 790), p(750, 810), p(910, 880), p(860, 945), p(500, 965), p(140, 945)]), .flowers(88))
    for side: CGFloat in [1, -1] { c.shape(blob([p(500 + side * 150, 790), p(500 + side * 250, 800), p(500 + side * 290, 870), p(500 + side * 230, 900), p(500 + side * 230, 860), p(500 + side * 170, 850)]), width: bold) }
    c.shape(blob([p(240, 700), p(500, 770), p(760, 700), p(740, 800), p(500, 850), p(260, 800)]), width: bold)
    for i in -4...4 { let x = CGFloat(i) * 52; c.dot(500 + x, 806 - x * x * 0.0009, i.isMultiple(of: 2) ? 22 : 13, width: bold) }
    c.sprinkle([(90, 130, 48), (170, 260, 24), (80, 420, 30), (910, 130, 48), (830, 260, 24), (920, 420, 30), (100, 660, 40), (900, 660, 40)], stars: true)
}

private func treasure(_ c: CGContext) {
    // An open chest: the lid behind, heaps of coins and gems, and the planked front.
    let lid = CGMutablePath()
    lid.move(to: p(170, 470)); lid.addCurve(to: p(830, 470), control1: p(190, 80), control2: p(810, 80)); lid.closeSubpath()
    c.shape(lid, width: 10)
    c.inside(lid, width: 10) { for i in 0..<9 { c.segment(p(170 + CGFloat(i) * 82.5, 470), p(330 + CGFloat(i) * 42.5, 150)) }; c.shape(blob([p(240, 480), p(300, 260), p(500, 215), p(700, 260), p(760, 480)]), width: bold); c.inside(blob([p(240, 480), p(300, 260), p(500, 215), p(700, 260), p(760, 480)]), width: bold) { c.fill(.diamonds(70), in: CGRect(x: 230, y: 210, width: 540, height: 280)) } }
    for (row, count) in [(0, 6), (1, 8), (2, 10)] { for i in 0..<count {
        let x = 500 + (CGFloat(i) - CGFloat(count - 1) / 2) * 68, y = 400 + CGFloat(row) * 46
        c.dot(x, y, 40, width: bold); c.shape(i.isMultiple(of: 2) ? star(x, y, 22) : oval(x, y, 22, 22)) } }
    for (x, y, r) in [(330, 400, 56), (510, 330, 66), (690, 400, 56)] as [(CGFloat, CGFloat, CGFloat)] {
        c.shape(polygon([p(x - r, y - r * 0.2), p(x - r * 0.55, y - r * 0.8), p(x + r * 0.55, y - r * 0.8), p(x + r, y - r * 0.2), p(x, y + r)]), width: bold)
        c.lines(curve([p(x - r, y - r * 0.2), p(x + r, y - r * 0.2)]))
        for t: CGFloat in [-0.35, 0.35] { c.segment(p(x + r * t, y - r * 0.2), p(x, y + r)); c.segment(p(x + r * t, y - r * 0.2), p(x + r * t * 1.5, y - r * 0.8)) }
    }
    c.patch(polygon([p(150, 530), p(850, 530), p(810, 880), p(190, 880)]), .bricks(74))
    for x: CGFloat in [235, 765] { c.shape(polygon([p(x - 36, 530), p(x + 36, 530), p(x + 32, 880), p(x - 32, 880)]), width: bold); for i in 0..<6 { c.dot(x, 565 + CGFloat(i) * 56, 13) } }
    c.shape(box(130, 505, 740, 56, corner: 16), width: bold)
    for i in 0..<11 { c.dot(180 + CGFloat(i) * 64, 533, 12) }
    c.shape(box(430, 540, 140, 150, corner: 26), width: bold); c.around(8, at: p(500, 612)) { c.shape(petal(26, 58, width: 16, round: 0.7)) }; c.dot(500, 612, 24, width: bold); c.ink(oval(500, 608, 9, 9)); c.ink(polygon([p(495, 612), p(505, 612), p(509, 630), p(491, 630)]))
    for (x, y) in [(90, 910), (170, 930), (880, 905), (800, 930), (500, 925), (400, 935), (610, 930)] as [(CGFloat, CGFloat)] { c.dot(x, y, 36, width: bold); c.shape(star(x, y, 20)) }
    c.sprinkle([(90, 180, 44), (180, 80, 26), (910, 180, 44), (820, 80, 26), (70, 380, 26), (930, 380, 26)], stars: true)
}

private func fairyHouse(_ c: CGContext) {
    // A mushroom with a door, windows and a chimney.
    c.shape(polygon([p(640, 260), p(640, 90), p(720, 90), p(720, 330)]), width: bold); c.inside(polygon([p(640, 260), p(640, 90), p(720, 90), p(720, 330)]), width: bold) { c.fill(.bricks(36), in: CGRect(x: 640, y: 90, width: 80, height: 240)) }
    c.shape(box(624, 70, 112, 32, corner: 8), width: bold)
    c.patch(blob([p(330, 480), p(670, 480), p(690, 700), p(740, 890), p(500, 915), p(260, 890), p(310, 700)]), .bricks(70))
    let cap = CGMutablePath()
    cap.move(to: p(80, 520)); cap.addCurve(to: p(920, 520), control1: p(110, 20), control2: p(890, 20)); cap.addQuadCurve(to: p(80, 520), control: p(500, 640)); cap.closeSubpath()
    c.patch(cap, .scales(78))
    c.inside(cap, width: bold) { for (x, y, r) in [(500, 270, 76), (300, 370, 62), (700, 370, 62), (170, 490, 44), (830, 490, 44), (500, 470, 58)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, width: bold); c.bloom(x, y, r * 0.78, petals: 7) } }
    let door = CGMutablePath()
    door.move(to: p(425, 905)); door.addLine(to: p(425, 760)); door.addArc(center: p(500, 760), radius: 75, startAngle: .pi, endAngle: 0, clockwise: false); door.addLine(to: p(575, 905)); door.closeSubpath()
    c.shape(door, width: 12); c.inside(door, width: 12) { for x: CGFloat in [462, 500, 538] { c.segment(p(x, 680), p(x, 910)) }; c.placed(500, 790) { c.shape(heart(-14, 40, width: 28), width: bold) } }
    c.dot(556, 830, 9, width: bold)
    for x: CGFloat in [365, 635] { c.dot(x, 680, 42, width: bold); c.segment(p(x - 42, 680), p(x + 42, 680)); c.segment(p(x, 638), p(x, 722)) }
    c.meadow(905)
    for (x, y, h) in [(130, 800, 70), (870, 800, 70)] as [(CGFloat, CGFloat, CGFloat)] { c.shape(box(x - 18, y - 10, 36, 120), width: bold); let small = CGMutablePath(); small.move(to: p(x - h, y)); small.addCurve(to: p(x + h, y), control1: p(x - h, y - 110), control2: p(x + h, y - 110)); small.closeSubpath(); c.shape(small, width: bold); c.inside(small, width: bold) { c.fill(.dots(44), in: small.boundingBox) } }
    c.shape(cloud(170, 130, 200), width: bold); c.bloom(870, 160, 74, petals: 10)
}

private func rocket(_ c: CGContext) {
    // Flying past planets, tilted a little.
    c.placed(520, 430, angle: 0.35, scale: 0.86) {
        for (x, l, w) in [(-54, 250, 40), (54, 250, 40), (0, 330, 54)] as [(CGFloat, CGFloat, CGFloat)] { c.placed(x, 280, angle: .pi) { c.shape(petal(-10, l, width: w, round: 0.1), width: bold); c.shape(petal(10, l * 0.62, width: w * 0.55, round: 0.1)) } }
        for side: CGFloat in [1, -1] { c.patch(blob([p(side * 100, 60), p(side * 200, 170), p(side * 225, 330), p(side * 160, 290), p(side * 90, 260)]), .stripes(32, angle: side * -0.5)) }
        let hull = symmetric(p(0, -390), [(p(110, -300), p(150, -110), p(140, 60)), (p(135, 160), p(110, 230), p(80, 285)), (p(40, 292), p(20, 292), p(0, 292))])
        c.patch(hull, .diamonds(58))
        c.inside(hull, width: bold) {
            c.shape(CGPath(rect: CGRect(x: -200, y: -420, width: 400, height: 190), transform: nil), width: bold); c.inside(CGPath(rect: CGRect(x: -200, y: -420, width: 400, height: 190), transform: nil)) { c.fill(.scales(48), in: CGRect(x: -110, y: -400, width: 220, height: 170)) }
            c.shape(CGPath(rect: CGRect(x: -200, y: 120, width: 400, height: 62), transform: nil), width: bold); for i in -2...2 { c.dot(CGFloat(i) * 52, 151, 17) }
        }
        c.dot(0, -110, 86, width: bold); c.dot(0, -110, 62, width: bold); c.bloom(0, -110, 54, petals: 7)
        c.dot(0, 60, 38, width: bold); c.shape(star(0, 60, 28))
    }
    // Planets with rings and bands.
    c.patch(oval(180, 230, 105, 105), .stripes(40, angle: 1.2)); c.shape(blob([p(30, 285), p(180, 235), p(330, 165), p(350, 185), p(190, 262), p(45, 310)]), width: bold)
    c.patch(oval(840, 790, 125, 125), .honeycomb(62)); c.patch(oval(130, 680, 62, 62), .waves(34)); c.patch(oval(890, 130, 52, 52), .dots(38))
    c.sprinkle([(80, 90, 30), (330, 70, 26), (900, 330, 36), (870, 530, 26), (90, 480, 26), (110, 860, 40), (560, 930, 34), (700, 930, 22), (260, 800, 24)], stars: true)
}

private func robot(_ c: CGContext) {
    c.centered {
        c.segment(p(0, 170), p(0, 90), width: 12); c.dot(0, 76, 30, width: bold); c.dot(0, 76, 13)
        for side: CGFloat in [1, -1] {
            c.shape(box(side * 200 - 26, 260, 52, 110, corner: 14), width: bold); c.dot(side * 200, 315, 16)
            // Arms and legs made of segments.
            for i in 0..<5 { c.shape(box(side * (222 + CGFloat(i) * 12) - 34, 490 + CGFloat(i) * 48, 68, 48, corner: 16), width: bold) }
            c.dot(side * 278, 772, 48, width: bold); c.shape(polygon([p(side * 262, 790), p(side * 294, 790), p(side * 278, 826)]), width: bold)
            for i in 0..<3 { c.shape(box(side * 90 - 42, 770 + CGFloat(i) * 36, 84, 36, corner: 12), width: bold) }
            c.shape(box(side * 98 - 82, 876, 164, 62, corner: 28), width: bold); for i in 0..<3 { c.dot(side * 98 - 46 + CGFloat(i) * 46, 908, 13) }
        }
        c.shape(box(-60, 420, 120, 50), width: bold); for x: CGFloat in [-30, 0, 30] { c.segment(p(x, 420), p(x, 470)) }
        c.shape(box(-180, 160, 360, 270, corner: 56), width: 10)
        c.shape(box(-150, 190, 300, 210, corner: 36), width: bold)
        for side: CGFloat in [1, -1] { c.dot(side * 72, 272, 52, width: bold); c.around(10, at: p(side * 72, 272)) { c.shape(petal(28, 49, width: 11, round: 0.7)) }; c.roundEye(side * 72, 272, 15) }
        c.shape(box(-80, 344, 160, 36, corner: 16), width: bold); for i in 0..<4 { c.segment(p(-48 + CGFloat(i) * 32, 344), p(-48 + CGFloat(i) * 32, 380)) }
        c.patch(box(-190, 466, 380, 310, corner: 40), .honeycomb(70))
        c.shape(box(-128, 506, 256, 160, corner: 26), width: bold)
        c.placed(-54, 630) { c.shape(heart(0, 100, width: 56), width: bold); c.shape(heart(26, 76, width: 30)) }
        c.dot(68, 566, 38, width: bold); for i in 0..<8 { let a = CGFloat(i) * .pi / 4; c.segment(p(68 + cos(a) * 26, 566 + sin(a) * 26), p(68 + cos(a) * 38, 566 + sin(a) * 38)) }; c.dot(68, 566, 14)
        for i in 0..<3 { c.dot(36 + CGFloat(i) * 32, 634, 12) }
        for i in 0..<5 { c.dot(-120 + CGFloat(i) * 60, 716, 22, width: bold) }
    }
    for (x, y, r) in [(120, 160, 70), (880, 190, 80), (100, 880, 56), (900, 880, 56)] as [(CGFloat, CGFloat, CGFloat)] {
        c.around(8, at: p(x, y)) { c.shape(box(-r * 0.18, -r * 1.12, r * 0.36, r * 0.4), width: bold) }
        c.dot(x, y, r * 0.85, width: bold); c.around(6, at: p(x, y)) { c.dot(0, -r * 0.55, r * 0.17) }; c.dot(x, y, r * 0.24)
    }
}

private func wizardHat(_ c: CGContext) {
    let hat = blob([p(230, 730), p(330, 480), p(420, 260), p(560, 100), p(740, 90), p(830, 190), p(800, 250), p(730, 190), p(650, 230), p(670, 420), p(740, 600), p(780, 730), p(500, 780)])
    c.patch(hat, .web(p(500, 1300), rays: 60, step: 104))
    c.inside(hat, width: bold) {
        for (x, y, r) in [(520, 590, 84), (400, 480, 50), (640, 480, 48), (520, 340, 62), (330, 650, 46), (690, 660, 50), (600, 200, 46)] as [(CGFloat, CGFloat, CGFloat)] { c.shape(star(x, y, r), width: bold); c.shape(star(x, y, r * 0.52)) }
    }
    c.placed(818, 270) { c.shape(star(0, 30, 52), width: bold); c.shape(star(0, 30, 26)) }
    c.patch(blob([p(40, 800), p(250, 700), p(500, 740), p(750, 700), p(960, 800), p(800, 890), p(500, 920), p(200, 890)]), .lattice(80))
    let band = blob([p(228, 690), p(500, 738), p(776, 690), p(792, 762), p(500, 818), p(212, 762)])
    c.shape(band, width: bold)
    c.inside(band, width: bold) { for i in -5...5 { let x = CGFloat(i) * 52; if abs(i) > 1 { c.dot(500 + x, 776 - x * x * 0.0006, 20) } } }
    c.shape(box(436, 716, 128, 108, corner: 18), width: bold); c.shape(box(464, 742, 72, 56, corner: 10), width: bold)
    // A wand and sparks.
    c.placed(150, 440, angle: -0.35) { c.patch(box(-13, -60, 26, 260, corner: 8), .stripes(30, angle: 1.2)); c.shape(star(0, -110, 78), width: bold); c.shape(star(0, -110, 42)) }
    c.sprinkle([(90, 120, 36), (260, 130, 44), (320, 60, 22), (80, 690, 26), (920, 480, 48), (880, 630, 28), (930, 90, 34), (840, 380, 20)], stars: true)
}

// MARK: Nature and things

private func rose(_ c: CGContext) {
    // One big rose seen from above, petals folding inward, framed by leaves and buds.
    c.around(8, offset: 0.5) { c.veinedLeaf(270, 480, width: 74, veins: 5) }
    c.around(8) { c.dot(0, -430, 34, width: bold); c.placed(0, -430) { c.bloom(0, 0, 29) } }
    for (row, item) in [(8, 180, 370, 132), (7, 140, 300, 122), (6, 95, 236, 112), (5, 60, 178, 98), (5, 25, 124, 74)].enumerated() {
        let (count, r0, r1, w) = item
        c.around(count, offset: row.isMultiple(of: 2) ? 0 : 0.5) {
            c.shape(petal(CGFloat(r0) * 0.6, CGFloat(r1), width: CGFloat(w), round: 1), width: bold)
            c.lines(petal(CGFloat(r0), CGFloat(r1) - 24, width: CGFloat(w) * 0.66, round: 1))
        }
    }
    c.disc(58, width: bold)
    c.lines(curve([p(500, 500), p(518, 486), p(526, 508), p(504, 530), p(474, 516), p(472, 480), p(504, 460), p(542, 472)]), width: bold)
}

private func tulips(_ c: CGContext) {
    func tulip(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ angle: CGFloat, _ pattern: ArtPattern) {
        c.placed(x, y, angle: angle, scale: s) {
            c.shape(petal(-60, 150, width: 62, round: 0.2), width: bold)
            for side: CGFloat in [1, -1] { c.placed(side * 52, 0, angle: side * 0.12) { c.shape(petal(-66, 140, width: 58, round: 0.2), width: bold) } }
            let cup = symmetric(p(0, -112), [(p(28, -70), p(60, -40), p(74, -40)), (p(100, 40), p(60, 82), p(0, 82))])
            c.patch(cup, pattern)
        }
    }
    c.centered {
        for (x, top) in [(-250, 330), (-130, 220), (0, 300), (130, 210), (250, 340)] as [(CGFloat, CGFloat)] {
            let stem = blob([p(x - 11, top), p(x + 11, top), p(x * 0.5 + 12, 560), p(x * 0.2 + 12, 700), p(x * 0.2 - 12, 700), p(x * 0.5 - 12, 560)])
            c.shape(stem, width: bold)
        }
        for (x, a, l) in [(-60, -0.85, 330), (60, 0.85, 330), (-40, -0.35, 330), (40, 0.35, 330)] as [(CGFloat, CGFloat, CGFloat)] { c.placed(x, 690, angle: a) { c.veinedLeaf(0, l, width: 50, veins: 6) } }
        tulip(-262, 290, 1.0, -0.28, .diamonds(50)); tulip(262, 300, 1.0, 0.28, .diamonds(50)); tulip(-134, 180, 1.0, -0.1, .scales(50)); tulip(134, 170, 1.0, 0.1, .scales(50)); tulip(0, 300, 1.15, 0, .hearts(60))
        // A round vase with a pattern in bands.
        let vase = even([p(0, 640), p(110, 645), p(120, 690), p(215, 780), p(180, 910), p(90, 945), p(0, 948)])
        c.shape(vase, width: 10)
        c.inside(vase, width: 10) {
            for y: CGFloat in [696, 756, 848] { c.segment(p(-260, y), p(260, y), width: bold) }
            for i in -4...4 { c.bloom(CGFloat(i) * 78 + 0, 802, 40); c.dot(CGFloat(i) * 46, 726, 17); c.shape(petal(0, 80, width: 26, round: 0.4).copy(using: [CGAffineTransform(translationX: CGFloat(i) * 52, y: 938)])!) }
        }
    }
    c.placed(140, 780) { c.shape(heart(-20, 70, width: 46), width: bold); c.shape(heart(4, 50, width: 24)) }
    c.placed(860, 780) { c.shape(heart(-20, 70, width: 46), width: bold); c.shape(heart(4, 50, width: 24)) }
}

private func tree(_ c: CGContext) {
    // A trunk that branches into swirls, a crown of big round leaves and hanging hearts.
    let crown = CGMutablePath()
    crown.addPath(scallops(330, count: 13, depth: 34, at: p(500, 370)))
    c.shape(crown, width: 10)
    c.inside(crown, width: 10) { c.fill(.feathers(92), in: CGRect(x: 100, y: 0, width: 800, height: 760)) }
    let trunk = CGMutablePath()
    smooth(trunk, [p(330, 905), p(430, 860), p(455, 740), p(440, 610), p(350, 520), p(270, 480)])
    trunk.addLine(to: p(285, 455)); smooth(trunk, [p(285, 455), p(380, 490), p(465, 560), p(480, 440), p(470, 340)])
    trunk.addLine(to: p(505, 335)); smooth(trunk, [p(505, 335), p(520, 450), p(530, 560), p(620, 480), p(715, 445)])
    trunk.addLine(to: p(728, 472)); smooth(trunk, [p(728, 472), p(640, 525), p(560, 620), p(550, 740), p(575, 860), p(670, 905)])
    trunk.closeSubpath()
    c.shape(trunk, width: 10)
    c.inside(trunk, width: 10) { for x: CGFloat in [470, 500, 530] { c.lines(curve([p(x + (x - 500) * 1.8, 910), p(x, 760), p(x - 4, 600), p(500 + (x - 500) * 0.4, 440)])) } }
    c.dot(500, 720, 26, width: bold); c.dot(500, 720, 12)
    for (x, y, r) in [(300, 250, 60), (500, 180, 66), (700, 250, 60), (240, 390, 46), (760, 380, 46), (400, 380, 44), (610, 370, 44)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r * 1.05, width: bold); c.bloom(x, y, r * 0.9, petals: 7) }
    c.meadow(900)
    c.placed(170, 860) { c.shape(petal(-20, 90, width: 40, round: 1), width: bold); c.bloom(0, -40, 28) }
    c.bloom(830, 820, 56, petals: 8); c.segment(p(830, 876), p(830, 912), width: bold)
    c.shape(cloud(115, 90, 150), width: bold); c.shape(cloud(890, 90, 150), width: bold)
}

private func mushrooms(_ c: CGContext) {
    func mushroom(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ cap: ArtPattern, _ stem: ArtPattern) {
        c.patch(blob([p(x - w * 0.2, y - 10), p(x + w * 0.2, y - 10), p(x + w * 0.19, y + h * 0.5), p(x + w * 0.28, y + h), p(x, y + h + 14), p(x - w * 0.28, y + h), p(x - w * 0.19, y + h * 0.5)]), stem)
        let skirt = oval(x, y, w * 0.72, w * 0.14)
        c.shape(skirt, width: bold); c.inside(skirt, width: bold) { for i in -7...7 { c.segment(p(x + CGFloat(i) * w * 0.05, y - w * 0.15), p(x + CGFloat(i) * w * 0.11, y + w * 0.15)) } }
        let top = CGMutablePath()
        top.move(to: p(x - w * 0.76, y)); top.addCurve(to: p(x + w * 0.76, y), control1: p(x - w * 0.72, y - w * 1.05), control2: p(x + w * 0.72, y - w * 1.05)); top.addQuadCurve(to: p(x - w * 0.76, y), control: p(x, y - w * 0.18)); top.closeSubpath()
        c.patch(top, cap)
    }
    for (x, a, l) in [(110, -0.12, 420), (170, 0.12, 330), (890, 0.12, 420), (830, -0.12, 330)] as [(CGFloat, CGFloat, CGFloat)] { c.placed(x, 940, angle: a) { c.veinedLeaf(0, l, width: 46, veins: 6) } }
    mushroom(500, 420, 380, 480, .flowers(116), .feathers(62))
    mushroom(230, 660, 210, 250, .dots(66), .stripes(28, angle: 0))
    mushroom(770, 640, 230, 270, .hearts(74), .stripes(30, angle: 0))
    c.meadow(910)
    // A little snail and a sun.
    c.dot(140, 150, 62, width: bold); c.around(12, at: p(140, 150)) { c.shape(petal(68, 116, width: 18, round: 0.2), width: bold) }; c.around(6, at: p(140, 150)) { c.shape(petal(12, 56, width: 18, round: 0.7)) }
    c.placed(860, 180, angle: 0.3) { for side: CGFloat in [1, -1] { c.placed(0, 0, angle: side * 0.9) { c.shape(petal(0, 105, width: 48, round: 0.9), width: bold); c.shape(petal(36, 84, width: 20, round: 0.9)) }; c.placed(0, 0, angle: side * 2.1) { c.shape(petal(0, 80, width: 38, round: 0.9), width: bold) } }; c.shape(oval(0, 0, 10, 52), width: bold) }
}

private func cactus(_ c: CGContext) {
    // Three-armed, ribbed, with flowers, in a painted pot.
    for (points, width) in [([p(500, 560), p(330, 560), p(265, 500), p(260, 380)], 100), ([p(500, 500), p(670, 490), p(735, 430), p(740, 300)], 100)] as [([CGPoint], CGFloat)] {
        let arm = curve(points).copy(strokingWithWidth: width, lineCap: .round, lineJoin: .round, miterLimit: 1)
        c.saveGState(); c.setLineWidth(bold * 2); c.addPath(arm); c.strokePath(); c.setFillColor(UIColor.white.cgColor); c.addPath(arm); c.fillPath(); c.restoreGState()
        c.lines(curve(points).copy(strokingWithWidth: width * 0.36, lineCap: .round, lineJoin: .round, miterLimit: 1))
        for q in points.dropFirst() { c.dot(q.x, q.y, 12) }
    }
    let column = box(400, 130, 200, 600, corner: 100)
    c.shape(column, width: bold)
    c.inside(column, width: bold) { for x: CGFloat in [460, 540] { c.segment(p(x, 130), p(x, 730)) }; for i in 0..<7 { for x: CGFloat in [430, 500, 570] { c.shape(star(x, 270 + CGFloat(i) * 66, 15)) } } }
    c.bloom(500, 120, 84, petals: 8); c.bloom(262, 325, 60, petals: 7); c.bloom(742, 245, 60, petals: 7); c.bloom(396, 390, 38, petals: 5)
    c.patch(polygon([p(310, 740), p(690, 740), p(640, 940), p(360, 940)]), .diamonds(76))
    c.shape(box(285, 685, 430, 76, corner: 16), width: bold)
    for i in 0..<8 { let x = 322 + CGFloat(i) * 51; c.shape(i.isMultiple(of: 2) ? oval(x, 723, 18, 18) : polygon([p(x, 698), p(x + 20, 723), p(x, 748), p(x - 20, 723)])) }
    c.patch(blob([p(50, 900), p(150, 830), p(260, 900), p(250, 950), p(60, 950)]), .scales(48)); c.patch(blob([p(740, 900), p(850, 820), p(950, 900), p(940, 950), p(750, 950)]), .scales(48))
    c.dot(130, 150, 70, width: bold); c.around(14, at: p(130, 150)) { c.shape(petal(78, 118, width: 16, round: 0.1)) }; c.dot(130, 150, 42)
    c.shape(cloud(860, 110, 170), width: bold)
}

private func leaf(_ c: CGContext) {
    // One large leaf; each section between its veins has another pattern.
    let shape = petal(0, 900, width: 420, round: 0.15)
    c.placed(500, 950) {
        c.shape(shape, width: 10)
        let patterns: [ArtPattern] = [.scales(58), .diamonds(60), .flowers(84), .stripes(32, angle: 0.5), .honeycomb(60), .dots(54)]
        for side: CGFloat in [1, -1] {
            for i in 0..<6 {
                let y = -60 - CGFloat(i) * 128
                let section = polygon([p(0, y), p(side * 420, y - 210), p(side * 420, y - 338), p(0, y - 128)])
                c.saveGState(); c.addPath(shape); c.clip(); c.patch(section, patterns[(i + (side > 0 ? 0 : 3)) % 6]); c.restoreGState()
            }
        }
        c.lines(shape, width: 10)
        c.shape(polygon([p(-15, 40), p(-9, -500), p(0, -890), p(9, -500), p(15, 40)]), width: bold)
    }
    c.placed(170, 230, angle: -0.5) { c.veinedLeaf(-90, 90, width: 50, veins: 3) }; c.placed(840, 220, angle: 0.5) { c.veinedLeaf(-90, 90, width: 50, veins: 3) }
    c.bloom(120, 860, 64, petals: 8); c.bloom(880, 860, 64, petals: 8)
    c.placed(810, 80) { c.shape(oval(0, 0, 40, 30), width: bold); c.segment(p(0, -30), p(0, 30)); for side: CGFloat in [1, -1] { c.dot(side * 18, 0, 7) } ; c.dot(-46, 0, 14, width: bold) }
}

private func sunflower(_ c: CGContext) {
    c.placed(500, 640) { c.shape(polygon([p(-20, 0), p(20, 0), p(26, 288), p(-26, 288)]), width: bold); c.placed(18, 210, angle: 1.0) { c.veinedLeaf(0, 300, width: 86, veins: 5) }; c.placed(-18, 230, angle: -1.0) { c.veinedLeaf(0, 300, width: 86, veins: 5) } }
    let middle = p(500, 380)
    c.around(18, offset: 0.5, at: middle) { c.shape(petal(150, 350, width: 50, round: 0.1), width: bold); c.lines(petal(190, 320, width: 20, round: 0.1)) }
    c.around(18, at: middle) { c.shape(petal(140, 316, width: 48, round: 0.1), width: bold); c.segment(p(0, -190), p(0, -270)) }
    c.dot(middle.x, middle.y, 182, width: 10)
    // Seeds in crossing spirals.
    c.inside(oval(middle.x, middle.y, 182, 182), width: 10) {
        for turn: CGFloat in [1, -1] { for i in 0..<16 { let a = CGFloat(i) * .pi / 8; c.lines(curve((0...8).map { k in let r = 60 + CGFloat(k) * 17, b = a + turn * CGFloat(k) * 0.13; return p(middle.x + cos(b) * r, middle.y + sin(b) * r) })) } }
        c.dot(middle.x, middle.y, 62, width: bold); c.around(8, at: middle) { c.shape(petal(16, 58, width: 18, round: 0.7)) }; c.dot(middle.x, middle.y, 16)
    }
    c.meadow(920)
    // A visiting bee.
    c.placed(860, 740, angle: -0.25) { for side: CGFloat in [-0.5, 0.35] { c.placed(8, -30, angle: side) { c.shape(petal(0, 84, width: 34, round: 1), width: bold) } }; c.patch(oval(0, 0, 66, 42), .stripes(32, angle: 0)); c.dot(-66, 0, 28, width: bold); c.ink(oval(-74, -4, 5, 5)) }
    c.shape(cloud(130, 110, 170), width: bold)
}

private func shell(_ c: CGContext) {
    // A fan shell with ribs and bands, starfish, a sea snail and pearls.
    let fan = p(500, 720), outline = CGMutablePath()
    outline.move(to: p(440, 720))
    for i in 0...10 {
        let a = .pi * 1.06 + CGFloat(i) * .pi * 0.088, b = a - .pi * 0.044, r: CGFloat = 430
        let to = p(fan.x + cos(a) * r, fan.y + sin(a) * r)
        if i == 0 { outline.addLine(to: to) } else { outline.addQuadCurve(to: to, control: p(fan.x + cos(b) * (r + 76), fan.y + sin(b) * (r + 76))) }
    }
    outline.addLine(to: p(560, 720)); outline.closeSubpath()
    c.shape(outline, width: 10)
    c.inside(outline, width: 10) {
        for step in 1...5 { c.ring(70 + CGFloat(step) * 72, at: fan) }
        for i in 1..<10 { let a = .pi * 1.06 + CGFloat(i) * .pi * 0.088; c.segment(fan, p(fan.x + cos(a) * 540, fan.y + sin(a) * 540), width: bold) }
        for i in 0..<10 { let a = .pi * 1.06 + (CGFloat(i) + 0.5) * .pi * 0.088; c.dot(fan.x + cos(a) * 394, fan.y + sin(a) * 394, 22); c.dot(fan.x + cos(a) * 250, fan.y + sin(a) * 250, 15) }
    }
    c.shape(blob([p(380, 700), p(500, 670), p(620, 700), p(640, 770), p(500, 800), p(360, 770)]), width: bold)
    for x: CGFloat in [420, 473, 527, 580] { c.dot(x, 735, 19) }
    c.patch(blob([p(60, 885), p(250, 830), p(500, 860), p(750, 830), p(940, 885), p(910, 950), p(90, 950)]), .waves(46))
    c.placed(160, 800, angle: 0.2) { c.shape(star(0, 0, 100), width: bold); c.shape(star(0, 0, 58)); c.dot(0, 0, 18) }
    c.placed(850, 790) { c.dot(0, 0, 78, width: bold); c.dot(-8, 6, 54, width: bold); c.dot(-14, 10, 32, width: bold); c.dot(-18, 14, 14); for i in 0..<10 { let a = CGFloat(i) * .pi / 5; c.segment(p(cos(a) * 78, sin(a) * 78), p(-8 + cos(a) * 54, 6 + sin(a) * 54)) } }
    c.sprinkle([(80, 120, 40), (170, 60, 22), (920, 120, 40), (830, 60, 22), (70, 330, 26), (930, 330, 26)])
}

private func cupcake(_ c: CGContext) {
    c.centered {
        // Three swirls of icing with sprinkles, a cherry, and a pleated paper cup.
        c.patch(polygon([p(-250, 590), p(250, 590), p(190, 910), p(-190, 910)]), .stripes(48, angle: 0))
        for y: CGFloat in [660, 860] { for i in -3...3 { c.dot(CGFloat(i) * 60, y, 18, width: bold) } }
        for (y, w, h) in [(520, 300, 100), (390, 230, 92), (275, 155, 82)] as [(CGFloat, CGFloat, CGFloat)] {
            let swirl = blob([p(-w, y + 20), p(-w * 0.8, y - h * 0.7), p(0, y - h), p(w * 0.8, y - h * 0.7), p(w, y + 20), p(w * 0.7, y + h * 0.8), p(0, y + h), p(-w * 0.7, y + h * 0.8)])
            c.shape(swirl, width: bold)
            c.inside(swirl, width: bold) {
                c.lines(curve([p(-w, y + 34), p(-w * 0.3, y + 50), p(w * 0.4, y + 20), p(w, y - 40)]))
                c.lines(curve([p(-w, y - 20), p(-w * 0.3, y), p(w * 0.4, y - 30), p(w * 0.9, y - 80)]))
                for i in 0..<Int(w / 32) { let x = -w * 0.8 + CGFloat(i) * w * 1.6 / (w / 32 - 1); c.placed(x, y + (i.isMultiple(of: 2) ? 56 : -46) * (1 - abs(x) / w * 0.5), angle: CGFloat(i) * 0.9) { c.shape(box(-19, -9, 38, 18, corner: 9)) } }
            }
        }
        c.dot(0, 150, 62, width: bold); c.shape(blob([p(-34, 130), p(-14, 108), p(6, 112), p(-14, 134)])); c.lines(curve([p(4, 94), p(24, 50), p(80, 24)]), width: bold)
        c.placed(66, 34, angle: 1.7) { c.veinedLeaf(0, 105, width: 26, veins: 2) }
        c.shape(oval(0, 928, 300, 34), width: bold); c.patch(polygon([p(-196, 880), p(196, 880), p(190, 912), p(-190, 912)]), .stripes(40, angle: 0))
    }
    for (x, y, k) in [(110, 160, 60), (190, 330, 36), (90, 520, 44), (890, 160, 60), (820, 330, 36), (910, 520, 44), (110, 780, 50), (890, 780, 50)] as [(CGFloat, CGFloat, CGFloat)] { c.placed(x, y) { c.shape(heart(-k * 0.6, k * 0.7, width: k * 0.8), width: bold); c.shape(heart(-k * 0.2, k * 0.42, width: k * 0.4)) } }
}

private func iceCream(_ c: CGContext) {
    c.centered {
        c.patch(polygon([p(-165, 540), p(165, 540), p(0, 965)]), .diamonds(66))
        for (x, y, pattern) in [(-115, 430, ArtPattern.scales(56)), (115, 430, .flowers(84)), (0, 265, .hearts(76))] {
            let x = CGFloat(x), y = CGFloat(y)
            c.patch(oval(x, y, 142, 138), pattern)
            let drip = CGMutablePath(); drip.move(to: p(x - 150, y + 60))
            for i in 0..<5 { let left = x - 150 + CGFloat(i) * 60, low = y + (i.isMultiple(of: 2) ? 150 : 116); drip.addCurve(to: p(left + 60, y + 60), control1: p(left + 4, low), control2: p(left + 56, low)) }
            drip.addQuadCurve(to: p(x - 150, y + 60), control: p(x, y + 100)); drip.closeSubpath()
            c.shape(drip, width: bold)
        }
        c.shape(box(-196, 536, 392, 50, corner: 24), width: bold); for i in -4...4 { c.dot(CGFloat(i) * 42, 561, 13) }
        // Wafer, cherry and a little umbrella.
        c.placed(120, 160, angle: 0.4) { c.patch(box(-28, -130, 56, 180, corner: 6), .bricks(28)) }
        c.dot(-10, 108, 48, width: bold); c.lines(curve([p(-6, 64), p(10, 30), p(50, 20)]), width: bold); c.dot(-24, 94, 13)
        c.placed(-95, 170, angle: -0.5) { c.segment(p(0, 0), p(0, -130), width: bold); let shade = CGMutablePath(); shade.move(to: p(-95, -90)); shade.addQuadCurve(to: p(95, -90), control: p(0, -220)); shade.closeSubpath(); c.shape(shade, width: bold); c.inside(shade, width: bold) { for x: CGFloat in [-60, -20, 20, 60] { c.segment(p(0, -160), p(x, -88)) } } }
    }
    for (x, y, r) in [(120, 180, 60), (880, 220, 66), (110, 700, 66), (890, 700, 66), (230, 880, 46), (770, 880, 46)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, width: bold); c.around(8, at: p(x, y)) { c.shape(petal(r * 0.24, r * 0.92, width: r * 0.26, round: 0.8)) }; c.dot(x, y, r * 0.22) }
}

private func balloon(_ c: CGContext) {
    let hull = symmetric(p(0, 50), [(p(210, 50), p(330, 200), p(320, 350)), (p(310, 500), p(160, 600), p(90, 700)), (p(50, 706), p(20, 706), p(0, 706))])
    c.centered {
        c.shape(hull, width: 10)
        c.inside(hull, width: 10) {
            // Gores with patterns, a band of flowers around the middle.
            let edges: [CGFloat] = [-340, -205, -72, 72, 205, 340]
            for i in 0..<5 {
                let gore = CGMutablePath(); let a = edges[i], b = edges[i + 1]
                gore.move(to: p(0, 40)); gore.addCurve(to: p(a * 0.27, 720), control1: p(a * 1.2, 130), control2: p(a * 1.3, 480)); gore.addLine(to: p(b * 0.27, 720)); gore.addCurve(to: p(0, 40), control1: p(b * 1.3, 480), control2: p(b * 1.2, 130)); gore.closeSubpath()
                c.patch(gore, [.scales(56), .diamonds(58), .hearts(74), .diamonds(58), .scales(56)][i])
            }
            let band = blob([p(-360, 300), p(0, 350), p(360, 300), p(360, 410), p(0, 465), p(-360, 410)])
            c.shape(band, width: bold)
            c.inside(band, width: bold) { for i in -4...4 { let x = CGFloat(i) * 78; c.bloom(x, 406 - x * x * 0.00045, 38, petals: 6) } }
        }
        for side: CGFloat in [1, -1] { c.segment(p(side * 88, 704), p(side * 74, 800), width: bold); c.segment(p(side * 30, 706), p(side * 28, 800), width: bold) }
        c.patch(polygon([p(-92, 800), p(92, 800), p(72, 930), p(-72, 930)]), .bricks(34))
        c.shape(box(-102, 784, 204, 34, corner: 14), width: bold)
        for side: CGFloat in [1, -1] { c.placed(side * 112, 850) { c.shape(petal(-40, 30, width: 22, round: 1), width: bold) } }
    }
    c.shape(cloud(140, 160, 210), width: bold); c.shape(cloud(870, 130, 190), width: bold); c.shape(cloud(150, 760, 230), width: bold); c.shape(cloud(850, 800, 240), width: bold)
    for (x, y) in [(110, 480), (190, 540), (890, 460), (830, 540)] as [(CGFloat, CGFloat)] { c.lines(curve([p(x - 40, y - 12), p(x - 18, y - 24), p(x, y), p(x + 18, y - 24), p(x + 40, y - 12)]), width: bold) }
}

private func house(_ c: CGContext) {
    c.patch(box(650, 150, 86, 200), .bricks(40)); c.shape(box(634, 130, 118, 34, corner: 6), width: bold)
    for (x, y, r) in [(705, 90, 26), (750, 50, 34)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, width: bold) }
    c.patch(box(200, 440, 600, 460), .bricks(64))
    c.patch(polygon([p(500, 130), p(870, 460), p(130, 460)]), .scales(66))
    c.shape(polygon([p(500, 96), p(910, 462), p(872, 490), p(500, 156), p(128, 490), p(90, 462)]), width: bold)
    c.dot(500, 340, 68, width: bold); c.around(8, at: p(500, 340)) { c.shape(petal(16, 62, width: 20, round: 0.7)) }; c.dot(500, 340, 16)
    for x: CGFloat in [300, 700] {
        c.shape(box(x - 66, 540, 132, 140), width: bold); c.segment(p(x - 66, 610), p(x + 66, 610), width: bold); c.segment(p(x, 540), p(x, 680), width: bold)
        for side: CGFloat in [1, -1] { c.shape(blob([p(x + side * 64, 542), p(x + side * 6, 542), p(x + side * 30, 590), p(x + side * 62, 640)])) }
        c.shape(box(x - 80, 684, 160, 44, corner: 8), width: bold); for i in -1...1 { c.bloom(x + CGFloat(i) * 48, 676, 26, petals: 6) }
    }
    let door = CGMutablePath(); door.move(to: p(425, 900)); door.addLine(to: p(425, 660)); door.addArc(center: p(500, 660), radius: 75, startAngle: .pi, endAngle: 0, clockwise: false); door.addLine(to: p(575, 900)); door.closeSubpath()
    c.shape(door, width: 12); c.shape(box(448, 740, 104, 60, corner: 6)); c.shape(box(448, 818, 104, 60, corner: 6)); c.placed(500, 700) { c.shape(heart(-26, 48, width: 34), width: bold) }
    c.dot(556, 812, 8)
    c.meadow(895)
    for x: CGFloat in [95, 905] { c.shape(box(x - 14, 760, 28, 150), width: bold); c.shape(scallops(62, count: 8, depth: 14, at: p(x, 700)), width: bold); for (dx, dy) in [(0, 0), (-32, -22), (32, -18), (-24, 32), (28, 32)] as [(CGFloat, CGFloat)] { c.dot(x + dx, 700 + dy, 13) } }
    c.shape(cloud(160, 150, 190), width: bold); c.shape(cloud(890, 260, 150), width: bold)
}

private func teapot(_ c: CGContext) {
    c.patch(blob([p(270, 560), p(190, 520), p(130, 400), p(60, 330), p(120, 300), p(210, 350), p(270, 430), p(330, 460)]), .stripes(40, angle: 0.6))
    let handle = curve([p(730, 430), p(880, 400), p(920, 520), p(860, 640), p(710, 670)]).copy(strokingWithWidth: 56, lineCap: .round, lineJoin: .round, miterLimit: 1)
    c.saveGState(); c.setLineWidth(bold * 2); c.addPath(handle); c.strokePath(); c.setFillColor(UIColor.white.cgColor); c.addPath(handle); c.fillPath(); c.restoreGState()
    for (x, y) in [(800, 408), (870, 425), (905, 500), (890, 585), (840, 640), (770, 665)] as [(CGFloat, CGFloat)] { c.dot(x, y, 14) }
    let pot = blob([p(500, 320), p(670, 360), p(770, 500), p(750, 690), p(620, 790), p(500, 800), p(380, 790), p(250, 690), p(230, 500), p(330, 360)])
    c.patch(pot, .lattice(82))
    c.dot(500, 560, 158, width: bold); c.around(12, at: p(500, 560)) { c.shape(petal(70, 152, width: 34, round: 0.6), width: bold); c.shape(petal(92, 134, width: 14, round: 0.6)) }; c.dot(500, 560, 74, width: bold); c.bloom(500, 560, 64, petals: 8)
    let lid = CGMutablePath(); lid.move(to: p(350, 345)); lid.addQuadCurve(to: p(650, 345), control: p(500, 170)); lid.addQuadCurve(to: p(350, 345), control: p(500, 390)); lid.closeSubpath()
    c.patch(lid, .scales(48)); c.dot(500, 222, 32, width: bold); c.dot(500, 222, 14)
    c.shape(blob([p(370, 780), p(500, 800), p(630, 780), p(660, 840), p(500, 860), p(340, 840)]), width: bold)
    // Two cups and curls of steam.
    for x: CGFloat in [140, 860] {
        let cup = CGMutablePath(); cup.move(to: p(x - 88, 760)); cup.addCurve(to: p(x + 88, 760), control1: p(x - 80, 930), control2: p(x + 80, 930)); cup.closeSubpath()
        c.patch(cup, .dots(46)); c.shape(oval(x, 760, 88, 22), width: bold); c.shape(oval(x, 906, 116, 26), width: bold)
        for dx: CGFloat in x < 500 ? [-26, 26] : [] { c.shape(blob([p(x + dx, 726), p(x + dx + 22, 690), p(x + dx - 4, 650), p(x + dx + 14, 610), p(x + dx - 20, 652), p(x + dx + 2, 690)])) }
    }
    for (x, y, k) in [(150, 150, 54), (300, 110, 38), (700, 120, 38), (850, 170, 54), (500, 70, 44)] as [(CGFloat, CGFloat, CGFloat)] { c.placed(x, y) { c.shape(heart(-k * 0.6, k * 0.7, width: k * 0.8), width: bold); c.shape(heart(-k * 0.2, k * 0.42, width: k * 0.4)) } }
}

private func umbrella(_ c: CGContext) {
    // Panels with patterns, a curved handle, rain and puddles.
    let tip = p(500, 130)
    c.shape(polygon([p(488, 300), p(512, 300), p(512, 800), p(488, 800)]), width: bold)
    let hook = curve([p(500, 790), p(500, 860), p(450, 905), p(400, 880), p(392, 830)]).copy(strokingWithWidth: 34, lineCap: .round, lineJoin: .round, miterLimit: 1)
    c.saveGState(); c.setLineWidth(bold * 2); c.addPath(hook); c.strokePath(); c.setFillColor(UIColor.white.cgColor); c.addPath(hook); c.fillPath(); c.restoreGState()
    let xs: [CGFloat] = [90, 230, 400, 600, 770, 910], ys: [CGFloat] = [500, 530, 545, 545, 530, 500]
    let patterns: [ArtPattern] = [.scales(54), .hearts(70), .flowers(92), .diamonds(60), .scales(54)]
    for i in 0..<5 {
        let panel = CGMutablePath(), bend = { (x: CGFloat) in p(500 + (x - 500) * 0.82, 230) }
        panel.move(to: tip); panel.addQuadCurve(to: p(xs[i], ys[i]), control: bend(xs[i])); panel.addQuadCurve(to: p(xs[i + 1], ys[i + 1]), control: p((xs[i] + xs[i + 1]) / 2, 445)); panel.addQuadCurve(to: tip, control: bend(xs[i + 1])); panel.closeSubpath()
        c.patch(panel, patterns[i])
    }
    c.shape(petal(-10, 60, width: 14, round: 0.2).copy(using: [CGAffineTransform(translationX: 500, y: 130)])!, width: bold)
    for (x, y, r) in [(90, 120, 26), (200, 200, 22), (260, 80, 24), (740, 80, 24), (810, 200, 22), (910, 120, 26), (130, 330, 20), (880, 330, 20), (180, 640, 28), (290, 730, 24), (120, 780, 24), (320, 610, 20), (650, 640, 28), (760, 720, 24), (880, 650, 28), (640, 790, 22), (840, 810, 22)] as [(CGFloat, CGFloat, CGFloat)] { c.placed(x, y) { c.shape(teardrop(-r, r * 1.7, width: r), width: bold); c.dot(0, r * 0.1, r * 0.4) } }
    for (x, w) in [(210, 170), (760, 200)] as [(CGFloat, CGFloat)] { c.shape(oval(x, 915, w, 42), width: bold); c.shape(oval(x, 915, w * 0.68, 26)); c.shape(oval(x, 915, w * 0.34, 12)) }
}

private func guitar(_ c: CGContext) {
    c.placed(500, 500, angle: 0.32) {
        let body = even([p(0, -20), p(125, 0), p(165, 90), p(120, 180), p(200, 290), p(190, 420), p(90, 480), p(0, 486)])
        c.patch(body, .flowers(98))
        c.dot(0, 170, 92, width: bold); c.around(20, at: p(0, 170)) { c.segment(p(0, -66), p(0, -92)) }; c.dot(0, 170, 66, width: bold); c.around(8, at: p(0, 170)) { c.shape(petal(14, 60, width: 20, round: 0.6)) }
        c.shape(box(-34, -350, 68, 440), width: bold)
        for i in 0..<10 { c.segment(p(-34, -310 + CGFloat(i) * 40), p(34, -310 + CGFloat(i) * 40)) }
        for i in [1, 3, 5, 8] { c.dot(0, -290 + CGFloat(i) * 40, 9) }
        c.shape(blob([p(-40, -345), p(-62, -400), p(-52, -470), p(0, -485), p(52, -470), p(62, -400), p(40, -345)]), width: bold)
        for side: CGFloat in [1, -1] { for i in 0..<3 { c.dot(side * 82, -385 - CGFloat(i) * 36, 14, width: bold) } }
        c.placed(0, -385) { c.shape(heart(-10, 62, width: 32)) }
        c.shape(box(-78, 330, 156, 44, corner: 12), width: bold); for i in -2...2 { c.dot(CGFloat(i) * 28, 352, 8) }
    }
    func note(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
        c.placed(x, y, scale: s) { c.shape(polygon([p(20, -120), p(110, -140), p(110, -104), p(20, -84)]), width: bold); c.segment(p(20, -110), p(20, 0), width: bold); c.segment(p(110, -130), p(110, -20), width: bold); c.placed(0, 0, angle: -0.3) { c.shape(oval(0, 0, 28, 20), width: bold) }; c.placed(90, -20, angle: -0.3) { c.shape(oval(0, 0, 28, 20), width: bold) } }
    }
    note(120, 270, 1.2); note(195, 490, 0.9); note(800, 560, 1.2); note(820, 860, 0.9)
    c.bloom(120, 700, 74, petals: 8); c.bloom(880, 130, 60, petals: 8); c.bloom(360, 100, 50); c.bloom(110, 900, 50); c.bloom(900, 320, 44)
}

private func snowGlobe(_ c: CGContext) {
    c.shape(oval(500, 420, 350, 350), width: 10)
    c.inside(oval(500, 420, 350, 350), width: 10) {
        c.patch(blob([p(100, 640), p(300, 590), p(500, 620), p(700, 590), p(900, 640), p(900, 820), p(100, 820)]), .scales(72))
        // A decorated tree, a snowman and falling snow.
        c.shape(box(330, 620, 50, 50), width: bold)
        for (y, w, h, pattern) in [(630, 150, 150, ArtPattern.scales(44)), (530, 120, 130, .diamonds(42)), (440, 88, 130, .scales(40))] { let y = CGFloat(y), w = CGFloat(w), h = CGFloat(h); c.patch(polygon([p(355, y - h), p(355 + w, y), p(355 - w, y)]), pattern) }
        c.shape(star(355, 296, 40), width: bold)
        c.dot(640, 590, 100, width: bold); c.dot(640, 440, 70, width: bold)
        for y: CGFloat in [550, 595, 640] { c.dot(640, y, 13) }
        c.patch(blob([p(574, 488), p(640, 508), p(706, 488), p(712, 520), p(640, 542), p(568, 520)]), .stripes(26, angle: 0))
        for side: CGFloat in [1, -1] { c.ink(oval(640 + side * 24, 424, 8, 8)); c.lines(curve([p(640 + side * 92, 560), p(640 + side * 150, 510), p(640 + side * 175, 470)]), width: bold) }
        c.shape(polygon([p(636, 440), p(576, 456), p(640, 456)]), width: bold); c.lines(curve([p(618, 474), p(642, 484), p(666, 472)]), width: bold)
        c.shape(box(582, 352, 116, 26, corner: 8), width: bold); c.shape(box(604, 268, 72, 86), width: bold); c.shape(box(604, 326, 72, 26), width: bold)
        for (x, y, r) in [(500, 160, 44), (250, 260, 32), (740, 230, 40), (460, 260, 24), (580, 200, 20), (330, 170, 26), (780, 380, 24), (500, 400, 26), (210, 400, 24), (650, 140, 22)] as [(CGFloat, CGFloat, CGFloat)] { c.around(6, at: p(x, y)) { c.shape(petal(r * 0.2, r, width: r * 0.28)) } }
    }
    c.patch(polygon([p(235, 730), p(765, 730), p(840, 925), p(160, 925)]), .lattice(80))
    c.shape(box(215, 704, 570, 52, corner: 22), width: bold); for i in 0..<10 { c.dot(256 + CGFloat(i) * 54, 730, 14) }
    c.shape(box(135, 890, 730, 58, corner: 24), width: bold); for i in 0..<11 { c.dot(190 + CGFloat(i) * 62, 919, 15) }
    c.shape(box(400, 790, 200, 78, corner: 24), width: bold); for i in 0..<3 { c.shape(star(445 + CGFloat(i) * 55, 830, 24)) }
    c.sprinkle([(80, 90, 40), (170, 60, 20), (920, 90, 40), (830, 60, 20), (70, 640, 30), (930, 640, 30)], stars: true)
}
