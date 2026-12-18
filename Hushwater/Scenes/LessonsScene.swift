import SpriteKit

/// Lesson list, set like a timetable on a school slate.
final class LessonsScene: BaseScene {

    override func build() {
        backgroundColor = Ink.mint
        let save = Store.shared.data
        let top = addHeader("Pier School", color: Ink.ink)
        let count = Make.label("\(save.lessons.count) of \(Catalog.lessons.count)", Face.bold, 16, Ink.ink,
                               align: .right, vertical: .center)
        add(count, W - 20, top + 38, z: 100)

        let area = ScrollArea(rect: CGRect(x: 0, y: 0, width: W, height: top))
        addChild(area)
        scroller = area
        let width = W - 32
        let row: CGFloat = 88
        let height = CGFloat(Catalog.lessons.count) * row + 24
        let frame = Make.paper(CGSize(width: width, height: height), Ink.wood, seed: 91)
        frame.position = CGPoint(x: W / 2, y: -height / 2 - 6)
        area.content.addChild(frame)
        let slate = Make.paper(CGSize(width: width - 16, height: height - 16), Ink.ink, seed: 92)
        slate.position = frame.position
        area.content.addChild(slate)

        for (number, lesson) in Catalog.lessons.enumerated() {
            let y = -18 - CGFloat(number) * row - row / 2
            let done = save.lessons.contains(lesson.id)
            let item = TapArea(CGSize(width: width - 16, height: row), label: lesson.title) {
                let scene = LessonScene()
                scene.lesson = lesson
                Router.shared.go(scene)
            }
            item.position = CGPoint(x: W / 2, y: y)
            let left = -width / 2 + 26
            let title = Make.label(lesson.title, Face.display, 20, done ? Ink.pollen : Ink.paper, vertical: .center)
            Make.fit(title, width - 96)
            title.position = CGPoint(x: left, y: 12)
            item.addChild(title)
            let summary = Make.label(lesson.summary, Face.body, 15, Ink.foam, vertical: .center)
            Make.fit(summary, width - 96)
            summary.position = CGPoint(x: left, y: -15)
            item.addChild(summary)
            if done {
                let check = Make.sprite("i_check", width: 26)
                check.position.x = width / 2 - 34
                item.addChild(check)
            }
            if number < Catalog.lessons.count - 1 {
                let chalk = Make.paper(CGSize(width: width - 52, height: 1.5), Ink.foam.withAlphaComponent(0.35), seed: number)
                chalk.position.y = -row / 2
                item.addChild(chalk)
            }
            area.content.addChild(item)
        }
        area.finish(height: height + 24 + safeBottom)
    }
}

/// One lesson: a moving picture, a few short pages, one question.
final class LessonScene: BaseScene {

    var lesson = Catalog.lessons[0]
    private var page = 0
    private let sheet = SKNode()
    private var answered = false
    private var pictureBottom: CGFloat = 0

    override func build() {
        backgroundColor = Ink.paper
        let y = H - safeTop - 30
        let back = IconButton("i_back", label: "Back to lessons", fill: Ink.mint) { Router.shared.go(LessonsScene()) }
        add(back, 40, y, z: 100)
        let title = Make.label(lesson.title, Face.display, 22, Ink.ink, vertical: .center)
        Make.fit(title, W - 96)
        add(title, 76, y, z: 100)

        let picture = CGSize(width: W - 32, height: min(240, H * 0.29))
        let centre = y - 44 - picture.height / 2
        let backing = SKSpriteNode(color: Ink.peach, size: picture)
        add(backing, W / 2, centre)
        add(DemoNode(lesson.demo, size: picture), W / 2, centre, z: 1)
        pictureBottom = centre - picture.height / 2
        addChild(sheet)
        showPage()
    }

    private func showPage() {
        sheet.removeAllChildren()
        if page < lesson.pages.count {
            let text = Make.label(lesson.pages[page], Face.body, 19, Ink.ink, width: W - 48)
            text.position = CGPoint(x: 24, y: pictureBottom - 26)
            sheet.addChild(text)
            let place = Make.label("Page \(page + 1) of \(lesson.pages.count)", Face.bold, 14, Ink.water, align: .center)
            place.position = CGPoint(x: W / 2, y: safeBottom + 92)
            sheet.addChild(place)
            let last = page == lesson.pages.count - 1
            let next = TextButton(last ? "Answer one question" : "Next", size: CGSize(width: W - 48, height: 54)) { [weak self] in
                self?.page += 1
                self?.showPage()
            }
            next.position = CGPoint(x: W / 2, y: safeBottom + 40)
            sheet.addChild(next)
        } else {
            showQuestion()
        }
        sheet.alpha = 0
        sheet.run(.fadeIn(withDuration: 0.25))
    }

    private func showQuestion() {
        let question = Make.label(lesson.question, Face.display, 21, Ink.ink, width: W - 48)
        question.position = CGPoint(x: 24, y: pictureBottom - 18)
        sheet.addChild(question)
        var y = question.position.y - question.frame.height - 40
        for (number, answer) in lesson.answers.enumerated() {
            let button = TextButton(answer, size: CGSize(width: W - 48, height: 48), fill: Ink.foam, seed: 100 + number) { [weak self] in
                self?.choose(number)
            }
            button.name = "answer\(number)"
            button.position = CGPoint(x: W / 2, y: y)
            sheet.addChild(button)
            y -= 58
        }
    }

    private func choose(_ number: Int) {
        guard !answered else { return }
        if number != lesson.correct {
            Haptic.bad()
            if let button = sheet.childNode(withName: "answer\(number)") as? TextButton {
                button.disable()
                button.run(.sequence([.moveBy(x: 8, y: 0, duration: 0.05), .moveBy(x: -16, y: 0, duration: 0.08),
                                      .moveBy(x: 8, y: 0, duration: 0.05)]))
            }
            toast("Not quite. Try another one.")
            return
        }
        answered = true
        let first = !Store.shared.data.lessons.contains(lesson.id)
        if first {
            Store.shared.data.lessons.append(lesson.id)
            Store.shared.data.scales += 25
            Store.shared.data.xp += 25
        }
        Sound.shared.play("bell")
        Haptic.good()

        sheet.removeAllChildren()
        let heading = Make.label("That's right", Face.display, 30, Ink.ink)
        heading.position = CGPoint(x: 24, y: pictureBottom - 24)
        sheet.addChild(heading)
        let text = Make.label(lesson.because, Face.body, 19, Ink.ink, width: W - 48)
        text.position = CGPoint(x: 24, y: heading.position.y - 46)
        sheet.addChild(text)
        if first {
            let reward = Make.label("+25 silver scales, +25 experience", Face.bold, 17, Ink.water)
            reward.position = CGPoint(x: 24, y: text.position.y - text.frame.height - 16)
            sheet.addChild(reward)
        }
        let done = TextButton("Back to lessons", size: CGSize(width: W - 48, height: 54)) { Router.shared.go(LessonsScene()) }
        done.position = CGPoint(x: W / 2, y: safeBottom + 40)
        sheet.addChild(done)
    }
}
