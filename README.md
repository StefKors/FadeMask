# FadeMask

Fade content out at its edges, in SwiftUI and UIKit. The fades are eased and change only opacity, so they work over any background.

#### Supported Platforms
<img src="https://stefkors.com/api/platform/index.svg?os=macos,ios,ipados,tvos,watchos,visionos" alt="Supported platforms: macOS, iOS, iPadOS, tvOS, watchOS and visionOS" />

| | iOS, iPadOS, Mac Catalyst | macOS | tvOS | watchOS | visionOS |
| --- | --- | --- | --- | --- | --- |
| `fadeMask` | 17 | 14 | 17 | 10 | 1 |
| `scrollFadeMask` | 18 | 15 | 18 | 11 | 2 |
| UIKit views | 17 | No | 17 | No | 1 |

![Text, a card with a shadow, and a square, each fading out over a colorful background](preview.png)

## Install

Add the package folder in Xcode with **File → Add Package Dependencies… → Add Local…**, or in `Package.swift`:

```swift
dependencies: [
    .package(path: "../FadeMask")
]
```

Then depend on the `FadeMask` product.

## SwiftUI

```swift
import FadeMask
import SwiftUI

// Relative: fades the bottom half, over at least 60 points.
Text(article)
    .fadeMask(alignment: .bottom)

// Fixed: fades the last 40 points on both sides.
TagRow()
    .fadeMask(alignment: .horizontal, size: 40)

// Fixed with an offset: hides the top 20 points, then fades over 60.
Feed()
    .fadeMask(alignment: .top, size: 60, startingAt: 20)
```

`alignment` takes any `Edge.Set`, such as `.all` or `[.top, .leading]`. Leading and trailing follow the layout direction.

| Relative parameter | Default | Meaning |
| --- | --- | --- |
| `distance` | `1` | How much of each edge's segment fades, from 0 to 1. A segment is half the view for one edge, a third for two opposite edges. |
| `minSize` | `60` | Minimum length of each edge's segment, in points |

What to expect:

- **Small views:** a fade longer than the view shrinks to fit, so a single line still fades from visible to hidden.
- **Shadows and glows:** only faded edges cut off what is drawn outside the view, up to 256 points away.

### Scroll views

`scrollFadeMask` fades only the edges that have more content past them. Each fade grows in while you scroll away from that edge.

```swift
ScrollView(.horizontal) {
    TagRow()
}
.scrollFadeMask(size: 40)

// Only at the bottom, and only when you want it.
List(items) { ItemRow(item: $0) }
    .scrollFadeMask(alignment: .bottom, size: 60, isEnabled: !isEditing)
```

On systems older than those in the table above, use `fadeMask` and set its edges from your own scroll state.

### Animation

Every parameter animates, including switching to other edges. Use `isEnabled` or an empty `alignment` to turn a fade off. An `if` around the modifier would replace the view and lose its state.

```swift
Text(article)
    .fadeMask(alignment: .bottom, size: 80, isEnabled: !isExpanded)
    .animation(.smooth, value: isExpanded)
```

## UIKit

| Type | What it does |
| --- | --- |
| `FadingLabel` | Single-line label that fades its tail instead of showing "…", in both text directions |
| `FadingScrollView` | Horizontal scroll view that fades a side while there is more content that way |
| `VerticalFadeView` | Container that fades its subviews at the top and bottom |
| `EdgeFadeOverlay` | Fades content into one solid color. Cheaper than a mask while scrolling, but not for other backgrounds, such as visionOS glass |

```swift
import FadeMask
import UIKit

let title = FadingLabel()
title.text = "A title that may not fit"
title.fitsAlignment = .center // Use instead of textAlignment.

let chips = FadingScrollView()
chips.fadeWidth = 32 // Defaults to 24, also on FadingLabel.

let list = VerticalFadeView(bottomFade: 60, startingAt: 20)
list.addSubview(tableView)

// Only over a solid background.
let bottomFade = EdgeFadeOverlay(color: .systemBackground)
```

Changes animate inside a `UIView` animation. Set a fade to 0 to turn it off:

```swift
UIView.animate(withDuration: 0.3) {
    list.bottomFade = 0
    list.layoutIfNeeded()
}
```

## Test

```bash
swift test
```

`swift test` runs on the Mac, without the UIKit views. For those, and for the other platforms, use a simulator:

```bash
xcodebuild test -scheme FadeMask -destination 'platform=iOS Simulator,name=iPhone 17'
```

The tests don't run on Mac Catalyst, which can't test UIKit code without a host app.
