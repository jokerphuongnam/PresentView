#if os(iOS)
import UIKit
import XCTest
@testable import PresentView

@MainActor
final class SheetScrollProbeTests: XCTestCase {
    /// The probe looks for the outermost ancestor whose type name contains "Hosting".
    private final class FakeHostingView: UIView {}

    private let host = FakeHostingView()
    private let probe = UIView()

    override func setUp() async throws {
        host.addSubview(probe)
    }

    /// While editing, UIKit inserts a UIFieldEditor (a UIScrollView) into the text field.
    func testScrollViewInsideATextFieldIsNotSheetContent() {
        let field = UITextField()
        field.addSubview(UIScrollView())
        host.addSubview(field)

        XCTAssertFalse(SheetScrollProbe.containsNestedScroll(from: probe))
    }

    func testAppScrollViewIsStillFoundNextToATextField() {
        let field = UITextField()
        field.addSubview(UIScrollView())
        host.addSubview(field)
        host.addSubview(UIScrollView())

        XCTAssertTrue(SheetScrollProbe.containsNestedScroll(from: probe))
    }

    func testTextFieldInsideAnAppScrollViewKeepsTheScrollLayout() {
        let scroll = UIScrollView()
        scroll.addSubview(UITextField())
        host.addSubview(scroll)

        XCTAssertTrue(SheetScrollProbe.containsNestedScroll(from: probe))
    }
}
#endif
