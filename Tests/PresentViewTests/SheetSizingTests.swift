import XCTest
@testable import PresentView

final class SheetSizingTests: XCTestCase {
    func testPlainContentThatFitsUsesItsOwnHeight() {
        let plan = SheetSizing.plan(containsScroll: false, measuredHeight: 180, availableHeight: 800)
        XCTAssertEqual(plan, .fit(180))
    }

    func testPlainContentExactlyAtTheAvailableHeightStillFits() {
        let plan = SheetSizing.plan(containsScroll: false, measuredHeight: 800, availableHeight: 800)
        XCTAssertEqual(plan, .fit(800))
    }

    func testOversizedPlainContentUsesTheSharedScreenScrollHeight() {
        let plan = SheetSizing.plan(containsScroll: false, measuredHeight: 1400, availableHeight: 800)
        XCTAssertEqual(plan, .screenScroll(800))
    }

    func testNestedScrollUsesHalfToLargeInsteadOfTheContentHeight() {
        let plan = SheetSizing.plan(containsScroll: true, measuredHeight: 200, availableHeight: 800)
        XCTAssertEqual(plan, .halfToLarge)
        XCTAssertEqual(SheetSizing.halfFraction, 0.5, accuracy: 0.001)
    }

    func testLibraryWrapperAloneDoesNotCountAsNestedScroll() {
        let host = SheetScrollNode(children: [
            SheetScrollNode(isScroll: true, children: [
                SheetScrollNode(isOwnedMark: true)
            ])
        ])
        XCTAssertFalse(SheetScrollTree.containsAppProvidedScroll(host))
        let plan = SheetSizing.plan(
            containsScroll: SheetScrollTree.containsAppProvidedScroll(host),
            measuredHeight: 1400,
            availableHeight: 800
        )
        XCTAssertEqual(plan, .screenScroll(800))
    }

    func testAppScrollInsideTheHostSelectsHalfToLarge() {
        let host = SheetScrollNode(children: [
            SheetScrollNode(isScroll: true)
        ])
        XCTAssertTrue(SheetScrollTree.containsAppProvidedScroll(host))
        XCTAssertEqual(
            SheetSizing.plan(
                containsScroll: SheetScrollTree.containsAppProvidedScroll(host),
                measuredHeight: 1400,
                availableHeight: 800
            ),
            .halfToLarge
        )
    }

    func testOwnedWrapperDoesNotHideASiblingAppScroll() {
        let host = SheetScrollNode(children: [
            SheetScrollNode(isScroll: true, children: [
                SheetScrollNode(isOwnedMark: true)
            ]),
            SheetScrollNode(isScroll: true)
        ])
        XCTAssertTrue(SheetScrollTree.containsAppProvidedScroll(host))
    }

    func testScrollInsideTheLibraryWrapperStaysOnTheSharedScroller() {
        let host = SheetScrollNode(children: [
            SheetScrollNode(isScroll: true, children: [
                SheetScrollNode(isOwnedMark: true),
                SheetScrollNode(isScroll: true)
            ])
        ])
        XCTAssertFalse(SheetScrollTree.containsAppProvidedScroll(host))
        XCTAssertEqual(
            SheetSizing.plan(
                containsScroll: false,
                measuredHeight: 1400,
                availableHeight: 800
            ),
            .screenScroll(800)
        )
    }

    func testMissingMeasurementStaysPendingUntilBothHeightsExist() {
        XCTAssertEqual(
            SheetSizing.plan(containsScroll: false, measuredHeight: 0, availableHeight: 800),
            .pending
        )
        XCTAssertEqual(
            SheetSizing.plan(containsScroll: false, measuredHeight: 40, availableHeight: 0),
            .pending
        )
    }

    func testSmallIntrinsicHeightAfterPendingResolvesToFit() {
        let initial = SheetSizing.plan(containsScroll: false, measuredHeight: 0, availableHeight: 800)
        XCTAssertEqual(initial, .pending)

        let resolved = SheetSizing.plan(containsScroll: false, measuredHeight: 160, availableHeight: 800)
        XCTAssertEqual(resolved, .fit(160))
    }
}
