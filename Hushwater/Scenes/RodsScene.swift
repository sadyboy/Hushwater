import SpriteKit

/// The rack. Rods hang one above another, and the line under each one shows how deep it goes.
final class RodsScene: BaseScene {

    private let purse = PurseNode()
    private var list: ScrollArea?

    override func build() {
        backgroundColor = Ink.pollen
        let top = addHeader("Tackle Shed", color: Ink.ink, purse: purse)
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
        let deepest = Catalog.rods.map { $0.line }.max() ?? 22
        var y: CGFloat = -10
        for rod in Catalog.rods {
            let owned = save.rods.contains(rod.id)
            let inUse = save.rod == rod.id
            let width = W - 48

            let pole = Make.sprite("rod_\(rod.id)", width: width)
            pole.position = CGPoint(x: W / 2, y: y - 26)
            area.content.addChild(pole)
            for side in [-1, 1] {
                let peg = SKSpriteNode(color: Ink.ink, size: CGSize(width: 6, height: 14))
                peg.position = CGPoint(x: W / 2 + CGFloat(side) * width * 0.3, y: y - 34)
                area.content.addChild(peg)
            }
            if inUse {
                let bend = SKAction.sequence([.rotate(toAngle: 0.02, duration: 1.2), .rotate(toAngle: -0.02, duration: 1.2)])
                bend.timingMode = .easeInEaseOut
                pole.run(.repeatForever(bend))
            }

            let buttonWidth: CGFloat = 124
            let name = Make.label(rod.name, Face.display, 23, Ink.ink)
            Make.fit(name, width - buttonWidth - 16)
            name.position = CGPoint(x: 24, y: y - 58)
            area.content.addChild(name)
            let note = Make.label(rod.note, Face.body, 16, Ink.ink, width: width - buttonWidth - 16)
            note.position = CGPoint(x: 24, y: y - 88)
            area.content.addChild(note)

            let button: TextButton
            let size = CGSize(width: buttonWidth, height: 46)
            if inUse {
                button = TextButton("In hand", size: size, fill: Ink.mint) {}
                button.isOn = false
            } else if owned {
                button = TextButton("Take it", size: size, fill: Ink.paper) { [weak self] in self?.take(rod) }
            } else {
                button = TextButton("\(rod.cost)", size: size, fill: Ink.coral, icon: "i_scale") { [weak self] in self?.buy(rod) }
                button.announce("Buy \(rod.name) for \(rod.cost) scales")
            }
            button.position = CGPoint(x: W - 24 - buttonWidth / 2, y: y - 84)
            area.content.addChild(button)

            let barY = min(y - 88 - note.frame.height - 18, y - 128)
            let bar = Make.progress(CGFloat(rod.line / deepest), width: width - 104, height: 8, color: Ink.water)
            bar.position = CGPoint(x: 24 + (width - 104) / 2, y: barY)
            area.content.addChild(bar)
            let reach = Make.label("\(Int(rod.line)) m of line", Face.bold, 14, Ink.ink, align: .right, vertical: .center)
            reach.position = CGPoint(x: W - 24, y: barY)
            area.content.addChild(reach)
            y = barY - 34
        }
        area.finish(height: -y + safeBottom)
    }

    private func take(_ rod: Rod) {
        Store.shared.data.rod = rod.id
        toast("\(rod.name) is in your hands.")
        fill(H - safeTop - 68)
    }

    private func buy(_ rod: Rod) {
        guard Store.shared.spend(rod.cost) else {
            Haptic.bad()
            toast("You need \(rod.cost - Store.shared.data.scales) more silver scales.")
            return
        }
        Store.shared.data.rods.append(rod.id)
        Store.shared.data.rod = rod.id
        Sound.shared.play("win")
        Haptic.good()
        purse.refresh(animated: true)
        toast("\(rod.name) is yours. It reaches \(Int(rod.line)) metres.")
        fill(H - safeTop - 68)
    }
}
