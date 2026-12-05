import CoreGraphics

/// How PresentView sizes a `Presented.sheet` after looking at the content.
/// Callers keep using `sheet(item:)`. This value stays inside the library.
enum SheetDetentPlan: Equatable {
    /// Height is not known yet. Leave the system sheet alone for this frame.
    case pending
    /// Content has no nested scroll view and fits in the available height.
    case fit(CGFloat)
    /// Content has no nested scroll view and is taller than the screen.
    /// PresentView scrolls it with one shared height instead of a per-screen constant.
    case screenScroll(CGFloat)
    /// Content already contains a scroll view. Detents are 50% and large.
    case halfToLarge
}

enum SheetSizing {
    static let halfFraction: CGFloat = 0.5

    static func plan(
        containsScroll: Bool,
        measuredHeight: CGFloat,
        availableHeight: CGFloat
    ) -> SheetDetentPlan {
        if containsScroll {
            return .halfToLarge
        }
        guard measuredHeight > 1, availableHeight > 1 else {
            return .pending
        }
        if measuredHeight <= availableHeight {
            return .fit(measuredHeight)
        }
        return .screenScroll(availableHeight)
    }
}

/// One node in the sheet's view tree, used to tell an app `ScrollView` from PresentView's wrapper.
struct SheetScrollNode: Equatable {
    var isScroll: Bool
    var isOwnedMark: Bool
    var children: [SheetScrollNode]

    init(isScroll: Bool = false, isOwnedMark: Bool = false, children: [SheetScrollNode] = []) {
        self.isScroll = isScroll
        self.isOwnedMark = isOwnedMark
        self.children = children
    }
}

enum SheetScrollTree {
    /// True when the tree contains a scroll view the app provided.
    /// A scroll view that contains `isOwnedMark` is PresentView's shared wrapper and does not count.
    /// Descendants of that wrapper are the content already placed inside it, so they do not count either.
    static func containsAppProvidedScroll(_ node: SheetScrollNode) -> Bool {
        if node.isScroll, !ownsLibraryMark(node) {
            return true
        }
        if node.isScroll, ownsLibraryMark(node) {
            return false
        }
        return node.children.contains { containsAppProvidedScroll($0) }
    }

    private static func ownsLibraryMark(_ node: SheetScrollNode) -> Bool {
        if node.isOwnedMark {
            return true
        }
        return node.children.contains { ownsLibraryMark($0) }
    }
}
