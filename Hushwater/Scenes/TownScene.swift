import SpriteKit

/// The hub. The town itself is the menu: swipe along the pier and walk into buildings.
final class TownScene: BaseScene {

    static var lastIndex = 3

    private var index = TownScene.lastIndex
    private var offset: CGFloat = 0
    private var dragging = false
    private var clock: CGFloat = 0
    private var flick: CGFloat = 0

    private let town = SKNode()
    private let card = SKNode()
    private let purse = PurseNode()
    private var buildings: [SKNode] = []
    private var farHills: StripNode?
    private var nearHills: StripNode?
    private var backWave: StripNode?
    private var frontWave: StripNode?
    private var swimmers: [(node: FishNode, speed: CGFloat)] = []

    private var waterY: CGFloat { H * 0.43 }
    private var houseScale: CGFloat { min(1.45, W / 292) }
    private var stride: CGFloat { 206 * houseScale }
    private var cardTop: CGFloat { safeBottom + 184 }

    override func build() {
        offset = CGFloat(index) * stride
        buildSky()
        buildWater()
        add(town, W / 2, waterY, z: 10)
        for place in Catalog.places { addBuilding(place) }
        addAngler()
        add(card, 0, 0, z: 50)
        addHud()
        refreshCard()
        layoutTown()
    }

    // MARK: Backdrop

    private func buildSky() {
        let hour = Calendar.current.component(.hour, from: Date())
        let colors: [UIColor]
        switch hour {
        case 6..<17: colors = [UIColor(hex: 0xA9D6E5), UIColor(hex: 0xE9F3DA)]
        case 17..<21: colors = [Ink.lilac, Ink.peach]
        default: colors = [Ink.night, UIColor(hex: 0x8E86C4)]
        }
        let skyHeight = H - waterY + 30
        add(Make.gradient(CGSize(width: W, height: skyHeight), colors), W / 2, waterY - 30 + skyHeight / 2)
        let isNight = hour < 6 || hour >= 21
        let sun = Make.sprite("sun", width: isNight ? 60 : 92)
        if isNight {
            sun.color = Ink.paper
            sun.colorBlendFactor = 0.6
        }
        add(sun, W * 0.76, waterY + (H - waterY) * 0.66, z: 1)

        for number in 1...2 {
            let cloud = Make.sprite("cloud_\(number)", width: number == 1 ? 130 : 88)
            cloud.alpha = isNight ? 0.35 : 0.9
            add(cloud, W * (number == 1 ? 0.25 : 0.9), waterY + (H - waterY) * (number == 1 ? 0.72 : 0.56), z: 2)
            let drift = SKAction.moveBy(x: 26, y: 0, duration: 9)
            drift.timingMode = .easeInEaseOut
            cloud.run(.repeatForever(.sequence([drift, drift.reversed()])))
        }

        let far = Make.strip("hill_far", height: 130)
        add(far, 0, waterY + 112, z: 3)
        farHills = far
        let near = Make.strip("hill_near", height: 90)
        add(near, 0, waterY + 62, z: 4)
        nearHills = near

        for number in 0..<2 {
            let gull = Effects.gull()
            let y = waterY + (H - waterY) * (number == 0 ? 0.62 : 0.5)
            add(gull, -60, y, z: 5)
            let fly = SKAction.moveTo(x: W + 60, duration: number == 0 ? 15 : 21)
            let home = SKAction.moveTo(x: -60, duration: 0)
            let bob = SKAction.sequence([.moveBy(x: 0, y: 14, duration: 1.6), .moveBy(x: 0, y: -14, duration: 1.6)])
            gull.run(.sequence([.wait(forDuration: Double(number) * 6),
                                .repeatForever(.sequence([fly, home, .wait(forDuration: 5)]))]))
            gull.run(.repeatForever(bob))
        }
    }

    private func buildWater() {
        let back = Make.strip("wave_back", height: 44)
        add(back, 0, waterY + 22, z: 8)
        backWave = back
        add(Make.gradient(CGSize(width: W, height: waterY), [Ink.water, Ink.deep, Ink.ink]), W / 2, waterY / 2 - 8, z: 8)
        // A second, see-through sheet in front of the stilts makes them sink into the deep.
        let veil = Make.gradient(CGSize(width: W, height: waterY),
                                 [Ink.water.withAlphaComponent(0.2), Ink.deep, Ink.deep, Ink.ink, Ink.ink])
        add(veil, W / 2, waterY / 2 - 12, z: 20)
        let front = Make.strip("wave_front", height: 40)
        front.alpha = 0.92
        add(front, 0, waterY + 8, z: 21)
        frontWave = front

        let known = Array(Store.shared.data.catches.keys.sorted())
        let cast = known.isEmpty ? ["bleak", "roach"] : Array(known.shuffled().prefix(4))
        for (number, id) in cast.enumerated() {
            let fish = FishNode(id, length: CGFloat.random(in: 44...70))
            let direction: CGFloat = number % 2 == 0 ? 1 : -1
            fish.face(direction)
            let low = cardTop + 24
            let high = max(low + 4, waterY - 44)
            add(fish, CGFloat.random(in: 0...W), CGFloat.random(in: low...high), z: 22)
            swimmers.append((node: fish, speed: direction * CGFloat.random(in: 16...34)))
        }
    }

    // MARK: Buildings

    private func addBuilding(_ place: Place) {
        let node = SKNode()
        node.setScale(houseScale)
        node.position.x = CGFloat(buildings.count) * stride
        town.addChild(node)
        buildings.append(node)
        dress(node, place)
        node.isAccessibilityElement = true
        node.accessibilityLabel = place.name
    }

    /// Puts the right slices on a plot for its current stage.
    private func dress(_ node: SKNode, _ place: Place) {
        node.removeAllChildren()
        let stage = Store.shared.stage(place)
        let image = stage == 0 ? "b_ruin" : (stage == 1 ? "b_frame" : place.image)
        let house = SKSpriteNode(imageNamed: image)
        house.anchorPoint = CGPoint(x: 0.5, y: 55.0 / 270)
        node.addChild(house)
        guard stage >= 2 else { return }

        // Art is drawn on a 200 x 270 sheet with the waterline at y = 215.
        func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x - 100, y: 215 - y) }

        switch place.id {
        case "cabin":
            for number in 0..<3 {
                let puff = Make.sprite("smoke", width: 16)
                puff.alpha = 0
                node.addChild(puff)
                let start = SKAction.run { [weak puff] in
                    puff?.position = at(133, 42)
                    puff?.setScale(0.5)
                }
                let rise = SKAction.group([.moveBy(x: 24, y: 62, duration: 3.6), .scale(to: 1.7, duration: 3.6),
                                           .sequence([.fadeAlpha(to: 0.85, duration: 0.5), .fadeOut(withDuration: 3.1)])])
                puff.run(.sequence([.wait(forDuration: Double(number) * 1.2), .repeatForever(.sequence([start, rise]))]))
            }
        case "hammock":
            let swing = SKSpriteNode(imageNamed: "hammock")
            swing.anchorPoint = CGPoint(x: 0.5, y: 1)
            swing.position = at(100, 98)
            node.addChild(swing)
            sway(swing, 0.05, 2.1)
        case "light":
            let glow = Make.sprite("glow", width: 110)
            glow.position = at(100, 45)
            glow.run(.repeatForever(.sequence([.fadeAlpha(to: 0.5, duration: 1.4), .fadeAlpha(to: 1, duration: 1.4)])))
            node.addChild(glow)
            let beam = SKSpriteNode(imageNamed: "beam")
            beam.anchorPoint = CGPoint(x: 0, y: 0.5)
            beam.position = at(100, 45)
            beam.zRotation = 0.12
            beam.run(.repeatForever(.sequence([.scaleX(to: -1, duration: 2.6), .scaleX(to: 1, duration: 2.6)])))
            node.addChild(beam)
        case "board":
            hang("lantern", at(38, 92), in: node, width: 18)
            hang("lantern", at(162, 92), in: node, width: 18)
        case "tea":
            hang("lantern", at(30, 114), in: node, width: 20)
            hang("lantern", at(170, 114), in: node, width: 20)
        case "school", "loft", "library", "tackle":
            // Bunting: five separate flags, each with its own flutter.
            let colors = [Ink.coral, Ink.paper, Ink.pollen, Ink.paper, Ink.mint]
            for number in 0..<5 {
                let flag = SKSpriteNode(imageNamed: "flag")
                flag.setScale(0.62)
                flag.anchorPoint = CGPoint(x: 0.5, y: 1)
                flag.color = colors[number]
                flag.colorBlendFactor = 1
                flag.position = at(24 + CGFloat(number) * 12, 179)
                node.addChild(flag)
                sway(flag, 0.18, 0.7 + Double(number) * 0.08)
            }
        default:
            break
        }
    }

    private func hang(_ image: String, _ point: CGPoint, in node: SKNode, width: CGFloat) {
        let glow = Make.sprite("glow", width: 60)
        glow.position = CGPoint(x: point.x, y: point.y - 14)
        node.addChild(glow)
        let lamp = Make.sprite(image, width: width)
        lamp.anchorPoint = CGPoint(x: 0.5, y: 1)
        lamp.position = point
        node.addChild(lamp)
        sway(lamp, 0.12, 1.3)
    }

    private func sway(_ node: SKNode, _ angle: CGFloat, _ duration: TimeInterval) {
        let left = SKAction.rotate(toAngle: -angle, duration: duration)
        let right = SKAction.rotate(toAngle: angle, duration: duration)
        left.timingMode = .easeInEaseOut
        right.timingMode = .easeInEaseOut
        node.run(.repeatForever(.sequence([left, right])))
    }

    private func addAngler() {
        let cabin = Catalog.places.firstIndex { $0.id == "cabin" } ?? 0
        let angler = AnglerNode(hat: Store.shared.data.hat, rod: Store.shared.data.rod)
        angler.setScale(0.56 * houseScale)
        angler.position = CGPoint(x: CGFloat(cabin) * stride + 78 * houseScale, y: 49 * houseScale)
        angler.zPosition = 5
        town.addChild(angler)

        let tip = angler.rodTip(in: town)
        let path = CGMutablePath()
        path.move(to: tip)
        path.addLine(to: CGPoint(x: tip.x + 4, y: 6))
        let thread = SKShapeNode(path: path)
        thread.strokeColor = Ink.ink
        thread.lineWidth = 1
        thread.zPosition = 5
        town.addChild(thread)
        let bobber = Make.sprite("bobber", width: 11)
        bobber.position = CGPoint(x: tip.x + 4, y: 2)
        bobber.zPosition = 13
        town.addChild(bobber)
        bobber.run(.repeatForever(.sequence([.moveBy(x: 0, y: 3, duration: 0.9), .moveBy(x: 0, y: -3, duration: 0.9)])))
    }

    // MARK: Hud and card

    private func addHud() {
        let save = Store.shared.data
        let y = H - safeTop - 30
        let name = Make.label(save.skipper, Face.display, 21, Ink.ink, vertical: .center)
        Make.fit(name, W * 0.42)
        let rank = Make.label("Level \(save.level) · \(save.title)", Face.bold, 14, Ink.ink, vertical: .center)
        let width = max(name.frame.width, rank.frame.width) + 28
        let tag = TapArea(CGSize(width: width, height: 54), label: "\(save.skipper), level \(save.level). Open profile") {
            Router.shared.go(ProfileScene())
        }
        tag.addChild(Make.paper(CGSize(width: width, height: 54), Ink.paper, seed: 14))
        name.position = CGPoint(x: 14 - width / 2, y: 11)
        rank.position = CGPoint(x: 14 - width / 2, y: -13)
        tag.addChild(name)
        tag.addChild(rank)
        add(tag, 16 + width / 2, y, z: 60)
        purse.refresh()
        add(purse, W - 16, y, z: 60)
    }

    private func refreshCard() {
        card.removeAllChildren()
        let place = Catalog.places[index]
        let stage = Store.shared.stage(place)
        let height = cardTop + 12
        let sheet = Make.paper(CGSize(width: W + 14, height: height), Ink.paper, seed: 31)
        sheet.position = CGPoint(x: W / 2, y: height / 2 - 12)
        card.addChild(sheet)

        // Pier posts: one per place, the current one stands taller.
        let gap: CGFloat = 17
        let count = Catalog.places.count
        for number in 0..<count {
            let current = number == index
            let post = SKSpriteNode(color: current ? Ink.coral : Ink.ink.withAlphaComponent(0.35),
                                    size: CGSize(width: 5, height: current ? 20 : 11))
            post.anchorPoint = CGPoint(x: 0.5, y: 0)
            post.position = CGPoint(x: W / 2 + (CGFloat(number) - CGFloat(count - 1) / 2) * gap, y: cardTop - 4)
            card.addChild(post)
        }

        let title = Make.label(place.name, Face.display, 26, Ink.ink)
        Make.fit(title, W - 48)
        title.position = CGPoint(x: 24, y: cardTop - 18)
        card.addChild(title)
        let text = stage >= 2 ? place.line : place.ruinLine
        let body = Make.label(text, Face.body, 16, Ink.ink, width: W - 48)
        body.position = CGPoint(x: 24, y: cardTop - 54)
        card.addChild(body)

        let rowY = safeBottom + 36
        let half = (W - 48 - 12) / 2
        let fish = TextButton("Go fishing", size: CGSize(width: half, height: 52), fill: Ink.coral) {
            Router.shared.go(FishingScene())
        }
        fish.position = CGPoint(x: W - 24 - half / 2, y: rowY)
        card.addChild(fish)

        let size = CGSize(width: half, height: 52)
        let button: TextButton
        if stage < 2 {
            let cost = place.costs[stage]
            button = TextButton(stage == 0 ? "Repair · \(cost)" : "Finish · \(cost)", size: size,
                                fill: Ink.pollen, icon: "i_scale", seed: 5) { [weak self] in
                self?.restore(place, cost: cost)
            }
        } else {
            button = TextButton(place.verb, size: size, fill: Ink.mint, seed: 5) { [weak self] in
                self?.enter(place)
            }
            if !place.costs.isEmpty { button.disable() }
        }
        button.position = CGPoint(x: 24 + half / 2, y: rowY)
        card.addChild(button)
    }

    private func enter(_ place: Place) {
        switch place.id {
        case "hammock": Router.shared.go(RestScene())
        case "school": Router.shared.go(LessonsScene())
        case "board": Router.shared.go(NotesScene())
        case "cabin": Router.shared.go(ProfileScene())
        case "tackle": Router.shared.go(RodsScene())
        case "library": Router.shared.go(LibraryScene())
        default: break
        }
    }

    private func restore(_ place: Place, cost: Int) {
        guard Store.shared.spend(cost) else {
            Haptic.bad()
            toast("You need \(cost - Store.shared.data.scales) more silver scales.")
            return
        }
        let stage = Store.shared.stage(place) + 1
        Store.shared.data.stages[place.id] = stage
        Store.shared.data.xp += 20 * stage
        purse.refresh(animated: true)
        Sound.shared.play("hammer")
        Haptic.thump()
        let node = buildings[index]
        Effects.sawdust(at: CGPoint(x: node.position.x, y: 60), in: town)
        let squash = SKAction.sequence([.scaleY(to: houseScale * 0.9, duration: 0.1), .scaleY(to: houseScale * 1.06, duration: 0.14),
                                        .scaleY(to: houseScale, duration: 0.12)])
        node.run(.sequence([.wait(forDuration: 0.35), .run { [weak self, weak node] in
            guard let self = self, let node = node else { return }
            self.dress(node, place)
            self.refreshCard()
            if stage >= 2 {
                Sound.shared.play("win")
                Haptic.good()
                self.toast("\(place.name) is whole again.")
            }
        }, squash]))
    }

    // MARK: Movement

    private func layoutTown() {
        town.position.x = W / 2 - offset
        farHills?.scroll(to: offset * 0.12)
        nearHills?.scroll(to: offset * 0.3)
        backWave?.scroll(to: offset * 0.7 - clock * 12)
        frontWave?.scroll(to: offset + clock * 18)
    }

    override func touchBegan(at point: CGPoint) {
        dragging = point.y > cardTop
        flick = 0
    }

    override func touchMoved(to point: CGPoint, by delta: CGVector) {
        guard dragging else { return }
        let limit = CGFloat(Catalog.places.count - 1) * stride
        let beyond = offset < 0 || offset > limit
        offset -= delta.dx * (beyond ? 0.35 : 1)
        flick = flick * 0.5 - delta.dx * 0.5
    }

    override func touchEnded(at point: CGPoint) {
        guard dragging else { return }
        dragging = false
        var target = Int((offset / stride).rounded())
        if abs(flick) > 4 && target == index { target += flick > 0 ? 1 : -1 }
        let wasTap = abs(flick) < 1 && abs(offset - CGFloat(index) * stride) < 6
        if wasTap {
            // Tapping a neighbour walks there. Tapping the current building enters it.
            let side = point.x - W / 2
            if abs(side) > stride * 0.5 {
                target += side > 0 ? 1 : -1
            } else if point.y > waterY, point.y < waterY + 215 * houseScale, Catalog.places[index].costs.isEmpty {
                enter(Catalog.places[index])
                return
            }
        }
        target = min(Catalog.places.count - 1, max(0, target))
        if target != index {
            index = target
            TownScene.lastIndex = target
            Haptic.tap()
            refreshCard()
        }
    }

    override func tick(_ dt: CGFloat) {
        clock += dt
        if !dragging {
            let target = CGFloat(index) * stride
            offset += (target - offset) * min(1, dt * 9)
        }
        layoutTown()
        for swimmer in swimmers {
            swimmer.node.position.x += swimmer.speed * dt
            if swimmer.speed > 0 && swimmer.node.position.x > W + 50 { swimmer.node.position.x = -50 }
            if swimmer.speed < 0 && swimmer.node.position.x < -50 { swimmer.node.position.x = W + 50 }
        }
    }
}
