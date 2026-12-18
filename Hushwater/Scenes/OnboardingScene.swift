import SpriteKit
import UIKit

/// Three short pages. The second one teaches the core rule by letting the player do it.
final class OnboardingScene: BaseScene {

    private var page = 0
    private var stage = SKNode()
    private var practicing = false
    private var still: CGFloat = 0
    private var moved = false
    private var bait: SKSpriteNode?
    private var baitHome: CGPoint = .zero
    private var line: SKShapeNode?
    private var visitor: FishNode?
    private var hint: SKLabelNode?
    private var waveFront: StripNode?
    private var clock: CGFloat = 0
    private var hat = 1

    private var waterY: CGFloat { H * 0.56 }
    private var panelTop: CGFloat { safeBottom + 236 }

    override func build() {
        hat = Store.shared.data.hat
        add(Make.gradient(CGSize(width: W, height: H - waterY + 20), [Ink.lilac, Ink.peach]), W / 2, (H + waterY) / 2)
        let hills = Make.strip("hill_near", height: 90)
        add(hills, 0, waterY + 62)
        add(Make.gradient(CGSize(width: W, height: waterY), [Ink.water, Ink.deep]), W / 2, waterY / 2 - 14, z: 1)
        let front = Make.strip("wave_front", height: 40)
        add(front, 0, waterY + 10, z: 12)
        waveFront = front
        add(stage, 0, 0, z: 5)
        showPage()
    }

    private func showPage() {
        stage.removeAllChildren()
        practicing = false
        bait = nil
        line = nil
        visitor = nil
        switch page {
        case 0: pageTown()
        case 1: pageHush()
        default: pageYou()
        }
        stage.alpha = 0
        stage.run(.fadeIn(withDuration: 0.3))
    }

    private func panel(_ title: String, _ text: String) {
        let height = panelTop + 10
        let sheet = Make.paper(CGSize(width: W + 12, height: height), Ink.paper, seed: 21)
        sheet.position = CGPoint(x: W / 2, y: height / 2 - 10)
        sheet.zPosition = 20
        stage.addChild(sheet)
        let heading = Make.label(title, Face.display, 28, Ink.ink, width: W - 48)
        heading.position = CGPoint(x: 24, y: panelTop - 22)
        heading.zPosition = 21
        stage.addChild(heading)
        let body = Make.label(text, Face.body, 17, Ink.ink, width: W - 48)
        body.position = CGPoint(x: 24, y: heading.position.y - heading.frame.height - 10)
        body.zPosition = 21
        stage.addChild(body)
        hint = body
    }

    private func nextButton(_ title: String, action: @escaping () -> Void) {
        let button = TextButton(title, size: CGSize(width: W - 48, height: 52), onTap: action)
        button.position = CGPoint(x: W / 2, y: safeBottom + 36)
        button.zPosition = 22
        stage.addChild(button)
    }

    // MARK: Pages

    private func pageTown() {
        let scale = min(1.1, W / 380)
        for (index, image) in ["b_ruin", "b_cabin", "b_frame"].enumerated() {
            let house = SKSpriteNode(imageNamed: image)
            house.anchorPoint = CGPoint(x: 0.5, y: 55.0 / 270)
            house.setScale(scale * (index == 1 ? 1.15 : 0.95))
            house.position = CGPoint(x: W / 2 + CGFloat(index - 1) * 178 * scale, y: waterY)
            house.zPosition = index == 1 ? 2 : 1
            stage.addChild(house)
        }
        panel("A town on stilts", "Hushwater stands over deep water. Some houses are in ruins. Catch fish, help the neighbours and rebuild it plank by plank.")
        nextButton("Show me how to fish") { [weak self] in
            self?.page = 1
            self?.showPage()
        }
    }

    private func pageHush() {
        practicing = true
        moved = false
        still = 0
        let line = SKShapeNode()
        line.strokeColor = Ink.paper
        line.lineWidth = 1.5
        stage.addChild(line)
        self.line = line
        let hook = Make.sprite("hook", width: 24)
        baitHome = CGPoint(x: W * 0.5, y: waterY - 62)
        hook.position = baitHome
        hook.zPosition = 13
        stage.addChild(hook)
        bait = hook
        let fish = FishNode("perch", length: 96)
        fish.position = CGPoint(x: -70, y: waterY - 70)
        fish.zPosition = 12
        stage.addChild(fish)
        visitor = fish
        panel("Quiet catches fish", "Try it. Drag the hook anywhere in the water, then lift your finger and wait.")
    }

    private func pageYou() {
        let avatar = AnglerNode(hat: hat, rod: nil)
        avatar.setScale(1.5)
        avatar.position = CGPoint(x: W / 2 - 14, y: waterY + 56)
        avatar.zPosition = 14
        stage.addChild(avatar)
        let plank = Make.paper(CGSize(width: 210, height: 14), Ink.wood, seed: 5)
        plank.position = CGPoint(x: W / 2 - 40, y: waterY + 46)
        plank.zPosition = 13
        stage.addChild(plank)

        panel("Who is fishing today?", "Pick a hat. You can change it later.")
        let step = min(82, (W - 40) / 4)
        for index in 1...4 {
            let area = TapArea(CGSize(width: step, height: 64), label: "Hat \(index)") { [weak self, weak avatar] in
                self?.hat = index
                avatar?.wear(index)
                self?.markHat(index)
            }
            area.name = "hat\(index)"
            area.position = CGPoint(x: W / 2 + (CGFloat(index) - 2.5) * step, y: safeBottom + 104)
            area.zPosition = 22
            let mark = Make.paper(CGSize(width: step - 8, height: 56), Ink.pollen, seed: index)
            mark.name = "mark"
            mark.isHidden = index != hat
            area.addChild(mark)
            area.addChild(Make.sprite("hat_\(index)", width: 54))
            stage.addChild(area)
        }
        nextButton("Enter the town") { [weak self] in
            guard let self = self else { return }
            Store.shared.data.hat = self.hat
            Store.shared.data.onboarded = true
            Router.shared.go(TownScene())
        }
    }

    private func markHat(_ chosen: Int) {
        for index in 1...4 {
            stage.childNode(withName: "hat\(index)")?.childNode(withName: "mark")?.isHidden = index != chosen
        }
    }

    // MARK: Practice

    override func touchMoved(to point: CGPoint, by delta: CGVector) {
        guard practicing, let bait = bait else { return }
        moved = true
        still = 0
        let x = min(W - 30, max(30, bait.position.x + delta.dx))
        let low = panelTop + 30
        let y = min(waterY - 30, max(low, bait.position.y + delta.dy))
        bait.position = CGPoint(x: x, y: y)
    }

    override func tick(_ dt: CGFloat) {
        clock += dt
        waveFront?.scroll(to: clock * 22)
        guard practicing, let bait = bait, let fish = visitor else { return }
        let path = CGMutablePath()
        path.move(to: CGPoint(x: W * 0.5, y: H + 10))
        path.addLine(to: CGPoint(x: bait.position.x, y: bait.position.y + 16))
        line?.path = path
        still += dt
        guard moved else { return }
        let target = CGPoint(x: bait.position.x - 60, y: bait.position.y - 8)
        if still > 0.5 {
            let dx = target.x - fish.position.x
            let dy = target.y - fish.position.y
            fish.position.x += dx * min(1, dt * 1.6)
            fish.position.y += dy * min(1, dt * 1.6)
            fish.face(1)
            hint?.text = "Good. Keep still, it is coming closer."
            if hypot(dx, dy) < 12 { finishPractice(at: bait.position) }
        } else {
            fish.position.x = max(-70, fish.position.x - dt * 260)
            fish.face(-1)
            hint?.text = "Moving scares it away. Now lift your finger and wait."
        }
    }

    private func finishPractice(at point: CGPoint) {
        practicing = false
        Haptic.good()
        Sound.shared.play("win")
        Effects.ripple(at: point, in: self, color: Ink.pollen, radius: 60)
        hint?.text = "That is the whole secret. Stillness brings fish, noise sends them away."
        nextButton("Got it") { [weak self] in
            self?.page = 2
            self?.showPage()
        }
    }
}
