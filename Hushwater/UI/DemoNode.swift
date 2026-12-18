import SpriteKit

/// Moving chalkboard pictures for the lessons, built from the same cut pieces as the game.
final class DemoNode: SKNode {

    convenience init(_ demo: Demo, size: CGSize) {
        self.init()
        let crop = SKCropNode()
        crop.maskNode = SKSpriteNode(color: .white, size: size)
        addChild(crop)
        let canvas = SKNode()
        crop.addChild(canvas)
        switch demo {
        case .still: still(canvas, size)
        case .bands: bands(canvas, size)
        case .strike: strike(canvas, size)
        case .lean: lean(canvas, size)
        case .knot: knot(canvas, size)
        case .weather: weather(canvas, size)
        case .hands: hands(canvas, size)
        case .tidy: tidy(canvas, size)
        }
    }

    private func water(_ node: SKNode, _ size: CGSize, level: CGFloat) {
        let height = size.height / 2 + level
        let body = Make.gradient(CGSize(width: size.width, height: height), [Ink.water, Ink.deep])
        body.position.y = -size.height / 2 + height / 2 - 8
        node.addChild(body)
        let wave = Make.strip("wave_front", height: 36)
        wave.position = CGPoint(x: -size.width / 2, y: level + 8)
        wave.zPosition = 5
        node.addChild(wave)
        let drift = SKAction.moveBy(x: -14, y: 0, duration: 1.8)
        drift.timingMode = .easeInEaseOut
        wave.run(.repeatForever(.sequence([drift, drift.reversed()])))
    }

    private func line(_ points: [CGPoint], _ color: UIColor = Ink.paper, width: CGFloat = 2) -> SKShapeNode {
        let path = CGMutablePath()
        for (index, point) in points.enumerated() {
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        let node = SKShapeNode(path: path)
        node.strokeColor = color
        node.fillColor = .clear
        node.lineWidth = width
        node.lineCap = .round
        node.lineJoin = .round
        return node
    }

    private func still(_ node: SKNode, _ size: CGSize) {
        water(node, size, level: size.height * 0.32)
        let hook = Make.sprite("hook", width: 24)
        hook.position = CGPoint(x: 50, y: -10)
        node.addChild(line([CGPoint(x: 50, y: size.height / 2), CGPoint(x: 50, y: 6)]))
        node.addChild(hook)
        let fish = FishNode("roach", length: 110)
        fish.position = CGPoint(x: -size.width / 2 - 60, y: -16)
        node.addChild(fish)
        let come = SKAction.moveTo(x: -22, duration: 3)
        come.timingMode = .easeOut
        let rings = SKAction.run { [weak node] in
            guard let node = node else { return }
            Effects.ripple(at: CGPoint(x: 50, y: -10), in: node, color: Ink.coral, radius: 70)
        }
        let jerk = SKAction.run { [weak hook] in
            hook?.run(.sequence([.moveBy(x: 0, y: 20, duration: 0.08), .moveBy(x: 0, y: -20, duration: 0.14)]))
        }
        let turn = SKAction.run { [weak fish] in fish?.face(-1) }
        let back = SKAction.run { [weak fish] in fish?.face(1) }
        fish.run(.repeatForever(.sequence([come, .wait(forDuration: 1), jerk, rings, turn,
                                           .moveTo(x: -size.width / 2 - 70, duration: 0.6),
                                           back, .wait(forDuration: 0.8)])))
    }

    private func bands(_ node: SKNode, _ size: CGSize) {
        water(node, size, level: size.height * 0.36)
        let rows: [(String, CGFloat, CGFloat)] = [("bleak", 0.2, 66), ("perch", -0.06, 88), ("bream", -0.34, 112)]
        for (number, row) in rows.enumerated() {
            let y = size.height * row.1
            let mark = line([CGPoint(x: -size.width / 2 + 12, y: y), CGPoint(x: -size.width / 2 + 34, y: y)], Ink.pollen, width: 3)
            node.addChild(mark)
            let fish = FishNode(row.0, length: row.2)
            fish.position = CGPoint(x: -40, y: y)
            node.addChild(fish)
            let go = SKAction.moveTo(x: size.width * 0.32, duration: 3 + Double(number) * 0.7)
            go.timingMode = .easeInEaseOut
            let home = SKAction.moveTo(x: -size.width * 0.25, duration: 3 + Double(number) * 0.7)
            home.timingMode = .easeInEaseOut
            let right = SKAction.run { [weak fish] in fish?.face(1) }
            let left = SKAction.run { [weak fish] in fish?.face(-1) }
            fish.run(.repeatForever(.sequence([right, go, left, home])))
        }
    }

    private func strike(_ node: SKNode, _ size: CGSize) {
        water(node, size, level: -4)
        let float = Make.sprite("bobber", width: 40)
        float.position = CGPoint(x: 0, y: 10)
        float.zPosition = 3
        node.addChild(float)
        let label = Make.label("Nibble", Face.display, 28, Ink.paper, align: .center, vertical: .center)
        label.position = CGPoint(x: 0, y: -size.height * 0.34)
        label.zPosition = 6
        node.addChild(label)
        let shake = SKAction.sequence([.moveBy(x: 0, y: -6, duration: 0.08), .moveBy(x: 0, y: 6, duration: 0.12)])
        let first = SKAction.run { [weak label] in
            label?.text = "Nibble: wait"
            label?.fontColor = Ink.paper
        }
        let second = SKAction.run { [weak label] in
            label?.text = "Bite: lift!"
            label?.fontColor = Ink.pollen
        }
        float.run(.repeatForever(.sequence([first, .wait(forDuration: 0.5), shake, .wait(forDuration: 0.4), shake, shake,
                                            .wait(forDuration: 0.9), second, .moveBy(x: 12, y: -58, duration: 0.3),
                                            .wait(forDuration: 1.1), .moveBy(x: -12, y: 58, duration: 0.5)])))
    }

    private func lean(_ node: SKNode, _ size: CGSize) {
        water(node, size, level: size.height * 0.1)
        let rod = SKSpriteNode(imageNamed: "rod_3")
        rod.anchorPoint = CGPoint(x: 0.08, y: 0.5)
        rod.position = CGPoint(x: 0, y: size.height * 0.14)
        rod.zRotation = .pi / 2
        rod.setScale(0.62)
        rod.zPosition = 6
        node.addChild(rod)
        let fish = FishNode("pike", length: 120)
        fish.position = CGPoint(x: 70, y: -size.height * 0.24)
        node.addChild(fish)
        let thread = SKShapeNode()
        thread.strokeColor = Ink.paper
        thread.lineWidth = 2
        thread.zPosition = 4
        node.addChild(thread)
        let track = SKAction.customAction(withDuration: 4) { [weak node, weak rod, weak fish] item, time in
            guard let node = node, let rod = rod, let fish = fish, let thread = item as? SKShapeNode else { return }
            let swing = sin(time / 4 * 2 * .pi)
            let heading: CGFloat = cos(time / 4 * 2 * .pi) >= 0 ? 1 : -1
            fish.position.x = swing * 88
            fish.face(heading)
            rod.zRotation = .pi / 2 + swing * 0.6
            let path = CGMutablePath()
            path.move(to: rod.convert(CGPoint(x: 154, y: 0), to: node))
            path.addLine(to: CGPoint(x: fish.position.x + heading * 54, y: fish.position.y))
            thread.path = path
        }
        thread.run(.repeatForever(track))
    }

    private func knot(_ node: SKNode, _ size: CGSize) {
        let board = SKSpriteNode(color: Ink.ink, size: size)
        node.addChild(board)
        let eye = SKShapeNode(circleOfRadius: 13)
        eye.strokeColor = Ink.silver
        eye.lineWidth = 6
        eye.position = CGPoint(x: 84, y: 0)
        node.addChild(eye)
        let shank = line([CGPoint(x: 99, y: 0), CGPoint(x: size.width / 2 + 10, y: 0)], Ink.silver, width: 7)
        node.addChild(shank)

        var points: [CGPoint] = []
        for step in 0...20 {
            points.append(CGPoint(x: -size.width / 2 + (size.width / 2 + 78) * CGFloat(step) / 20, y: 4))
        }
        for step in 0...10 {
            let angle = CGFloat.pi / 2 - CGFloat(step) / 10 * .pi
            points.append(CGPoint(x: 80 + cos(angle) * 14, y: -6 + sin(angle) * 10))
        }
        for step in 0...70 {
            let t = CGFloat(step) / 70
            points.append(CGPoint(x: 66 - t * 112, y: 4 - cos(t * .pi * 10) * 14))
        }
        for step in 0...24 {
            let t = CGFloat(step) / 24
            points.append(CGPoint(x: -46 + t * 108, y: 18 + sin(t * .pi) * 34))
        }
        points.append(CGPoint(x: 58, y: -20))
        points.append(CGPoint(x: 40, y: -40))

        let thread = SKShapeNode()
        thread.strokeColor = Ink.pollen
        thread.lineWidth = 4
        thread.lineCap = .round
        thread.lineJoin = .round
        node.addChild(thread)
        let all = points
        let draw = SKAction.customAction(withDuration: 6) { item, time in
            guard let thread = item as? SKShapeNode else { return }
            let count = max(2, Int(CGFloat(all.count) * min(1, time / 6)))
            let path = CGMutablePath()
            path.move(to: all[0])
            for point in all[1..<min(count, all.count)] { path.addLine(to: point) }
            thread.path = path
        }
        thread.run(.repeatForever(.sequence([draw, .wait(forDuration: 2)])))
    }

    private func weather(_ node: SKNode, _ size: CGSize) {
        node.addChild(Make.gradient(size, [Ink.lilac, Ink.peach]))
        let sun = Make.sprite("sun", width: 80)
        sun.position = CGPoint(x: -size.width * 0.24, y: size.height * 0.2)
        node.addChild(sun)
        water(node, size, level: -size.height * 0.16)
        for number in 1...2 {
            let cloud = Make.sprite("cloud_\(number)", width: number == 1 ? 150 : 110)
            cloud.position = CGPoint(x: size.width / 2 + 90, y: size.height * (number == 1 ? 0.22 : 0.06))
            node.addChild(cloud)
            let cross = SKAction.moveTo(x: -size.width / 2 - 100, duration: number == 1 ? 7 : 9)
            let reset = SKAction.moveTo(x: size.width / 2 + 100, duration: 0)
            cloud.run(.repeatForever(.sequence([cross, reset])))
        }
        let reeds = Make.sprite("reeds", width: 70)
        reeds.anchorPoint = CGPoint(x: 0.5, y: 0)
        reeds.position = CGPoint(x: size.width * 0.3, y: -size.height * 0.36)
        reeds.zPosition = 4
        node.addChild(reeds)
        let bend = SKAction.sequence([.rotate(toAngle: 0.16, duration: 0.9), .rotate(toAngle: 0.04, duration: 1.1)])
        bend.timingMode = .easeInEaseOut
        reeds.run(.repeatForever(bend))
    }

    private func hands(_ node: SKNode, _ size: CGSize) {
        water(node, size, level: -size.height * 0.08)
        let fish = FishNode("tench", length: 150)
        fish.position = CGPoint(x: -10, y: size.height * 0.02)
        fish.zPosition = 3
        node.addChild(fish)
        let palm = SKSpriteNode(imageNamed: "an_arm")
        palm.setScale(2.2)
        palm.position = CGPoint(x: -size.width * 0.24, y: -size.height * 0.12)
        palm.zPosition = 4
        node.addChild(palm)
        let drops = SKAction.run { [weak node] in
            guard let node = node else { return }
            Effects.bubbles(at: CGPoint(x: 10, y: -30), in: node, count: 4)
        }
        let lower = SKAction.moveBy(x: 0, y: -size.height * 0.22, duration: 1.2)
        lower.timingMode = .easeInEaseOut
        let away = SKAction.moveBy(x: size.width, y: -10, duration: 1.1)
        away.timingMode = .easeIn
        let home = SKAction.move(to: fish.position, duration: 0)
        fish.run(.repeatForever(.sequence([.wait(forDuration: 1.2), lower, drops, .wait(forDuration: 1), away, home])))
        palm.run(.repeatForever(.sequence([.wait(forDuration: 1.2), lower, .wait(forDuration: 2.1),
                                           lower.reversed(), .wait(forDuration: 0.001)])))
    }

    private func tidy(_ node: SKNode, _ size: CGSize) {
        node.addChild(Make.gradient(size, [Ink.lilac, Ink.peach]))
        water(node, size, level: -size.height * 0.2)
        let deck = Make.paper(CGSize(width: size.width + 20, height: 16), Ink.wood, seed: 90)
        deck.position.y = -size.height * 0.16
        deck.zPosition = 6
        node.addChild(deck)
        var coil: [CGPoint] = []
        for step in 0...60 {
            let angle = CGFloat(step) * 0.5
            let radius = 8 + CGFloat(step) * 0.42
            coil.append(CGPoint(x: cos(angle) * radius, y: sin(angle) * radius * 0.6))
        }
        let litter = line(coil, Ink.ink, width: 2)
        litter.position = CGPoint(x: -30, y: -size.height * 0.02)
        node.addChild(litter)
        let leaf = Make.sprite("i_leaf", width: 60)
        leaf.position = litter.position
        leaf.setScale(0)
        node.addChild(leaf)
        litter.run(.repeatForever(.sequence([.wait(forDuration: 1.4),
                                             .group([.moveBy(x: 0, y: 46, duration: 0.5), .fadeOut(withDuration: 0.5)]),
                                             .wait(forDuration: 2.1), .moveBy(x: 0, y: -46, duration: 0),
                                             .fadeIn(withDuration: 0.4)])))
        leaf.run(.repeatForever(.sequence([.wait(forDuration: 1.9), .scale(to: 1, duration: 0.3),
                                           .wait(forDuration: 1.4), .scale(to: 0, duration: 0.3), .wait(forDuration: 0.5)])))
        let gull = Effects.gull()
        gull.setScale(1.3)
        gull.position = CGPoint(x: size.width * 0.24, y: size.height * 0.26)
        node.addChild(gull)
        gull.run(.repeatForever(.sequence([.moveBy(x: 0, y: 10, duration: 1), .moveBy(x: 0, y: -10, duration: 1)])))
    }
}
