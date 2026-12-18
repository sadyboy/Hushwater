import UIKit
import SpriteKit

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255
        let g = CGFloat((hex >> 8) & 0xFF) / 255
        let b = CGFloat(hex & 0xFF) / 255
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }

    func mixed(with other: UIColor, _ amount: CGFloat) -> UIColor {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        other.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let t = min(1, max(0, amount))
        return UIColor(red: r1 + (r2 - r1) * t, green: g1 + (g2 - g1) * t,
                       blue: b1 + (b2 - b1) * t, alpha: a1 + (a2 - a1) * t)
    }
}

/// Printing inks. Every colour in the app comes from this tray.
enum Ink {
    static let ink = UIColor(hex: 0x14323D)
    static let deep = UIColor(hex: 0x0E4652)
    static let water = UIColor(hex: 0x1F7A80)
    static let shallow = UIColor(hex: 0x59B3A6)
    static let foam = UIColor(hex: 0xCFE9DC)
    static let paper = UIColor(hex: 0xEEF5E9)
    static let lilac = UIColor(hex: 0xC9C4EA)
    static let peach = UIColor(hex: 0xFFD0AE)
    static let coral = UIColor(hex: 0xFF5A43)
    static let pollen = UIColor(hex: 0xFFC53D)
    static let plum = UIColor(hex: 0x6B3F69)
    static let wood = UIColor(hex: 0x8E5A4F)
    static let mint = UIColor(hex: 0x8FD0B4)
    static let blue = UIColor(hex: 0x3F6FB5)
    static let silver = UIColor(hex: 0xB9CFD2)
    static let night = UIColor(hex: 0x2A2F5B)
}

enum Face {
    static let display = "Caprasimo-Regular"
    static let body = "BricolageGrotesque-Medium"
    static let bold = "BricolageGrotesque-Bold"
}

/// Small deterministic generator so hand-cut edges look the same on every launch.
struct CutRandom: RandomNumberGenerator {
    private var state: UInt64
    init(seed: Int) { state = UInt64(truncatingIfNeeded: seed &* 2654435761 &+ 97) }
    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        var x = state
        x ^= x >> 33
        x = x &* 0xff51afd7ed558ccd
        x ^= x >> 33
        return x
    }
}

@MainActor
enum Make {

    static func label(_ text: String, _ face: String = Face.body, _ size: CGFloat = 16,
                      _ color: UIColor = Ink.ink, width: CGFloat? = nil,
                      align: SKLabelHorizontalAlignmentMode = .left,
                      vertical: SKLabelVerticalAlignmentMode = .top) -> SKLabelNode {
        let node = SKLabelNode(fontNamed: face)
        node.text = text
        node.fontSize = size
        node.fontColor = color
        node.horizontalAlignmentMode = align
        node.verticalAlignmentMode = vertical
        if let width = width {
            node.numberOfLines = 0
            node.lineBreakMode = .byWordWrapping
            node.preferredMaxLayoutWidth = width
        }
        return node
    }

    /// Shrinks a single-line label until it fits.
    static func fit(_ label: SKLabelNode, _ width: CGFloat) {
        let current = label.frame.width
        if current > width, current > 0 { label.fontSize *= width / current }
    }

    /// A rectangle with slightly uneven, hand-cut edges, centred on zero.
    static func cutPath(_ size: CGSize, seed: Int = 1, jitter: CGFloat = 1.6) -> CGPath {
        var random = CutRandom(seed: seed)
        let w = size.width / 2
        let h = size.height / 2
        let corners = [CGPoint(x: -w, y: -h), CGPoint(x: w, y: -h), CGPoint(x: w, y: h), CGPoint(x: -w, y: h)]
        let path = CGMutablePath()
        for index in 0..<4 {
            let a = corners[index]
            let b = corners[(index + 1) % 4]
            let length = hypot(b.x - a.x, b.y - a.y)
            let pieces = max(1, Int(length / 46))
            for piece in 0..<pieces {
                let t = CGFloat(piece) / CGFloat(pieces)
                let dx = CGFloat.random(in: -jitter...jitter, using: &random)
                let dy = CGFloat.random(in: -jitter...jitter, using: &random)
                let x = a.x + (b.x - a.x) * t + dx
                let y = a.y + (b.y - a.y) * t + dy
                if index == 0 && piece == 0 {
                    path.move(to: CGPoint(x: x, y: y))
                } else {
                    path.addLine(to: CGPoint(x: x, y: y))
                }
            }
        }
        path.closeSubpath()
        return path
    }

    static func paper(_ size: CGSize, _ color: UIColor, seed: Int = 1) -> SKShapeNode {
        let node = SKShapeNode(path: cutPath(size, seed: seed))
        node.fillColor = color
        node.strokeColor = .clear
        node.lineWidth = 0
        return node
    }

    static func sprite(_ image: String, width: CGFloat? = nil) -> SKSpriteNode {
        let node = SKSpriteNode(imageNamed: image)
        if let width = width, node.size.width > 0 {
            let ratio = node.size.height / node.size.width
            node.size = CGSize(width: width, height: width * ratio)
        }
        return node
    }

    /// Vertical gradient, first colour at the top.
    static func gradient(_ size: CGSize, _ colors: [UIColor]) -> SKSpriteNode {
        let small = CGSize(width: 4, height: 256)
        let image = UIGraphicsImageRenderer(size: small).image { context in
            let cgColors = colors.map { $0.cgColor } as CFArray
            let space = CGColorSpaceCreateDeviceRGB()
            if let gradient = CGGradient(colorsSpace: space, colors: cgColors, locations: nil) {
                context.cgContext.drawLinearGradient(gradient, start: .zero,
                                                     end: CGPoint(x: 0, y: small.height), options: [])
            }
        }
        let node = SKSpriteNode(texture: SKTexture(image: image))
        node.size = size
        return node
    }

    /// Endless horizontal strip: three tiles that can be scrolled by any offset.
    static func strip(_ image: String, height: CGFloat) -> StripNode {
        StripNode(image: image, height: height)
    }

    static func progress(_ value: CGFloat, width: CGFloat, height: CGFloat = 10,
                         color: UIColor = Ink.coral, track: UIColor = Ink.ink.withAlphaComponent(0.15)) -> SKNode {
        let node = SKNode()
        node.addChild(paper(CGSize(width: width, height: height), track, seed: 4))
        let part = max(0, min(1, value)) * width
        if part > 3 {
            let fill = paper(CGSize(width: part, height: height), color, seed: 9)
            fill.position.x = (part - width) / 2
            node.addChild(fill)
        }
        return node
    }
}

final class StripNode: SKNode {
    private var tiles: [SKSpriteNode] = []
    private var tileWidth: CGFloat = 400

    convenience init(image: String, height: CGFloat) {
        self.init()
        for _ in 0..<4 {
            let tile = SKSpriteNode(imageNamed: image)
            let ratio = tile.size.width / max(1, tile.size.height)
            tile.size = CGSize(width: height * ratio, height: height)
            tile.anchorPoint = CGPoint(x: 0, y: 1)
            tileWidth = tile.size.width
            tiles.append(tile)
            addChild(tile)
        }
        scroll(to: 0)
    }

    func scroll(to offset: CGFloat) {
        var start = (-offset).truncatingRemainder(dividingBy: tileWidth)
        if start > 0 { start -= tileWidth }
        for (index, tile) in tiles.enumerated() {
            // One point of overlap hides seams between tiles.
            tile.position.x = start + CGFloat(index) * (tileWidth - 1)
        }
    }
}
