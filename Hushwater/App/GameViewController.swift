import UIKit
import SpriteKit

final class GameViewController: UIViewController {

    private var started = false

    override func loadView() {
        view = SKView()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        guard let skView = view as? SKView else { return }
        skView.ignoresSiblingOrder = false
        skView.isMultipleTouchEnabled = false
        skView.backgroundColor = Ink.ink
    }

    // The first scene waits for real bounds and safe-area insets.
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard !started, let skView = view as? SKView, skView.bounds.width > 0 else { return }
        started = true
        Router.shared.view = skView
        Router.shared.show(SplashScene())
    }

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
}
