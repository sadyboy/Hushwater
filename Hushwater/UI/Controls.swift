import SpriteKit

/// Anything that can be tapped. The scene does the hit testing, so scrolling and pressing never fight.
class PressNode: SKNode {
    var hit = CGSize(width: 44, height: 44)
    var isOn = true
    var onTap: (() -> Void)?

    func contains(_ point: CGPoint, from scene: SKScene) -> Bool {
        let local = convert(point, from: scene)
        return abs(local.x) <= hit.width / 2 && abs(local.y) <= hit.height / 2
    }

    func setPressed(_ pressed: Bool) {
        removeAction(forKey: "press")
        let scale = SKAction.scale(to: pressed ? 0.95 : 1, duration: 0.09)
        scale.timingMode = .easeOut
        run(scale, withKey: "press")
    }

    func announce(_ text: String) {
        isAccessibilityElement = true
        accessibilityLabel = text
        accessibilityTraits = .button
    }
}

final class TextButton: PressNode {

    convenience init(_ title: String, size: CGSize, fill: UIColor = Ink.coral, ink: UIColor = Ink.ink,
                     icon: String? = nil, seed: Int = 3, onTap: @escaping () -> Void) {
        self.init()
        self.onTap = onTap
        hit = CGSize(width: size.width, height: max(44, size.height))

        let shade = Make.paper(size, Ink.ink.withAlphaComponent(0.28), seed: seed)
        shade.position = CGPoint(x: 2, y: -4)
        addChild(shade)
        addChild(Make.paper(size, fill, seed: seed))

        let label = Make.label(title, Face.bold, 17, ink, align: .center, vertical: .center)
        addChild(label)
        if let icon = icon {
            Make.fit(label, size.width - 54)
            let picture = Make.sprite(icon, width: 20)
            let total = label.frame.width + 26
            label.position.x = -13
            picture.position.x = total / 2 - 10
            addChild(picture)
        } else {
            Make.fit(label, size.width - 24)
        }
        announce(title)
    }

    func disable() {
        isOn = false
        alpha = 0.5
    }
}

final class IconButton: PressNode {
    convenience init(_ icon: String, label: String, fill: UIColor = Ink.paper, onTap: @escaping () -> Void) {
        self.init()
        self.onTap = onTap
        hit = CGSize(width: 52, height: 52)
        addChild(Make.paper(CGSize(width: 44, height: 44), fill, seed: 12))
        addChild(Make.sprite(icon, width: 22))
        announce(label)
    }
}

/// Tappable wrapper around any drawing.
final class TapArea: PressNode {
    convenience init(_ size: CGSize, label: String, onTap: @escaping () -> Void) {
        self.init()
        hit = size
        self.onTap = onTap
        announce(label)
    }
}

/// Clipped vertical scroller. Content is laid out from the top, with y going down into negatives.
final class ScrollArea: SKNode {
    let content = SKNode()
    private(set) var rect: CGRect = .zero
    private var contentHeight: CGFloat = 0
    private var offset: CGFloat = 0
    private var velocity: CGFloat = 0
    var held = false

    convenience init(rect: CGRect) {
        self.init()
        self.rect = rect
        position = CGPoint(x: rect.minX, y: rect.maxY)
        let crop = SKCropNode()
        let mask = SKSpriteNode(color: .white, size: rect.size)
        mask.position = CGPoint(x: rect.width / 2, y: -rect.height / 2)
        crop.maskNode = mask
        crop.addChild(content)
        addChild(crop)
    }

    func finish(height: CGFloat) {
        contentHeight = height
        move(to: offset)
    }

    private var limit: CGFloat { max(0, contentHeight - rect.height) }

    private func move(to value: CGFloat) {
        offset = min(limit, max(0, value))
        content.position.y = offset
    }

    func drag(_ dy: CGFloat) {
        move(to: offset + dy)
        velocity = velocity * 0.5 + dy * 30
    }

    func grab() {
        held = true
        velocity = 0
    }

    func tick(_ dt: CGFloat) {
        guard !held, abs(velocity) > 4 else { return }
        move(to: offset + velocity * dt)
        velocity *= pow(0.05, dt)
    }
}

/// Small tag with the amount of silver scales.
final class PurseNode: SKNode {
    private let label = Make.label("0", Face.bold, 17, Ink.ink, align: .right, vertical: .center)
    private let back = SKNode()
    private let icon = Make.sprite("i_scale", width: 22)
    private var shown = -1

    /// Origin is the right edge.
    func refresh(animated: Bool = false) {
        if back.parent == nil {
            addChild(back)
            addChild(icon)
            addChild(label)
        }
        let value = Store.shared.data.scales
        guard value != shown else { return }
        shown = value
        label.text = "\(value)"
        label.position.x = -14
        let width = label.frame.width + 56
        back.removeAllChildren()
        let paper = Make.paper(CGSize(width: width, height: 38), Ink.paper, seed: 6)
        paper.position.x = -width / 2
        back.addChild(paper)
        icon.position.x = -width + 22
        isAccessibilityElement = true
        accessibilityLabel = "\(value) silver scales"
        if animated {
            icon.run(.sequence([.scale(to: 1.4, duration: 0.1), .scale(to: 1, duration: 0.2)]))
        }
    }
}
