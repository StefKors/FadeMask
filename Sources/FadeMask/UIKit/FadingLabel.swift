#if canImport(UIKit) && !os(watchOS)
import UIKit

/// A single-line label that fades its tail instead of truncating with "…".
///
/// The start of the text always stays visible: left-to-right text fades on the right, right-to-left
/// text on the left, whichever way the interface runs. The fade changes only opacity, so it works
/// over glass and any other background.
public final class FadingLabel: UILabel {
    private let fade = GradientMaskView()
    /// Width of the text when it overflows, otherwise `nil`.
    private var overflowingWidth: CGFloat?
    private var isTextRTL = false

    /// Alignment while the text fits. Use this instead of `textAlignment`, which the label manages
    /// itself so that overflowing text starts at its leading edge.
    public var fitsAlignment: NSTextAlignment = .natural { didSet { setNeedsLayout() } }

    /// Length of the fade, in points. It takes up at most half the label.
    public var fadeWidth: CGFloat = defaultFadeWidth { didSet { setNeedsLayout() } }

    public override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        configure()
    }

    private func configure() {
        lineBreakMode = .byClipping
        numberOfLines = 1
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self, UITraitLayoutDirection.self]) { (label: Self, _) in
            label.setNeedsLayout()
        }
    }

    public override var text: String? { didSet { setNeedsLayout() } }
    public override var attributedText: NSAttributedString? { didSet { setNeedsLayout() } }
    public override var font: UIFont! { didSet { setNeedsLayout() } }
    public override var semanticContentAttribute: UISemanticContentAttribute { didSet { setNeedsLayout() } }

    public override func layoutSubviews() {
        super.layoutSubviews()

        let unlimited = CGSize(width: CGFloat.greatestFiniteMagnitude, height: bounds.height)
        let textWidth = super.sizeThatFits(unlimited).width
        let overflows = bounds.width > 0 && textWidth > bounds.width + 0.5
        let isRTL = attributedText?.isRightToLeft ?? false

        if overflowingWidth != (overflows ? textWidth : nil) || isTextRTL != isRTL {
            overflowingWidth = overflows ? textWidth : nil
            isTextRTL = isRTL
            setNeedsDisplay()
        }

        let alignment = overflows ? .left : resolvedFitsAlignment
        if textAlignment != alignment { textAlignment = alignment }

        let tail = overflows ? EdgeFade(length: min(fadeWidth, bounds.width / 2)) : nil
        applyFade(fade, axis: .horizontal, low: isRTL ? tail : nil, high: isRTL ? nil : tail)
    }

    /// `UILabel` stops following the interface direction for `.natural` once `attributedText` was read,
    /// which finding the text's direction does.
    private var resolvedFitsAlignment: NSTextAlignment {
        guard fitsAlignment == .natural else { return fitsAlignment }
        return effectiveUserInterfaceLayoutDirection == .rightToLeft ? .right : .left
    }

    public override func drawText(in rect: CGRect) {
        guard let overflowingWidth, isTextRTL else {
            super.drawText(in: rect)
            return
        }
        // A clipped label shows the left part of its text, which is the end of right-to-left text.
        // Give the text all the width it needs, up against the right edge, to show its start.
        var full = rect
        full.origin.x = rect.maxX - overflowingWidth
        full.size.width = overflowingWidth
        super.drawText(in: full)
    }
}

extension NSAttributedString {
    /// Whether the text is laid out from right to left: as set by its paragraph style, else by its first
    /// letter, else (digits, emoji) by the app's language.
    var isRightToLeft: Bool {
        guard length > 0 else { return false }
        let style = attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle
        switch style?.baseWritingDirection {
        case .leftToRight: return false
        case .rightToLeft: return true
        default: break
        }

        guard let letter = string.unicodeScalars.first(where: \.properties.isAlphabetic) else {
            return NSParagraphStyle.defaultWritingDirection(forLanguage: nil) == .rightToLeft
        }
        // The blocks that Unicode reserves for right-to-left scripts.
        switch letter.value {
        case 0x0590...0x08FF, 0xFB1D...0xFDFF, 0xFE70...0xFEFF, 0x10800...0x10FFF, 0x1E800...0x1EFFF: return true
        default: return false
        }
    }
}
#endif
