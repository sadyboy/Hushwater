import SpriteKit

/// A fish assembled from three cut pieces: body, tail and side fin.
final class FishNode: SKNode {
    private let tail = SKNode()
    private let fin = SKNode()
    private(set) var length: CGFloat = 124

    convenience init(_ id: String, length: CGFloat, silhouette: UIColor? = nil) {
        self.init()
        self.length = length
        let puppet = SKNode()
        puppet.setScale(length / 150)
        addChild(puppet)

        let body = SKSpriteNode(imageNamed: "f_" + id)
        body.position.x = 14
        let tailArt = SKSpriteNode(imageNamed: "t_" + id)
        tailArt.anchorPoint = CGPoint(x: 1, y: 0.5)
        tail.position = CGPoint(x: -42, y: -2)
        tail.addChild(tailArt)
        let finArt = SKSpriteNode(imageNamed: "p_" + id)
        finArt.anchorPoint = CGPoint(x: 0.95, y: 0.8)
        fin.position = CGPoint(x: 34, y: -6)
        fin.addChild(finArt)

        puppet.addChild(tail)
        puppet.addChild(body)
        puppet.addChild(fin)

        if let color = silhouette {
            for part in [body, tailArt, finArt] {
                part.color = color
                part.colorBlendFactor = 1
            }
        }
        swim(1)
    }

    /// Tail beat. 1 is a lazy cruise, 4 is panic.
    func swim(_ rate: CGFloat) {
        let beat = TimeInterval(0.42 / max(0.2, rate))
        let close = SKAction.group([.scaleX(to: 0.6, duration: beat), .rotate(toAngle: 0.1, duration: beat)])
        let open = SKAction.group([.scaleX(to: 1, duration: beat), .rotate(toAngle: -0.1, duration: beat)])
        close.timingMode = .easeInEaseOut
        open.timingMode = .easeInEaseOut
        tail.run(.repeatForever(.sequence([close, open])), withKey: "swim")
        let up = SKAction.rotate(toAngle: 0.35, duration: beat * 1.4)
        let down = SKAction.rotate(toAngle: -0.2, duration: beat * 1.4)
        up.timingMode = .easeInEaseOut
        down.timingMode = .easeInEaseOut
        fin.run(.repeatForever(.sequence([up, down])), withKey: "swim")
    }

    func face(_ direction: CGFloat) {
        xScale = direction < 0 ? -1 : 1
    }
}

/// The angler, built from body, head, hat, arm and rod. Origin is the seat.
final class AnglerNode: SKNode {
    let arm = SKNode()
    private let head = SKNode()
    private var hatSprite: SKSpriteNode?
    private var rod: SKSpriteNode?

    convenience init(hat: Int, rod rodID: Int?) {
        self.init()
        let body = SKSpriteNode(imageNamed: "an_body")
        body.position = CGPoint(x: 8, y: 18)
        addChild(body)

        let face = SKSpriteNode(imageNamed: "an_head")
        face.anchorPoint = CGPoint(x: 0.475, y: 0.05)
        head.position = CGPoint(x: -1, y: 56)
        head.addChild(face)
        addChild(head)
        wear(hat)

        let sleeve = SKSpriteNode(imageNamed: "an_arm")
        sleeve.anchorPoint = CGPoint(x: 0.08, y: 0.5)
        arm.position = CGPoint(x: 0, y: 45)
        arm.zRotation = 0.12
        if let rodID = rodID {
            let pole = SKSpriteNode(imageNamed: "rod_\(rodID)")
            pole.anchorPoint = CGPoint(x: 0.1, y: 0.5)
            pole.position = CGPoint(x: 39, y: 1)
            pole.zRotation = 0.42
            arm.addChild(pole)
            rod = pole
        }
        arm.addChild(sleeve)
        addChild(arm)

        let nod = SKAction.sequence([.rotate(toAngle: 0.05, duration: 1.8), .rotate(toAngle: -0.05, duration: 1.8)])
        nod.timingMode = .easeInEaseOut
        head.run(.repeatForever(nod))
    }

    func wear(_ hat: Int) {
        hatSprite?.removeFromParent()
        let sprite = SKSpriteNode(imageNamed: "hat_\(hat)")
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        sprite.position = CGPoint(x: -2, y: 25)
        sprite.zRotation = 0.06
        head.addChild(sprite)
        hatSprite = sprite
    }

    func rodTip(in node: SKNode) -> CGPoint {
        guard let rod = rod else { return .zero }
        return rod.convert(CGPoint(x: 151, y: 0), to: node)
    }
}

@MainActor
enum Effects {

    static func ripple(at point: CGPoint, in parent: SKNode, color: UIColor = Ink.foam, radius: CGFloat = 30) {
        let ring = SKShapeNode(circleOfRadius: radius)
        ring.strokeColor = color
        ring.fillColor = .clear
        ring.lineWidth = 2
        ring.position = point
        ring.setScale(0.1)
        ring.zPosition = 40
        parent.addChild(ring)
        ring.run(.sequence([.group([.scale(to: 1, duration: 0.9), .fadeOut(withDuration: 0.9)]), .removeFromParent()]))
    }

    static func bubbles(at point: CGPoint, in parent: SKNode, count: Int = 6) {
        for index in 0..<count {
            let bubble = Make.sprite("bubble", width: CGFloat.random(in: 5...13))
            bubble.position = CGPoint(x: point.x + CGFloat.random(in: -14...14), y: point.y)
            bubble.zPosition = 41
            parent.addChild(bubble)
            let rise = SKAction.moveBy(x: CGFloat.random(in: -12...12), y: CGFloat.random(in: 60...130), duration: 1.4)
            rise.timingMode = .easeOut
            bubble.run(.sequence([.wait(forDuration: Double(index) * 0.06),
                                  .group([rise, .fadeOut(withDuration: 1.4)]), .removeFromParent()]))
        }
    }

    static func splash(at point: CGPoint, in parent: SKNode) {
        for _ in 0..<12 {
            let drop = Make.sprite("bubble", width: CGFloat.random(in: 4...10))
            drop.position = point
            drop.zPosition = 42
            parent.addChild(drop)
            let dx = CGFloat.random(in: -44...44)
            let up = SKAction.moveBy(x: dx, y: CGFloat.random(in: 24...70), duration: 0.28)
            up.timingMode = .easeOut
            let down = SKAction.moveBy(x: dx * 0.5, y: -80, duration: 0.36)
            down.timingMode = .easeIn
            drop.run(.sequence([up, .group([down, .fadeOut(withDuration: 0.36)]), .removeFromParent()]))
        }
        ripple(at: point, in: parent, radius: 46)
    }

    static func sawdust(at point: CGPoint, in parent: SKNode) {
        for index in 0..<14 {
            let puff = Make.sprite("smoke", width: CGFloat.random(in: 18...44))
            puff.position = CGPoint(x: point.x + CGFloat.random(in: -80...80), y: point.y + CGFloat.random(in: -20...90))
            puff.zPosition = 60
            puff.alpha = 0
            parent.addChild(puff)
            puff.run(.sequence([.wait(forDuration: Double(index) * 0.05), .fadeIn(withDuration: 0.08),
                                .group([.scale(to: 1.8, duration: 0.7), .fadeOut(withDuration: 0.7),
                                        .rotate(byAngle: 1, duration: 0.7)]), .removeFromParent()]))
        }
    }

    /// A gull with a separate flapping wing.
    static func gull() -> SKNode {
        let node = SKNode()
        node.addChild(SKSpriteNode(imageNamed: "gull_body"))
        let wing = SKSpriteNode(imageNamed: "gull_wing")
        wing.anchorPoint = CGPoint(x: 0.5, y: 0)
        wing.position = CGPoint(x: -1, y: 2)
        node.addChild(wing)
        let flap = SKAction.sequence([.scaleY(to: -0.7, duration: 0.3), .scaleY(to: 1, duration: 0.36)])
        flap.timingMode = .easeInEaseOut
        wing.run(.repeatForever(flap))
        return node
    }
}
