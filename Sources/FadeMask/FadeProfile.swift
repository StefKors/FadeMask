import CoreGraphics

/// The curve every fade in the package follows: a smoothstep, which is flat at both ends. A linear
/// fade starts and stops abruptly, and the eye sees those corners as bands.
enum FadeCurve {
    /// Gradients interpolate linearly between stops. 16 steps stay within one 8-bit level of the curve.
    private static let steps = 16

    /// Samples from hidden (position 0, opacity 0) to visible (position 1, opacity 1).
    static let samples: [(position: CGFloat, opacity: CGFloat)] = (0...steps).map { step in
        let position = CGFloat(step) / CGFloat(steps)
        return (position, position * position * (3 - 2 * position))
    }
}

/// The fade at one edge: `inset` points fully hidden, then `length` points easing to visible.
struct EdgeFade: Equatable {
    var length: CGFloat
    var inset: CGFloat
    /// How far the fade has grown in from its edge, from 0 to 1.
    var progress: CGFloat

    /// `nil` when there is nothing to fade, including for negative and NaN input.
    init?(length: CGFloat, inset: CGFloat = 0, progress: CGFloat = 1) {
        self.length = Self.sanitized(length)
        self.inset = Self.sanitized(inset)
        self.progress = min(Self.sanitized(progress), 1)
        if self.length + self.inset == 0 || self.progress == 0 { return nil }
    }

    /// Replaces negative and NaN values by 0 and infinite ones by more than any screen. Animations
    /// can't interpolate infinity.
    static func sanitized(_ value: CGFloat) -> CGFloat {
        value > 0 ? min(value, 10_000) : 0
    }
}

/// The opacity along one axis of a view, ready to be drawn as a gradient.
struct FadeProfile: Equatable {
    struct Stop: Equatable {
        var location: CGFloat
        var opacity: CGFloat
    }

    /// How far the mask reaches past the view's edges. Content may draw outside its bounds (shadows,
    /// glows, content under a navigation bar), and only faded edges should cut that off.
    static let overhang: CGFloat = 256

    /// Length of the drawn gradient, including the overhang on both sides.
    let length: CGFloat
    /// The view's own bounds as unit positions in the drawn gradient. Beyond them the first and last
    /// stops continue.
    let start: CGFloat
    let end: CGFloat
    /// Always the same number of stops, so that gradients can animate between any two profiles.
    let stops: [Stop]

    /// - Parameters:
    ///   - extent: The view's size along the axis.
    ///   - low: The fade at the left or top edge.
    ///   - high: The fade at the right or bottom edge.
    init(extent: CGFloat, low: EdgeFade?, high: EdgeFade?) {
        let extent = max(extent, 0.001)
        length = extent + 2 * Self.overhang
        start = Self.overhang / length
        end = 1 - start

        // Fades that are too long shrink to fit, keeping their proportions, so that small content
        // still fades from visible to hidden. Two fades share the space, but one can use what the
        // other doesn't need.
        let lowSpan = Self.span(of: low, in: extent)
        let highSpan = Self.span(of: high, in: extent)
        let lowFitted = min(lowSpan, max(extent / 2, extent - highSpan))
        let highFitted = min(highSpan, extent - lowFitted)

        let lowStops = Self.stops(for: low, span: lowFitted / extent)
        let highStops = Self.stops(for: high, span: highFitted / extent)
        stops = lowStops + highStops.reversed().map { Stop(location: 1 - $0.location, opacity: $0.opacity) }
    }

    /// The space a fade takes up at its current progress, including its inset.
    private static func span(of fade: EdgeFade?, in extent: CGFloat) -> CGFloat {
        guard let fade else { return 0 }
        return min(fade.length + fade.inset, extent) * fade.progress
    }

    /// Stops for the low edge, from hidden to visible.
    private static func stops(for fade: EdgeFade?, span: CGFloat) -> [Stop] {
        FadeCurve.samples.map { sample in
            guard let fade else { return Stop(location: 0, opacity: 1) }
            // The edge itself fades during the first half. Without this, content at and outside the
            // edge would vanish at once when a fade starts to grow.
            let strength = min(fade.progress * 2, 1)
            return Stop(
                location: span * (fade.inset + fade.length * sample.position) / (fade.inset + fade.length),
                opacity: 1 - strength * (1 - sample.opacity)
            )
        }
    }
}
