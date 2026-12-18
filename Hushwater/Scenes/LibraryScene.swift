import SpriteKit

/// One tall tank. Every species floats at the depth where it lives, so scrolling down is diving.
final class LibraryScene: BaseScene {

    override func build() {
        backgroundColor = Ink.deep
        let save = Store.shared.data
        let top = addHeader("Fish Library", color: Ink.paper)
        let counter = Make.label("\(save.catches.count) of \(Catalog.species.count)", Face.bold, 16, Ink.pollen,
                                 align: .right, vertical: .center)
        add(counter, W - 20, top + 38, z: 100)

        let area = ScrollArea(rect: CGRect(x: 0, y: 0, width: W, height: top))
        addChild(area)
        scroller = area

        let sorted = Catalog.species.sorted { middle($0) < middle($1) }
        let row: CGFloat = 128
        let total = CGFloat(sorted.count) * row + 90
        let water = Make.gradient(CGSize(width: W, height: total + H), [Ink.shallow, Ink.water, Ink.deep, Ink.ink, Ink.ink])
        water.position = CGPoint(x: W / 2, y: -(total + H) / 2 + 60)
        area.content.addChild(water)
        let rope = SKSpriteNode(color: Ink.foam.withAlphaComponent(0.45), size: CGSize(width: 2, height: total))
        rope.position = CGPoint(x: 62, y: -total / 2)
        area.content.addChild(rope)

        for (number, species) in sorted.enumerated() {
            let y = -CGFloat(number) * row - row / 2 - 8
            let record = save.catches[species.id]
            let knot = SKSpriteNode(color: Ink.foam, size: CGSize(width: 14, height: 3))
            knot.position = CGPoint(x: 62, y: y)
            area.content.addChild(knot)
            let mark = Make.label("\(Int(middle(species).rounded())) m", Face.bold, 15, Ink.paper, align: .right, vertical: .center)
            mark.position = CGPoint(x: 50, y: y)
            area.content.addChild(mark)

            let name = record == nil ? "Unknown fish" : species.name
            let spot = TapArea(CGSize(width: W - 84, height: row - 8), label: name) { [weak self] in
                self?.open(species, record: record)
            }
            spot.position = CGPoint(x: 72 + (W - 84) / 2, y: y)
            let size = min(W * 0.52, 92 + CGFloat(species.length.upperBound) * 0.62)
            let fish = FishNode(species.id, length: size, silhouette: record == nil ? Ink.ink : nil)
            fish.alpha = record == nil ? 0.55 : 1
            fish.position.y = 14
            let direction: CGFloat = number % 2 == 0 ? 1 : -1
            fish.face(direction)
            let drift = SKAction.moveBy(x: 12 * direction, y: 0, duration: 2.4 + Double(number % 4) * 0.3)
            drift.timingMode = .easeInEaseOut
            fish.run(.repeatForever(.sequence([drift, drift.reversed()])))
            spot.addChild(fish)
            let label = Make.label(name, Face.bold, 16, Ink.paper, align: .center, vertical: .center)
            label.position.y = -46
            spot.addChild(label)
            area.content.addChild(spot)
        }
        let bed = Make.strip("seabed", height: 90)
        bed.position.y = -total + 30
        area.content.addChild(bed)
        area.finish(height: total + 40)
    }

    private func middle(_ species: Species) -> Double {
        (species.depth.lowerBound + species.depth.upperBound) / 2
    }

    private func open(_ species: Species, record: CatchRecord?) {
        let width = min(W - 36, 360)
        let inner = width - 44
        let depth = String(format: "%.0f to %.0f metres", species.depth.lowerBound, species.depth.upperBound)
        var rows: [(String, String)] = [("Depth", depth), ("Nature", species.temper.rawValue)]
        if let record = record {
            rows.append(("Caught", "\(record.count)"))
            rows.append(("Longest", String(format: "%.0f cm", record.best)))
        }
        let text: String
        if record != nil {
            text = species.fact
        } else if species.night {
            text = "You have not met this one yet. It follows the lamp, so the Old Lighthouse must be lit."
        } else {
            text = "You have not met this one yet. " + species.temper.advice
        }
        let body = Make.label(text, Face.body, 16, Ink.ink, width: inner)
        let height = 296 + CGFloat(rows.count) * 26 + body.frame.height
        let card = SKNode()
        card.addChild(Make.paper(CGSize(width: width, height: height), Ink.paper, seed: 81))
        let left = -width / 2 + 22
        var y = height / 2 - 78
        let pool = Make.paper(CGSize(width: width - 24, height: 132), Ink.water, seed: 82)
        pool.position.y = y
        card.addChild(pool)
        let fish = FishNode(species.id, length: min(width - 80, 230), silhouette: record == nil ? Ink.ink : nil)
        fish.position.y = y
        card.addChild(fish)
        y -= 80
        let name = Make.label(record == nil ? "Unknown fish" : species.name, Face.display, 28, Ink.ink)
        Make.fit(name, inner)
        name.position = CGPoint(x: left, y: y)
        card.addChild(name)
        y -= 34
        let latin = Make.label(record == nil ? "Catch it to learn its name" : species.latin, Face.body, 15, Ink.water)
        latin.position = CGPoint(x: left, y: y)
        card.addChild(latin)
        y -= 32
        for row in rows {
            let key = Make.label(row.0, Face.bold, 16, Ink.ink)
            key.position = CGPoint(x: left, y: y)
            card.addChild(key)
            let value = Make.label(row.1, Face.body, 16, Ink.ink)
            value.position = CGPoint(x: left + 88, y: y)
            card.addChild(value)
            y -= 26
        }
        body.position = CGPoint(x: left, y: y - 8)
        card.addChild(body)
        let close = TextButton("Back to the tank", size: CGSize(width: inner, height: 50), fill: Ink.mint) { [weak self] in
            self?.dismissModal()
        }
        close.position.y = -height / 2 + 40
        card.addChild(close)
        present(modal: card)
    }
}
