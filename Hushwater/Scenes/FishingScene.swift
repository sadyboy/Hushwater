import SpriteKit

/// The heart of the game. Drag the bait to a depth, then be still.
final class FishingScene: BaseScene {

    private enum Phase { case casting, waiting, fighting, result }
    private enum Mood { case roaming, approaching, nibbling, biting, hooked, fleeing }

    private final class Swimmer {
        let species: Species
        let node: FishNode
        let size: Double
        var mood = Mood.roaming
        var heading: CGFloat
        var pace: CGFloat
        var timer: CGFloat = 0
        var nibbles = 0
        var cooldown: CGFloat = 0
        init(species: Species, node: FishNode, size: Double, heading: CGFloat, pace: CGFloat) {
            self.species = species
            self.node = node
            self.size = size
            self.heading = heading
            self.pace = pace
        }
    }

    // World units: y = 0 is the surface, one metre is `metre` points.
    private let metre: CGFloat = 92
    private let bottomDepth: CGFloat = 23

    private let world = SKNode()
    private let purse = PurseNode()
    private let bait = Make.sprite("hook", width: 22)
    private let bobber = Make.sprite("bobber", width: 20)
    private let thread = SKShapeNode()
    private let glow = Make.sprite("glow", width: 340)
    private var tint = SKSpriteNode()
    private var angler: AnglerNode?
    private var frontWave: StripNode?
    private var backWave: StripNode?

    private var gauge = SKShapeNode()
    private var gaugeFill = SKShapeNode()
    private var gaugeName = SKLabelNode()
    private var depthLabel = SKLabelNode()
    private var hint = SKLabelNode()

    private var rod = Catalog.rods[0]
    private var hasLight = false
    private var phase = Phase.casting
    private var swimmers: [Swimmer] = []
    private var active: Swimmer?

    private var clock: CGFloat = 0
    private var calm: CGFloat = 1
    private var twitch: CGFloat = 0
    private var moveSum: CGFloat = 0
    private var spawnTimer: CGFloat = 0
    private var dip: CGFloat = 0

    private var holding = false
    private var finger: CGFloat = 0
    private var tension: CGFloat = 0.3
    private var slack: CGFloat = 0
    private var strain: CGFloat = 0
    private var runDirection: CGFloat = 1
    private var runTimer: CGFloat = 0
    private var surging = false
    private var reelTick: CGFloat = 0
    private var hookedDepth: Double = 0

    private var depth: CGFloat { -bait.position.y / metre }
    private var gaugeY: CGFloat { safeBottom + 64 }

    // MARK: Build

    override func build() {
        rod = Catalog.rod(Store.shared.data.rod)
        hasLight = Store.shared.isRestored("light")
        backgroundColor = Ink.water

        tint = SKSpriteNode(color: Ink.water, size: size)
        add(tint, W / 2, H / 2)
        addChild(world)
        buildSurface()
        buildDepths()

        glow.alpha = 0
        glow.zPosition = 6
        world.addChild(glow)
        bait.zPosition = 30
        bait.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        world.addChild(bait)
        bobber.zPosition = 24
        world.addChild(bobber)
        thread.strokeColor = Ink.paper
        thread.lineWidth = 1.5
        thread.zPosition = 25
        addChild(thread)

        buildHud()
        cast()
    }

    private func buildSurface() {
        let sky = Make.gradient(CGSize(width: W, height: H * 0.7), [Ink.lilac, Ink.peach])
        sky.position = CGPoint(x: W / 2, y: H * 0.35 - 10)
        world.addChild(sky)
        let hills = Make.strip("hill_near", height: 90)
        hills.position.y = 62
        world.addChild(hills)
        let back = Make.strip("wave_back", height: 40)
        back.position.y = 18
        world.addChild(back)
        backWave = back
        let front = Make.strip("wave_front", height: 40)
        front.position.y = 8
        front.zPosition = 22
        front.alpha = 0.85
        world.addChild(front)
        frontWave = front

        // The pier on the left, with the angler on its edge.
        let deck = Make.paper(CGSize(width: 116, height: 13), Ink.wood, seed: 15)
        deck.position = CGPoint(x: 46, y: 62)
        deck.zPosition = 20
        world.addChild(deck)
        let person = AnglerNode(hat: Store.shared.data.hat, rod: rod.id)
        person.setScale(0.8)
        person.position = CGPoint(x: 64, y: 72)
        person.zPosition = 21
        world.addChild(person)
        angler = person
    }

    private func buildDepths() {
        // The pier post doubles as the depth ruler: notches are carved every metre.
        let postHeight = bottomDepth * metre + 70
        let post = SKSpriteNode(color: Ink.ink, size: CGSize(width: 20, height: postHeight))
        post.anchorPoint = CGPoint(x: 0.5, y: 1)
        post.position = CGPoint(x: 18, y: 58)
        post.zPosition = 3
        world.addChild(post)
        for number in 1..<Int(bottomDepth) {
            let y = -CGFloat(number) * metre
            let notch = SKSpriteNode(color: Ink.foam, size: CGSize(width: 12, height: 2))
            notch.position = CGPoint(x: 18, y: y)
            notch.zPosition = 4
            world.addChild(notch)
            let label = Make.label("\(number) m", Face.bold, 14, Ink.foam, vertical: .center)
            label.alpha = 0.8
            label.position = CGPoint(x: 34, y: y)
            label.zPosition = 4
            world.addChild(label)
        }

        // The end of this rod's line.
        let end = -CGFloat(rod.line) * metre - 34
        let dash = CGMutablePath()
        dash.move(to: CGPoint(x: 70, y: end))
        dash.addLine(to: CGPoint(x: W - 20, y: end))
        let rope = SKShapeNode(path: dash.copy(dashingWithPhase: 0, lengths: [10, 8]))
        rope.strokeColor = Ink.pollen
        rope.lineWidth = 2
        rope.zPosition = 4
        world.addChild(rope)
        let note = Make.label("Your line ends here", Face.bold, 14, Ink.pollen, align: .right)
        note.position = CGPoint(x: W - 20, y: end - 8)
        note.zPosition = 4
        world.addChild(note)

        // Rock shelves with weeds, alternating sides.
        var shelf: CGFloat = 2.6
        var number = 0
        while shelf < bottomDepth - 1 {
            let weed = Make.sprite("weed_\(number % 3 + 1)", width: CGFloat.random(in: 34...52))
            weed.anchorPoint = CGPoint(x: 0.5, y: 0)
            let right = number % 3 != 1
            let x = right ? W - CGFloat.random(in: 4...30) : CGFloat.random(in: 60...84)
            weed.position = CGPoint(x: x, y: -shelf * metre)
            weed.zPosition = 2
            weed.alpha = 0.85
            world.addChild(weed)
            let left = SKAction.rotate(toAngle: -0.08, duration: 2.4)
            let back = SKAction.rotate(toAngle: 0.08, duration: 2.4)
            left.timingMode = .easeInEaseOut
            back.timingMode = .easeInEaseOut
            weed.run(.repeatForever(.sequence([left, back])))
            let stone = Make.paper(CGSize(width: 100, height: 30), Ink.ink.withAlphaComponent(0.8), seed: 40 + number)
            stone.position = CGPoint(x: x + (right ? 20 : -20), y: -shelf * metre - 10)
            stone.zPosition = 2
            world.addChild(stone)
            shelf += CGFloat.random(in: 1.7...2.8)
            number += 1
        }

        let bed = Make.strip("seabed", height: 100)
        bed.position.y = -bottomDepth * metre + 50
        bed.zPosition = 5
        world.addChild(bed)
        let floor = SKSpriteNode(color: UIColor(hex: 0x0A2C37), size: CGSize(width: W, height: H))
        floor.anchorPoint = CGPoint(x: 0, y: 1)
        floor.position.y = -bottomDepth * metre - 40
        floor.zPosition = 5
        world.addChild(floor)
    }

    private func buildHud() {
        let y = H - safeTop - 30
        let back = IconButton("i_back", label: "Back to town") { Router.shared.go(TownScene()) }
        add(back, 40, y, z: 100)
        purse.refresh()
        add(purse, W - 16, y, z: 100)

        let plate = Make.paper(CGSize(width: W + 14, height: safeBottom + 112), Ink.ink, seed: 33)
        add(plate, W / 2, (safeBottom + 112) / 2 - 12, z: 90)

        gaugeName = Make.label("Hush", Face.bold, 15, Ink.foam, vertical: .center)
        add(gaugeName, 24, gaugeY + 18, z: 92)
        depthLabel = Make.label("", Face.bold, 15, Ink.pollen, align: .right, vertical: .center)
        add(depthLabel, W - 24, gaugeY + 18, z: 92)

        gauge.strokeColor = Ink.foam
        gauge.lineWidth = 4
        gauge.lineCap = .round
        add(gauge, 0, gaugeY - 10, z: 92)
        gaugeFill.strokeColor = Ink.coral
        gaugeFill.lineWidth = 8
        gaugeFill.lineCap = .round
        add(gaugeFill, 0, gaugeY - 10, z: 93)

        hint = Make.label("", Face.body, 16, Ink.paper, align: .center, vertical: .center)
        add(hint, W / 2, safeBottom + 22, z: 92)
    }

    private func say(_ text: String) {
        guard hint.text != text else { return }
        hint.text = text
        hint.fontSize = 16
        Make.fit(hint, W - 32)
    }

    // MARK: Casting

    private func cast() {
        phase = .casting
        tension = 0.3
        calm = 1
        active = nil
        dip = 0
        bait.zRotation = 0
        world.position.y = H * 0.68
        say("Casting…")
        guard let angler = angler else { return }
        let start = angler.rodTip(in: world)
        bait.position = start
        bobber.position = start
        bobber.isHidden = true
        let swing = SKAction.sequence([.rotate(toAngle: 0.75, duration: 0.35), .rotate(toAngle: -0.1, duration: 0.16),
                                       .rotate(toAngle: 0.12, duration: 0.3)])
        angler.arm.run(swing)

        let landing = CGPoint(x: W * 0.64, y: 0)
        let arc = CGMutablePath()
        arc.move(to: start)
        arc.addQuadCurve(to: landing, control: CGPoint(x: W * 0.5, y: start.y + 110))
        let fly = SKAction.follow(arc, asOffset: false, orientToPath: false, duration: 0.55)
        let sink = SKAction.moveTo(y: -metre * 0.9, duration: 0.7)
        sink.timingMode = .easeOut
        bait.run(.sequence([
            .wait(forDuration: 0.45), fly,
            .run { [weak self] in
                guard let self = self else { return }
                Sound.shared.play("splash")
                Effects.splash(at: landing, in: self.world)
                self.bobber.position = landing
                self.bobber.isHidden = false
            },
            sink,
            .run { [weak self] in
                self?.phase = .waiting
                self?.say("Drag the bait to a new depth, then hold still")
            }
        ]))
    }

    // MARK: Touch

    override func touchBegan(at point: CGPoint) {
        finger = point.x
        holding = true
        guard phase == .waiting, let fish = active else { return }
        if fish.mood == .biting {
            hook(fish)
        } else if fish.mood == .nibbling {
            flee(fish)
            Haptic.bad()
            toast("Too early. It was only tasting.")
        }
    }

    override func touchMoved(to point: CGPoint, by delta: CGVector) {
        finger = point.x
        guard phase == .waiting else { return }
        let lowest = -CGFloat(rod.line) * metre
        let x = min(W - 24, max(74, bait.position.x + delta.dx))
        let y = min(-metre * 0.4, max(lowest, bait.position.y + delta.dy * 1.5))
        let distance = hypot(x - bait.position.x, y - bait.position.y)
        bait.position = CGPoint(x: x, y: y)
        calm = max(0, calm - distance * 0.0042 * CGFloat(rod.hush))
        moveSum += distance
        if y <= lowest + 1 { say("That is all the line this rod holds") }
    }

    override func touchEnded(at point: CGPoint) {
        holding = false
    }

    // MARK: Frame

    override func tick(_ dt: CGFloat) {
        clock += dt
        frontWave?.scroll(to: clock * 20)
        backWave?.scroll(to: -clock * 12)
        spawn(dt)
        switch phase {
        case .waiting: tickWaiting(dt)
        case .fighting: tickFight(dt)
        default: break
        }
        for fish in swimmers { swim(fish, dt) }
        swimmers.removeAll { $0.node.parent == nil }
        follow(dt)
        drawThread()
        drawGauge()
    }

    private func follow(_ dt: CGFloat) {
        if phase != .casting {
            let target = max(H * 0.68, H * 0.52 - bait.position.y)
            world.position.y += (target - world.position.y) * min(1, dt * 5)
        }
        let here = min(1, max(0, depth / bottomDepth))
        tint.color = Ink.water.mixed(with: UIColor(hex: 0x0B2530), min(1, here * 1.5))
        glow.position = bait.position
        glow.alpha = hasLight ? min(0.75, max(0, (depth - 4) / 5)) : 0
        dip += ((active?.mood == .biting ? -20 : 0) - dip) * min(1, dt * 12)
        if phase != .casting && phase != .result {
            bobber.position = CGPoint(x: bobber.position.x + (bait.position.x - bobber.position.x) * min(1, dt * 3),
                                      y: sin(clock * 2.6) * 2.5 + dip)
        }
        if phase == .result {
            depthLabel.text = ""
        } else {
            depthLabel.text = String(format: "%.1f m", Double(max(0, depth)))
        }
    }

    private func drawThread() {
        guard let angler = angler else { return }
        let tip = angler.rodTip(in: self)
        let hookPoint = convert(CGPoint(x: bait.position.x, y: bait.position.y + 16), from: world)
        let path = CGMutablePath()
        if bobber.isHidden {
            path.move(to: tip)
            path.addQuadCurve(to: hookPoint, control: CGPoint(x: (tip.x + hookPoint.x) / 2, y: min(tip.y, hookPoint.y) + 10))
        } else {
            let float = convert(CGPoint(x: bobber.position.x, y: bobber.position.y + 14), from: world)
            let sag: CGFloat = phase == .fighting ? 0 : 26
            path.move(to: tip)
            path.addQuadCurve(to: float, control: CGPoint(x: (tip.x + float.x) / 2, y: (tip.y + float.y) / 2 - sag))
            // Never draw more line than the screen can show.
            let top = CGPoint(x: float.x + (hookPoint.x - float.x) * 0.5, y: min(float.y, H + 30))
            path.move(to: float.y > H + 30 ? top : float)
            path.addLine(to: hookPoint)
        }
        thread.path = path
        thread.strokeColor = phase == .fighting ? Ink.paper.mixed(with: Ink.coral, tension) : Ink.paper
    }

    /// The hush line is flat when the water is calm and jagged when it is not.
    /// In a fight the same line fills with tension.
    private func drawGauge() {
        let left: CGFloat = 24
        let width = W - 48
        let path = CGMutablePath()
        if phase == .fighting {
            path.move(to: CGPoint(x: left, y: 0))
            path.addLine(to: CGPoint(x: left + width, y: 0))
            gauge.alpha = 0.3
            let fill = CGMutablePath()
            fill.move(to: CGPoint(x: left, y: 0))
            let shake = tension > 0.8 ? sin(clock * 60) * 2 : 0
            fill.addLine(to: CGPoint(x: left + max(2, width * min(1, tension)), y: shake))
            gaugeFill.path = fill
            gaugeFill.strokeColor = Ink.mint.mixed(with: Ink.coral, (tension - 0.35) * 1.9)
            gaugeFill.isHidden = false
        } else {
            let noise = (1 - calm) * 13
            let steps = 44
            for step in 0...steps {
                let t = CGFloat(step) / CGFloat(steps)
                let envelope = sin(t * .pi)
                let wobble = sin(t * 46 + clock * 14) + sin(t * 27 - clock * 9) * 0.6
                let point = CGPoint(x: left + width * t, y: wobble * noise * envelope)
                if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            gauge.alpha = 1
            gaugeFill.isHidden = true
        }
        gauge.path = path
        gauge.strokeColor = phase == .fighting ? Ink.foam : Ink.coral.mixed(with: Ink.foam, calm * 1.2)
    }

    // MARK: Fish

    private func spawn(_ dt: CGFloat) {
        spawnTimer -= dt
        guard spawnTimer <= 0, swimmers.count < 7, phase != .casting else { return }
        spawnTimer = CGFloat.random(in: 0.5...1.4)
        let around = Double(max(0.6, depth + CGFloat.random(in: -2.2...2.2)))
        let options = Catalog.species.filter { $0.depth.contains(around) && (!$0.night || hasLight) }
        let total = options.reduce(0) { $0 + $1.rarity }
        guard total > 0 else { return }
        var pick = Double.random(in: 0..<total)
        var chosen = options[0]
        for option in options {
            if pick < option.rarity {
                chosen = option
                break
            }
            pick -= option.rarity
        }
        // Small fish are common, big ones are not.
        let luck = pow(Double.random(in: 0...1), 1.7)
        let size = chosen.length.lowerBound + (chosen.length.upperBound - chosen.length.lowerBound) * luck
        let drawn = CGFloat(min(210, 46 + size * 1.05))
        let node = FishNode(chosen.id, length: drawn)
        let heading: CGFloat = Bool.random() ? 1 : -1
        node.position = CGPoint(x: heading > 0 ? -drawn : W + drawn, y: -CGFloat(around) * metre)
        node.zPosition = 10
        node.face(heading)
        world.addChild(node)
        swimmers.append(Swimmer(species: chosen, node: node, size: size, heading: heading,
                                pace: CGFloat.random(in: 26...52)))
    }

    private func swim(_ fish: Swimmer, _ dt: CGFloat) {
        let node = fish.node
        fish.cooldown = max(0, fish.cooldown - dt)
        switch fish.mood {
        case .roaming:
            node.position.x += fish.heading * fish.pace * dt
            node.position.y += sin(clock * 1.3 + fish.pace) * 7 * dt
        case .fleeing:
            node.position.x += fish.heading * 330 * dt
        default:
            return
        }
        let margin = node.length + 20
        let outside = node.position.x < -margin || node.position.x > W + margin
        let faraway = abs(node.position.y - bait.position.y) > H * 1.2
        if outside || faraway { node.removeFromParent() }
    }

    private func tickWaiting(_ dt: CGFloat) {
        // Noise fades by itself, faster with the tea house restored.
        let recover: CGFloat = Store.shared.isRestored("tea") ? 0.36 : 0.23
        calm = min(1, calm + recover * dt)
        twitch = max(0, twitch - dt)
        if moveSum > 4 && moveSum < 90 && !holding { twitch = 5 }
        if !holding { moveSum = 0 }
        bait.zRotation = sin(clock * 2) * 0.08

        if let fish = active {
            court(fish, dt)
            return
        }
        for fish in swimmers where fish.mood == .roaming && fish.cooldown == 0 {
            let gap = hypot(fish.node.position.x - bait.position.x, fish.node.position.y - bait.position.y)
            let interested = fish.species.temper != .curious || twitch > 0 || calm > 0.97
            if gap < 190 && calm >= fish.species.temper.calmNeeded && interested {
                fish.mood = .approaching
                fish.node.swim(1.6)
                active = fish
                say("Something is coming. Keep still")
                return
            }
        }
        if calm < 0.45 {
            say("Too noisy. Let the line go flat")
        } else if calm > 0.95 && hint.text != "Drag the bait to a new depth, then hold still" {
            say("Quiet water. Wait for a visitor")
        }
    }

    /// Approach, nibble, bite.
    private func court(_ fish: Swimmer, _ dt: CGFloat) {
        let node = fish.node
        let side: CGFloat = node.position.x < bait.position.x ? 1 : -1
        let mouth = CGPoint(x: bait.position.x - side * node.length * 0.46, y: bait.position.y - 6)
        if calm < fish.species.temper.calmNeeded - 0.28 {
            flee(fish)
            say("It felt the bait jump and left")
            return
        }
        switch fish.mood {
        case .approaching:
            node.face(side)
            fish.heading = side
            let dx = mouth.x - node.position.x
            let dy = mouth.y - node.position.y
            let gap = hypot(dx, dy)
            let pace = 34 + calm * 46
            if gap < 8 {
                fish.mood = .nibbling
                fish.nibbles = Int.random(in: 1...3)
                fish.timer = CGFloat.random(in: 0.5...1.0)
                say("Nibbling. Not yet")
            } else {
                node.position.x += dx / gap * pace * dt
                node.position.y += dy / gap * pace * dt
            }
        case .nibbling:
            fish.timer -= dt
            if fish.timer <= 0 {
                if fish.nibbles > 0 {
                    fish.nibbles -= 1
                    fish.timer = CGFloat.random(in: 0.5...1.1)
                    Sound.shared.play("nibble")
                    Haptic.tap()
                    Effects.ripple(at: bait.position, in: world, radius: 22)
                    node.run(.sequence([.moveBy(x: side * 7, y: 0, duration: 0.07), .moveBy(x: -side * 7, y: 0, duration: 0.14)]))
                    dip = -7
                } else {
                    fish.mood = .biting
                    let help: CGFloat = Store.shared.isRestored("loft") ? 0.5 : 0
                    fish.timer = 1.15 + help - CGFloat(fish.species.pull) * 0.3
                    Sound.shared.play("bite")
                    Haptic.thump()
                    Effects.ripple(at: bait.position, in: world, color: Ink.pollen, radius: 70)
                    say("Tap now!")
                    shout("Now!")
                }
            }
        case .biting:
            fish.timer -= dt
            let pull = CGFloat(40) * dt
            bait.position.y -= pull
            node.position.y -= pull
            if fish.timer <= 0 {
                flee(fish)
                say("It spat out the hook. Wait for the next one")
            }
        default:
            active = nil
        }
    }

    private func shout(_ text: String) {
        let label = Make.label(text, Face.display, 46, Ink.pollen, align: .center, vertical: .center)
        label.zPosition = 80
        let point = convert(bait.position, from: world)
        label.position = CGPoint(x: min(W - 80, max(90, point.x)), y: point.y + 92)
        label.setScale(0.4)
        addChild(label)
        label.run(.sequence([.scale(to: 1.1, duration: 0.12), .scale(to: 1, duration: 0.08),
                             .wait(forDuration: 0.5), .fadeOut(withDuration: 0.25), .removeFromParent()]))
    }

    private func flee(_ fish: Swimmer) {
        fish.mood = .fleeing
        fish.heading = fish.node.position.x < bait.position.x ? -1 : 1
        fish.node.face(fish.heading)
        fish.node.swim(4)
        Effects.bubbles(at: fish.node.position, in: world, count: 5)
        if active === fish { active = nil }
    }

    // MARK: Fight

    private func hook(_ fish: Swimmer) {
        phase = .fighting
        fish.mood = .hooked
        hookedDepth = Double(depth)
        tension = 0.35
        slack = 0
        strain = 0
        runDirection = Bool.random() ? 1 : -1
        runTimer = 1.4
        surging = false
        gaugeName.text = "Line tension"
        Haptic.thump()
        Sound.shared.play("splash")
        fish.node.swim(3.2)
        // Others clear the area.
        for other in swimmers where other !== fish {
            other.mood = .fleeing
            other.heading = other.node.position.x < W / 2 ? -1 : 1
            other.node.face(other.heading)
        }
    }

    private func tickFight(_ dt: CGFloat) {
        guard let fish = active else { return }
        let power = CGFloat(fish.species.pull)
        runTimer -= dt
        if runTimer <= 0 {
            runDirection = -runDirection
            surging = CGFloat.random(in: 0...1) < 0.3 + power * 0.4
            runTimer = CGFloat.random(in: 1.1...2.3)
            fish.node.swim(surging ? 5 : 2.6)
            if surging { Effects.bubbles(at: fish.node.position, in: world) }
        }

        // Lean is -1 at the left edge and 1 at the right. Good pressure is against the run.
        let lean = min(1, max(-1, (finger - W / 2) / (W * 0.32)))
        let good = holding ? max(0, -lean * runDirection) : 0
        let bad = holding ? max(0, lean * runDirection) : 0
        var y = bait.position.y
        if holding {
            var speed = (0.75 + 0.75 * good) * CGFloat(rod.reel)
            if surging { speed *= 0.3 }
            y += speed * metre * dt
            var rise = surging ? 0.3 + power * 0.6 : 0.12 + power * 0.1
            rise *= 1 - 0.75 * good
            rise += bad * 0.3
            if !surging { rise -= good * 0.16 }
            tension += rise / CGFloat(rod.strength) * dt
            reelTick -= dt
            if reelTick <= 0 {
                reelTick = 0.12
                Sound.shared.play("reel")
            }
        } else {
            tension -= 0.5 * dt
            y -= (surging ? 1.1 : 0.3) * (0.4 + power) * metre * dt
        }
        tension = min(1.05, max(0, tension))
        y = max(-(bottomDepth - 1) * metre, y)

        var x = bait.position.x + runDirection * (50 + 80 * power) * dt - lean * (holding ? -20 : 0) * dt
        if x < 90 || x > W - 40 { runDirection = -runDirection }
        x = min(W - 40, max(90, x))
        bait.position = CGPoint(x: x, y: y)
        fish.node.face(runDirection)
        fish.node.position = CGPoint(x: x - runDirection * fish.node.length * 0.46, y: y - 8 + sin(clock * 9) * 3)
        fish.node.zRotation = sin(clock * 11) * 0.1

        if tension >= 1 { strain += dt } else { strain = max(0, strain - dt) }
        if tension <= 0.02 { slack += dt } else { slack = 0 }
        let side = runDirection > 0 ? "left" : "right"
        if tension > 0.78 {
            say("Let go for a moment")
        } else if slack > 0.4 {
            say("Too loose. Hold to reel")
        } else {
            say("Hold to reel, lean \(side)")
        }

        if strain > 0.35 {
            lose(fish, "The line snapped. Give it slack when it surges.")
        } else if slack > 1.6 {
            lose(fish, "It shook the hook. Keep a little tension.")
        } else if y > -metre * 0.45 {
            land(fish)
        }
    }

    private func endFight() {
        gaugeName.text = "Hush"
        tension = 0.3
        holding = false
    }

    private func lose(_ fish: Swimmer, _ reason: String) {
        Sound.shared.play("snap")
        Haptic.bad()
        fish.node.zRotation = 0
        flee(fish)
        endFight()
        phase = .casting
        toast(reason)
        run(.sequence([.wait(forDuration: 1.2), .run { [weak self] in self?.cast() }]))
    }

    private func land(_ fish: Swimmer) {
        phase = .result
        endFight()
        active = nil
        let top = CGPoint(x: bait.position.x, y: 0)
        Effects.splash(at: top, in: world)
        Sound.shared.play("win")
        Haptic.good()
        fish.node.removeFromParent()
        bobber.isHidden = true
        let isNew = Store.shared.record(fish.species, length: fish.size, depth: hookedDepth)
        say("")
        showCatch(fish, isNew: isNew)
    }

    // MARK: Result

    private func showCatch(_ fish: Swimmer, isNew: Bool) {
        let species = fish.species
        let width = min(W - 36, 360)
        let inner = width - 44
        let span = species.length.upperBound - species.length.lowerBound
        let quality = (fish.size - species.length.lowerBound) / span
        let worth = Int(Double(species.worth) * (0.8 + quality * 0.9))
        let experience = 8 + species.worth / 4

        let card = SKNode()
        let fact = Make.label(species.fact, Face.body, 16, Ink.ink, width: inner)
        let choice = Make.label(species.releaseOnly ? "This one always goes home." : "Let it go for experience, or trade it for silver scales?",
                                Face.bold, 16, Ink.ink, width: inner)
        let height = 300 + fact.frame.height + choice.frame.height
        card.addChild(Make.paper(CGSize(width: width, height: height), Ink.paper, seed: 44))
        let top = height / 2
        let left = -width / 2 + 22

        let pool = Make.paper(CGSize(width: width - 24, height: 132), Ink.water, seed: 45)
        pool.position.y = top - 78
        card.addChild(pool)
        let portrait = FishNode(species.id, length: min(width - 80, 230))
        portrait.position.y = top - 78
        card.addChild(portrait)
        portrait.run(.repeatForever(.sequence([.moveBy(x: 0, y: 7, duration: 1.1), .moveBy(x: 0, y: -7, duration: 1.1)])))
        if isNew {
            let stamp = SKNode()
            let word = Make.label("New species", Face.bold, 15, Ink.ink, align: .center, vertical: .center)
            stamp.addChild(Make.paper(CGSize(width: word.frame.width + 22, height: 28), Ink.pollen, seed: 46))
            stamp.addChild(word)
            stamp.position = CGPoint(x: width / 2 - 72, y: top - 24)
            stamp.zRotation = -0.07
            card.addChild(stamp)
        }

        let name = Make.label(species.name, Face.display, 28, Ink.ink)
        Make.fit(name, inner - 90)
        name.position = CGPoint(x: left, y: top - 158)
        card.addChild(name)
        let length = Make.label(String(format: "%.0f cm", fish.size), Face.display, 24, Ink.coral, align: .right)
        length.position = CGPoint(x: width / 2 - 22, y: top - 161)
        card.addChild(length)
        fact.position = CGPoint(x: left, y: top - 200)
        card.addChild(fact)
        choice.position = CGPoint(x: left, y: fact.position.y - fact.frame.height - 14)
        card.addChild(choice)

        let buttonY = -height / 2 + 42
        let done: (Bool) -> Void = { [weak self] released in
            self?.settle(released: released, worth: worth, experience: experience)
        }
        if species.releaseOnly {
            let free = TextButton("Release", size: CGSize(width: inner, height: 52), fill: Ink.mint) { done(true) }
            free.position.y = buttonY
            card.addChild(free)
        } else {
            let half = (inner - 12) / 2
            let free = TextButton("Release", size: CGSize(width: half, height: 52), fill: Ink.mint) { done(true) }
            free.position = CGPoint(x: -half / 2 - 6, y: buttonY)
            card.addChild(free)
            let trade = TextButton("Trade · \(worth)", size: CGSize(width: half, height: 52), fill: Ink.pollen, icon: "i_scale", seed: 7) { done(false) }
            trade.position = CGPoint(x: half / 2 + 6, y: buttonY)
            card.addChild(trade)
        }
        present(modal: card)
    }

    private func settle(released: Bool, worth: Int, experience: Int) {
        let before = Store.shared.data.level
        if released {
            let thanks = worth / 4
            Store.shared.data.released += 1
            Store.shared.data.xp += experience * 2
            Store.shared.data.scales += thanks
            toast("Off it goes. +\(experience * 2) experience, +\(thanks) scales")
        } else {
            Store.shared.data.traded += 1
            Store.shared.data.xp += experience
            Store.shared.data.scales += worth
            toast("Traded. +\(worth) scales, +\(experience) experience")
        }
        if Store.shared.data.level > before {
            Sound.shared.play("bell")
            toast("Level \(Store.shared.data.level). You are a \(Store.shared.data.title) now.")
        } else {
            Sound.shared.play("coin")
        }
        dismissModal()
        purse.refresh(animated: true)
        cast()
    }
}
