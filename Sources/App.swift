import SwiftUI

@main struct Pixelwerkstatt: App {
  @State private var studio = Studio()
  var body: some Scene {
    Window("Pixelwerkstatt", id: "werkstatt") {
      Workbench(studio: studio)
        .frame(minWidth: 900, minHeight: 620)
    }
    .defaultSize(width: 1160, height: 775)
    .windowResizability(.contentMinSize)
    .commands {
      SidebarCommands()
      CommandMenu("Animation") {
        Button(studio.playing ? localized("Pause") : localized("Abspielen")) {
          studio.togglePlayback()
        }
        .keyboardShortcut("p", modifiers: [.command])
        Button("Voriges Bild") { studio.step(studio.frame - 1) }.keyboardShortcut("[")
        Button("Nächstes Bild") { studio.step(studio.frame + 1) }.keyboardShortcut("]")
        Divider()
        Button("Pixeländerung rückgängig") { studio.undo() }.disabled(!studio.canUndo)
      }
    }
  }
}

struct Workbench: View {
  @Bindable var studio: Studio
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.scenePhase) private var phase
  @State private var visibility = NavigationSplitViewVisibility.all
  @State private var keys = Set<String>()
  @FocusState private var focus: Focus?
  enum Focus { case prompt, stage }
  var body: some View {
    NavigationSplitView(columnVisibility: $visibility) {
      Library(studio: studio, focus: $focus)
        .navigationSplitViewColumnWidth(min: 255, ideal: 286, max: 365)
    } detail: {
      VStack(spacing: 0) {
        Stage(studio: studio)
          .contentShape(Rectangle())
          .simultaneousGesture(
            TapGesture().onEnded {
              studio.showingLaunch = false
              focus = .stage
            }
          )
          .backgroundExtensionEffect()
          .ignoresSafeArea(edges: .top)
        Timeline(studio: studio)
      }
      .focusable().focusEffectDisabled().focused($focus, equals: .stage)
      .onKeyPress(phases: [.down, .up]) { key in
        guard !key.modifiers.contains(.command), !key.modifiers.contains(.option) else {
          return .ignored
        }
        let bindings: [KeyEquivalent: String] = [
          .upArrow: "w", .downArrow: "s", .leftArrow: "a", .rightArrow: "d", "a": "a", "w": "w",
          "s": "s", "d": "d",
        ]
        if key.key == .space {
          if key.phase == .down { studio.togglePlayback() }
          return .handled
        }
        guard let token = bindings[key.key] else { return .ignored }
        if key.phase == .up {
          keys.remove(token)
          return .handled
        }
        keys.insert(token)
        let x = (keys.contains("d") ? 1 : 0) - (keys.contains("a") ? 1 : 0)
        let y = (keys.contains("s") ? 1 : 0) - (keys.contains("w") ? 1 : 0)
        let grid: [Direction?] = [
          .northwest, .north, .northeast, .west, nil, .east, .southwest, .south, .southeast,
        ]
        if let d = grid[(y + 1) * 3 + x + 1] { studio.turn(d) }
        return .handled
      }
      .navigationTitle(studio.figure?.d.name ?? "Pixelwerkstatt")
      .navigationSubtitle("32 × 32 Pixel")
      .toolbarBackground(.hidden, for: .windowToolbar)
      .toolbar {
        ToolbarItem(placement: .principal) {
          Picker("Animation", selection: Binding(get: { studio.mode }, set: studio.changeMode)) {
            Text("Laufen").tag(0)
            Text("Stehen").tag(1)
          }.pickerStyle(.segmented).labelsHidden().frame(width: 166)
        }
        ToolbarItemGroup(placement: .primaryAction) {
          Button("Rückgängig", systemImage: "arrow.uturn.backward", action: studio.undo)
            .disabled(!studio.canUndo).help("Letzte Pixel- oder Farbänderung rückgängig machen")
          Button(
            studio.editing ? localized("Fertig") : localized("Zeichnen"),
            systemImage: studio.editing ? "checkmark" : "pencil.tip"
          ) {
            studio.toggleEdit()
            if studio.editing { visibility = .all }
            focus = .stage
          }.help(studio.editing ? localized("Zeichnen beenden") : localized("Einzelbild zeichnen"))
          Menu("Hintergrund", systemImage: "photo.on.rectangle") {
            Picker("Hintergrund", selection: $studio.scene) {
              ForEach(Scenery.allCases, id: \.self) { item in
                Text(localized(item.rawValue)).tag(item)
              }
            }
          }.disabled(studio.editing).help("Hintergrund der Vorschau")
        }
        ToolbarSpacer(.fixed, placement: .primaryAction)
        ToolbarItem(placement: .primaryAction) {
          Menu {
            Section("PNG exportieren") {
              ForEach(Export.allCases, id: \.self) { kind in
                Button(localized(kind.rawValue) + " · " + kind.size) { studio.save(kind) }
              }
            }
          } label: {
            Label("Exportieren", systemImage: "square.and.arrow.up")
          }
          .help("Als transparente PNG-Datei exportieren")
        }
      }
    }
    .onChange(of: focus) { keys = [] }
    .onChange(of: phase) { keys = [] }
    .onChange(of: reduceMotion, initial: true) { _, reduced in
      studio.reduceMotion = reduced
      if reduced {
        studio.playing = false
        studio.showingLaunch = false
      }
    }
    .onAppear {
      studio.playing = !reduceMotion
      focus = .stage
    }
    .task(id: ClockState(running: studio.playing && phase == .active, speed: studio.fps)) {
      guard studio.playing, phase == .active else { return }
      while !Task.isCancelled {
        do { try await Task.sleep(for: .seconds(1.0 / Double(studio.fps))) } catch { return }
        if studio.playing { studio.frame = (studio.frame + 1) % 8 }
      }
    }
    .alert(
      "Pixelwerkstatt",
      isPresented: Binding(get: { studio.message != nil }, set: { if !$0 { studio.message = nil } })
    ) {
      Button("OK") {}
    } message: {
      Text(studio.message ?? "")
    }
  }
  private struct ClockState: Equatable {
    let running: Bool
    let speed: Int
  }
}

struct PixelImage: View {
  let raster: CGImage?
  var body: some View {
    if let raster {
      Image(decorative: raster, scale: 1).resizable().interpolation(.none).aspectRatio(
        1, contentMode: .fit)
    }
  }
}
