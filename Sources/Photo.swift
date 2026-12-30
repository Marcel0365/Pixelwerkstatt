import Foundation
import ImageIO
import Vision

enum PhotoError: Error {
  case unreadable, missingFace, multipleFaces, analysis
  var message: String {
    switch self {
    case .unreadable: localized("Das Bild lässt sich nicht öffnen. Wähle ein JPEG, PNG oder HEIC.")
    case .missingFace:
      localized("Kein Gesicht erkannt. Versuche ein helles Foto mit Blick zur Kamera.")
    case .multipleFaces:
      localized("Mehrere Gesichter erkannt. Schneide das Bild auf eine Person zu.")
    case .analysis: localized("Die Fotoanalyse ist fehlgeschlagen. Versuche ein anderes Bild.")
    }
  }
}

// This value lives only in the import sheet. Only the resulting sprite design is Codable.
struct PhotoReference: Identifiable, Sendable {
  let id = UUID()
  let crop: CGImage
  let skin, hair, shirt: String
  let haircut: String
  let beard, closeEyes: Bool

  @concurrent static func read(_ url: URL) async throws -> PhotoReference {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    guard url.isFileURL, let source = CGImageSourceCreateWithURL(url as CFURL, nil)
    else { throw PhotoError.unreadable }
    return try analyze(source)
  }

  @concurrent static func read(_ data: Data) async throws -> PhotoReference {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
      throw PhotoError.unreadable
    }
    return try analyze(source)
  }

  private static func analyze(_ source: CGImageSource) throws -> PhotoReference {
    guard
      let image = CGImageSourceCreateThumbnailAtIndex(
        source, 0,
        [
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceCreateThumbnailWithTransform: true,
          kCGImageSourceThumbnailMaxPixelSize: 1440,
        ] as CFDictionary)
    else { throw PhotoError.unreadable }
    try Task.checkCancellation()
    let request = VNDetectFaceLandmarksRequest()
    do {
      try VNImageRequestHandler(cgImage: image).perform([request])
    } catch { throw PhotoError.analysis }
    let faces = request.results ?? []
    if faces.count > 1 { throw PhotoError.multipleFaces }
    guard let face = faces.first, let left = face.landmarks?.leftEye,
      let right = face.landmarks?.rightEye
    else { throw PhotoError.missingFace }
    // Vision uses a bottom-left origin. Average the contour of each eye in image pixels.
    func center(_ region: VNFaceLandmarkRegion2D) throws -> CGPoint {
      let points = region.pointsInImage(imageSize: CGSize(width: image.width, height: image.height))
      guard !points.isEmpty else { throw PhotoError.missingFace }
      let n = CGFloat(points.count)
      return CGPoint(
        x: points.reduce(0) { $0 + $1.x } / n,
        y: CGFloat(image.height) - points.reduce(0) { $0 + $1.y } / n)
    }
    return try sample(
      image, left: center(left), right: center(right),
      width: face.boundingBox.width * CGFloat(image.width))
  }

  static func sample(_ image: CGImage, left: CGPoint, right: CGPoint, width: CGFloat) throws
    -> PhotoReference
  {
    let (a, b) = left.x < right.x ? (left, right) : (right, left)
    let distance = hypot(b.x - a.x, b.y - a.y)
    guard width >= 32, distance >= 8 else { throw PhotoError.missingFace }
    let mid = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    let cropRect = CGRect(
      x: mid.x - width * 0.84, y: mid.y - width * 0.76, width: width * 1.68, height: width * 1.68)
    guard let crop = image.cropping(to: cropRect.integral),
      let context = CGContext(
        data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
        bytesPerRow: image.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
      let bytes = context.data?.assumingMemoryBound(to: UInt8.self)
    else { throw PhotoError.unreadable }
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))

    // Positions relative to the eyes, rotated with the head. Median patches reject highlights.
    let dx = (b.x - a.x) * width / distance
    let dy = (b.y - a.y) * width / distance
    func patch(_ x: CGFloat, _ y: CGFloat) -> RGB? {
      var values = [RGB]()
      for j in -3...3 {
        for i in -3...3 {
          let u = x + CGFloat(i) * 0.014
          let v = y + CGFloat(j) * 0.014
          let col = Int(mid.x + dx * u - dy * v)
          let row = Int(mid.y + dy * u + dx * v)
          guard (0..<image.width).contains(col), (0..<image.height).contains(row) else { continue }
          let k = (row * image.width + col) * 4
          if bytes[k + 3] > 200 {
            values.append(RGB(Int(bytes[k]), Int(bytes[k + 1]), Int(bytes[k + 2])))
          }
        }
      }
      guard values.count >= 12 else { return nil }
      return values.sorted { $0.light < $1.light }[values.count / 2]
    }
    guard
      let skin = [patch(-0.27, 0.17), patch(0.27, 0.17), patch(0, -0.17)]
        .compactMap({ $0 }).max(by: { $0.light < $1.light })
    else { throw PhotoError.missingFace }
    let hair =
      [patch(-0.24, -0.40), patch(0, -0.44), patch(0.24, -0.40)]
      .compactMap({ $0 }).min(by: { $0.light < $1.light }) ?? RGB(72, 48, 44)
    let longHair = [-0.52, 0.52].allSatisfy { x in
      guard let side = patch(x, 0.40) else { return false }
      return side.difference(hair) < 85
    }
    let beard = [-0.18, 0.18].allSatisfy { x in
      guard
        let chin = [patch(x, 0.49), patch(x, 0.56)].compactMap({ $0 }).min(by: {
          $0.light < $1.light
        })
      else { return false }
      return chin.light < skin.light * 0.57 && chin.difference(hair) < 150
    }
    let shirt = patch(0.24, 1.05) ?? patch(-0.24, 0.92) ?? RGB(56, 96, 160)
    return PhotoReference(
      crop: crop, skin: skin.hex, hair: hair.hex, shirt: shirt.hex,
      haircut: hair.difference(skin) < 48 ? "bald" : longHair ? "long" : "short",
      beard: beard, closeEyes: distance / width < 0.42)
  }
}

private struct RGB {
  let r, g, b: Int
  init(_ r: Int, _ g: Int, _ b: Int) {
    self.r = r
    self.g = g
    self.b = b
  }
  var hex: String { String(format: "#%02x%02x%02x", r, g, b) }
  var light: Double { 0.3 * Double(r) + 0.6 * Double(g) + 0.1 * Double(b) }
  func difference(_ color: RGB) -> Int { abs(r - color.r) + abs(g - color.g) + abs(b - color.b) }
}
