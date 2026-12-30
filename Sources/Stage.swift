import SwiftUI

struct Stage: View {
  private static let valley = landscape("valley")
  private static let evening = landscape("evening")
  private static func landscape(_ name: String) -> NSImage {
    guard let file = Bundle.main.url(forResource: name, withExtension: "png"),
      let img = NSImage(contentsOf: file)
    else { return NSImage(size: NSSize(width: 320, height: 192)) }
    return img
  }
  @Bindable var studio: Studio
  @State private var showCompass = false
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.scenePhase) private var phase
  private var introducing: Bool { studio.showingLaunch && !reduceMotion }
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.accessibilityReduceTransparency) var opaque
  var body: some View {
    GeometryReader { proxy in
      let w = proxy.size.width
      let h = proxy.size.height
      let scale = max(2, floor(min(w * 0.47, h * 0.53) / 32))
      let size = scale * 32
      ZStack {
        if studio.editing || studio.scene == .transparent {
          Checks()
        } else {
          Image(nsImage: studio.scene == .evening ? Self.evening : Self.valley).resizable()
            .interpolation(.none).frame(width: w, height: h)
            .accessibilityHidden(true)
          Ellipse().fill(.black.opacity(0.2)).frame(width: size * 0.61, height: size * 0.079)
            .position(x: w / 2, y: h * 0.51 + size * 0.44)
            .opacity(introducing ? 0 : 1)
        }
        if introducing {
          LaunchBadge()
            .position(x: w / 2, y: h * 0.51)
            .zIndex(1)
            .transition(
              .asymmetric(
                insertion: .identity, removal: .opacity.combined(with: .scale(scale: 0.96))))
        } else if studio.editing {
          let length = max(128, floor(min(w - 60, h - 146) / 32) * 32)
          PixelImage(raster: studio.image)
            .frame(width: length, height: length)
            .overlay { GridLines().allowsHitTesting(false) }
            .overlay { Rectangle().stroke(.primary.opacity(0.4)) }
            .contentShape(Rectangle())
            .gesture(
              DragGesture(minimumDistance: 0, coordinateSpace: .local).onChanged { v in
                studio.stroke(
                  Point(
                    x: Int(floor(v.location.x * 32 / length)),
                    y: Int(floor(v.location.y * 32 / length))))
              }.onEnded { _ in studio.finishStroke() }
            )
            .position(x: w / 2, y: h / 2 - 6)
        } else {
          PixelImage(raster: studio.image)
            .frame(width: size, height: size)
            .position(x: w / 2, y: h * 0.51)
        }
        VStack {
          Spacer()
          GlassEffectContainer(spacing: 12) {
            HStack(spacing: 16) {
              if studio.editing {
                HStack(spacing: 5) {
                  Button("Stift", systemImage: "pencil") { studio.erasing = false }.help("Stift")
                    .frame(width: 29, height: 30).foregroundStyle(
                      studio.erasing ? Color.primary : Color.accentColor)
                  Button("Radierer", systemImage: "eraser") { studio.erasing = true }.help(
                    "Radierer"
                  ).frame(width: 29, height: 30).foregroundStyle(
                    studio.erasing ? Color.accentColor : Color.primary)
                  Divider().frame(height: 18)
                  Button("Bild zurücksetzen", systemImage: "arrow.counterclockwise") {
                    studio.reset()
                  }.help("Dieses Bild zurücksetzen").frame(width: 29, height: 30).disabled(
                    studio.figure?.changes[studio.key] == nil)
                }.labelStyle(.iconOnly).font(.title3).buttonStyle(.plain)
                  .padding(.horizontal, 16).frame(height: 46).glassControl(
                    opaque: opaque || contrast == .increased)
                Button("Fertig") { studio.toggleEdit() }.buttonStyle(.glassProminent).controlSize(
                  .large)
              } else {
                HStack(spacing: 3) {
                  Button("Voriges Bild", systemImage: "backward.frame.fill") {
                    studio.step(studio.frame - 1)
                  }.help("Voriges Bild").frame(width: 27, height: 30)
                  Button(
                    studio.playing ? localized("Pause") : localized("Abspielen"),
                    systemImage: studio.playing ? "pause.fill" : "play.fill",
                    action: studio.togglePlayback
                  )
                  .font(.title2).frame(width: 37, height: 38).contentShape(Circle())
                  .help(studio.playing ? localized("Pause") : localized("Abspielen"))
                  Button("Nächstes Bild", systemImage: "forward.frame.fill") {
                    studio.step(studio.frame + 1)
                  }.help("Nächstes Bild").frame(width: 27, height: 30)
                }.labelStyle(.iconOnly).buttonStyle(.plain).font(.body.weight(.medium))
                  .padding(.horizontal, 16).frame(height: 46).glassControl(
                    opaque: opaque || contrast == .increased)
              }
              Button {
                showCompass.toggle()
              } label: {
                HStack(spacing: 7) {
                  Image(systemName: studio.direction.symbol).frame(width: 15)
                  Text(studio.direction.title).fontWeight(.medium)
                  Image(systemName: "chevron.up.chevron.down").font(.caption)
                }.frame(width: 128, height: 46).contentShape(Capsule())
              }
              .buttonStyle(.plain).glassControl(opaque: opaque || contrast == .increased)
              .help("Richtung ändern · WASD oder Pfeiltasten")
              .popover(isPresented: $showCompass, arrowEdge: .top) {
                Compass(studio: studio)
              }
            }
          }
        }.padding(.bottom, 21)
      }
    }
    .task(id: introducing && phase == .active) {
      guard introducing, phase == .active else { return }
      do { try await Task.sleep(for: .seconds(1)) } catch { return }
      withAnimation(.easeOut(duration: 0.2)) { studio.showingLaunch = false }
    }
    .onChange(of: phase) { old, _ in
      if old == .active { studio.showingLaunch = false }
    }
  }
}

extension View {
  @ViewBuilder func glassControl(opaque: Bool) -> some View {
    if opaque {
      self.background(.background, in: .capsule)
    } else {
      self.glassEffect(.regular, in: .capsule)
    }
  }
}

struct Compass: View {
  @Bindable var studio: Studio
  var body: some View {
    VStack(spacing: 10) {
      Text("Blickrichtung").font(.headline)
      Grid(horizontalSpacing: 4, verticalSpacing: 4) {
        ForEach(0..<3, id: \.self) { j in
          GridRow {
            ForEach(0..<3, id: \.self) { i in
              let k = [3, 4, 5, 2, -1, 6, 1, 0, 7][j * 3 + i]
              if let direction = Direction(rawValue: k), studio.compass.indices.contains(k) {
                Button {
                  studio.turn(direction)
                } label: {
                  VStack(spacing: 1) {
                    PixelImage(raster: studio.compass[k]).frame(width: 50, height: 50)
                    Text(direction.short).font(.caption)
                  }.frame(width: 66, height: 70).contentShape(Rectangle())
                    .background(
                      studio.direction == direction
                        ? Color.accentColor.opacity(0.21) : Color.primary.opacity(0.04),
                      in: .rect(cornerRadius: 12))
                }.buttonStyle(.plain).accessibilityLabel(direction.title)
                  .accessibilityAddTraits(studio.direction == direction ? .isSelected : [])
              } else {
                Button(
                  "Bewegung wechseln", systemImage: studio.mode == 0 ? "figure.run" : "figure.stand"
                ) {
                  studio.changeMode(1 - studio.mode)
                }.labelStyle(.iconOnly).font(.title).buttonStyle(.plain)
              }
            }
          }
        }
      }
      Text("WASD oder Pfeiltasten").font(.caption).foregroundStyle(.secondary)
    }.padding(16)
  }
}
struct Checks: View {
  var body: some View {
    Canvas { ctx, size in
      for y in 0...Int(size.height / 13) {
        for x in stride(from: y % 2, through: Int(size.width / 13), by: 2) {
          ctx.fill(
            Path(CGRect(x: x * 13, y: y * 13, width: 13, height: 13)),
            with: .color(.primary.opacity(0.055)))
        }
      }
    }.background(.background)
  }
}
struct GridLines: View {
  var body: some View {
    Canvas { ctx, size in
      var path = Path()
      for i in 1..<32 {
        let p = CGFloat(i) * size.width / 32
        path.move(to: CGPoint(x: p, y: 0))
        path.addLine(to: CGPoint(x: p, y: size.height))
        path.move(to: CGPoint(x: 0, y: p))
        path.addLine(to: CGPoint(x: size.width, y: p))
      }
      ctx.stroke(path, with: .color(.gray.opacity(0.42)), lineWidth: 0.5)
    }
  }
}
struct Timeline: View {
  @Bindable var studio: Studio
  var body: some View {
    VStack(spacing: 13) {
      HStack(spacing: 10) {
        Text("Einzelbilder").font(.headline)
        Text(String(studio.frame + 1) + " " + localized("von") + " 8").monospacedDigit()
          .foregroundStyle(.secondary)
        Spacer()
        Image(systemName: "speedometer").foregroundStyle(.secondary)
        Slider(
          value: Binding(get: { Double(studio.fps) }, set: { studio.changeSpeed(Int($0)) }),
          in: 1...20, step: 1
        ).frame(width: 124).accessibilityLabel("Bilder pro Sekunde")
        Text("\(studio.fps) FPS").monospacedDigit().frame(width: 49, alignment: .trailing)
      }
      HStack(spacing: 9) {
        ForEach(studio.strip.indices, id: \.self) { i in
          Button {
            studio.step(i)
          } label: {
            PixelImage(raster: studio.strip[i]).padding(6).frame(maxWidth: .infinity, maxHeight: 90)
              .background(
                studio.frame == i ? Color.accentColor.opacity(0.11) : Color.primary.opacity(0.043),
                in: .rect(cornerRadius: 12)
              )
              .overlay {
                if studio.frame == i {
                  RoundedRectangle(cornerRadius: 12).strokeBorder(Color.accentColor, lineWidth: 2.5)
                }
              }
              .contentShape(Rectangle())
          }.buttonStyle(.plain).accessibilityLabel(localized("Bild") + " " + String(i + 1))
            .accessibilityAddTraits(
              studio.frame == i ? .isSelected : [])
        }
      }.frame(height: 86)
    }.padding(.horizontal, 24).padding(.vertical, 18).background(.background)
  }
}
