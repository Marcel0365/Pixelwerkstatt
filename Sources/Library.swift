import AppKit
import SwiftUI

struct Library: View {
  @Bindable var studio: Studio
  var focus: FocusState<Workbench.Focus?>.Binding
  let examples = [
    (
      localized("Katzenhexe"),
      localized(
        "Eine Katzenhexe mit schwarzem Fell, lila Robe, blauem Umhang und goldenem Zauberstab")
    ),
    (localized("Roboter"), localized("Ein silberner Roboter mit rotem Schal und Schwert")),
    (
      localized("Waldelfe"),
      localized("Eine Waldelfe mit langen roten Haaren, grüner Tunika, gelbem Rucksack und Bogen")
    ),
  ]
  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      VStack(alignment: .leading, spacing: 12) {
        HStack {
          Text("Figur erstellen").font(.title2.bold())
          Spacer()
          Menu {
            ForEach(examples, id: \.0) { label, prompt in
              Button(label) {
                studio.prompt = prompt
                focus.wrappedValue = .prompt
              }
            }
          } label: {
            Image(systemName: "dice")
          }.menuStyle(.borderlessButton).fixedSize()
            .help("Beispiel auswählen").accessibilityLabel("Beispiel auswählen")
        }
        TextField("Deine Figur beschreiben …", text: $studio.prompt, axis: .vertical)
          .focused(focus, equals: .prompt).lineLimit(3...4).textFieldStyle(.plain)
          .padding(12).background(.background.opacity(0.62), in: .rect(cornerRadius: 14))
          .overlay {
            RoundedRectangle(cornerRadius: 14).stroke(
              focus.wrappedValue == .prompt ? Color.accentColor : Color.primary.opacity(0.12),
              lineWidth: focus.wrappedValue == .prompt ? 2 : 1)
          }
          .onChange(of: studio.prompt) {
            if studio.prompt.count > 500 { studio.prompt = String(studio.prompt.prefix(500)) }
          }
        Button {
          focus.wrappedValue = .stage
          Task { await studio.generate() }
        } label: {
          HStack {
            if studio.busy {
              ProgressView().controlSize(.small)
            } else {
              Image(systemName: "sparkles")
            }
            Text(studio.busy ? localized("Erstelle Figur …") : localized("Generieren")).fontWeight(
              .semibold)
          }.frame(maxWidth: .infinity)
        }
        .keyboardShortcut(.return, modifiers: .command)
        .buttonStyle(.borderedProminent).controlSize(.large)
        .disabled(
          !studio.available || studio.busy || studio.importingPhoto
            || studio.prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        PhotoImport(studio: studio)
        if !studio.available {
          Text(
            "Aktiviere Apple Intelligence für Textbeschreibungen. Fotos funktionieren auch ohne."
          )
          .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
      }.padding(.horizontal, 18).padding(.vertical, 16)
      Divider().padding(.horizontal, 18)
      HStack {
        Text("Meine Figuren").font(.headline)
        Spacer()
        Text("\(studio.gallery.count) / 12").font(.caption.monospacedDigit()).foregroundStyle(
          .secondary)
      }.padding(.horizontal, 18).padding(.top, 16).padding(.bottom, 6)
      ScrollView {
        LazyVStack(spacing: 3) {
          ForEach(studio.gallery.indices, id: \.self) { i in
            let item = studio.gallery[i]
            Button {
              studio.select(i)
              focus.wrappedValue = .stage
            } label: {
              HStack(spacing: 10) {
                PixelImage(raster: studio.portraits[i]).frame(width: 42, height: 42)
                VStack(alignment: .leading, spacing: 2) {
                  Text(item.d.name).font(.body.weight(.medium)).lineLimit(1)
                  Text(item.prompt).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
              }.padding(.horizontal, 8).padding(.vertical, 5).contentShape(Rectangle())
                .background(
                  studio.selection == i ? Color.primary.opacity(0.105) : .clear,
                  in: .rect(cornerRadius: 12))
            }.buttonStyle(.plain).help(item.prompt)
              .accessibilityAddTraits(studio.selection == i ? .isSelected : [])
          }
        }.padding(.horizontal, 10)
      }.frame(minHeight: 60)
      Divider().padding(.horizontal, 18)
      Palette(studio: studio).padding(.horizontal, 18).padding(.vertical, 16)
    }
  }
}

extension Color {
  init(pixel hex: String) {
    let rgb = Int(hex.dropFirst(), radix: 16) ?? 0
    self.init(
      .sRGB, red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255,
      blue: Double(rgb & 255) / 255)
  }
  var pixelHex: String? {
    guard let c = NSColor(self).usingColorSpace(.sRGB) else { return nil }
    return String(
      format: "#%02X%02X%02X",
      arguments: [c.redComponent, c.greenComponent, c.blueComponent].map {
        Int(($0 * 255).rounded())
      })
  }
}
struct Palette: View {
  @Bindable var studio: Studio
  private let order = Array("KBLGWIZsS1cC2aA3hH4tT5eE6").map(String.init)
  var body: some View {
    let palette = studio.figure?.pal ?? [:]
    let hex = palette[studio.ink] ?? "#000000"
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text("Farbpalette").font(.headline)
        Spacer()
        Text(hex.uppercased()).font(.caption.monospaced()).foregroundStyle(.secondary)
        ColorPicker(
          "Farbe ändern",
          selection: Binding(
            get: { Color(pixel: hex) },
            set: { if let value = $0.pixelHex { studio.recolor(value) } }), supportsOpacity: false
        )
        .labelsHidden().help("Farbe in allen Bildern ändern")
      }
      LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 9), spacing: 6)
      {
        ForEach(order, id: \.self) { k in
          if let v = palette[k] {
            Button {
              studio.ink = k
              studio.erasing = false
            } label: {
              Circle().fill(Color(pixel: v)).aspectRatio(1, contentMode: .fit)
                .overlay { Circle().stroke(.primary.opacity(0.15), lineWidth: 0.6) }
                .overlay {
                  if studio.ink == k {
                    Circle().strokeBorder(.white, lineWidth: 2).overlay {
                      Circle().stroke(.primary, lineWidth: 1.3)
                    }
                  }
                }
            }.buttonStyle(.plain).help(v).accessibilityLabel(localized("Farbe") + " " + v)
              .accessibilityAddTraits(studio.ink == k ? .isSelected : [])
          }
        }
      }
      Label(
        studio.available ? localized("Lokale KI auf diesem Mac") : localized("KI nicht verfügbar"),
        systemImage: "desktopcomputer"
      )
      .font(.caption).foregroundStyle(.secondary).padding(.top, 5)
    }
  }
}
