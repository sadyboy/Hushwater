import SpriteKit
import UIKit

/// Rest mode. The float rises and falls with your breath: four seconds in, six seconds out.
final class RestScene: BaseScene {

    private var minutes = 0
    private var elapsed: CGFloat = 0
    private var running = false
    private var clock: CGFloat = 0

    private let menu = SKNode()
    private let float = Make.sprite("bobber", width: 54)
    private let ring = SKShapeNode(circleOfRadius: 70)
    private let breath = Make.label("", Face.display, 34, Ink.ink, align: .center, vertical: .center)
    private let remaining = Make.label("", Face.bold, 17, Ink.paper, align: .center, vertical: .center)
    private var night = SKSpriteNode()
    private var stars: [SKSpriteNode] = []
    private var front: StripNode?
    private var back: StripNode?

    private var waterY: CGFloat { H * 0.4 }

    override func build() {
        add(Make.gradient(size, [Ink.lilac, Ink.peach]), W / 2, H / 2)
        night = Make.gradient(size, [UIColor(hex: 0x1B1F45), UIColor(hex: 0x6C64A8)])
        night.alpha = 0
        add(night, W / 2, H / 2, z: 1)
        for _ in 0..<26 {
            let star = SKSpriteNode(color: Ink.paper, size: CGSize(width: 2.5, height: 2.5))
            star.alpha = 0
            star.zRotation = .pi / 4
            stars.append(star)
            add(star, CGFloat.random(in: 10...(W - 10)), CGFloat.random(in: (waterY + 130)...H), z: 2)
        }
        add(Make.strip("hill_far", height: 130), 0, waterY + 110, z: 3)
        add(Make.strip("hill_near", height: 90), 0, waterY + 60, z: 4)
        let far = Make.strip("wave_back", height: 44)
        add(far, 0, waterY + 20, z: 5)
        back = far
        add(Make.gradient(CGSize(width: W, height: waterY), [Ink.water, Ink.ink]), W / 2, waterY / 2 - 14, z: 8)
        let near = Make.strip("wave_front", height: 44)
        add(near, 0, waterY + 8, z: 9)
        front = near

        // The hammock, strung between two posts, with you in it.
        let scale = W / 390
        for x in [W * 0.12, W * 0.88] {
            let post = SKSpriteNode(color: Ink.ink, size: CGSize(width: 10, height: 210 * scale))
            post.anchorPoint = CGPoint(x: 0.5, y: 0)
            add(post, x, waterY - 30, z: 6)
        }
        let sling = SKNode()
        let person = AnglerNode(hat: Store.shared.data.hat, rod: nil)
        person.setScale(0.95 * scale)
        person.zRotation = 0.95
        person.position = CGPoint(x: 24 * scale, y: -74 * scale)
        sling.addChild(person)
        let cloth = Make.sprite("hammock", width: W * 0.78)
        cloth.anchorPoint = CGPoint(x: 0.5, y: 1)
        sling.addChild(cloth)
        add(sling, W / 2, waterY + 172 * scale, z: 7)
        let left = SKAction.rotate(toAngle: -0.03, duration: 3)
        let right = SKAction.rotate(toAngle: 0.03, duration: 3)
        left.timingMode = .easeInEaseOut
        right.timingMode = .easeInEaseOut
        sling.run(.repeatForever(.sequence([left, right])))

        ring.strokeColor = Ink.foam
        ring.fillColor = Ink.foam.withAlphaComponent(0.12)
        ring.lineWidth = 2
        add(ring, W / 2, waterY * 0.6, z: 10)
        add(float, W / 2, waterY * 0.6, z: 11)
        breath.fontColor = Ink.ink
        add(breath, W / 2, H - safeTop - 96, z: 12)
        add(remaining, W / 2, safeBottom + 92, z: 12)

        _ = addHeader("The Hammock", color: Ink.ink)
        add(menu, 0, 0, z: 50)
        showMenu()
    }

    private func showMenu() {
        menu.removeAllChildren()
        breath.text = "How long today?"
        let width = (W - 48 - 24) / 3
        for (number, option) in [1, 3, 5].enumerated() {
            let button = TextButton("\(option) min", size: CGSize(width: width, height: 54), fill: Ink.pollen, seed: 110 + number) { [weak self] in
                self?.start(option)
            }
            button.position = CGPoint(x: 24 + width / 2 + CGFloat(number) * (width + 12), y: safeBottom + 40)
            menu.addChild(button)
        }
    }

    private func start(_ length: Int) {
        minutes = length
        elapsed = 0
        running = true
        UIApplication.shared.isIdleTimerDisabled = true
        menu.removeAllChildren()
        let stop = TextButton("Get up", size: CGSize(width: 150, height: 48), fill: Ink.mint) { [weak self] in
            self?.finish(completed: false)
        }
        stop.position = CGPoint(x: W / 2, y: safeBottom + 40)
        menu.addChild(stop)
    }

    private func finish(completed: Bool) {
        running = false
        UIApplication.shared.isIdleTimerDisabled = false
        remaining.text = ""
        let full = Int(elapsed / 60 + 0.001)
        let counted = completed ? minutes : full
        if counted > 0 {
            Store.shared.data.restMinutes += counted
            Store.shared.data.scales += counted * 8
            Store.shared.data.xp += counted * 6
            toast("Rested. +\(counted * 8) scales, +\(counted * 6) experience")
        }
        if completed {
            Sound.shared.play("bell")
            Haptic.good()
        }
        night.run(.fadeAlpha(to: 0, duration: 1.5))
        for star in stars { star.run(.fadeOut(withDuration: 1)) }
        breath.fontColor = Ink.ink
        showMenu()
    }

    override func tick(_ dt: CGFloat) {
        clock += dt
        front?.scroll(to: clock * 14)
        back?.scroll(to: -clock * 9)
        guard running else {
            float.position.y = waterY * 0.6 + sin(clock * 1.6) * 4
            return
        }
        elapsed += dt
        let cycle = elapsed.truncatingRemainder(dividingBy: 10)
        let lift: CGFloat
        if cycle < 4 {
            lift = (1 - cos(cycle / 4 * .pi)) / 2
            breath.text = "Breathe in"
        } else {
            lift = (1 + cos((cycle - 4) / 6 * .pi)) / 2
            breath.text = "Breathe out"
        }
        ring.setScale(0.65 + lift * 0.6)
        float.position.y = waterY * 0.6 - 14 + lift * 28

        let total = CGFloat(minutes) * 60
        let progress = min(1, elapsed / total)
        night.alpha = progress * 0.95
        breath.fontColor = Ink.ink.mixed(with: Ink.paper, progress * 1.8)
        for (number, star) in stars.enumerated() {
            let appear = max(0, progress * 2 - CGFloat(number) / 26)
            star.alpha = min(1, appear) * (0.6 + 0.4 * sin(clock * 2 + CGFloat(number)))
        }
        let seconds = max(0, Int((total - elapsed).rounded(.up)))
        remaining.text = String(format: "%d:%02d", seconds / 60, seconds % 60)
        if elapsed >= total { finish(completed: true) }
    }

    override func willMove(from view: SKView) {
        super.willMove(from: view)
        UIApplication.shared.isIdleTimerDisabled = false
    }
}
