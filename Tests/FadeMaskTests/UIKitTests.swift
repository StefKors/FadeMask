#if canImport(UIKit) && !os(watchOS)
import Testing
import UIKit
@testable import FadeMask

/// Opacity of the view's mask at a point in the view's bounds, along the mask's axis.
@MainActor
private func maskOpacity(_ view: UIView, at point: CGFloat, vertical: Bool = false) -> Double? {
    guard let mask = view.mask, let gradient = mask.layer as? CAGradientLayer,
          let colors = gradient.colors as? [CGColor], let locations = gradient.locations?.map(\.doubleValue)
    else { return nil }

    let origin = vertical ? mask.frame.minY : mask.frame.minX
    let length = vertical ? mask.frame.height : mask.frame.width
    let start = vertical ? gradient.startPoint.y : gradient.startPoint.x
    let end = vertical ? gradient.endPoint.y : gradient.endPoint.x
    let position = Double(((point - origin) / length - start) / (end - start))

    let alphas = colors.map { Double($0.alpha) }
    guard let next = locations.firstIndex(where: { $0 > position }) else { return alphas.last }
    guard next > 0 else { return alphas.first }
    let fraction = (position - locations[next - 1]) / (locations[next] - locations[next - 1])
    return alphas[next - 1] + (alphas[next] - alphas[next - 1]) * fraction
}

private func isClose(_ actual: Double?, _ expected: Double) -> Bool {
    actual.map { abs($0 - expected) < 0.02 } ?? false
}

private let longEnglish = "A title that is far too long to fit"
private let longArabic = "مرحبا بكم في هذا العنوان الطويل جدا الذي لا يتسع"

@MainActor
struct FadingLabelTests {
    private func makeLabel(_ text: String) -> FadingLabel {
        let label = FadingLabel(frame: CGRect(x: 0, y: 0, width: 100, height: 20))
        label.fitsAlignment = .center
        // The default size differs per platform.
        label.font = .systemFont(ofSize: 17)
        label.text = text
        label.layoutIfNeeded()
        return label
    }

    @Test(arguments: ["", "Hi", "م"])
    func fittingTextIsNotMasked(text: String) {
        let label = makeLabel(text)
        #expect(label.mask == nil)
        #expect(label.textAlignment == .center)
    }

    @Test(arguments: [UISemanticContentAttribute.forceLeftToRight, .forceRightToLeft])
    func fadeFollowsTheTextNotTheInterface(attribute: UISemanticContentAttribute) {
        for (text, visible, tail) in [(longEnglish, 1.0, 99.9), (longArabic, 99.0, 0.1)] {
            let label = makeLabel(text)
            label.semanticContentAttribute = attribute
            label.setNeedsLayout()
            label.layoutIfNeeded()
            #expect(isClose(maskOpacity(label, at: visible), 1))
            #expect(isClose(maskOpacity(label, at: tail), 0))
        }
    }

    @Test(arguments: ["Hi", "123", "م"])
    func naturalAlignmentFollowsTheInterface(text: String) {
        let label = makeLabel(text)
        label.fitsAlignment = .natural
        for (attribute, inkedSide) in [(UISemanticContentAttribute.forceLeftToRight, 0.0), (.forceRightToLeft, 50.0)] {
            label.semanticContentAttribute = attribute
            label.layoutIfNeeded()
            #expect(ink(label, from: inkedSide, width: 50).contains { $0 > 0 })
            #expect(ink(label, from: 50 - inkedSide, width: 50).allSatisfy { $0 == 0 })
        }
    }

    @Test func textStartIsDrawn() {
        // Overflowing text must look the same at its start as text that has all the room it needs.
        for (text, isRTL) in [(longEnglish, false), (longArabic, true)] {
            let narrow = makeLabel(text)
            narrow.mask = nil
            let wide = UILabel()
            wide.font = narrow.font
            wide.text = text
            wide.sizeToFit()
            wide.frame.size.height = 20
            let width: CGFloat = 60
            let narrowInk = ink(narrow, from: isRTL ? 100 - width : 0, width: width)
            let wideInk = ink(wide, from: isRTL ? wide.bounds.width - width : 0, width: width)
            #expect(wideInk.contains { $0 > 0 })
            let difference = zip(narrowInk, wideInk).map { abs(Int($0) - Int($1)) }.reduce(0, +)
            #expect(difference < wideInk.map(Int.init).reduce(0, +) / 5)
        }
    }

    private func ink(_ label: UILabel, from x: CGFloat, width: CGFloat) -> [UInt8] {
        var pixels = [UInt8](repeating: 0, count: Int(width) * 20)
        pixels.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: Int(width), height: 20, bitsPerComponent: 8, bytesPerRow: Int(width),
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
            )!
            context.translateBy(x: -x.rounded(), y: 20)
            context.scaleBy(x: 1, y: -1)
            UIGraphicsPushContext(context)
            label.drawText(in: label.bounds)
            UIGraphicsPopContext()
        }
        return pixels
    }

    @Test func maskFollowsTextWidthAndFadeWidth() {
        let label = makeLabel(longEnglish)
        #expect(isClose(maskOpacity(label, at: 70), 1))
        label.fadeWidth = 40
        label.layoutIfNeeded()
        #expect(isClose(maskOpacity(label, at: 80), 0.5))

        label.frame.size.width = 1000
        label.layoutIfNeeded()
        #expect(label.mask == nil)

        label.frame.size.width = 20
        label.layoutIfNeeded()
        #expect(isClose(maskOpacity(label, at: 5), 1))
    }

    @Test func directionOfText() {
        #expect(!NSAttributedString(string: "").isRightToLeft)
        #expect(!NSAttributedString(string: "Hello مرحبا").isRightToLeft)
        #expect(NSAttributedString(string: "1. שלום world").isRightToLeft)
        let style = NSMutableParagraphStyle()
        style.baseWritingDirection = .rightToLeft
        #expect(NSAttributedString(string: "Hello", attributes: [.paragraphStyle: style]).isRightToLeft)
    }
}

@MainActor
struct FadingScrollViewTests {
    private func makeScrollView(contentWidth: CGFloat, offset: CGFloat = 0) -> FadingScrollView {
        let scrollView = FadingScrollView(frame: CGRect(x: 0, y: 0, width: 100, height: 20))
        scrollView.contentSize = CGSize(width: contentWidth, height: 20)
        scrollView.contentOffset.x = offset
        scrollView.layoutIfNeeded()
        return scrollView
    }

    @Test(arguments: [0.0, 100])
    func fittingContentIsNotMasked(width: Double) {
        #expect(makeScrollView(contentWidth: width).mask == nil)
    }

    @Test(arguments: [(0.0, 1.0, 0.0), (12.0, 0.0, 0.0), (100.0, 0.0, 0.0), (200.0, 0.0, 1.0)])
    func fadesTheSidesWithMoreContent(offset: Double, left: Double, right: Double) {
        let scrollView = makeScrollView(contentWidth: 300, offset: offset)
        #expect(isClose(maskOpacity(scrollView, at: offset + 0.1), left))
        #expect(isClose(maskOpacity(scrollView, at: offset + 99.9), right))
        #expect(isClose(maskOpacity(scrollView, at: offset + 50), 1))
    }

    @Test func fadeGrowsWithTheHiddenContent() {
        let scrollView = makeScrollView(contentWidth: 300, offset: 12)
        #expect(isClose(maskOpacity(scrollView, at: 12 + 6), 0.5))
        #expect(isClose(maskOpacity(scrollView, at: 12 + 12), 1))
    }

    @Test func contentInsetCountsAsResting() {
        let scrollView = makeScrollView(contentWidth: 300)
        scrollView.contentInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        scrollView.contentOffset.x = -16
        scrollView.layoutIfNeeded()
        #expect(isClose(maskOpacity(scrollView, at: -15.9), 1))
        #expect(isClose(maskOpacity(scrollView, at: 83.9), 0))
    }

    @Test func maskFollowsContentSizeAndFadeWidth() {
        let scrollView = makeScrollView(contentWidth: 100)
        scrollView.contentSize.width = 300
        scrollView.layoutIfNeeded()
        #expect(scrollView.mask != nil)
        scrollView.fadeWidth = 0
        scrollView.layoutIfNeeded()
        #expect(scrollView.mask == nil)
    }
}

@MainActor
struct VerticalFadeViewTests {
    private func makeView(topFade: CGFloat = 0, bottomFade: CGFloat = 0, startingAt: CGFloat = 0) -> VerticalFadeView {
        let view = VerticalFadeView(topFade: topFade, bottomFade: bottomFade, startingAt: startingAt)
        view.frame = CGRect(x: 0, y: 0, width: 50, height: 200)
        view.layoutIfNeeded()
        return view
    }

    @Test func fadesOnlyTheGivenEdge() {
        let view = makeView(bottomFade: 40, startingAt: 20)
        #expect(isClose(maskOpacity(view, at: -100, vertical: true), 1))
        #expect(isClose(maskOpacity(view, at: 140, vertical: true), 1))
        #expect(isClose(maskOpacity(view, at: 160, vertical: true), 0.5))
        #expect(isClose(maskOpacity(view, at: 185, vertical: true), 0))
    }

    @Test func noFadeRemovesTheMask() {
        let view = makeView(topFade: 40)
        #expect(view.mask != nil)
        view.topFade = 0
        view.layoutIfNeeded()
        #expect(view.mask == nil)
    }

    @Test func maskAnimatesAlongWithItsView() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
        window.isHidden = false
        let view = makeView(bottomFade: 40)
        window.addSubview(view)
        window.layoutIfNeeded()
        CATransaction.flush()

        view.frame.size.height = 180
        view.layoutIfNeeded()
        #expect(view.mask?.layer.animationKeys() == nil)

        UIView.animate(withDuration: 1) {
            view.frame.size.height = 100
            view.layoutIfNeeded()
        }
        #expect(view.mask?.layer.animationKeys()?.isEmpty == false)
    }
}

@MainActor
struct FadeTransitionTests {
    private func makeHostedView() -> (UIWindow, VerticalFadeView) {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
        window.isHidden = false
        let view = VerticalFadeView()
        view.frame = CGRect(x: 0, y: 0, width: 50, height: 200)
        window.addSubview(view)
        window.layoutIfNeeded()
        CATransaction.flush()
        return (window, view)
    }

    @Test func fadeGrowsInFromNothing() throws {
        let (_, view) = makeHostedView()
        #expect(view.mask == nil)
        UIView.animate(withDuration: 1) {
            view.bottomFade = 40
            view.layoutIfNeeded()
        }
        let animation = try #require(view.mask?.layer.animation(forKey: "locations") as? CABasicAnimation)
        #expect((animation.fromValue as? [Double])?.last == 1)
        #expect(isClose(maskOpacity(view, at: 199.9, vertical: true), 0))
    }

    @Test func maskStaysUntilTheFadeIsGone() async throws {
        let (_, view) = makeHostedView()
        view.bottomFade = 40
        view.layoutIfNeeded()
        CATransaction.flush()

        UIView.animate(withDuration: 0.1) {
            view.bottomFade = 0
            view.layoutIfNeeded()
        }
        #expect(view.mask != nil)
        view.setNeedsLayout()
        view.layoutIfNeeded()
        #expect(view.mask != nil, "Another layout must not cut the animation short")

        for _ in 0..<100 where view.mask != nil { try await Task.sleep(for: .milliseconds(20)) }
        #expect(view.mask == nil)
    }

    @Test func interruptedFadeOutKeepsTheMask() async throws {
        let (_, view) = makeHostedView()
        view.bottomFade = 40
        view.layoutIfNeeded()
        CATransaction.flush()

        for fade in [0.0, 40] {
            UIView.animate(withDuration: 0.1) {
                view.bottomFade = fade
                view.layoutIfNeeded()
            }
        }
        try await Task.sleep(for: .milliseconds(400))
        #expect(isClose(maskOpacity(view, at: 199.9, vertical: true), 0))
    }
}

@MainActor
struct EdgeFadeOverlayTests {
    private func colors(_ overlay: EdgeFadeOverlay) throws -> [CGColor] {
        try #require((overlay.layer as? CAGradientLayer)?.colors as? [CGColor])
    }

    @Test func fadesFromClearToTheColor() throws {
        let overlay = EdgeFadeOverlay(color: .red)
        #expect(try colors(overlay).first?.alpha == 0)
        #expect(try colors(overlay).last == UIColor.red.cgColor)
        #expect(!overlay.isUserInteractionEnabled)
    }

    #if !os(visionOS)
    @Test func hasASolidDefaultColor() throws {
        #expect(try colors(EdgeFadeOverlay()).last?.alpha == 1)
    }
    #endif

    @Test func keepsTheOpacityOfTranslucentColors() throws {
        let overlay = EdgeFadeOverlay(color: .red.withAlphaComponent(0.5))
        #expect(isClose(try colors(overlay).last.map { Double($0.alpha) }, 0.5))
    }

    @Test func dynamicColorFollowsTheInterfaceStyle() throws {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let overlay = EdgeFadeOverlay(color: UIColor { $0.userInterfaceStyle == .dark ? .black : .white })
        window.addSubview(overlay)

        for (style, expected) in [(UIUserInterfaceStyle.light, UIColor.white), (.dark, .black)] {
            window.overrideUserInterfaceStyle = style
            window.updateTraitsIfNeeded()
            overlay.updateTraitsIfNeeded()
            #expect(try colors(overlay).last == expected.cgColor)
        }
    }
}
#endif
