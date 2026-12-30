import Foundation
import ImageIO

// Run in a temporary bundle so CI exercises the resources shipped with the app.
@main struct Smoke {
  @MainActor static func main() throws {
    let language = CommandLine.arguments.last
    let english = language == "en"
    precondition(language == "de" || english)
    precondition(localized("Generieren") == (english ? "Generate" : "Generieren"))
    precondition(Direction.southeast.title == (english ? "Southeast" : "Südosten"))
    precondition(Direction.northeast.short == (english ? "NE" : "NO"))
    precondition(Studio.sample.hasPrefix(english ? "An orange fox" : "Ein oranger Fuchs"))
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
    print("OK · \(english ? "English" : "Deutsch") · 128 frames · PNG · History · Undo")
  }
}
