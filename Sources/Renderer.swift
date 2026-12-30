import CoreGraphics
import Foundation
import ImageIO
import JavaScriptCore
import UniformTypeIdentifiers

// Keep the on-disk keys of the original web editor. Each edit overrides a single pose.
struct Figure: Codable {
  struct Portrait: Codable {
    var beard, glasses, closeEyes: Bool
  }
  struct Specification: Codable {
    var name, species, skin, outfit, clothing, accessory, accent: String
    var hat, gear, hair, hairColor: String
    var seed: Int
    var hatColor, gearColor: String?
    var portrait: Portrait?
  }
  var d: Specification
  var prompt: String
  var pal: [String: String]
  var changes: [String: [String]] = [:]
  var speed = [10, 5]

  var valid: Bool {
    speed.count == 2 && speed.allSatisfy { (1...20).contains($0) }
      && !pal.isEmpty && pal.count <= 64
      && pal.allSatisfy {
        $0.key.utf8.count == 1 && $0.value.count == 7 && $0.value.hasPrefix("#")
          && UInt32($0.value.dropFirst(), radix: 16) != nil
      }
      && changes.values.allSatisfy {
        $0.count == 32 && $0.allSatisfy { $0.utf8.count == 32 && $0.count == 32 }
      }
  }
}

enum Export: String, CaseIterable {
  case walk = "Laufen"
  case idle = "Stehen"
  case both = "Laufen und Stehen"
  case direction = "Aktuelle Richtung"
  case single = "Einzelbild"
  var size: String {
    switch self {
    case .walk, .idle: "256 × 256"
    case .both: "256 × 512"
    case .direction: "256 × 32"
    case .single: "32 × 32"
    }
  }
}

enum StudioError: Error { case engine, history, export }
typealias Poses = [[[[String]]]]
@MainActor
final class Renderer {
  private let js: JSContext

  init() throws {
    guard let context = JSContext(),
      let url = Bundle.main.url(forResource: "pixels", withExtension: "js")
    else { throw StudioError.engine }
    js = context
    let source = try String(contentsOf: url, encoding: .utf8)
    js.evaluateScript(
      source + """

          function makeFigure(prompt, spec, seed) {
            const d = spec ? parse(prompt, JSON.parse(spec), seed) : fox;
            return JSON.stringify({d, prompt, pal:palette(d), changes:{}, speed:[10,5]});
          }
          function photoPalette(spec) {return JSON.stringify(palette(JSON.parse(spec)))}
          function allFrames(spec) {return JSON.stringify(build(JSON.parse(spec)))}
          function portrait(spec) {return JSON.stringify(pose(JSON.parse(spec),0,0,true))}
        """)
    guard js.exception == nil else { throw StudioError.engine }
  }

  private func read<T: Decodable>(_ name: String, _ arguments: [Any]) throws -> T {
    guard let result = js.objectForKeyedSubscript(name)?.call(withArguments: arguments)?.toString(),
      js.exception == nil
    else { throw StudioError.engine }
    return try JSONDecoder().decode(T.self, from: Data(result.utf8))
  }

  func figure(prompt: String, spec: String = "", seed: Int = 12) throws -> Figure {
    try read("makeFigure", [prompt, spec, seed])
  }

  func photoFigure(_ photo: PhotoReference, outfit: Figure? = nil) throws -> Figure {
    var d =
      outfit?.d
      ?? Figure.Specification(
        name: localized("Mein Avatar"), species: "human", skin: photo.skin, outfit: "jacket",
        clothing: photo.shirt, accessory: "none", accent: "teal", hat: "none", gear: "none",
        hair: photo.haircut, hairColor: photo.hair, seed: 12)
    d.species = "human"
    d.skin = photo.skin
    d.hairColor = photo.hair
    d.hair = photo.haircut
    d.portrait = Figure.Portrait(
      beard: photo.beard, glasses: d.hat == "goggles", closeEyes: photo.closeEyes)
    if d.hat == "goggles" { d.hat = "none" }
    let json = String(decoding: try JSONEncoder().encode(d), as: UTF8.self)
    return Figure(
      d: d, prompt: outfit?.prompt ?? localized("Figur aus Foto"),
      pal: try read("photoPalette", [json]))
  }

  func poses(_ figure: Figure) throws -> Poses {
    try read("allFrames", [String(decoding: try JSONEncoder().encode(figure.d), as: UTF8.self)])
  }

  func portrait(_ figure: Figure) throws -> CGImage? {
    let rows: [String]
    if let changed = figure.changes["1-0-0"] {
      rows = changed
    } else {
      rows = try read(
        "portrait", [String(decoding: try JSONEncoder().encode(figure.d), as: UTF8.self)])
    }
    return Self.image([[rows]], palette: figure.pal)
  }

  // Rasterize directly at 1:1. The preview's scenery, shadow and controls never enter the PNG.
  static func image(_ cells: [[[String]]], palette: [String: String]) -> CGImage? {
    let width = (cells.first?.count ?? 0) * 32
    let height = cells.count * 32
    guard width > 0 && height > 0 else { return nil }
    var lut = [UInt32](repeating: 0, count: 256)
    for (key, value) in palette {
      if let b = key.utf8.first, let rgb = UInt32(value.dropFirst(), radix: 16) {
        lut[Int(b)] = ((rgb << 8) | 0xff).bigEndian
      }
    }
    var pixels = [UInt32](repeating: 0, count: width * height)
    for (y, row) in cells.enumerated() {
      for (x, grid) in row.enumerated() {
        for (j, line) in grid.enumerated() {
          let start = (y * 32 + j) * width + x * 32
          for (i, b) in line.utf8.enumerated() { pixels[start + i] = lut[Int(b)] }
        }
      }
    }
    let bytes = pixels.withUnsafeBytes { Data($0) }
    guard let provider = CGDataProvider(data: bytes as CFData) else { return nil }
    return CGImage(
      width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
      space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
      provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
  }
  static func png(_ image: CGImage) throws -> Data {
    let data = NSMutableData()
    guard
      let dest = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)
    else { throw StudioError.export }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { throw StudioError.export }
    return data as Data
  }
}
