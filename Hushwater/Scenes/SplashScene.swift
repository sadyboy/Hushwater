import SpriteKit

/// Water rises, the letters float on it, a bobber drops in.
final class SplashScene: BaseScene {

    private var letters: [SKLabelNode] = []
    private var level: CGFloat = 0
    private var clock: CGFloat = 0
    private var leaving = false
    private let water = SKNode()
    private var crest: StripNode?

    override func build() {
        backgroundColor = Ink.peach
        add(Make.gradient(size, [Ink.lilac, Ink.peach]), W / 2, H / 2)
        add(Make.sprite("sun", width: 150), W * 0.72, H * 0.68)

        let body = SKSpriteNode(color: Ink.water, size: CGSize(width: W, height: H))
        body.anchorPoint = CGPoint(x: 0, y: 1)
        body.position.y = -8
        water.addChild(body)
        let front = Make.strip("wave_front", height: 44)
        front.position.y = 14
        water.addChild(front)
        crest = front
        add(water, 0, 0, z: 5)

        for character in "Hushwater" {
            let letter = Make.label(String(character), Face.display, 54, Ink.ink, align: .center, vertical: .baseline)
            letter.zPosition = 4
            letters.append(letter)
        }
        var total: CGFloat = 0
        for letter in letters { total += letter.frame.width + 1 }
        let scale = min(1, (W - 56) / total)
        var x = (W - total * scale) / 2
        for letter in letters {
            let width = letter.frame.width + 1
            letter.setScale(scale)
            letter.position = CGPoint(x: x + width * scale / 2, y: -60)
            x += width * scale
            addChild(letter)
        }

        let tag = Make.label("a stilt town fishing story", Face.bold, 17, Ink.foam, align: .center)
        tag.alpha = 0
        add(tag, W / 2, H * 0.5 - 62, z: 6)
        tag.run(.sequence([.wait(forDuration: 1.1), .fadeIn(withDuration: 0.4)]))

        let bobber = Make.sprite("bobber", width: 24)
        add(bobber, W * 0.5, H + 40, z: 6)
        let fall = SKAction.moveTo(y: H * 0.5 - 18, duration: 0.5)
        fall.timingMode = .easeIn
        bobber.run(.sequence([
            .wait(forDuration: 1.2), fall,
            .run { [weak self] in
                guard let self = self else { return }
                Sound.shared.play("splash")
                Effects.splash(at: CGPoint(x: self.W * 0.5, y: self.H * 0.5 - 14), in: self)
            },
            .repeatForever(.sequence([.moveBy(x: 0, y: 6, duration: 0.7), .moveBy(x: 0, y: -6, duration: 0.7)]))
        ]))
        Sound.shared.refreshAmbient()
        run(.sequence([.wait(forDuration: 3.1), .run { [weak self] in self?.leave() }]))
    }

    override func tick(_ dt: CGFloat) {
        clock += dt
        let progress = min(1, clock / 1.3)
        let eased = 1 - pow(1 - progress, 3)
        level = H * 0.5 * eased
        water.position.y = level
        crest?.scroll(to: clock * 40)
        for (index, letter) in letters.enumerated() {
            let phase = clock * 2.4 + CGFloat(index) * 0.7
            letter.position.y = level - 2 + sin(phase) * 5
            letter.zRotation = cos(phase) * 0.06
        }
    }

    override func touchEnded(at point: CGPoint) { leave() }

    private func leave() {
        guard !leaving else { return }
        leaving = true
        Router.shared.go(Store.shared.data.onboarded ? TownScene() : OnboardingScene())
    }
}
