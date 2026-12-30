#if canImport(UIKit) && !os(watchOS)
import UIKit

/// A horizontal scroll view whose sides fade while there is more content that way.
///
/// Nothing fades when the content fits, and a side stops fading once it is scrolled to its end. The
/// fade changes only opacity, so it works over any background.
open class FadingScrollView: UIScrollView {
    private let fade = GradientMaskView()

    /// Length of the fade on each side, in points.
    public var fadeWidth: CGFloat = defaultFadeWidth { didSet { setNeedsLayout() } }

    open override var contentSize: CGSize { didSet { setNeedsLayout() } }

    // Scrolling changes `bounds`, so this also runs for every scroll step.
    open override func layoutSubviews() {
        super.layoutSubviews()

        // Each fade grows with the content hidden on its side, up to `fadeWidth`, instead of popping in.
        let inset = adjustedContentInset
        let hiddenWidth = contentSize.width + inset.left + inset.right - bounds.width
        let hiddenLeft = hiddenWidth > 0.5 ? contentOffset.x + inset.left : 0
        let hiddenRight = hiddenWidth > 0.5 ? hiddenWidth - hiddenLeft : 0
        applyFade(
            fade,
            axis: .horizontal,
            low: EdgeFade(length: fadeWidth, progress: hiddenLeft / max(fadeWidth, 1)),
            high: EdgeFade(length: fadeWidth, progress: hiddenRight / max(fadeWidth, 1))
        )
    }

    open override func adjustedContentInsetDidChange() {
        super.adjustedContentInsetDidChange()
        setNeedsLayout()
    }
}
#endif
