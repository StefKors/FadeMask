#if os(iOS)
import UIKit

/// An overlay that fades content into a solid background color, from clear at the top to solid just
/// before the middle.
///
/// It is a plain gradient layer that ignores touches, so it is cheaper over scrolling content than a
/// mask. In exchange it only looks right on that one color: use ``VerticalFadeView`` over anything else.
public final class EdgeFadeOverlay: UIView {
    /// How much of the height the fade takes up. The rest is solid.
    private static let fadedPart: CGFloat = 0.48

    /// The background color to fade into. Dynamic colors follow the view's traits.
    public var color: UIColor { didSet { restyle() } }

    public override class var layerClass: AnyClass { CAGradientLayer.self }
    private var gradient: CAGradientLayer { layer as! CAGradientLayer }

    public init(color: UIColor = .systemBackground) {
        self.color = color
        super.init(frame: .zero)
        configure()
    }

    public required init?(coder: NSCoder) {
        color = .systemBackground
        super.init(coder: coder)
        configure()
    }

    private func configure() {
        isUserInteractionEnabled = false
        gradient.startPoint = CGPoint(x: 0.5, y: 0)
        gradient.endPoint = CGPoint(x: 0.5, y: 1)
        gradient.locations = FadeCurve.samples.map { NSNumber(value: $0.position * Self.fadedPart) }
        restyle()
        registerForTraitChanges(UITraitCollection.systemTraitsAffectingColorAppearance) { (view: Self, _) in
            view.restyle()
        }
    }

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { restyle() }
    }

    private func restyle() {
        let resolved = color.resolvedColor(with: traitCollection)
        let alpha = resolved.cgColor.alpha
        gradient.colors = FadeCurve.samples.map { resolved.withAlphaComponent($0.opacity * alpha).cgColor }
    }
}
#endif
