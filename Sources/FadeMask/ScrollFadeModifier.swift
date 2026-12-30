import SwiftUI

extension EdgeProgress {
    /// Progress from how much content is hidden past each edge of a scroll view.
    ///
    /// - Parameters:
    ///   - visibleRect: The visible part of the content, including the area below the insets. Measured
    ///     from the leading edge, also in right-to-left layouts.
    ///   - fadeLength: The amount of hidden content at which a fade is fully grown.
    init(contentSize: CGSize, visibleRect: CGRect, insets: EdgeInsets, fadeLength: CGFloat) {
        self.init([])
        guard fadeLength > 0 else { return }
        func progress(_ hidden: CGFloat) -> CGFloat {
            // Resting positions can be off by a fraction of a point.
            hidden > 0.5 ? min(hidden / fadeLength, 1) : 0
        }
        top = progress(visibleRect.minY + insets.top)
        leading = progress(visibleRect.minX + insets.leading)
        bottom = progress(contentSize.height + insets.bottom - visibleRect.maxY)
        trailing = progress(contentSize.width + insets.trailing - visibleRect.maxX)
    }

    func limited(to edges: Edge.Set) -> EdgeProgress {
        var result = self
        if !edges.contains(.top) { result.top = 0 }
        if !edges.contains(.leading) { result.leading = 0 }
        if !edges.contains(.bottom) { result.bottom = 0 }
        if !edges.contains(.trailing) { result.trailing = 0 }
        return result
    }
}

@available(iOS 18, macOS 15, tvOS 18, watchOS 11, visionOS 2, *)
struct ScrollFadeModifier: ViewModifier {
    private struct ScrollState: Equatable {
        var progress: EdgeProgress
        var contentSize: CGSize
        var containerSize: CGSize
    }

    @State private var scrollProgress = EdgeProgress([])

    var edges: Edge.Set
    var size: CGFloat
    var startingAt: CGFloat

    func body(content: Content) -> some View {
        let fadeLength = EdgeFade.sanitized(size) + EdgeFade.sanitized(startingAt)

        content
            .onScrollGeometryChange(for: ScrollState.self) { geometry in
                ScrollState(
                    progress: EdgeProgress(
                        contentSize: geometry.contentSize,
                        visibleRect: geometry.visibleRect,
                        insets: geometry.contentInsets,
                        fadeLength: fadeLength
                    ),
                    contentSize: geometry.contentSize,
                    containerSize: geometry.containerSize
                )
            } action: { old, new in
                guard new.progress != scrollProgress else { return }
                // Scrolling and resizing drive the fade directly. Added or removed content would make
                // it pop, so that animates.
                let contentChanged = old.contentSize != new.contentSize && old.containerSize == new.containerSize
                withAnimation(contentChanged ? .smooth(duration: 0.35) : nil) {
                    scrollProgress = new.progress
                }
            }
            .modifier(FadeMaskModifier(
                progress: scrollProgress.limited(to: edges),
                length: .fixed(size: size, startingAt: startingAt)
            ))
    }
}
