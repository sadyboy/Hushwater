import SpriteKit
import UIKit

/// Changes scenes behind a rising and falling wave.
@MainActor
final class Router {
    static let shared = Router()
    weak var view: SKView?
    private var busy = false

    func show(_ scene: BaseScene) {
        guard let view = view else { return }
        scene.scaleMode = .resizeFill
        scene.size = view.bounds.size
        view.presentScene(scene)
    }

    func go(_ next: BaseScene) {
        guard let view = view, !busy else { return }
        guard let current = view.scene as? BaseScene else {
            show(next)
            return
        }
        busy = true
        current.isLocked = true
        Sound.shared.play("splash")
        let wave = Router.wave(size: current.size)
        wave.position.y = -current.size.height - 60
        current.addChild(wave)
        let rise = SKAction.moveTo(y: 0, duration: 0.42)
        rise.timingMode = .easeInEaseOut
        wave.run(rise) { [weak self] in
            guard let self = self else { return }
            next.arrivesByWave = true
            self.show(next)
            self.busy = false
        }
    }

    static func wave(size: CGSize) -> SKNode {
        let node = SKNode()
        node.zPosition = 5000
        let block = SKSpriteNode(color: Ink.ink, size: CGSize(width: size.width + 4, height: size.height + 4))
        block.anchorPoint = .zero
        block.position.x = -2
        node.addChild(block)
        let crest = Make.strip("wave_ink", height: 50)
        crest.position.y = size.height + 34
        node.addChild(crest)
        return node
    }
}

class BaseScene: SKScene {

    var isLocked = false
    var arrivesByWave = false
    var scroller: ScrollArea?
    private(set) var modal: SKNode?

    private(set) var safeTop: CGFloat = 0
    private(set) var safeBottom: CGFloat = 0

    private var didBuild = false
    private var lastTime: TimeInterval = 0
    private var pressed: PressNode?
    private var scrolling = false
    private var startPoint: CGPoint = .zero
    private var lastPoint: CGPoint = .zero
    private var travel: CGFloat = 0

    var W: CGFloat { size.width }
    var H: CGFloat { size.height }

    // MARK: Life cycle

    /// Subclasses create their nodes here, once.
    func build() {}
    /// Called every frame with a clamped time step.
    func tick(_ dt: CGFloat) {}

    override func didMove(to view: SKView) {
        guard !didBuild else { return }
        didBuild = true
        let insets = view.window?.safeAreaInsets ?? view.safeAreaInsets
        safeTop = max(16, insets.top)
        safeBottom = max(14, insets.bottom)
        build()
        if arrivesByWave {
            let wave = Router.wave(size: size)
            addChild(wave)
            let fall = SKAction.moveTo(y: -size.height - 60, duration: 0.5)
            fall.timingMode = .easeInEaseOut
            wave.run(.sequence([.wait(forDuration: 0.05), fall, .removeFromParent()]))
        }
    }

    override func update(_ currentTime: TimeInterval) {
        let step = lastTime == 0 ? 1.0 / 60 : currentTime - lastTime
        lastTime = currentTime
        let dt = CGFloat(min(0.05, max(0, step)))
        scroller?.tick(dt)
        tick(dt)
    }

    // MARK: Touches

    /// Free touches: anything that did not start on a control.
    func touchBegan(at point: CGPoint) {}
    func touchMoved(to point: CGPoint, by delta: CGVector) {}
    func touchEnded(at point: CGPoint) {}

    private func findPress(at point: CGPoint, in node: SKNode) -> PressNode? {
        for child in node.children.reversed() {
            if child.isHidden || child.alpha < 0.05 { continue }
            if let area = child as? ScrollArea, !area.rect.contains(point) { continue }
            if let found = findPress(at: point, in: child) { return found }
        }
        if let press = node as? PressNode, press.isOn, press.contains(point, from: self) { return press }
        return nil
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isLocked, let touch = touches.first else { return }
        let point = touch.location(in: self)
        startPoint = point
        lastPoint = point
        travel = 0
        scrolling = false
        pressed = findPress(at: point, in: modal ?? self)
        pressed?.setPressed(true)
        if modal == nil, let area = scroller, area.rect.contains(point) { area.grab() }
        if pressed == nil && modal == nil { touchBegan(at: point) }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isLocked, let touch = touches.first else { return }
        let point = touch.location(in: self)
        let delta = CGVector(dx: point.x - lastPoint.x, dy: point.y - lastPoint.y)
        lastPoint = point
        travel = max(travel, hypot(point.x - startPoint.x, point.y - startPoint.y))
        if modal == nil, let area = scroller, area.held {
            if scrolling || travel > 8 {
                scrolling = true
                releasePress()
                area.drag(delta.dy)
            }
            return
        }
        if pressed != nil {
            if travel > 24 { releasePress() }
        } else if modal == nil {
            touchMoved(to: point, by: delta)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        scroller?.held = false
        guard !isLocked, let touch = touches.first else { return }
        let point = touch.location(in: self)
        if let button = pressed {
            releasePress()
            if button.contains(point, from: self) {
                Sound.shared.play("tap")
                Haptic.tap()
                button.onTap?()
            }
        } else if modal == nil {
            touchEnded(at: point)
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        scroller?.held = false
        if pressed == nil { touchEnded(at: lastPoint) }
        releasePress()
    }

    private func releasePress() {
        pressed?.setPressed(false)
        pressed = nil
    }

    // MARK: Shared furniture

    func add(_ node: SKNode, _ x: CGFloat, _ y: CGFloat, z: CGFloat = 0) {
        node.position = CGPoint(x: x, y: y)
        node.zPosition = z
        addChild(node)
    }

    /// Back button and title. Returns the y where content may start.
    func addHeader(_ title: String, color: UIColor, purse: PurseNode? = nil) -> CGFloat {
        let y = H - safeTop - 30
        let back = IconButton("i_back", label: "Back to town") {
            Router.shared.go(TownScene())
        }
        add(back, 40, y, z: 100)
        let label = Make.label(title, Face.display, 26, color, vertical: .center)
        Make.fit(label, W - 76 - (purse == nil ? 20 : 112))
        add(label, 76, y, z: 100)
        if let purse = purse {
            purse.refresh()
            add(purse, W - 16, y, z: 100)
        }
        return y - 38
    }

    func present(modal node: SKNode, dim: CGFloat = 0.55) {
        dismissModal()
        let holder = SKNode()
        holder.zPosition = 2000
        let shade = SKSpriteNode(color: Ink.ink.withAlphaComponent(dim), size: size)
        shade.position = CGPoint(x: W / 2, y: H / 2)
        shade.alpha = 0
        shade.run(.fadeIn(withDuration: 0.2))
        holder.addChild(shade)
        node.position = CGPoint(x: W / 2, y: H / 2 - 50)
        node.zPosition = 1
        holder.addChild(node)
        let settle = SKAction.moveTo(y: H / 2, duration: 0.28)
        settle.timingMode = .easeOut
        node.run(settle)
        addChild(holder)
        modal = holder
    }

    func dismissModal() {
        modal?.removeFromParent()
        modal = nil
    }

    func toast(_ text: String) {
        childNode(withName: "toast")?.removeFromParent()
        let label = Make.label(text, Face.bold, 16, Ink.paper, width: W - 96, align: .center, vertical: .center)
        let node = SKNode()
        node.name = "toast"
        let box = CGSize(width: label.frame.width + 40, height: label.frame.height + 24)
        node.addChild(Make.paper(box, Ink.ink, seed: 8))
        node.addChild(label)
        label.position.y = -label.frame.midY
        add(node, W / 2, H - safeTop - 96, z: 3000)
        node.setScale(0.8)
        node.run(.sequence([.scale(to: 1, duration: 0.15), .wait(forDuration: 2.2), .fadeOut(withDuration: 0.3), .removeFromParent()]))
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    /// Native alert for text entry and confirmations.
    func presentAlert(_ alert: UIAlertController) {
        view?.window?.rootViewController?.present(alert, animated: true)
    }
}
