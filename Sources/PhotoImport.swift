import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct PhotoImport: View {
  let studio: Studio
  private struct Preview: Identifiable {
    let photo: PhotoReference
    let draft: Figure
    var id: UUID { photo.id }
  }
  @State private var preview: Preview?
  var body: some View {
    HStack(spacing: 8) {
      Button {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.jpeg, .png, .heic, .heif, .tiff]
        panel.message = localized("Wähle ein Porträt mit einem gut sichtbaren Gesicht.")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        load { try await PhotoReference.read(url) }
      } label: {
        HStack {
          if studio.importingPhoto {
            ProgressView().controlSize(.small)
          } else {
            Image(systemName: "person.crop.rectangle")
          }
          Text(studio.importingPhoto ? localized("Analysiere Foto …") : localized("Aus Foto …"))
        }.frame(maxWidth: .infinity)
      }
      Button {
        let board = NSPasteboard.general
        if let data = board.data(forType: .png) ?? board.data(forType: .tiff) {
          load { try await PhotoReference.read(data) }
        } else if let text = board.string(forType: .fileURL), let url = URL(string: text),
          url.isFileURL
        {
          load { try await PhotoReference.read(url) }
        } else {
          studio.message = localized("Kopiere zuerst ein Foto in die Zwischenablage.")
        }
      } label: {
        Label("Foto einfügen", systemImage: "doc.on.clipboard").labelStyle(.iconOnly)
      }
      .help("Foto aus der Zwischenablage einfügen")
    }
    .controlSize(.large)
    .disabled(studio.importingPhoto || studio.busy)
    .sheet(item: $preview) { item in
      PhotoEditor(studio: studio, photo: item.photo, initial: item.draft)
    }
  }

  private func load(_ read: @escaping @MainActor () async throws -> PhotoReference) {
    studio.showingLaunch = false
    studio.importingPhoto = true
    Task { @MainActor in
      defer { studio.importingPhoto = false }
      do {
        let photo = try await read()
        let draft = try await studio.photoDraft(photo)
        preview = Preview(photo: photo, draft: draft)
      } catch let error as PhotoError { studio.message = error.message } catch {
        studio.message = PhotoError.analysis.message
      }
    }
  }
}

struct PhotoEditor: View {
  let studio: Studio
  let photo: PhotoReference
  @Environment(\.dismiss) private var dismiss
  @State private var draft: Figure
  @State private var outfit = ""
  @State private var applied = ""
  @State private var generating = false
  @State private var error: String?
  @State private var task: Task<Void, Never>?
  private let initial: Figure

  init(studio: Studio, photo: PhotoReference, initial: Figure) {
    self.studio = studio
    self.photo = photo
    self.initial = initial
    _draft = State(initialValue: initial)
  }

  private var prompt: String { outfit.trimmingCharacters(in: .whitespacesAndNewlines) }

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text("Figur aus Foto").font(.title2.bold())
      HStack(spacing: 18) {
        Image(decorative: photo.crop, scale: 1).resizable().scaledToFill()
          .frame(width: 182, height: 182).clipShape(.rect(cornerRadius: 18))
        Image(systemName: "arrow.right").foregroundStyle(.secondary)
        PixelImage(raster: studio.preview(draft))
          .frame(width: 166, height: 166).padding(8)
          .background(Color.accentColor.opacity(0.10), in: .rect(cornerRadius: 18))
      }.frame(maxWidth: .infinity)
      HStack {
        Picker("Frisur", selection: $draft.d.hair) {
          Text("Kurz").tag("short")
          Text("Lang").tag("long")
          Text("Bob").tag("bob")
          Text("Stachelig").tag("spiky")
          Text("Glatze").tag("bald")
        }.fixedSize()
        Spacer()
        Toggle(
          "Bart",
          isOn: Binding(
            get: { draft.d.portrait?.beard ?? false }, set: { draft.d.portrait?.beard = $0 }))
        Toggle(
          "Brille",
          isOn: Binding(
            get: { draft.d.portrait?.glasses ?? false }, set: { draft.d.portrait?.glasses = $0 }))
      }
      if studio.available {
        VStack(alignment: .leading, spacing: 6) {
          Text("Outfit mit KI gestalten (optional)").font(.headline)
          TextField("Blaue Rüstung und goldener Schild", text: $outfit, axis: .vertical)
            .lineLimit(1...3).textFieldStyle(.roundedBorder)
            .onChange(of: outfit) {
              error = nil
              if outfit.count > 500 { outfit = String(outfit.prefix(500)) }
            }
        }.disabled(generating)
      }
      Label(
        "Das Foto bleibt auf deinem Mac. Nur die Figur und deine Beschreibung werden gespeichert.",
        systemImage: "lock"
      )
      .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      if let error {
        Text(error).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
      }
      HStack {
        Button("Abbrechen") { dismiss() }.keyboardShortcut(.cancelAction)
        Spacer()
        if generating { ProgressView().controlSize(.small) }
        Button {
          if prompt != applied {
            updateOutfit()
          } else {
            do {
              try studio.add(draft)
              dismiss()
            } catch { self.error = localized("Die Figur konnte nicht geladen werden.") }
          }
        } label: {
          Text(
            prompt == applied ? localized("Figur übernehmen") : localized("Vorschau aktualisieren"))
        }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction).disabled(generating)
      }
    }
    .padding(24).frame(width: 490)
    .onDisappear { task?.cancel() }
  }

  private func updateOutfit() {
    error = nil
    let text = prompt
    generating = true
    task = Task {
      defer { generating = false }
      do {
        var next = initial
        if !text.isEmpty { next = try await studio.photoDraft(photo, outfit: text) }
        try Task.checkCancellation()
        next.d.hair = draft.d.hair
        next.d.portrait = draft.d.portrait
        draft = next
        applied = text
      } catch {
        if !Task.isCancelled {
          self.error = localized(
            "Das Outfit konnte nicht erstellt werden. Versuche eine kürzere Beschreibung oder leere das Feld."
          )
        }
      }
    }
  }
}
