import SwiftUI

/// How far the fade at each edge has grown in, from 0 (no fade) to 1.
struct EdgeProgress: Equatable {
    var top: CGFloat = 0
    var leading: CGFloat = 0
    var bottom: CGFloat = 0
    var trailing: CGFloat = 0

    init(_ edges: Edge.Set) {
        top = edges.contains(.top) ? 1 : 0
        leading = edges.contains(.leading) ? 1 : 0
        bottom = edges.contains(.bottom) ? 1 : 0
        trailing = edges.contains(.trailing) ? 1 : 0
    }
}

enum FadeLength: Equatable {
    case relative(distance: CGFloat, minSize: CGFloat)
    case fixed(size: CGFloat, startingAt: CGFloat)

    /// The values of the current case, for interpolation.
    var values: AnimatablePair<CGFloat, CGFloat> {
        get {
            switch self {
            case .relative(let distance, let minSize): AnimatablePair(distance, minSize)
            case .fixed(let size, let startingAt): AnimatablePair(size, startingAt)
            }
        }
        set {
            switch self {
            case .relative: self = .relative(distance: newValue.first, minSize: newValue.second)
            case .fixed: self = .fixed(size: newValue.first, startingAt: newValue.second)
            }
        }
    }

    /// Animations can only interpolate finite values.
    var sanitized: FadeLength {
        var result = self
        result.values = AnimatablePair(EdgeFade.sanitized(values.first), EdgeFade.sanitized(values.second))
        return result
    }

    /// The fades of both edges on an axis.
    func edgeFades(extent: CGFloat, low: CGFloat, high: CGFloat) -> (low: EdgeFade?, high: EdgeFade?) {
        switch self {
        case .relative(let distance, let minSize):
            // Counting edges by their progress keeps the segments moving smoothly while an edge is
            // switched on or off.
            let edgeCount = min(max(low, 0), 1) + min(max(high, 0), 1)
            let length = max(extent / (1 + edgeCount), minSize) * min(distance, 1)
            return (EdgeFade(length: length, progress: low), EdgeFade(length: length, progress: high))
        case .fixed(let size, let startingAt):
            return (
                EdgeFade(length: size, inset: startingAt, progress: low),
                EdgeFade(length: size, inset: startingAt, progress: high)
            )
        }
    }
}

struct FadeMaskModifier: ViewModifier {
    @Environment(\.layoutDirection) private var layoutDirection

    var progress: EdgeProgress
    var length: FadeLength

    func body(content: Content) -> some View {
        let isRTL = layoutDirection == .rightToLeft

        content.mask {
            FadeMaskContent(
                left: isRTL ? progress.trailing : progress.leading,
                right: isRTL ? progress.leading : progress.trailing,
                top: progress.top,
                bottom: progress.bottom,
                length: length.sanitized
            )
            // Whether gradients mirror in right-to-left layouts depends on the OS version (iOS 17
            // doesn't, iOS 27 does), so the mask works in left and right only.
            .environment(\.layoutDirection, .leftToRight)
            // Without this, iOS 17 merges a mask that hides nothing with a plain color behind it, and
            // paints that color over the overhang too.
            .compositingGroup()
        }
    }
}

/// Combines the fades of both axes. Where they overlap, their opacities multiply.
///
/// All parameters are interpolated here, so any change to them animates, including switching edges.
struct FadeMaskContent: View, Animatable {
    var left: CGFloat
    var right: CGFloat
    var top: CGFloat
    var bottom: CGFloat
    var length: FadeLength

    typealias Values = AnimatablePair<CGFloat, CGFloat>

    nonisolated var animatableData: AnimatablePair<AnimatablePair<Values, Values>, Values> {
        get {
            AnimatablePair(
                AnimatablePair(AnimatablePair(left, right), AnimatablePair(top, bottom)),
                length.values
            )
        }
        set {
            left = newValue.first.first.first
            right = newValue.first.first.second
            top = newValue.first.second.first
            bottom = newValue.first.second.second
            length.values = newValue.second
        }
    }

    var body: some View {
        let isHorizontal = left > 0 || right > 0
        let isVertical = top > 0 || bottom > 0

        // Only fades on both axes pay for a second mask. The branches swap in the middle of an
        // animation, at a point where they look the same, so they must not add a transition.
        if isHorizontal && isVertical {
            AxisFade(axis: .horizontal, low: left, high: right, length: length)
                .mask { AxisFade(axis: .vertical, low: top, high: bottom, length: length) }
                .transition(.identity)
        } else if isHorizontal {
            AxisFade(axis: .horizontal, low: left, high: right, length: length)
                .transition(.identity)
        } else {
            AxisFade(axis: .vertical, low: top, high: bottom, length: length)
                .transition(.identity)
        }
    }
}

private struct AxisFade: View {
    var axis: Axis
    var low: CGFloat
    var high: CGFloat
    var length: FadeLength

    var body: some View {
        GeometryReader { proxy in
            let isHorizontal = axis == .horizontal
            let extent = isHorizontal ? proxy.size.width : proxy.size.height
            let fades = length.edgeFades(extent: extent, low: low, high: high)
            let profile = FadeProfile(extent: extent, low: fades.low, high: fades.high)
            let overhang = FadeProfile.overhang

            LinearGradient(
                stops: profile.stops.map { Gradient.Stop(color: .black.opacity($0.opacity), location: $0.location) },
                startPoint: isHorizontal ? UnitPoint(x: profile.start, y: 0.5) : UnitPoint(x: 0.5, y: profile.start),
                endPoint: isHorizontal ? UnitPoint(x: profile.end, y: 0.5) : UnitPoint(x: 0.5, y: profile.end)
            )
            .frame(width: proxy.size.width + 2 * overhang, height: proxy.size.height + 2 * overhang)
            .offset(x: -overhang, y: -overhang)
        }
    }
}
