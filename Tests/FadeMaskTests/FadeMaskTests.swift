import SwiftUI
import Testing
@testable import FadeMask

/// Renders a 300×300 view with the mask applied and reads back its opacity.
@MainActor
private struct Rendered {
    private static let side = 300
    private let pixels: [UInt8]

    init(_ view: some View) throws {
        let side = Self.side
        let renderer = ImageRenderer(content: view.frame(width: CGFloat(side), height: CGFloat(side)))
        renderer.scale = 1
        let image = try #require(renderer.cgImage)
        try #require(image.width == side && image.height == side)

        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        let colorSpace = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        try pixels.withUnsafeMutableBytes { buffer in
            let context = try #require(CGContext(
                data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8,
                bytesPerRow: side * 4, space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ))
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        }
        self.pixels = pixels
    }

    /// Opacity from 0 to 1, with the origin at the top left.
    func opacity(x: Int, y: Int) -> Double {
        Double(pixels[(y * Self.side + x) * 4 + 3]) / 255
    }
}

private let opaque = 0.97...1.0
private let hidden = 0.0...0.03
private let partial = 0.2...0.8

@MainActor
struct FixedFadeTests {
    @Test(arguments: [
        (Edge.Set.top, 150, 1, 150, 298),
        (.bottom, 150, 298, 150, 1),
        (.leading, 1, 150, 298, 150),
        (.trailing, 298, 150, 1, 150)
    ])
    func fadesOnlyTheGivenEdge(edge: Edge.Set, x: Int, y: Int, oppositeX: Int, oppositeY: Int) throws {
        let image = try Rendered(Color.blue.fadeMask(alignment: edge, size: 100))
        #expect(hidden.contains(image.opacity(x: x, y: y)))
        #expect(opaque.contains(image.opacity(x: oppositeX, y: oppositeY)))
        #expect(opaque.contains(image.opacity(x: 150, y: 150)))
    }

    @Test func sizeIsInPoints() throws {
        let image = try Rendered(Color.blue.fadeMask(alignment: .bottom, size: 100))
        #expect(opaque.contains(image.opacity(x: 150, y: 195)))
        #expect(partial.contains(image.opacity(x: 150, y: 250)))
    }

    @Test func startingAtHidesTheOutside() throws {
        let image = try Rendered(Color.blue.fadeMask(alignment: .vertical, size: 60, startingAt: 50))
        for y in [2, 45, 255, 297] {
            #expect(hidden.contains(image.opacity(x: 150, y: y)))
        }
        for y in [80, 220] {
            #expect(partial.contains(image.opacity(x: 150, y: y)))
        }
        #expect(opaque.contains(image.opacity(x: 150, y: 150)))
    }

    @Test func allEdgesFade() throws {
        let image = try Rendered(Color.blue.fadeMask(alignment: .all, size: 100))
        for (x, y) in [(150, 1), (150, 298), (1, 150), (298, 150), (1, 1)] {
            #expect(hidden.contains(image.opacity(x: x, y: y)))
        }
        #expect(opaque.contains(image.opacity(x: 150, y: 150)))
    }

    @Test func adjacentEdgesFade() throws {
        let image = try Rendered(Color.blue.fadeMask(alignment: [.top, .leading], size: 100))
        #expect(hidden.contains(image.opacity(x: 150, y: 1)))
        #expect(hidden.contains(image.opacity(x: 1, y: 150)))
        #expect(opaque.contains(image.opacity(x: 298, y: 298)))
    }

    @Test func noEdgesLeavesTheViewAlone() throws {
        let image = try Rendered(Color.blue.fadeMask(alignment: [], size: 100))
        #expect(opaque.contains(image.opacity(x: 1, y: 1)))
        #expect(opaque.contains(image.opacity(x: 298, y: 298)))
    }

    @Test func leadingFollowsLayoutDirection() throws {
        let image = try Rendered(
            Color.blue
                .fadeMask(alignment: .leading, size: 100)
                .environment(\.layoutDirection, .rightToLeft)
        )
        #expect(hidden.contains(image.opacity(x: 298, y: 150)))
        #expect(opaque.contains(image.opacity(x: 1, y: 150)))
    }

    @Test func containerShapeDoesNotCutCorners() throws {
        let image = try Rendered(
            Color.blue
                .fadeMask(alignment: .bottom, size: 100)
                .containerShape(RoundedRectangle(cornerRadius: 60))
        )
        #expect(opaque.contains(image.opacity(x: 1, y: 1)))
    }
}

@MainActor
struct RelativeFadeTests {
    @Test func singleEdgeFadesHalfTheView() throws {
        let image = try Rendered(Color.blue.fadeMask(alignment: .bottom))
        #expect(opaque.contains(image.opacity(x: 150, y: 145)))
        #expect(partial.contains(image.opacity(x: 150, y: 225)))
        #expect(hidden.contains(image.opacity(x: 150, y: 298)))
    }

    @Test func distanceShortensTheFade() throws {
        let image = try Rendered(Color.blue.fadeMask(alignment: .bottom, distance: 0.4))
        #expect(opaque.contains(image.opacity(x: 150, y: 235)))
        #expect(partial.contains(image.opacity(x: 150, y: 268)))
        #expect(hidden.contains(image.opacity(x: 150, y: 298)))
    }

    @Test func minSizeLengthensTheFade() throws {
        let image = try Rendered(Color.blue.fadeMask(alignment: .bottom, minSize: 250))
        #expect(opaque.contains(image.opacity(x: 150, y: 45)))
        #expect(partial.contains(image.opacity(x: 150, y: 145)))
    }

    @Test(arguments: [-1.0, 0])
    func zeroDistanceDoesNotFade(distance: Double) throws {
        let image = try Rendered(Color.blue.fadeMask(alignment: .bottom, distance: distance))
        #expect(opaque.contains(image.opacity(x: 150, y: 290)))
    }
}

@MainActor
struct AnyContentTests {
    @Test func fadeIsEasedAtBothEnds() throws {
        let image = try Rendered(Color.blue.fadeMask(alignment: .bottom, size: 200))
        // The first and last tenth of a linear fade would each change opacity by 0.1.
        #expect(image.opacity(x: 150, y: 120) > 0.95)
        #expect(image.opacity(x: 150, y: 280) < 0.05)
        #expect(abs(image.opacity(x: 150, y: 200) - 0.5) < 0.03)
    }

    @Test(arguments: [Edge.Set.bottom, .vertical])
    func smallContentStillFadesCompletely(edges: Edge.Set) throws {
        let image = try Rendered(
            Color.blue.frame(height: 20).fadeMask(alignment: edges, size: 200).frame(height: 300)
        )
        #expect(image.opacity(x: 150, y: 159) < 0.05)
        #expect(image.opacity(x: 150, y: edges == .bottom ? 141 : 150) > 0.9)
    }

    @Test func smallContentKeepsTheProportionOfItsInset() throws {
        let image = try Rendered(
            Color.blue.frame(height: 30).fadeMask(alignment: .bottom, size: 100, startingAt: 50).frame(height: 300)
        )
        #expect(image.opacity(x: 150, y: 136) > 0.9)
        #expect(hidden.contains(image.opacity(x: 150, y: 157)))
    }

    @Test func shadowsSurviveOnOtherEdges() throws {
        let image = try Rendered(
            Color.white
                .frame(width: 100, height: 100)
                .shadow(color: .black, radius: 10)
                .fadeMask(alignment: .bottom, size: 40)
        )
        for (x, y) in [(150, 95), (95, 150), (204, 150)] {
            #expect(image.opacity(x: x, y: y) > 0.1)
        }
        #expect(hidden.contains(image.opacity(x: 150, y: 203)))
    }

    @Test(arguments: [Edge.Set(), .bottom, .all])
    func plainColorsStayWithinTheirFrame(edges: Edge.Set) throws {
        // iOS 17 fills the whole mask with the color if it gets to simplify the two.
        let image = try Rendered(Color.blue.frame(width: 100, height: 100).fadeMask(alignment: edges, size: 40))
        for (x, y) in [(150, 90), (150, 210), (90, 150), (210, 150), (2, 2), (297, 297)] {
            #expect(hidden.contains(image.opacity(x: x, y: y)))
        }
        #expect(opaque.contains(image.opacity(x: 150, y: 150)))
    }

    @Test(arguments: [CGFloat.nan, -10, 0])
    func meaninglessSizesDoNotFade(size: CGFloat) throws {
        let image = try Rendered(Color.blue.fadeMask(alignment: .all, size: size, startingAt: size))
        #expect(opaque.contains(image.opacity(x: 150, y: 298)))
    }

    @Test func infiniteSizeFillsTheView() throws {
        let image = try Rendered(Color.blue.fadeMask(alignment: .bottom, size: .infinity))
        #expect(opaque.contains(image.opacity(x: 150, y: 2)))
        #expect(abs(image.opacity(x: 150, y: 150) - 0.5) < 0.03)
    }
}

struct FadeProfileTests {
    @Test func samplesStayWithinOneColorLevelOfTheCurve() {
        for (a, b) in zip(FadeCurve.samples, FadeCurve.samples.dropFirst()) {
            let x = (a.position + b.position) / 2
            #expect(abs((a.opacity + b.opacity) / 2 - x * x * (3 - 2 * x)) < 1.0 / 255)
        }
    }

    @Test(arguments: [0, 0.5, 20, 5000], [nil, EdgeFade(length: 40), EdgeFade(length: .infinity, inset: 30)])
    func stopsAreAlwaysValid(extent: CGFloat, fade: EdgeFade?) {
        for (low, high) in [(fade, nil), (nil, fade), (fade, fade)] {
            let profile = FadeProfile(extent: extent, low: low, high: high)
            let locations = profile.stops.map(\.location)
            #expect(locations.count == 2 * FadeCurve.samples.count)
            #expect(locations.allSatisfy { (-0.0001...1.0001).contains($0) })
            #expect(zip(locations, locations.dropFirst()).allSatisfy { $0 <= $1 + 0.0001 })
        }
    }
}

@MainActor
struct AnimationTests {
    private func content(_ edges: Edge.Set, _ length: FadeLength) -> FadeMaskContent {
        let progress = EdgeProgress(edges)
        return FadeMaskContent(
            left: progress.leading, right: progress.trailing, top: progress.top, bottom: progress.bottom, length: length
        )
    }

    /// The mask as it looks part of the way through an animation, as SwiftUI interpolates it.
    private func frame(from: FadeMaskContent, to: FadeMaskContent, at time: Double) throws -> Rendered {
        var difference = to.animatableData - from.animatableData
        difference.scale(by: time)
        var current = to
        current.animatableData = from.animatableData + difference
        return try Rendered(Color.blue.mask { current })
    }

    @Test(arguments: [
        (Edge.Set.bottom, Edge.Set.leading), (Edge.Set(), .bottom), (.bottom, .vertical), (.all, Edge.Set()), (.top, .bottom)
    ])
    func switchingEdgesNeverPops(from: Edge.Set, to: Edge.Set) throws {
        for length in [FadeLength.fixed(size: 100, startingAt: 0), .relative(distance: 1, minSize: 60)] {
            let steps = 40
            var previous: Rendered?
            for step in 0...steps {
                let image = try frame(
                    from: content(from, length), to: content(to, length), at: Double(step) / Double(steps)
                )
                for position in stride(from: 2, to: 300, by: 37) {
                    for (x, y) in [(position, 150), (150, position), (position, 2), (2, position), (297, position), (position, 297)] {
                        let before = previous?.opacity(x: x, y: y) ?? image.opacity(x: x, y: y)
                        #expect(abs(image.opacity(x: x, y: y) - before) < 0.3)
                    }
                }
                previous = image
            }
        }
    }

    @Test func animationsEndOnTheStaticLook() throws {
        let length = FadeLength.fixed(size: 100, startingAt: 20)
        let animated = try frame(from: content(.top, length), to: content(.bottom, length), at: 1)
        let still = try Rendered(Color.blue.fadeMask(alignment: .bottom, size: 100, startingAt: 20))
        for y in stride(from: 1, to: 300, by: 20) {
            #expect(abs(animated.opacity(x: 150, y: y) - still.opacity(x: 150, y: y)) < 0.01)
        }
    }

    @Test(arguments: [-0.3, 1.3])
    func springsMayOvershoot(time: Double) throws {
        let length = FadeLength.fixed(size: 100, startingAt: 0)
        let image = try frame(from: content([], length), to: content(.bottom, length), at: time)
        #expect(opaque.contains(image.opacity(x: 150, y: 2)))
        #expect((time > 1 ? hidden : opaque).contains(image.opacity(x: 150, y: 298)))
    }

    @Test func disabledDoesNotFade() throws {
        for view in [
            AnyView(Color.blue.fadeMask(alignment: .all, isEnabled: false)),
            AnyView(Color.blue.fadeMask(alignment: .all, size: 50, isEnabled: false))
        ] {
            let image = try Rendered(view)
            #expect(opaque.contains(image.opacity(x: 1, y: 1)))
            #expect(opaque.contains(image.opacity(x: 298, y: 298)))
        }
    }
}

struct ScrollProgressTests {
    private let insets = EdgeInsets(top: 60, leading: 0, bottom: 30, trailing: 0)

    private func progress(offset: CGFloat, contentHeight: CGFloat = 1000, fadeLength: CGFloat = 40) -> EdgeProgress {
        EdgeProgress(
            contentSize: CGSize(width: 100, height: contentHeight),
            visibleRect: CGRect(x: 0, y: offset, width: 100, height: 500),
            insets: insets,
            fadeLength: fadeLength
        )
    }

    @Test func growsWithTheHiddenContent() {
        #expect(progress(offset: -60).top == 0)
        #expect(progress(offset: -60).bottom == 1)
        #expect(progress(offset: -40).top == 0.5)
        #expect(progress(offset: 300).top == 1)
        #expect(progress(offset: 520).bottom == 0.25)
        #expect(progress(offset: 530).bottom == 0)
    }

    @Test func fittingAndOverscrolledContentDoNotFade() {
        #expect(progress(offset: -60, contentHeight: 200) == EdgeProgress([]))
        #expect(progress(offset: -100).top == 0)
        #expect(progress(offset: 600).bottom == 0)
        #expect(progress(offset: 100, fadeLength: 0) == EdgeProgress([]))
    }

    @Test func limitedToTheGivenEdges() {
        let limited = progress(offset: 300).limited(to: .bottom)
        #expect(limited.top == 0)
        #expect(limited.bottom == 1)
    }
}
