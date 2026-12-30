#if canImport(UIKit) && !os(watchOS)
import UIKit

let defaultFadeWidth: CGFloat = 24

/// Draws a `FadeProfile`, for use as a view's `mask`.
///
/// It is a view and not a bare layer, so it doesn't animate by itself, and does animate along when its
/// owner is laid out inside a `UIView` animation.
final class GradientMaskView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }
    private var gradient: CAGradientLayer { layer as! CAGradientLayer }

    private(set) var showsFade = false

    /// - Parameters:
    ///   - bounds: The bounds of the view being masked.
    ///   - low: The fade at the left or top edge.
    ///   - high: The fade at the right or bottom edge.
    func update(bounds: CGRect, axis: NSLayoutConstraint.Axis, low: EdgeFade?, high: EdgeFade?) {
        showsFade = low != nil || high != nil
        let isHorizontal = axis == .horizontal
        let overhang = FadeProfile.overhang
        let profile = FadeProfile(extent: isHorizontal ? bounds.width : bounds.height, low: low, high: high)

        gradient.colors = profile.stops.map { UIColor.black.withAlphaComponent($0.opacity).cgColor }
        gradient.locations = profile.stops.map { NSNumber(value: $0.location) }
        gradient.startPoint = isHorizontal ? CGPoint(x: profile.start, y: 0.5) : CGPoint(x: 0.5, y: profile.start)
        gradient.endPoint = isHorizontal ? CGPoint(x: profile.end, y: 0.5) : CGPoint(x: 0.5, y: profile.end)
        frame = bounds.insetBy(dx: -overhang, dy: -overhang)
    }
}

extension UIView {
    /// Masks the view with the given fades, or removes the mask when there are none.
    ///
    /// Inside a `UIView` animation the fades grow in and out instead.
    func applyFade(_ maskView: GradientMaskView, axis: NSLayoutConstraint.Axis, low: EdgeFade?, high: EdgeFade?) {
        let isAnimating = UIView.areAnimationsEnabled && UIView.inheritedAnimationDuration > 0

        if low != nil || high != nil {
            if mask !== maskView {
                if isAnimating {
                    // Gives the animation a state without fades to start from.
                    UIView.performWithoutAnimation {
                        maskView.update(bounds: bounds, axis: axis, low: nil, high: nil)
                    }
                }
                mask = maskView
            }
            maskView.update(bounds: bounds, axis: axis, low: low, high: high)
        } else if mask === maskView, maskView.showsFade {
            guard isAnimating else {
                mask = nil
                return
            }
            CATransaction.begin()
            CATransaction.setCompletionBlock { [weak self, weak maskView] in
                MainActor.assumeIsolated {
                    guard let self, let maskView, self.mask === maskView, !maskView.showsFade else { return }
                    self.mask = nil
                }
            }
            maskView.update(bounds: bounds, axis: axis, low: nil, high: nil)
            CATransaction.commit()
        }
    }
}
#endif
