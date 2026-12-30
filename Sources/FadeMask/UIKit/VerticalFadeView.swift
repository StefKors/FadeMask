#if canImport(UIKit) && !os(watchOS)
import UIKit

/// A container that fades its subviews out at the top and bottom.
///
/// The fade changes only opacity, so it works over any background. Put a table or collection view
/// inside it to fade the content below a floating bar.
open class VerticalFadeView: UIView {
    private let fade = GradientMaskView()

    /// Length of the fade at the top, in points. 0 leaves the top edge alone.
    public var topFade: CGFloat { didSet { setNeedsLayout() } }

    /// Length of the fade at the bottom, in points. 0 leaves the bottom edge alone.
    public var bottomFade: CGFloat { didSet { setNeedsLayout() } }

    /// Fully transparent space between each faded edge and its fade, in points.
    public var startingAt: CGFloat { didSet { setNeedsLayout() } }

    public init(topFade: CGFloat = 0, bottomFade: CGFloat = 0, startingAt: CGFloat = 0) {
        self.topFade = topFade
        self.bottomFade = bottomFade
        self.startingAt = startingAt
        super.init(frame: .zero)
    }

    public required init?(coder: NSCoder) {
        topFade = 0
        bottomFade = 0
        startingAt = 0
        super.init(coder: coder)
    }

    open override func layoutSubviews() {
        super.layoutSubviews()
        applyFade(
            fade,
            axis: .vertical,
            low: topFade > 0 ? EdgeFade(length: topFade, inset: startingAt) : nil,
            high: bottomFade > 0 ? EdgeFade(length: bottomFade, inset: startingAt) : nil
        )
    }
}
#endif
