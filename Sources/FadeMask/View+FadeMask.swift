import SwiftUI

extension View {
    /// Fades the view out towards the given edges, by a length relative to the view's size.
    ///
    /// The view is split into equal segments: one for each faded edge on an axis, plus one that
    /// stays opaque. A single edge can fade up to half the view, two opposite edges up to a third each.
    ///
    /// The fade is eased and changes only opacity, so it works over any background. It shrinks to fit
    /// views smaller than itself, and leaves shadows on the other edges alone. Every parameter animates.
    ///
    /// - Parameters:
    ///   - alignment: Edges to fade.
    ///   - distance: How much of each edge's segment fades, from 0 to 1.
    ///   - minSize: Minimum length of each edge's segment, in points.
    ///   - isEnabled: Whether the view fades. Prefer this over an `if`, which would replace the view.
    public func fadeMask(
        alignment: Edge.Set,
        distance: CGFloat = 1,
        minSize: CGFloat = 60,
        isEnabled: Bool = true
    ) -> some View {
        modifier(FadeMaskModifier(
            progress: EdgeProgress(isEnabled ? alignment : []),
            length: .relative(distance: distance, minSize: minSize)
        ))
    }

    /// Fades the view out towards the given edges, by a fixed length.
    ///
    /// The fade is eased and changes only opacity, so it works over any background. It shrinks to fit
    /// views smaller than itself, and leaves shadows on the other edges alone. Every parameter animates.
    ///
    /// - Parameters:
    ///   - alignment: Edges to fade.
    ///   - size: Length of the fade, in points.
    ///   - startingAt: Fully transparent space between the edge and the fade, in points.
    ///   - isEnabled: Whether the view fades. Prefer this over an `if`, which would replace the view.
    public func fadeMask(
        alignment: Edge.Set,
        size: CGFloat,
        startingAt: CGFloat = 0,
        isEnabled: Bool = true
    ) -> some View {
        modifier(FadeMaskModifier(
            progress: EdgeProgress(isEnabled ? alignment : []),
            length: .fixed(size: size, startingAt: startingAt)
        ))
    }

    /// Fades the edges of a scroll view while there is more content past them.
    ///
    /// Each fade grows in as content scrolls past its edge, and is gone once the scroll view reaches
    /// that end or when everything fits. Apply it directly to a `ScrollView`, `List` or other
    /// scrollable view.
    ///
    /// On older systems, use ``fadeMask(alignment:size:startingAt:isEnabled:)`` and control its edges
    /// yourself.
    ///
    /// - Parameters:
    ///   - alignment: Edges that may fade. Only those the view can scroll towards do.
    ///   - size: Length of the fade, in points.
    ///   - startingAt: Fully transparent space between the edge and the fade, in points.
    ///   - isEnabled: Whether the view fades.
    @available(iOS 18, macOS 15, tvOS 18, watchOS 11, visionOS 2, *)
    public func scrollFadeMask(
        alignment: Edge.Set = .all,
        size: CGFloat = 24,
        startingAt: CGFloat = 0,
        isEnabled: Bool = true
    ) -> some View {
        modifier(ScrollFadeModifier(edges: isEnabled ? alignment : [], size: size, startingAt: startingAt))
    }
}
