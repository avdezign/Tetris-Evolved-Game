import Foundation
import AppKit

final class StorageManager {
    static let shared = StorageManager()

    private let appFolderName = "Tetris Evolved"
    private let fileName = "save_data.json"

    private init() {}

    var dataDirectoryURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        let dir = base.appendingPathComponent(appFolderName, isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    var saveFileURL: URL {
        return dataDirectoryURL.appendingPathComponent(fileName)
    }

    func loadJSONString() -> String? {
        guard FileManager.default.fileExists(atPath: saveFileURL.path) else {
            return nil
        }
        return try? String(contentsOf: saveFileURL, encoding: .utf8)
    }

    func saveJSONString(_ json: String) {
        guard let data = json.data(using: .utf8) else { return }
        _ = dataDirectoryURL // ensure directory exists
        do {
            try data.write(to: saveFileURL, options: .atomic)
        } catch {
            NSLog("Tetris Evolved: Failed to write save data: \(error.localizedDescription)")
        }
    }

    func openDataFolderInFinder() {
        NSWorkspace.shared.open(dataDirectoryURL)
    }
}
