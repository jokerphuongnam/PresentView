import SwiftUI

@available(macOS 10.15, *)
public enum PresentedSheetDetent: Hashable {
    case medium
    case large
    case fraction(CGFloat)
    case height(CGFloat)
}

@available(macOS 10.15, *)
public enum PresentedSheetSizing: Equatable {
    /// Native SwiftUI sheet with no detents or sizing wrapper.
    case `default`
    /// Caller-provided detents applied directly on iOS 16+.
    case detents([PresentedSheetDetent])
    /// Measures intrinsic content height to fit; if content contains a ScrollView, uses 50% and large detents.
    case wrapContent
}

@available(macOS 10.15, *)
public enum Presented<Item> {
    case sheet(
        item: Item,
        sizing: PresentedSheetSizing = .default,
        onDismiss: (() -> Void)? = nil
    )
    case fullScreenCover(
        item: Item,
        onDismiss: (() -> Void)? = nil
    )
    case dialog(
        item: Item,
        canCloseWhenTapBackground: Bool = true,
        onDismiss: (() -> Void)? = nil
    )
    case popover(
        item: Item,
        attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds),
        arrowEdge: Edge? = nil,
        onDismiss: (() -> Void)? = nil
    )
    case overlay(
        item: Item,
        canCloseWhenTapBackground: Bool = true,
        blurRadius: CGFloat = 0,
        background: AnyView,
        onDismiss: (() -> Void)? = nil
    )
    case context(
        item: Item,
        parentFrame: CGRect,
        canCloseWhenTapBackground: Bool = true,
        blurRadius: CGFloat = 0,
        background: AnyView,
        onDismiss: (() -> Void)? = nil
    )
}

@available(macOS 10.15, *)
extension Presented {
    public var item: Item {
        switch self {
        case .sheet(let item, _, _):
            item
        case .fullScreenCover(let item, _):
            item
        case .dialog(let item, _, _):
            item
        case .popover(let item, _, _, _):
            item
        case .overlay(let item, _, _, _, _):
            item
        case .context(let item, _, _, _, _, _):
            item
        }
    }
    
    public var onDismiss: (() -> Void)? {
        switch self {
        case .sheet(_, _, let onDismiss):
            onDismiss
        case .fullScreenCover(_, let onDismiss):
            onDismiss
        case .dialog(_, _, let onDismiss):
            onDismiss
        case .popover(_, _, _, let onDismiss):
            onDismiss
        case .overlay(_, _, _, _, let onDismiss):
            onDismiss
        case .context(_, _, _, _, _, let onDismiss):
            onDismiss
        }
    }
    
    public var sheetSizing: PresentedSheetSizing {
        switch self {
        case .sheet(_, let sizing, _):
            sizing
        default:
            .default
        }
    }

    public var attachmentAnchor: PopoverAttachmentAnchor {
        switch self {
        case .popover(_, let anchor, _, _): anchor
        default: .rect(.bounds)
        }
    }
    
    public var arrowEdge: Edge? {
        switch self {
        case .popover(_, _, let edge, _):
            edge
        default:
            nil
        }
    }
    
    public var parentFrame: CGRect? {
        switch self {
        case .context(_, let parentFrame, _, _, _, _):
            parentFrame
        default:
            nil
        }
    }
    
    public var canCloseWhenTapBackground: Bool {
        switch self {
        case .overlay(_, let canCloseWhenTapBackground, _, _, _):
            canCloseWhenTapBackground
        case .context(_, _, let canCloseWhenTapBackground, _, _, _):
            canCloseWhenTapBackground
        case .dialog(_, let canCloseWhenTapBackground, _):
            canCloseWhenTapBackground
        default:
            false
        }
    }
    
    public var blurRadius: CGFloat {
        switch self {
        case .overlay(_, _, let radius, _, _):
            radius
        case .context(_, _, _, let radius, _, _):
            radius
        default:
            0
        }
    }
    
    @ViewBuilder public var background: some View {
        switch self {
        case .overlay(_, _, _, let background, _):
            background
        case .context(_, _, _, _, let background, _):
            background
        case .dialog:
            Color.black.opacity(0.3)
        default:
            EmptyView()
        }
    }
    
    public static func ==(lhs: Self, rhs: PresentedType) -> Bool {
        switch (lhs, rhs) {
        case (.sheet, .sheet): true
        case (.fullScreenCover, .fullScreenCover): true
        case (.popover, .popover): true
        case (.overlay, .overlay): true
        case (.context, .overlay): true
        case (.dialog, .overlay): true
        default: false
        }
    }
}
