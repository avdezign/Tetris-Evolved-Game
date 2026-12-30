import Cocoa

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var mainWindowController: MainWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBar()
        let controller = MainWindowController()
        self.mainWindowController = controller
        controller.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        controller.focusGameView()

        let args = CommandLine.arguments
        if let idx = args.firstIndex(of: "--verify-suite"), idx + 1 < args.count {
            let shotDir = args[idx + 1]
            controller.onPageDidFinish = { [weak self] in
                self?.runVerificationSuite(shotDir: shotDir)
            }
        } else if args.contains("--verify-persistence") {
            controller.onPageDidFinish = { [weak self] in
                self?.runPersistenceCheck()
            }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            mainWindowController?.showWindow(nil)
            mainWindowController?.focusGameView()
        }
        return true
    }

    // MARK: - Native macOS Application Menu Bar

    private func setupMenuBar() {
        let mainMenu = NSMenu()
        NSApp.mainMenu = mainMenu

        // 1. Application Menu ("Tetris Evolved")
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenuItem.submenu = appMenu

        appMenu.addItem(withTitle: "About Tetris Evolved", action: #selector(showAboutPanel), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        appMenu.addItem(NSMenuItem.separator())

        let servicesItem = NSMenuItem(title: "Services", action: nil, keyEquivalent: "")
        let servicesMenu = NSMenu(title: "Services")
        servicesItem.submenu = servicesMenu
        NSApp.servicesMenu = servicesMenu
        appMenu.addItem(servicesItem)
        appMenu.addItem(NSMenuItem.separator())

        appMenu.addItem(withTitle: "Hide Tetris Evolved", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = appMenu.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Quit Tetris Evolved", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        // 2. Game Menu
        let gameMenuItem = NSMenuItem()
        mainMenu.addItem(gameMenuItem)
        let gameMenu = NSMenu(title: "Game")
        gameMenuItem.submenu = gameMenu

        gameMenu.addItem(withTitle: "New Game", action: #selector(newGame), keyEquivalent: "n")
        gameMenu.addItem(withTitle: "Pause / Resume", action: #selector(togglePause), keyEquivalent: "p")
        gameMenu.addItem(withTitle: "Restart Match", action: #selector(restartMatch), keyEquivalent: "r")
        let mainMenuCmd = gameMenu.addItem(withTitle: "Main Menu", action: #selector(returnToMenu), keyEquivalent: "m")
        mainMenuCmd.keyEquivalentModifierMask = [.command, .shift]
        gameMenu.addItem(NSMenuItem.separator())

        let muteItem = gameMenu.addItem(withTitle: "Toggle Sound", action: #selector(toggleMute), keyEquivalent: "m")
        muteItem.keyEquivalentModifierMask = [.command, .option]
        gameMenu.addItem(NSMenuItem.separator())

        gameMenu.addItem(withTitle: "High Scores", action: #selector(openHighScores), keyEquivalent: "1")
        gameMenu.addItem(withTitle: "Achievements", action: #selector(openAchievements), keyEquivalent: "2")
        gameMenu.addItem(withTitle: "Statistics", action: #selector(openStats), keyEquivalent: "3")
        gameMenu.addItem(NSMenuItem.separator())
        let shotItem = gameMenu.addItem(withTitle: "Save Screenshot…", action: #selector(saveScreenshot), keyEquivalent: "s")
        shotItem.keyEquivalentModifierMask = [.command, .shift]
        gameMenu.addItem(withTitle: "Show Save Data in Finder…", action: #selector(openSaveDataFolder), keyEquivalent: "")

        // 3. View Menu
        let viewMenuItem = NSMenuItem()
        mainMenu.addItem(viewMenuItem)
        let viewMenu = NSMenu(title: "View")
        viewMenuItem.submenu = viewMenu

        let fullScreen = viewMenu.addItem(withTitle: "Toggle Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        fullScreen.keyEquivalentModifierMask = [.command, .control]
        viewMenu.addItem(withTitle: "Reset Window Size", action: #selector(resetWindowSize), keyEquivalent: "0")
        viewMenu.addItem(NSMenuItem.separator())

        let themeMenuItem = NSMenuItem(title: "Visual Theme", action: nil, keyEquivalent: "")
        let themeMenu = NSMenu(title: "Visual Theme")
        let themes: [(String, String)] = [
            ("Neon Cyber", "cyber"),
            ("Midnight Synth", "synth"),
            ("Nordic Frost", "frost"),
            ("Emerald Matrix", "matrix"),
            ("Solar Paper", "paper")
        ]
        for (title, id) in themes {
            let item = NSMenuItem(title: title, action: #selector(selectTheme(_:)), keyEquivalent: "")
            item.representedObject = id
            themeMenu.addItem(item)
        }
        themeMenuItem.submenu = themeMenu
        viewMenu.addItem(themeMenuItem)

        // 4. Window Menu
        let windowMenuItem = NSMenuItem()
        mainMenu.addItem(windowMenuItem)
        let windowMenu = NSMenu(title: "Window")
        windowMenuItem.submenu = windowMenu
        NSApp.windowsMenu = windowMenu

        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        windowMenu.addItem(NSMenuItem.separator())
        windowMenu.addItem(withTitle: "Bring All to Front", action: #selector(NSApplication.arrangeInFront(_:)), keyEquivalent: "")

        // 5. Help Menu
        let helpMenuItem = NSMenuItem()
        mainMenu.addItem(helpMenuItem)
        let helpMenu = NSMenu(title: "Help")
        helpMenuItem.submenu = helpMenu
        NSApp.helpMenu = helpMenu

        helpMenu.addItem(withTitle: "Special Pieces, Scoring & Controls", action: #selector(openHelp), keyEquivalent: "?")
    }

    // MARK: - Menu Actions

    @objc private func showAboutPanel() {
        let credits = NSAttributedString(
            string: "Standalone Native macOS Edition\n\nFeatures 6 Game Modes, 4 Difficulty Levels, 5 Evolved Special Pieces, 5 Visual Themes, Procedural Synth Music & SFX, and Persistent Local Progression.\n\n100% Offline · Zero External Dependencies.",
            attributes: [
                .font: NSFont.systemFont(ofSize: 11.5),
                .foregroundColor: NSColor.secondaryLabelColor
            ]
        )
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "Tetris Evolved",
            .applicationVersion: "1.0.0",
            .version: "100",
            .credits: credits
        ])
    }

    @objc private func openSettings() { mainWindowController?.runNativeAPI("openSettings()") }
    @objc private func newGame() { mainWindowController?.runNativeAPI("newGame()") }
    @objc private func togglePause() { mainWindowController?.runNativeAPI("togglePause()") }
    @objc private func restartMatch() { mainWindowController?.runNativeAPI("restartGame()") }
    @objc private func returnToMenu() { mainWindowController?.runNativeAPI("returnToMenu()") }
    @objc private func toggleMute() { mainWindowController?.runNativeAPI("toggleMute()") }
    @objc private func openHighScores() { mainWindowController?.runNativeAPI("openHighScores()") }
    @objc private func openAchievements() { mainWindowController?.runNativeAPI("openAchievements()") }
    @objc private func openStats() { mainWindowController?.runNativeAPI("openStats()") }
    @objc private func openHelp() { mainWindowController?.runNativeAPI("openHelp()") }
    @objc private func saveScreenshot() { mainWindowController?.saveScreenshotInteractive() }
    @objc private func openSaveDataFolder() { StorageManager.shared.openDataFolderInFinder() }
    @objc private func resetWindowSize() { mainWindowController?.resetWindowSize() }

    @objc private func selectTheme(_ sender: NSMenuItem) {
        if let themeId = sender.representedObject as? String {
            mainWindowController?.runNativeAPI("setTheme('\(themeId)')")
        }
    }

    // MARK: - Self-Verification Suite (Invoked only via CLI flags)

    private func runVerificationSuite(shotDir: String) {
        guard let ctrl = mainWindowController, let win = ctrl.window else { return }

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 500_000_000)

            // 1. Verify native menu bar structure
            let menuTitles = (NSApp.mainMenu?.items ?? []).map { $0.submenu?.title ?? $0.title }
            print("VERIFY_MENUS: \(menuTitles.joined(separator: ", "))")

            // 2. Capture Main Menu Retina screenshot
            let menuShot = "\(shotDir)/macos_menu.png"
            let menuOk = await withCheckedContinuation { cont in
                ctrl.captureSnapshot(to: menuShot) { ok in cont.resume(returning: ok) }
            }
            print("VERIFY_MENU_SCREENSHOT: \(menuOk ? "OK" : "FAIL") -> \(menuShot)")

            // 3. Test window resizing
            let origFrame = win.frame
            win.setFrame(NSRect(x: origFrame.origin.x, y: origFrame.origin.y, width: 920, height: 680), display: true)
            try? await Task.sleep(nanoseconds: 250_000_000)
            let resized = win.frame.size
            print("VERIFY_RESIZE: \(Int(resized.width))x\(Int(resized.height))")
            win.setFrame(origFrame, display: true)
            try? await Task.sleep(nanoseconds: 250_000_000)

            // 4. Verify full-screen capability
            let supportsFS = win.collectionBehavior.contains(.fullScreenPrimary)
            print("VERIFY_FULLSCREEN_READY: \(supportsFS)")

            // 5. Start Evolved mode and simulate real keyboard gameplay
            ctrl.runNativeAPI("newGame('evolved', 'standard')")
            try? await Task.sleep(nanoseconds: 350_000_000)

            let playScript = """
            (function() {
              function press(code) {
                document.dispatchEvent(new KeyboardEvent('keydown', { code: code, bubbles: true }));
                document.dispatchEvent(new KeyboardEvent('keyup', { code: code, bubbles: true }));
              }
              press('KeyC');
              press('ArrowLeft'); press('ArrowLeft'); press('ArrowUp'); press('Space');
              press('ArrowRight'); press('ArrowRight'); press('Space');
              press('ArrowLeft'); press('ArrowUp'); press('Space');
              press('ArrowRight'); press('ArrowRight'); press('ArrowRight'); press('Space');
              press('ArrowLeft'); press('ArrowLeft'); press('ArrowLeft'); press('Space');
              press('ArrowUp'); press('Space');
              press('ArrowRight'); press('Space');
              return JSON.stringify(window.TetrisNativeAPI.getSummary());
            })();
            """
            let summary: String = await withCheckedContinuation { cont in
                ctrl.evaluateJS(playScript) { val, _ in cont.resume(returning: "\(val ?? "nil")") }
            }
            print("VERIFY_GAMEPLAY: \(summary)")

            try? await Task.sleep(nanoseconds: 300_000_000)

            // 6. Capture Active Gameplay Retina screenshot
            let playShot = "\(shotDir)/macos_gameplay.png"
            let playOk = await withCheckedContinuation { cont in
                ctrl.captureSnapshot(to: playShot) { ok in cont.resume(returning: ok) }
            }
            print("VERIFY_GAMEPLAY_SCREENSHOT: \(playOk ? "OK" : "FAIL") -> \(playShot)")

            // 7. Test all 6 modes and 4 difficulties cleanly
            let modes = ["classic", "sprint", "ultra", "survival", "zen", "evolved"]
            let diffs = ["casual", "standard", "veteran", "master"]
            for (i, m) in modes.enumerated() {
                let d = diffs[i % diffs.count]
                ctrl.runNativeAPI("newGame('\(m)', '\(d)')")
                try? await Task.sleep(nanoseconds: 120_000_000)
            }
            let allModesSummary: String = await withCheckedContinuation { cont in
                ctrl.evaluateJS("JSON.stringify(window.TetrisNativeAPI.getSummary())") { val, _ in
                    cont.resume(returning: "\(val ?? "nil")")
                }
            }
            print("VERIFY_MODES_DIFFS: \(allModesSummary)")

            // 8. Switch theme to Midnight Synth via native API to test persistence across quit/relaunch
            ctrl.runNativeAPI("setTheme('synth')")
            try? await Task.sleep(nanoseconds: 350_000_000)
            print("VERIFY_SAVE_FILE: \(StorageManager.shared.saveFileURL.path)")
            NSApp.terminate(nil)
        }
    }

    private func runPersistenceCheck() {
        guard let ctrl = mainWindowController else { return }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 350_000_000)
            let summary: String = await withCheckedContinuation { cont in
                ctrl.evaluateJS("JSON.stringify(window.TetrisNativeAPI.getSummary())") { val, _ in
                    cont.resume(returning: "\(val ?? "nil")")
                }
            }
            print("VERIFY_RELAUNCH_STATE: \(summary)")
            // Restore default Neon Cyber theme cleanly before exit
            ctrl.runNativeAPI("setTheme('cyber')")
            try? await Task.sleep(nanoseconds: 250_000_000)
            NSApp.terminate(nil)
        }
    }
}
