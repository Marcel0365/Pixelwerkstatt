import Foundation
import ImageIO

// Run in a temporary bundle so CI exercises the resources shipped with the app.
@main struct Smoke {
  @MainActor static func main() async throws {
    let language = CommandLine.arguments.last
    let english = language == "en"
    precondition(language == "de" || english)
    precondition(localized("Generieren") == (english ? "Generate" : "Generieren"))
    precondition(Direction.southeast.title == (english ? "Southeast" : "Südosten"))
    precondition(Direction.northeast.short == (english ? "NE" : "NO"))
    precondition(Studio.sample.hasPrefix(english ? "An orange fox" : "Ein oranger Fuchs"))
    // Synthetic patches exercise top-left image coordinates without committing a real portrait.
    var samples = Array(repeating: String(repeating: "s", count: 32), count: 32)
    for y in 0..<6 { samples[y] = String(repeating: "h", count: 32) }
    for y in 24..<32 { samples[y] = String(repeating: "c", count: 32) }
    let image = Renderer.image(
      [[samples], [Array(repeating: String(repeating: "c", count: 32), count: 32)]],
      palette: ["s": "#dfb987", "h": "#362519", "c": "#3576ce"])!
    let photo = try PhotoReference.sample(
      image, left: CGPoint(x: 9, y: 13), right: CGPoint(x: 23, y: 13), width: 32)
    precondition(photo.skin == "#dfb987" && photo.hair == "#362519" && photo.shirt == "#3576ce")
    let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let history = root.appending(path: "figuren.json")
    let studio = Studio(history: history)
    precondition(studio.message == nil && studio.gallery.count == 1)
    for mode in 0...1 {
      studio.changeMode(mode)
      for direction in Direction.allCases {
        studio.turn(direction)
        precondition(studio.strip.count == 8 && studio.strip.allSatisfy { $0 != nil })
      }
    }
    for kind in Export.allCases {
      let data = try studio.png(kind)
      guard let source = CGImageSourceCreateWithData(data as CFData, nil),
        let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
      else { throw StudioError.export }
      precondition("\(image.width) × \(image.height)" == kind.size)
    }
    studio.toggleEdit()
    studio.stroke(Point(x: 1, y: 1))
    studio.finishStroke()
    let restored = Studio(history: history)
    precondition(restored.figure?.changes.count == 1)
    studio.undo()
    precondition(studio.figure?.changes.isEmpty == true)
    let draft = try await studio.photoDraft(photo)
    precondition(draft.d.name == (english ? "My Avatar" : "Mein Avatar"))
    precondition(draft.d.species == "human" && draft.pal["C"] == photo.shirt)
    precondition(draft.pal["H"] == photo.hair && draft.pal["S"] == photo.skin)
    precondition(studio.gallery.count == 1 && studio.preview(draft) != nil)
    try studio.add(draft)
    let reloaded = Studio(history: history)
    precondition(reloaded.gallery.count == 2 && reloaded.figure?.d.portrait != nil)
    precondition(reloaded.gallery[1].d.portrait == nil)
    let png = try reloaded.png(.both)
    let original = try studio.png(.both)
    precondition(png == original)
    let historyBytes = try Data(contentsOf: history)
    precondition(!String(decoding: historyBytes, as: UTF8.self).contains(photo.id.uuidString))
    let renderer = try Renderer()
    let armor = try renderer.figure(prompt: "Blue armor", spec: "{}", seed: 12)
    let styled = try renderer.photoFigure(photo, outfit: armor)
    precondition(styled.d.outfit == "armor" && styled.d.clothing == "blue")
    precondition(styled.pal["S"] == photo.skin && styled.pal["H"] == photo.hair)
    print("OK · Photo preview · Outfit · Saved sprite")
    print("OK · \(english ? "English" : "Deutsch") · 128 frames · PNG · History · Undo")
  }
}
