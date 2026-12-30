import SwiftUI

/// A decorative introduction. The stage and all of its controls remain interactive.
struct LaunchBadge: View {
  @Environment(\.accessibilityReduceTransparency) private var opaque
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.scenePhase) private var phase
  @State private var entered = false

  private static let mascot = Bundle.main.url(forResource: "mascot", withExtension: "png")
    .flatMap { NSImage(contentsOf: $0) }

  var body: some View {
    VStack(spacing: 6) {
      ZStack {
        if let fox = Self.mascot {
          Image(nsImage: fox).resizable().interpolation(.none)
            .frame(width: 112, height: 112)
            .offset(y: entered ? 0 : 14)
            .animation(.spring(duration: 0.4, bounce: 0.2).delay(0.055), value: entered)
        }
        ForEach(0..<3) { index in
          let position = [CGPoint(x: -72, y: -26), CGPoint(x: 68, y: 12), CGPoint(x: 55, y: -38)][
            index]
          PixelStar()
            .fill(index == 1 ? Color.mint : Color.yellow)
            .frame(width: index == 2 ? 10 : 15, height: index == 2 ? 10 : 15)
            .opacity(entered ? 1 : 0)
            .offset(x: position.x, y: entered ? position.y : position.y + 8)
            .animation(.easeOut(duration: 0.2).delay(0.12 + Double(index) * 0.06), value: entered)
        }
      }
      Text("Pixelwerkstatt").font(.system(size: 26, weight: .bold, design: .rounded))
    }
    .frame(width: 268, height: 202)
    .modifier(BadgeMaterial(opaque: opaque || contrast == .increased))
    .scaleEffect(entered ? 1 : 0.9)
    .offset(y: entered ? 0 : 24)
    .opacity(entered ? 1 : 0)
    .onChange(of: phase, initial: true) { _, current in
      guard current == .active else { return }
      withAnimation(.spring(duration: 0.4, bounce: 0.2)) { entered = true }
    }
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }
}

private struct BadgeMaterial: ViewModifier {
  let opaque: Bool
  func body(content: Content) -> some View {
    let shape = RoundedRectangle(cornerRadius: 38, style: .continuous)
    if opaque {
      content.background(.background, in: shape)
        .overlay(shape.stroke(.primary.opacity(0.3)))
    } else {
      content.glassEffect(.regular, in: shape)
    }
  }
}

private struct PixelStar: Shape {
  func path(in rect: CGRect) -> Path {
    let unit = rect.width / 5
    var path = Path()
    for (i, width) in [1, 3, 5, 3, 1].enumerated() {
      let span = CGFloat(width) * unit
      path.addRect(
        CGRect(x: (rect.width - span) / 2, y: CGFloat(i) * unit, width: span, height: unit))
    }
    return path
  }
}
