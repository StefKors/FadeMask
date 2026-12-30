#if DEBUG
import SwiftUI

/// Purple lines at every 100 points from the bottom, to check fade lengths against.
private struct Ruler: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            ForEach([0, 100, 200, 300, 400], id: \.self) { height in
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: "\(height) pt")
                        .padding(4)
                    Rectangle().frame(height: 1)
                }
                .padding(.bottom, CGFloat(height))
            }
        }
        .font(.caption2.bold())
        .foregroundStyle(.purple)
    }
}

#Preview("Relative, large") {
    VStack(alignment: .leading, spacing: 16) {
        Text(verbatim: "Nice Title")
            .font(.title.bold())
        Text(verbatim: """
            A paragraph (from Ancient Greek παράγραφος (parágraphos) 'to write beside') is a \
            self-contained unit of discourse in writing dealing with a particular point or idea.
            """)
    }
    .fadeMask(alignment: .bottom)
    .frame(maxWidth: 300)
    .scenePadding()
}

#Preview("Relative, single line") {
    Text(verbatim: "A single line")
        .fadeMask(alignment: .bottom)
        .border(.red)
        .scenePadding()
}

#Preview("Fixed") {
    Rectangle()
        .fill(.blue)
        .fadeMask(alignment: .bottom, size: 200)
        .overlay(alignment: .bottom) { Ruler() }
        .frame(width: 300, height: 500)
        .padding()
}

#Preview("Fixed, start offset") {
    Rectangle()
        .fill(.blue)
        .fadeMask(alignment: .vertical, size: 100, startingAt: 100)
        .overlay(alignment: .bottom) { Ruler() }
        .frame(width: 300, height: 500)
        .padding()
}

#Preview("Any background, with shadow") {
    RoundedRectangle(cornerRadius: 20)
        .fill(.white)
        .shadow(radius: 12)
        .frame(width: 240, height: 200)
        .fadeMask(alignment: .bottom, size: 120)
        .padding(60)
        .background {
            LinearGradient(colors: [.orange, .pink, .blue], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
}

#Preview("All edges") {
    Rectangle()
        .fill(.blue)
        .fadeMask(alignment: .all, size: 60)
        .frame(width: 300, height: 300)
        .padding()
}

private struct SwitchingDemo: View {
    @State private var isEnabled = true
    @State private var isHorizontal = false
    @State private var isLong = false

    var body: some View {
        VStack(spacing: 20) {
            Rectangle()
                .fill(.blue)
                .fadeMask(
                    alignment: isHorizontal ? .horizontal : .bottom,
                    size: isLong ? 140 : 60,
                    isEnabled: isEnabled
                )
                .frame(width: 300, height: 300)
            Toggle(isOn: $isEnabled.animation(.smooth)) { Text(verbatim: "Enabled") }
            Toggle(isOn: $isHorizontal.animation(.smooth)) { Text(verbatim: "Horizontal") }
            Toggle(isOn: $isLong.animation(.smooth)) { Text(verbatim: "Long") }
        }
        .frame(width: 300)
        .padding()
    }
}

#Preview("Switching") {
    SwitchingDemo()
}

@available(iOS 18, macOS 15, tvOS 18, watchOS 11, visionOS 2, *)
#Preview("Scroll view") {
    ScrollView {
        LazyVStack(spacing: 12) {
            ForEach(0..<30, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 12).fill(.blue).frame(height: 60)
            }
        }
        .padding()
    }
    .scrollFadeMask(size: 80)
    .frame(width: 300, height: 500)
}
#endif
