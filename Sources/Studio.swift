import AppKit
import FoundationModels
import SwiftUI

// Literal SwiftUI labels use the same .strings tables automatically.
func localized(_ key: String) -> String {
  Bundle.main.localizedString(forKey: key, value: key, table: nil)
}

enum Direction: Int, CaseIterable {
  case south, southwest, west, northwest, north, northeast, east, southeast
  var title: String {
    localized(
      ["Süden", "Südwesten", "Westen", "Nordwesten", "Norden", "Nordosten", "Osten", "Südosten"][
        rawValue])
  }
  var short: String { localized(["S", "SW", "W", "NW", "N", "NO", "O", "SO"][rawValue]) }
  var symbol: String {
    "arrow."
      + ["down", "down.left", "left", "up.left", "up", "up.right", "right", "down.right"][rawValue]
  }
}
enum Scenery: String, CaseIterable {
  case valley = "Bergsee"
  case evening = "Abendrot"
  case transparent = "Transparenz"
}
struct Point: Equatable { var x, y: Int }

@MainActor @Observable final class Studio {
  static let sample = localized("Ein oranger Fuchs mit türkisfarbenem Schal und dunkelblauer Jacke")
  var prompt = Studio.sample
  var message: String?
  var busy = false
  var importingPhoto = false
  var mode = 0
  var direction = Direction.southeast
  var frame = 0
  var playing = false
  var editing = false
  var erasing = false
  var ink = "A"
  var scene = Scenery.valley
  var reduceMotion = false
  var showingLaunch = false
  var available: Bool { SystemLanguageModel.default.availability == .available }
  private(set) var gallery: [Figure] = []
  private(set) var portraits: [CGImage?] = []
  private(set) var selection = 0
  private(set) var strip: [CGImage?] = []
  private(set) var compass: [CGImage?] = []
  private var poses: Poses = []
  private var engine: Renderer?
  private let history: URL
  private var historySafe = true
  private var previous: Point?
  private struct Edit {
    var figure: Figure
    var mode, frame: Int
    var dir: Direction
  }
  private var undoSteps: [Edit] = []
  var canUndo: Bool { !undoSteps.isEmpty }
  var figure: Figure? { gallery.indices.contains(selection) ? gallery[selection] : nil }
  var fps: Int { figure?.speed[mode] ?? 10 }
  var key: String { "\(mode)-\(direction.rawValue)-\(frame)" }
  var image: CGImage? { strip.indices.contains(frame) ? strip[frame] : nil }

  init(
    history: URL = URL.applicationSupportDirectory.appending(path: "Pixelwerkstatt/figuren.json")
  ) {
    self.history = history
    do {
      let renderer = try Renderer()
      engine = renderer
      if FileManager.default.fileExists(atPath: history.path) {
        do {
          let saved = try JSONDecoder().decode([Figure].self, from: Data(contentsOf: history))
          guard saved.allSatisfy(\.valid) else { throw StudioError.history }
          gallery = Array(saved.prefix(12))
        } catch {
          historySafe = false
          message =
            localized(
              "Der Verlauf konnte nicht gelesen werden. Bestehende Daten bleiben erhalten. Neue Entwürfe bleiben nur bis zum Schließen verfügbar."
            )
        }
      }
      if gallery.isEmpty { gallery = [try renderer.figure(prompt: Self.sample)] }
      portraits = try gallery.map { try renderer.portrait($0) }
      select(0)
      showingLaunch = message == nil
    } catch { message = localized("Die Zeichenfunktionen konnten nicht geladen werden.") }
  }
  private func persist() {
    guard historySafe else { return }
    do {
      try FileManager.default.createDirectory(
        at: history.deletingLastPathComponent(), withIntermediateDirectories: true)
      try JSONEncoder().encode(gallery).write(to: history, options: .atomic)
    } catch { message = localized("Der Verlauf konnte nicht gespeichert werden.") }
  }
  func select(_ i: Int) {
    showingLaunch = false
    guard gallery.indices.contains(i), let engine else { return }
    do {
      poses = try engine.poses(gallery[i])
      selection = i
      prompt = gallery[i].prompt
      ink = "A"
      frame = 0
      editing = false
      erasing = false
      previous = nil
      undoSteps = []
      refresh()
    } catch { message = localized("Die Figur konnte nicht geladen werden.") }
  }

  func generate() async {
    showingLaunch = false
    let text = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
    guard let engine, !busy, !importingPhoto, !text.isEmpty, text.count <= 500 else { return }
    busy = true
    defer { busy = false }
    do {
      let spec = try await design(text)
      let seed = Int.random(in: 0...Int(UInt32.max))
      var a = try engine.figure(prompt: text, spec: spec, seed: seed)
      for i in 1...16
      where gallery.contains(where: { $0.prompt == text && $0.pal["C"] == a.pal["C"] }) {
        a = try engine.figure(prompt: text, spec: spec, seed: (seed + i * 16) & 0xffff_ffff)
      }
      try add(a)
    } catch {
      message =
        localized(
          "Die lokale KI konnte die Figur nicht erstellen. Prüfe Apple Intelligence oder versuche eine kürzere Beschreibung."
        )
    }
  }
  func photoDraft(_ photo: PhotoReference, outfit: String = "") async throws -> Figure {
    guard let engine else { throw StudioError.engine }
    if outfit.isEmpty { return try engine.photoFigure(photo) }
    let spec = try await design(
      localized("Mensch mit folgender Kleidung und Ausrüstung. ") + outfit)
    try Task.checkCancellation()
    let clothes = try engine.figure(
      prompt: outfit, spec: spec, seed: Int.random(in: 0...Int(UInt32.max)))
    return try engine.photoFigure(photo, outfit: clothes)
  }

  func preview(_ draft: Figure) -> CGImage? { try? engine?.portrait(draft) }

  func add(_ a: Figure) throws {
    guard let engine else { throw StudioError.engine }
    let portrait = try engine.portrait(a)
    gallery = Array(([a] + gallery).prefix(12))
    portraits = Array(([portrait] + portraits).prefix(12))
    mode = 0
    direction = .southeast
    playing = !reduceMotion
    select(0)
    persist()
  }

  private func rows(_ m: Int, _ d: Int, _ i: Int) -> [String] {
    gallery[selection].changes["\(m)-\(d)-\(i)"] ?? poses[m][d][i]
  }
  private func refresh() {
    guard let figure, !poses.isEmpty else { return }
    strip = (0..<8).map {
      Renderer.image([[rows(mode, direction.rawValue, $0)]], palette: figure.pal)
    }
    compass = (0..<8).map { Renderer.image([[rows(mode, $0, 0)]], palette: figure.pal) }
    portraits[selection] = Renderer.image([[rows(1, 0, 0)]], palette: figure.pal)
  }
  func turn(_ d: Direction) {
    showingLaunch = false
    if previous == nil {
      direction = d
      refresh()
    }
  }
  func changeMode(_ m: Int) {
    showingLaunch = false
    if previous == nil {
      mode = m
      frame = 0
      refresh()
    }
  }
  func changeSpeed(_ n: Int) {
    guard figure != nil else { return }
    gallery[selection].speed[mode] = n
    persist()
  }
  func step(_ i: Int) {
    showingLaunch = false
    if previous == nil {
      playing = false
      frame = (i + 8) % 8
    }
  }
  func togglePlayback() {
    showingLaunch = false
    guard previous == nil else { return }
    editing = false
    playing.toggle()
  }
  func toggleEdit() {
    showingLaunch = false
    guard previous == nil else { return }
    playing = false
    editing.toggle()
  }
  private func remember() {
    guard let figure else { return }
    undoSteps.append(Edit(figure: figure, mode: mode, frame: frame, dir: direction))
    if undoSteps.count > 45 { undoSteps.removeFirst() }
  }
  func undo() {
    guard let edit = undoSteps.popLast() else { return }
    playing = false
    previous = nil
    gallery[selection] = edit.figure
    mode = edit.mode
    frame = edit.frame
    direction = edit.dir
    refresh()
    persist()
  }
  func reset() {
    guard figure?.changes[key] != nil else { return }
    remember()
    gallery[selection].changes[key] = nil
    refresh()
    persist()
  }
  func recolor(_ hex: String) {
    showingLaunch = false
    guard hex != figure?.pal[ink], figure != nil else { return }
    remember()
    gallery[selection].pal[ink] = hex
    refresh()
    persist()
  }
  func stroke(_ p: Point) {
    guard editing, let figure, previous != p, (0..<32).contains(p.x), (0..<32).contains(p.y) else {
      return
    }
    if previous == nil { remember() }
    let start = previous ?? p
    let steps = max(1, abs(p.x - start.x), abs(p.y - start.y))
    var grid = rows(mode, direction.rawValue, frame)
    for i in 1...steps {
      let x = start.x + Int((Double((p.x - start.x) * i) / Double(steps)).rounded())
      let y = start.y + Int((Double((p.y - start.y) * i) / Double(steps)).rounded())
      var line = Array(grid[y])
      line[x] = erasing ? "." : Character(ink)
      grid[y] = String(line)
    }
    previous = p
    gallery[selection].changes[key] = grid
    strip[frame] = Renderer.image([[grid]], palette: figure.pal)
  }
  func finishStroke() {
    previous = nil
    refresh()
    persist()
  }
  func png(_ format: Export) throws -> Data {
    guard let figure else { throw StudioError.export }
    func sequence(_ m: Int, _ d: Int) -> [[String]] { (0..<8).map { rows(m, d, $0) } }
    func all(_ m: Int) -> [[[String]]] { (0..<8).map { sequence(m, $0) } }
    let cells =
      switch format {
      case .walk: all(0)
      case .idle: all(1)
      case .both: all(0) + all(1)
      case .direction: [sequence(mode, direction.rawValue)]
      case .single: [[rows(mode, direction.rawValue, frame)]]
      }
    guard let raster = Renderer.image(cells, palette: figure.pal) else { throw StudioError.export }
    return try Renderer.png(raster)
  }
  func save(_ format: Export) {
    do {
      let data = try png(format)
      let panel = NSSavePanel()
      panel.allowedContentTypes = [.png]
      panel.canCreateDirectories = true
      let suffix =
        switch format {
        case .walk: localized("Laufen") + "-\(figure?.speed[0] ?? 10)fps"
        case .idle: localized("Stehen") + "-\(figure?.speed[1] ?? 5)fps"
        case .both: localized("Komplett")
        case .direction: "\(direction.short)-\(fps)fps"
        case .single: "\(direction.short)-\(frame+1)"
        }
      panel.nameFieldStringValue = (figure?.d.name ?? "Pixel") + "-" + suffix + ".png"
      if panel.runModal() == .OK, let url = panel.url { try data.write(to: url, options: .atomic) }
    } catch { message = localized("PNG konnte nicht gespeichert werden.") }
  }
}
