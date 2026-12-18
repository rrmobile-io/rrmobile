import AVFoundation
import AuthenticationServices
import UIKit
import XCTest
@testable import RRMobileRecorder

/// Holds the look and the reader together (specs/platforms/ios.md#how-the-ui-is-observed, rule 3):
/// whatever the reader reads from a UIKit view, the look takes too. A property the reader starts to
/// read gets a line here, and the line fails until the look takes it.
@MainActor
final class LookTests: XCTestCase {
    private final class Screen {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let box = UIView(frame: CGRect(x: 10, y: 10, width: 100, height: 40))
        let shadowed = UIView(frame: CGRect(x: 120, y: 10, width: 100, height: 40))
        let themed = UIView(frame: CGRect(x: 230, y: 10, width: 100, height: 40))
        let label = UILabel(frame: CGRect(x: 10, y: 60, width: 300, height: 24))
        let long = UILabel(frame: CGRect(x: 10, y: 600, width: 120, height: 80))
        let field = UITextField(frame: CGRect(x: 10, y: 90, width: 300, height: 30))
        let editor = UITextView(frame: CGRect(x: 10, y: 130, width: 300, height: 60))
        let note = UITextView(frame: CGRect(x: 10, y: 200, width: 300, height: 60))
        let image = UIImageView(frame: CGRect(x: 10, y: 270, width: 20, height: 20))
        let toggle = UISwitch(frame: CGRect(x: 10, y: 300, width: 51, height: 31))
        let slider = UISlider(frame: CGRect(x: 10, y: 340, width: 300, height: 30))
        let progress = UIProgressView(frame: CGRect(x: 10, y: 380, width: 300, height: 4))
        let spinner = UIActivityIndicatorView(frame: CGRect(x: 10, y: 400, width: 20, height: 20))
        let stopped = UIActivityIndicatorView(frame: CGRect(x: 40, y: 400, width: 20, height: 20))
        let scroll = UIScrollView(frame: CGRect(x: 10, y: 430, width: 300, height: 100))
        let button = UIButton(frame: CGRect(x: 10, y: 540, width: 100, height: 40))
        let effect = UIVisualEffectView(effect: nil)
        let segmented = UISegmentedControl(items: ["One", "Two", "Three"])
        let apple = ASAuthorizationAppleIDButton(type: .signIn, style: .black)

        init() {
            let root = UIView(frame: window.bounds)
            root.backgroundColor = .white
            box.backgroundColor = UIColor(red: 0, green: 0, blue: 1, alpha: 1)
            box.layer.cornerRadius = 8
            shadowed.backgroundColor = .white
            shadowed.layer.shadowOpacity = 0.5
            shadowed.layer.shadowColor = UIColor.black.cgColor
            themed.backgroundColor = .systemBackground
            themed.layer.borderWidth = 1
            themed.layer.borderColor = UIColor.red.cgColor
            label.text = "Label"
            long.text = "A text that needs more than one line to be shown in full"
            field.text = "value"
            editor.text = "editable"
            note.isEditable = false
            note.text = "a note"
            image.image = UIImage(systemName: "star.fill")
            slider.value = 0.3
            progress.progress = 0.3
            spinner.startAnimating()
            scroll.contentSize = CGSize(width: 300, height: 1000)
            let inside = UILabel(frame: CGRect(x: 0, y: 0, width: 200, height: 24))
            inside.text = "Inside"
            scroll.addSubview(inside)
            button.backgroundColor = .black
            effect.frame = CGRect(x: 120, y: 540, width: 100, height: 40)
            segmented.frame = CGRect(x: 10, y: 700, width: 300, height: 32)
            segmented.selectedSegmentIndex = 0
            apple.frame = CGRect(x: 10, y: 740, width: 300, height: 44)
            for view in [box, shadowed, themed, label, long, field, editor, note, image, toggle, slider, progress, spinner, stopped, scroll, button, effect, segmented, apple] {
                root.addSubview(view)
            }
            let controller = UIViewController()
            controller.view = root
            window.rootViewController = controller
            window.isHidden = false
            window.layoutIfNeeded()
        }
    }

    private static let changes: [(String, (Screen) -> Void)] = [
        ("hidden", { $0.box.isHidden = true }),
        ("alpha", { $0.box.alpha = 0.5 }),
        ("place", { $0.box.center.x += 5 }),
        ("size", { $0.box.bounds.size.width += 6 }),
        ("anchor point", { $0.box.layer.anchorPoint = .zero }),
        ("transform", { $0.box.transform = CGAffineTransform(rotationAngle: 0.5) }),
        ("background", { $0.box.backgroundColor = .red }),
        ("corner radius", { $0.box.layer.cornerRadius = 16 }),
        ("which corners", { $0.box.layer.maskedCorners = [.layerMinXMinYCorner] }),
        ("clip", { $0.box.clipsToBounds = true }),
        ("identifier", { $0.box.accessibilityIdentifier = "box" }),
        ("blend", { $0.box.layer.compositingFilter = "multiplyBlendMode" }),
        ("video layer", { $0.box.layer.addSublayer(AVPlayerLayer()) }),
        ("new subview", { screen in
            let view = UIView(frame: CGRect(x: 2, y: 2, width: 10, height: 10))
            view.backgroundColor = .green
            screen.box.addSubview(view)
        }),
        ("removed", { $0.box.removeFromSuperview() }),
        ("border width", { $0.themed.layer.borderWidth = 3 }),
        ("border color", { $0.themed.layer.borderColor = UIColor.blue.cgColor }),
        ("appearance of one view", { $0.themed.overrideUserInterfaceStyle = .dark }),
        ("shadow", { $0.box.layer.shadowOpacity = 0.4 }),
        ("shadow color", { $0.shadowed.layer.shadowColor = UIColor.red.cgColor }),
        ("shadow offset", { $0.shadowed.layer.shadowOffset = CGSize(width: 4, height: 6) }),
        ("shadow radius", { $0.shadowed.layer.shadowRadius = 9 }),
        ("label text", { $0.label.text = "Other" }),
        ("label font", { $0.label.font = .systemFont(ofSize: 30) }),
        ("label color", { $0.label.textColor = .red }),
        ("label lines", { $0.long.numberOfLines = 0 }),
        ("label alignment", { $0.label.textAlignment = .center }),
        ("field text", { $0.field.text = "other" }),
        ("field placeholder", { screen in
            screen.field.text = ""
            screen.field.placeholder = "hint"
        }),
        ("field password", { $0.field.isSecureTextEntry = true }),
        ("field content type", { $0.field.textContentType = .password }),
        ("field keyboard", { $0.field.keyboardType = .emailAddress }),
        ("field return key", { $0.field.returnKeyType = .search }),
        ("field font", { $0.field.font = .systemFont(ofSize: 30) }),
        ("field color", { $0.field.textColor = .red }),
        ("field alignment", { $0.field.textAlignment = .right }),
        ("editor text", { $0.editor.text = "other" }),
        ("editor no longer editable", { $0.editor.isEditable = false }),
        ("editor font", { $0.editor.font = .systemFont(ofSize: 30) }),
        ("editor color", { $0.editor.textColor = .red }),
        ("editor keyboard", { $0.editor.keyboardType = .URL }),
        ("editor content type", { $0.editor.textContentType = .newPassword }),
        ("note text", { $0.note.attributedText = NSAttributedString(string: "a note", attributes: [.foregroundColor: UIColor.red, .font: UIFont.systemFont(ofSize: 12)]) }),
        ("picture", { $0.image.image = UIImage(systemName: "heart.fill") }),
        ("picture tint", { $0.image.tintColor = .red }),
        ("picture fit", { $0.image.contentMode = .scaleAspectFill }),
        ("switch", { $0.toggle.isOn = true }),
        ("slider value", { $0.slider.value = 0.6 }),
        ("slider range", { $0.slider.maximumValue = 4 }),
        ("slider color", { $0.slider.tintColor = .red }),
        ("slider's filled color", { $0.slider.minimumTrackTintColor = .red }),
        ("slider's track color", { $0.slider.maximumTrackTintColor = .red }),
        ("slider's thumb color", { $0.slider.thumbTintColor = .red }),
        ("switch's thumb color", { $0.toggle.thumbTintColor = .red }),
        ("turned in three dimensions", { $0.box.layer.transform = CATransform3DMakeRotation(.pi / 3, 1, 0, 0) }),
        ("a view that moves what it holds", { $0.box.superview?.layer.sublayerTransform = CATransform3DMakeTranslation(7, 0, 0) }),
        ("progress", { $0.progress.progress = 0.8 }),
        ("progress color", { $0.progress.progressTintColor = .red }),
        ("progress track color", { $0.progress.trackTintColor = .red }),
        ("progress style", { $0.progress.progressViewStyle = .bar }),
        ("progress picture", { $0.progress.progressImage = UIImage(systemName: "star.fill") }),
        ("spinner color", { $0.spinner.color = .red }),
        ("spinner stops", { $0.spinner.stopAnimating() }),
        ("stopped spinner stays", { $0.stopped.hidesWhenStopped = false }),
        ("scroll position", { $0.scroll.contentOffset.y = 120 }),
        ("scroll inset", { $0.scroll.contentInset.top = 30 }),
        ("disabled", { $0.button.isEnabled = false }),
        ("blur effect", { $0.effect.effect = UIBlurEffect(style: .systemMaterial) }),
        ("segment selected", { $0.segmented.selectedSegmentIndex = 2 }),
        ("no segment selected", { $0.segmented.selectedSegmentIndex = UISegmentedControl.noSegment }),
        ("segment color", { $0.segmented.selectedSegmentTintColor = .red }),
        ("segment title", { $0.segmented.setTitle("Other", forSegmentAt: 1) }),
        ("segments' own background", { $0.segmented.setBackgroundImage(UIImage(systemName: "star.fill"), for: .normal, barMetrics: .default) }),
        ("Apple button's corners", { $0.apple.cornerRadius = 20 }),
        ("right to left", { $0.window.semanticContentAttribute = .forceRightToLeft }),
    ]

    func testWhateverChangesAReadingChangesTheLook() throws {
        for (name, change) in LookTests.changes {
            let screen = Screen()
            let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
            /// What a reading gives, and the look that goes with it.
            func both() throws -> (reading: NSDictionary, look: Int) {
                screen.window.layoutIfNeeded()
                let reading = Reader.tree(try reader.read(key: screen.window, windows: [screen.window])) as NSDictionary
                return (reading, Look.signature(of: [screen.window], key: screen.window))
            }
            // UIKit builds parts of some views when they are first asked for. That is done here.
            _ = try both()
            let before = try both()
            let still = try both()
            XCTAssertEqual(still.reading, before.reading, "\(name): the reading moves by itself")
            XCTAssertEqual(still.look, before.look, "\(name): the look moves by itself")

            change(screen)
            let after = try both()
            XCTAssertNotEqual(after.reading, before.reading, "\(name): the reading did not change, so this line tests nothing")
            XCTAssertNotEqual(after.look, before.look, "\(name): the reading changed and the look did not")
            screen.window.isHidden = true
        }
    }
}
