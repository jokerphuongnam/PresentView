import SwiftUI
#if canImport(UIKit)
import UIKit
#endif
#if canImport(AppKit)
import AppKit
#endif

/// Routes a `Presented.sheet` according to its `PresentedSheetSizing` mode.
struct PresentedSheetBody<Content: View>: View {
    let sizing: PresentedSheetSizing
    @ViewBuilder var content: () -> Content

    @ViewBuilder
    var body: some View {
        switch sizing {
        case .default:
            content()
        case .detents(let customDetents):
            CustomDetentsSheetHost(detents: customDetents, content: content)
        case .wrapContent:
            SheetContentHost(content: content)
        }
    }
}

private struct CustomDetentsSheetHost<Content: View>: View {
    let detents: [PresentedSheetDetent]
    @ViewBuilder var content: () -> Content

    @ViewBuilder
    var body: some View {
        #if os(iOS)
        if #available(iOS 16.0, *), !detents.isEmpty {
            content()
                .presentationDetents(Set(detents.map { $0.presentationDetent }))
        } else {
            content()
        }
        #else
        content()
        #endif
    }
}

#if os(iOS)
@available(iOS 16.0, *)
private extension PresentedSheetDetent {
    var presentationDetent: PresentationDetent {
        switch self {
        case .medium:
            .medium
        case .large:
            .large
        case .fraction(let value):
            .fraction(value)
        case .height(let value):
            .height(max(value, 1))
        }
    }
}
#endif

/// Sheet body used only by `Presented.sheet` in `.wrapContent` mode.
/// Fits intrinsic content height; if content contains a ScrollView, uses 50% and large detents.
struct SheetContentHost<Content: View>: View {
    @ViewBuilder var content: () -> Content

    @State private var containsScroll = false
    @State private var measuredHeight: CGFloat = 0
    @State private var availableHeight: CGFloat = 0

    private var plan: SheetDetentPlan {
        SheetSizing.plan(
            containsScroll: containsScroll,
            measuredHeight: measuredHeight,
            availableHeight: availableHeight
        )
    }

    var body: some View {
        arranged(plan)
            .background(scrollProbe)
            .modifier(SheetDetentModifier(plan: plan))
    }

    @ViewBuilder
    private func arranged(_ plan: SheetDetentPlan) -> some View {
        switch plan {
        case .fit, .pending:
            content()
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .background(heightReader)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        case .halfToLarge:
            content()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    @ViewBuilder
    private var sheetOwnedScrollMark: some View {
        #if os(iOS)
        SheetOwnedScrollMark()
        #else
        Color.clear.frame(width: 0, height: 0)
        #endif
    }

    @ViewBuilder
    private var scrollProbe: some View {
        #if os(iOS)
        SheetScrollProbe { containsScroll = $0 }
        #else
        Color.clear.frame(width: 0, height: 0)
        #endif
    }

    private var heightReader: some View {
        GeometryReader { proxy in
            Color.clear
                .onAppear {
                    publish(height: proxy.size.height)
                }
                .onChange(of: proxy.size.height) { newValue in
                    publish(height: newValue)
                }
        }
    }

    private func publish(height: CGFloat) {
        let available = screenHeight
        if availableHeight != available {
            availableHeight = available
        }
        guard !containsScroll else { return }
        if measuredHeight > availableHeight, availableHeight > 1, height <= availableHeight {
            return
        }
        measuredHeight = height
    }

    private var screenHeight: CGFloat {
        #if canImport(UIKit)
        UIScreen.main.bounds.height
        #elseif canImport(AppKit)
        NSScreen.main?.visibleFrame.height ?? 0
        #else
        0
        #endif
    }
}

private struct SheetDetentModifier: ViewModifier {
    let plan: SheetDetentPlan

    @ViewBuilder
    func body(content: Content) -> some View {
        #if os(iOS)
        if #available(iOS 16.0, *) {
            content.modifier(ModernSheetDetentModifier(plan: plan))
        } else {
            content.background(LegacySheetDetentBridge(plan: plan))
        }
        #else
        content
        #endif
    }
}

#if os(iOS)
@available(iOS 16.0, *)
private struct ModernSheetDetentModifier: ViewModifier {
    let plan: SheetDetentPlan
    @State private var selectedDetent: PresentationDetent = .medium

    func body(content: Content) -> some View {
        content
            .presentationDetents(detents, selection: $selectedDetent)
            .presentationDragIndicator(showsDragIndicator ? .visible : .hidden)
            .onAppear {
                selectedDetent = targetDetent(for: plan)
            }
            .onChange(of: plan) { newPlan in
                selectedDetent = targetDetent(for: newPlan)
            }
    }

    private var detents: Set<PresentationDetent> {
        switch plan {
        case .fit(let height):
            [.height(max(height, 1))]
        case .halfToLarge:
            [.fraction(SheetSizing.halfFraction), .large]
        case .pending:
            [.medium]
        }
    }

    private func targetDetent(for plan: SheetDetentPlan) -> PresentationDetent {
        switch plan {
        case .fit(let height):
            .height(max(height, 1))
        case .halfToLarge:
            .fraction(SheetSizing.halfFraction)
        case .pending:
            .medium
        }
    }

    private var showsDragIndicator: Bool {
        switch plan {
        case .halfToLarge:
            true
        case .fit, .pending:
            false
        }
    }
}
#endif

#if os(iOS)
/// iOS 15 has `UISheetPresentationController` but not SwiftUI `presentationDetents`.
/// Medium is the system half-height detent. Custom heights arrive with iOS 16.
private struct LegacySheetDetentBridge: UIViewControllerRepresentable {
    let plan: SheetDetentPlan

    func makeUIViewController(context: Context) -> UIViewController {
        let controller = UIViewController()
        controller.view.backgroundColor = .clear
        controller.view.isUserInteractionEnabled = false
        return controller
    }

    func updateUIViewController(_ controller: UIViewController, context: Context) {
        DispatchQueue.main.async {
            guard let sheet = controller.sheetPresentationController
                ?? controller.parent?.sheetPresentationController
                ?? controller.presentingViewController?.presentedViewController?.sheetPresentationController
            else { return }
            switch plan {
            case .halfToLarge:
                sheet.detents = [.medium(), .large()]
                sheet.prefersGrabberVisible = true
            case .fit:
                sheet.detents = [.large()]
                sheet.prefersGrabberVisible = false
            case .pending:
                break
            }
            sheet.prefersScrollingExpandsWhenScrolledToEdge = true
        }
    }
}

/// Finds a scroll view the screen itself placed inside the sheet.
/// The sheet controller's own scroll view lives outside the hosting view, so it is ignored.
struct SheetScrollProbe: UIViewRepresentable {
    var onResolve: (Bool) -> Void

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        DispatchQueue.main.async {
            onResolve(Self.containsNestedScroll(from: uiView))
        }
    }

    static func containsNestedScroll(from probe: UIView) -> Bool {
        guard let host = hostingView(from: probe) else { return false }
        return SheetScrollTree.containsAppProvidedScroll(Self.snapshot(host, excluding: probe))
    }

    private static func snapshot(_ view: UIView, excluding excluded: UIView?) -> SheetScrollNode {
        // A focused UITextField hosts a UIFieldEditor, which is a UIScrollView. It is not sheet content.
        let children = view is UITextField
            ? []
            : view.subviews.map { snapshot($0, excluding: excluded) }
        let counted = view !== excluded
        let isExpandableContainer = view is UIScrollView
            || view is UINavigationBar
            || view.next is UINavigationController
        return SheetScrollNode(
            isScroll: counted && isExpandableContainer,
            isOwnedMark: view is SheetOwnedScrollMarkView,
            children: children
        )
    }

    private static func hostingView(from probe: UIView) -> UIView? {
        var current: UIView? = probe
        var host: UIView?
        while let view = current {
            let name = String(describing: type(of: view))
            if name.contains("Hosting") {
                host = view
            }
            current = view.superview
        }
        return host
    }
}

/// Zero-size view placed in the background of the library's shared sheet scroller.
/// `SheetScrollTree` treats a scroll view that contains this mark as PresentView's wrapper.
struct SheetOwnedScrollMark: UIViewRepresentable {
    func makeUIView(context: Context) -> SheetOwnedScrollMarkView {
        let view = SheetOwnedScrollMarkView(frame: .zero)
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ uiView: SheetOwnedScrollMarkView, context: Context) {}
}

final class SheetOwnedScrollMarkView: UIView {}
#endif
