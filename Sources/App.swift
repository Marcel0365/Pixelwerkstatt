import AppKit
import FoundationModels
import UniformTypeIdentifiers
import WebKit

@MainActor
final class Bridge: NSObject, WKScriptMessageHandlerWithReply {
  private var busy = false
  private let history = URL.applicationSupportDirectory
    .appending(path: "Pixelwerkstatt", directoryHint: .isDirectory)
    .appending(path: "figuren.json")

  func userContentController(
    _ controller: WKUserContentController,
    didReceive message: WKScriptMessage,
    replyHandler: @escaping @MainActor (Any?, String?) -> Void
  ) {
    guard message.frameInfo.isMainFrame, message.frameInfo.request.url?.isFileURL == true,
      let args = message.body as? [String: String]
    else {
      replyHandler(nil, "Unzulässige Anfrage")
      return
    }
    do {
      switch args["action"] {
      case "status":
        if case .available = SystemLanguageModel.default.availability {
          replyHandler("available", nil)
        } else {
          replyHandler("unavailable", nil)
        }
      case "design":
        guard !busy, let prompt = args["prompt"], !prompt.isEmpty, prompt.count <= 500 else {
          replyHandler(nil, "Ungültige Beschreibung")
          return
        }
        busy = true
        Task {
          defer { busy = false }
          do { replyHandler(try await design(prompt), nil) } catch {
            replyHandler(nil, "Keine Antwort des lokalen Modells")
          }
        }
      case "load":
        if !FileManager.default.fileExists(atPath: history.path) {
          replyHandler("[]", nil)
        } else {
          replyHandler(try String(contentsOf: history, encoding: .utf8), nil)
        }
      case "store":
        guard let text = args["data"], text.utf8.count <= 4_000_000 else {
          replyHandler(nil, "Verlauf zu groß")
          return
        }
        try FileManager.default.createDirectory(
          at: history.deletingLastPathComponent(),
          withIntermediateDirectories: true)
        try Data(text.utf8).write(to: history, options: .atomic)
        replyHandler("ok", nil)
      case "save":
        guard let name = args["name"], let data = args["data"],
          let png = Data(base64Encoded: data),
          png.starts(with: [137, 80, 78, 71, 13, 10, 26, 10])
        else {
          replyHandler(nil, "Ungültiges PNG")
          return
        }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = (name as NSString).lastPathComponent
        panel.canCreateDirectories = true
        panel.begin { result in
          guard result == .OK, let url = panel.url else {
            replyHandler("cancel", nil)
            return
          }
          do {
            try png.write(to: url, options: .atomic)
            replyHandler("ok", nil)
          } catch { replyHandler(nil, "Schreiben fehlgeschlagen") }
        }
      default:
        replyHandler(nil, "Unbekannte Anfrage")
      }
    } catch { replyHandler(nil, "Dateizugriff fehlgeschlagen") }
  }
}

@MainActor
final class Delegate: NSObject, NSApplicationDelegate, WKNavigationDelegate {
  private var window: NSWindow?
  func applicationDidFinishLaunching(_ notification: Notification) {
    let bar = NSMenu()
    for (title, actions) in [
      ("Pixelwerkstatt", [("Beenden", "terminate:", "q")]),
      (
        "Bearbeiten",
        [
          ("Widerrufen", "undo:", "z"), ("Ausschneiden", "cut:", "x"),
          ("Kopieren", "copy:", "c"), ("Einsetzen", "paste:", "v"),
          ("Alles auswählen", "selectAll:", "a"),
        ]
      ),
      ("Fenster", [("Minimieren", "miniaturize:", "m"), ("Schließen", "performClose:", "w")]),
    ] {
      let menu = NSMenu(title: title)
      bar.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = menu
      for (name, action, key) in actions {
        menu.addItem(withTitle: name, action: NSSelectorFromString(action), keyEquivalent: key)
      }
    }
    NSApp.mainMenu = bar
    let config = WKWebViewConfiguration()
    config.userContentController.addScriptMessageHandler(
      Bridge(), contentWorld: .page, name: "werkstatt")
    let web = WKWebView(frame: .zero, configuration: config)
    web.navigationDelegate = self
    let w = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 1180, height: 810),
      styleMask: [.titled, .closable, .miniaturizable, .resizable],
      backing: .buffered, defer: false)
    w.title = "Pixelwerkstatt"
    w.contentMinSize = NSSize(width: 954, height: 590)
    w.isReleasedWhenClosed = false
    w.contentView = web
    window = w
    w.center()
    w.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
    if let url = Bundle.main.url(forResource: "index", withExtension: "html") {
      web.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
    }
  }
  func webView(
    _ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
    decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
  ) {
    let page = Bundle.main.url(forResource: "index", withExtension: "html")
    decisionHandler(navigationAction.request.url == page ? .allow : .cancel)
  }
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main struct Pixelwerkstatt {
  @MainActor static func main() {
    let app = NSApplication.shared
    let delegate = Delegate()
    app.setActivationPolicy(.regular)
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
  }
}
