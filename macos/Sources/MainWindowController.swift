import Cocoa
import WebKit
import UniformTypeIdentifiers

@MainActor
final class GameWebView: WKWebView {
    override var acceptsFirstResponder: Bool { true }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        // Let Command-key menu shortcuts flow to the native macOS menu bar
        if event.modifierFlags.contains(.command) {
            return super.performKeyEquivalent(with: event)
        }
        return false
    }

    override func willOpenMenu(_ menu: NSMenu, with event: NSEvent) {
        // Hide browser-style context menu items (Reload, Inspect, etc.) for a pure native feel
        menu.removeAllItems()
    }
}

@MainActor
final class MainWindowController: NSWindowController, NSWindowDelegate, WKNavigationDelegate, WKScriptMessageHandler {
    private var webView: GameWebView!
    private static let defaultSize = NSSize(width: 1180, height: 820)

    init() {
        let contentRect = NSRect(origin: .zero, size: Self.defaultSize)
        let style: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .resizable]
        let window = NSWindow(contentRect: contentRect, styleMask: style, backing: .buffered, defer: false)
        window.title = "Tetris Evolved"
        window.minSize = NSSize(width: 820, height: 600)
        window.collectionBehavior = [.fullScreenPrimary, .managed]
        window.backgroundColor = NSColor(calibratedRed: 0.03, green: 0.04, blue: 0.08, alpha: 1.0)
        window.center()
        window.setFrameAutosaveName("TetrisEvolvedMainWindow")

        super.init(window: window)
        window.delegate = self

        setupWebView()
        loadEmbeddedGame()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupWebView() {
        let config = WKWebViewConfiguration()
        let userContent = WKUserContentController()
        userContent.add(self, name: "tetrisStorage")

        // Inject native macOS storage bridge & initial saved JSON before the page runs
        let initialDataLiteral: String
        if let saved = StorageManager.shared.loadJSONString(),
           let data = saved.data(using: .utf8),
           (try? JSONSerialization.jsonObject(with: data)) != nil {
            initialDataLiteral = saved
        } else {
            initialDataLiteral = "null"
        }

        let bootstrapScript = """
        window.__MAC_NATIVE_APP__ = true;
        window.__MAC_INITIAL_DATA__ = \(initialDataLiteral);
        """
        let userScript = WKUserScript(source: bootstrapScript, injectionTime: .atDocumentStart, forMainFrameOnly: true)
        userContent.addUserScript(userScript)

        config.userContentController = userContent
        config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        if #available(macOS 11.0, *) {
            config.defaultWebpagePreferences.allowsContentJavaScript = true
        }
        config.mediaTypesRequiringUserActionForPlayback = []

        let view = GameWebView(frame: window!.contentView!.bounds, configuration: config)
        view.autoresizingMask = [.width, .height]
        view.navigationDelegate = self
        view.setValue(false, forKey: "drawsBackground")

        window?.contentView?.addSubview(view)
        self.webView = view
    }

    private func loadEmbeddedGame() {
        guard let htmlURL = Bundle.main.url(forResource: "Tetris_Evolved", withExtension: "html") else {
            let alert = NSAlert()
            alert.alertStyle = .critical
            alert.messageText = "Game Resource Missing"
            alert.informativeText = "Could not locate Tetris_Evolved.html inside the application bundle."
            alert.runModal()
            NSApp.terminate(nil)
            return
        }
        webView.loadFileURL(htmlURL, allowingReadAccessTo: htmlURL.deletingLastPathComponent())
    }

    func focusGameView() {
        window?.makeFirstResponder(webView)
    }

    func resetWindowSize() {
        guard let window = self.window else { return }
        if window.styleMask.contains(.fullScreen) {
            window.toggleFullScreen(nil)
        }
        var frame = window.frame
        let newOriginX = frame.midX - Self.defaultSize.width / 2
        let newOriginY = frame.midY - Self.defaultSize.height / 2
        frame = NSRect(origin: NSPoint(x: newOriginX, y: newOriginY), size: Self.defaultSize)
        window.setFrame(frame, display: true, animate: true)
    }

    func saveScreenshotInteractive() {
        let config = WKSnapshotConfiguration()
        webView.takeSnapshot(with: config) { [weak self] image, error in
            guard let image = image, error == nil,
                  let tiff = image.tiffRepresentation,
                  let rep = NSBitmapImageRep(data: tiff),
                  let png = rep.representation(using: .png, properties: [:]) else {
                return
            }
            let panel = NSSavePanel()
            panel.allowedContentTypes = [.png]
            panel.nameFieldStringValue = "Tetris_Evolved_Screenshot.png"
            if let win = self?.window {
                panel.beginSheetModal(for: win) { response in
                    if response == .OK, let url = panel.url {
                        try? png.write(to: url, options: .atomic)
                    }
                }
            }
        }
    }

    func captureSnapshot(to path: String, completion: @escaping @MainActor (Bool) -> Void) {
        let config = WKSnapshotConfiguration()
        webView.takeSnapshot(with: config) { image, error in
            var ok = false
            if let image = image, error == nil,
               let tiff = image.tiffRepresentation,
               let rep = NSBitmapImageRep(data: tiff),
               let png = rep.representation(using: .png, properties: [:]) {
                ok = (try? png.write(to: URL(fileURLWithPath: path), options: .atomic)) != nil
            }
            Task { @MainActor in
                completion(ok)
            }
        }
    }

    func evaluateJS(_ js: String, completion: (@MainActor (Any?, Error?) -> Void)? = nil) {
        webView.evaluateJavaScript(js) { value, error in
            if let completion = completion {
                Task { @MainActor in
                    completion(value, error)
                }
            }
        }
    }

    var onPageDidFinish: (() -> Void)?

    func runNativeAPI(_ expression: String) {
        let js = "if (window.TetrisNativeAPI) { window.TetrisNativeAPI.\(expression); }"
        webView.evaluateJavaScript(js) { _, error in
            if let error = error {
                NSLog("Tetris Evolved JS bridge error: \(error.localizedDescription)")
            }
        }
        focusGameView()
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        focusGameView()
        onPageDidFinish?()
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        // Strictly offline: allow only local bundle file:// and about:blank
        if let url = navigationAction.request.url {
            if url.isFileURL || url.scheme == "about" || url.scheme == "blob" {
                decisionHandler(.allow)
                return
            }
        }
        decisionHandler(.cancel)
    }

    // MARK: - WKScriptMessageHandler

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "tetrisStorage",
              let payload = message.body as? [String: Any],
              let action = payload["action"] as? String else {
            return
        }

        switch action {
        case "save":
            if let jsonString = payload["data"] as? String {
                StorageManager.shared.saveJSONString(jsonString)
            }
        case "openDataFolder":
            StorageManager.shared.openDataFolderInFinder()
        default:
            break
        }
    }

    // MARK: - NSWindowDelegate

    func windowDidBecomeKey(_ notification: Notification) {
        focusGameView()
    }
}
