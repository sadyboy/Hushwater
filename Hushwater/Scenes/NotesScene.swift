import SpriteKit

/// Tasks from the neighbours, pinned to a wooden board.
final class NotesScene: BaseScene {

    private let purse = PurseNode()
    private var list: ScrollArea?

    override func build() {
        backgroundColor = UIColor(hex: 0xB07A66)
        for number in 0..<12 {
            let grain = Make.paper(CGSize(width: W + 20, height: 2), Ink.wood.withAlphaComponent(0.5), seed: 60 + number)
            add(grain, W / 2, CGFloat(number) * H / 12 + 20)
        }
        let top = addHeader("Notice Board", color: Ink.paper, purse: purse)
        fill(top)
    }

    private func fill(_ top: CGFloat) {
        list?.removeFromParent()
        let area = ScrollArea(rect: CGRect(x: 0, y: 0, width: W, height: top))
        area.zPosition = 10
        addChild(area)
        list = area
        scroller = area

        let save = Store.shared.data
        let open = Catalog.tasks.filter { !save.claimed.contains($0.id) }
        // Ready notes first, then the next few in order. The board never shows everything at once.
        let ready = open.filter { $0.progress(save) >= $0.target }
        let waiting = open.filter { $0.progress(save) < $0.target }.prefix(4)
        var y: CGFloat = -14

        if open.isEmpty {
            let text = Make.label("Every note is answered. Enjoy the quiet, you made it.", Face.display, 24, Ink.paper,
                                  width: W - 80, align: .center)
            text.position = CGPoint(x: W / 2, y: -120)
            area.content.addChild(text)
        }
        for (number, task) in (ready + waiting).enumerated() {
            let note = makeNote(task, save: save, number: number)
            note.node.position = CGPoint(x: W / 2, y: y - note.height / 2)
            area.content.addChild(note.node)
            y -= note.height + 18
        }
        let count = save.claimed.count
        if !open.isEmpty {
            let text = Make.label("\(count) of \(Catalog.tasks.count) notes answered", Face.bold, 15, Ink.paper,
                                  align: .center)
            text.position = CGPoint(x: W / 2, y: y - 4)
            area.content.addChild(text)
            y -= 40
        }
        area.finish(height: -y + safeBottom)
    }

    private func makeNote(_ task: TownTask, save: SaveData, number: Int) -> (node: SKNode, height: CGFloat) {
        let width = W - 52
        let inner = width - 40
        let done = task.progress(save) >= task.target
        let papers = [Ink.paper, Ink.peach, Ink.foam]
        let node = SKNode()
        let text = Make.label(task.text, Face.display, 20, Ink.ink, width: inner)
        let height = text.frame.height + 122

        let shade = Make.paper(CGSize(width: width, height: height), Ink.ink.withAlphaComponent(0.25), seed: 70 + number)
        shade.position = CGPoint(x: 3, y: -5)
        node.addChild(shade)
        node.addChild(Make.paper(CGSize(width: width, height: height), done ? Ink.pollen : papers[number % 3], seed: 70 + number))
        let pin = SKShapeNode(circleOfRadius: 7)
        pin.fillColor = Ink.coral
        pin.strokeColor = Ink.ink
        pin.lineWidth = 1.5
        pin.position.y = height / 2 - 8
        node.addChild(pin)

        let left = -width / 2 + 20
        text.position = CGPoint(x: left, y: height / 2 - 24)
        node.addChild(text)
        let from = Make.label(task.from, Face.body, 15, Ink.ink)
        from.position = CGPoint(x: left, y: text.position.y - text.frame.height - 8)
        node.addChild(from)

        let rowY = -height / 2 + 34
        if done {
            let button = TextButton("Collect · \(task.reward)", size: CGSize(width: inner, height: 46),
                                    fill: Ink.coral, icon: "i_scale") { [weak self] in
                self?.claim(task)
            }
            button.position.y = rowY
            node.addChild(button)
        } else {
            let value = min(task.target, task.progress(save))
            let bar = Make.progress(CGFloat(value) / CGFloat(task.target), width: inner - 130)
            bar.position = CGPoint(x: left + (inner - 130) / 2, y: rowY - 4)
            node.addChild(bar)
            let count = Make.label("\(value)/\(task.target)", Face.bold, 16, Ink.ink, vertical: .center)
            count.position = CGPoint(x: left + inner - 118, y: rowY - 4)
            node.addChild(count)
            let reward = Make.label("\(task.reward)", Face.bold, 16, Ink.ink, align: .right, vertical: .center)
            reward.position = CGPoint(x: left + inner - 24, y: rowY - 4)
            node.addChild(reward)
            let icon = Make.sprite("i_scale", width: 18)
            icon.position = CGPoint(x: left + inner - 9, y: rowY - 4)
            node.addChild(icon)
        }
        node.zRotation = [0.012, -0.015, 0.008, -0.01][number % 4]
        return (node, height)
    }

    private func claim(_ task: TownTask) {
        guard !Store.shared.data.claimed.contains(task.id) else { return }
        Store.shared.data.claimed.append(task.id)
        Store.shared.data.scales += task.reward
        Store.shared.data.xp += task.reward / 2
        Sound.shared.play("coin")
        Haptic.good()
        purse.refresh(animated: true)
        toast("Thank you! +\(task.reward) scales")
        fill(H - safeTop - 68)
    }
}
