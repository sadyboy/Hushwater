import SpriteKit
import UIKit

/// The keeper's logbook: who you are, what you have done, and the settings.
final class ProfileScene: BaseScene {

    private var list: ScrollArea?
    private var avatar: AnglerNode?

    override func build() {
        backgroundColor = Ink.peach
        let top = addHeader("Keeper's Cabin", color: Ink.ink)
        fill(top)
    }

    private func fill(_ top: CGFloat) {
        list?.removeFromParent()
        let area = ScrollArea(rect: CGRect(x: 0, y: 0, width: W, height: top))
        area.zPosition = 10
        addChild(area)
        list = area
        scroller = area
        let page = area.content
        let save = Store.shared.data
        let left: CGFloat = 24
        let width = W - 48

        // Portrait on a plank, name beside it.
        let window = Make.paper(CGSize(width: 124, height: 150), Ink.lilac, seed: 120)
        window.position = CGPoint(x: left + 62, y: -86)
        page.addChild(window)
        let person = AnglerNode(hat: save.hat, rod: nil)
        person.setScale(1.05)
        person.position = CGPoint(x: left + 54, y: -112)
        page.addChild(person)
        avatar = person

        let textX = left + 142
        let textWidth = W - textX - 24
        let name = Make.label(save.skipper, Face.display, 28, Ink.ink)
        Make.fit(name, textWidth - 46)
        name.position = CGPoint(x: textX, y: -18)
        page.addChild(name)
        let pen = IconButton("i_pen", label: "Change name", fill: Ink.paper) { [weak self] in self?.rename() }
        pen.position = CGPoint(x: W - 46, y: -32)
        page.addChild(pen)
        let title = Make.label(save.title, Face.bold, 17, Ink.ink)
        title.position = CGPoint(x: textX, y: -60)
        page.addChild(title)
        let level = Make.label("Level \(save.level)", Face.body, 16, Ink.ink)
        level.position = CGPoint(x: textX, y: -88)
        page.addChild(level)
        let bar = Make.progress(CGFloat(save.levelProgress), width: textWidth)
        bar.position = CGPoint(x: textX + textWidth / 2, y: -122)
        page.addChild(bar)
        let next = 40 * save.level * save.level - save.xp
        let nextLabel = Make.label("\(next) experience to go", Face.body, 14, Ink.ink)
        nextLabel.position = CGPoint(x: textX, y: -136)
        page.addChild(nextLabel)

        var y: CGFloat = -186
        let step = min(86, width / 4)
        for index in 1...4 {
            let spot = TapArea(CGSize(width: step, height: 60), label: "Hat \(index)") { [weak self, weak page] in
                Store.shared.data.hat = index
                self?.avatar?.wear(index)
                for other in 1...4 {
                    page?.childNode(withName: "hat\(other)")?.childNode(withName: "mark")?.isHidden = other != index
                }
            }
            spot.name = "hat\(index)"
            spot.position = CGPoint(x: W / 2 + (CGFloat(index) - 2.5) * step, y: y - 24)
            let mark = Make.paper(CGSize(width: step - 8, height: 52), Ink.pollen, seed: index)
            mark.name = "mark"
            mark.isHidden = index != save.hat
            spot.addChild(mark)
            spot.addChild(Make.sprite("hat_\(index)", width: 52))
            page.addChild(spot)
        }
        y -= 78

        // Logbook: ruled lines, like a real one.
        let rows: [(String, String)] = [
            ("Fish caught", "\(save.totalCatches)"),
            ("Let go", "\(save.released)"),
            ("Species met", "\(save.catches.count) of \(Catalog.species.count)"),
            ("Deepest catch", String(format: "%.1f m", save.deepest)),
            ("Minutes rested", "\(save.restMinutes)"),
            ("Notes answered", "\(save.claimed.count) of \(Catalog.tasks.count)")
        ]
        let bookHeight = CGFloat(rows.count) * 38 + 24
        let book = Make.paper(CGSize(width: width, height: bookHeight), Ink.paper, seed: 121)
        book.position = CGPoint(x: W / 2, y: y - bookHeight / 2)
        page.addChild(book)
        for (number, row) in rows.enumerated() {
            let rowY = y - 12 - CGFloat(number) * 38 - 19
            let key = Make.label(row.0, Face.body, 17, Ink.ink, vertical: .center)
            key.position = CGPoint(x: left + 16, y: rowY)
            page.addChild(key)
            let value = Make.label(row.1, Face.bold, 17, Ink.ink, align: .right, vertical: .center)
            value.position = CGPoint(x: W - left - 16, y: rowY)
            page.addChild(value)
            if number > 0 {
                let rule = SKSpriteNode(color: Ink.blue.withAlphaComponent(0.3), size: CGSize(width: width - 24, height: 1))
                rule.position = CGPoint(x: W / 2, y: rowY + 19)
                page.addChild(rule)
            }
        }
        y -= bookHeight + 26

        let badgesTitle = Make.label("Badges", Face.display, 24, Ink.ink)
        badgesTitle.position = CGPoint(x: left, y: y)
        page.addChild(badgesTitle)
        y -= 42
        let cell = width / 3
        for (number, badge) in Catalog.badges.enumerated() {
            let earned = badge.earned(save)
            let x = left + cell * (CGFloat(number % 3) + 0.5)
            let rowY = y - CGFloat(number / 3) * 132
            let disc = Make.paper(CGSize(width: 58, height: 58), earned ? Ink.mint : Ink.ink.withAlphaComponent(0.14), seed: 130 + number)
            disc.zRotation = .pi / 4
            disc.position = CGPoint(x: x, y: rowY - 38)
            page.addChild(disc)
            let icon = Make.sprite(earned ? badge.icon : "i_lock", width: 30)
            icon.alpha = earned ? 1 : 0.6
            icon.position = disc.position
            page.addChild(icon)
            let label = Make.label(badge.name, Face.bold, 14, Ink.ink, align: .center)
            Make.fit(label, cell - 6)
            label.position = CGPoint(x: x, y: rowY - 84)
            page.addChild(label)
            let how = Make.label(badge.how, Face.body, 13, Ink.ink, align: .center)
            Make.fit(how, cell - 6)
            how.position = CGPoint(x: x, y: rowY - 102)
            page.addChild(how)
        }
        y -= CGFloat((Catalog.badges.count + 2) / 3) * 132 + 14

        let settings = Make.label("Settings", Face.display, 24, Ink.ink)
        settings.position = CGPoint(x: left, y: y)
        page.addChild(settings)
        y -= 66
        let half = (width - 12) / 2
        let sound = TextButton(save.sound ? "Sound is on" : "Sound is off", size: CGSize(width: half, height: 48),
                               fill: save.sound ? Ink.mint : Ink.paper) { [weak self] in
            Store.shared.data.sound.toggle()
            Sound.shared.refreshAmbient()
            self?.rebuild()
        }
        sound.position = CGPoint(x: left + half / 2, y: y)
        page.addChild(sound)
        let haptics = TextButton(save.haptics ? "Haptics are on" : "Haptics are off", size: CGSize(width: half, height: 48),
                                 fill: save.haptics ? Ink.mint : Ink.paper, seed: 5) { [weak self] in
            Store.shared.data.haptics.toggle()
            self?.rebuild()
        }
        haptics.position = CGPoint(x: W - left - half / 2, y: y)
        page.addChild(haptics)
        y -= 62
        let intro = TextButton("Replay introduction", size: CGSize(width: width, height: 48), fill: Ink.paper) {
            Router.shared.go(OnboardingScene())
        }
        intro.position = CGPoint(x: W / 2, y: y)
        page.addChild(intro)
        y -= 62
        let reset = TextButton("Erase progress", size: CGSize(width: width, height: 48), fill: Ink.peach, seed: 9) { [weak self] in
            self?.confirmReset()
        }
        reset.position = CGPoint(x: W / 2, y: y)
        page.addChild(reset)
        y -= 48
        let privacy = Make.label("No account, no ads, no tracking. Your progress is saved only on this iPhone.",
                                 Face.body, 15, Ink.ink, width: width, align: .center)
        privacy.position = CGPoint(x: W / 2, y: y)
        page.addChild(privacy)
        y -= privacy.frame.height + 24
        area.finish(height: -y + safeBottom)
    }

    /// Redraws the page and keeps the reader near the settings they just changed.
    private func rebuild() {
        fill(H - safeTop - 68)
        scroller?.drag(100_000)
        scroller?.grab()
        scroller?.held = false
    }

    private func rename() {
        let alert = UIAlertController(title: "Your name", message: "Up to 14 letters.", preferredStyle: .alert)
        alert.addTextField { field in
            field.text = Store.shared.data.skipper
            field.autocapitalizationType = .words
            field.clearButtonMode = .whileEditing
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Save name", style: .default) { [weak self, weak alert] _ in
            let typed = alert?.textFields?.first?.text ?? ""
            let clean = String(typed.trimmingCharacters(in: .whitespacesAndNewlines).prefix(14))
            guard let self = self, !clean.isEmpty else { return }
            Store.shared.data.skipper = clean
            self.fill(self.H - self.safeTop - 68)
        })
        presentAlert(alert)
    }

    private func confirmReset() {
        let alert = UIAlertController(title: "Erase all progress?",
                                      message: "Your fish, rods, buildings and lessons will be lost. This cannot be undone.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Keep playing", style: .cancel))
        alert.addAction(UIAlertAction(title: "Erase progress", style: .destructive) { _ in
            Store.shared.reset()
            TownScene.lastIndex = 3
            Router.shared.go(OnboardingScene())
        })
        presentAlert(alert)
    }
}
