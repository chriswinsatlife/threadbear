import Foundation
import InjectionLite
#if os(macOS)
import AppKit
#else
import UIKit
#endif

@_cdecl("threadbear_hot_reload_start")
public func threadbearHotReloadStart() {
    HotReloadEventLog.shared.start()
}

final class HotReloadEventLog {
    static let shared = HotReloadEventLog()
    private var handle: FileHandle?
    private var compilingFile: String?
    private var compilationStart = Date()

    func start() {
        let environment = ProcessInfo.processInfo.environment
        if let path = environment["APPLE_HOT_RELOAD_CONSOLE_LOG"] {
            freopen(path, "a", stdout)
            freopen(path, "a", stderr)
            setvbuf(stdout, nil, _IOLBF, 0)
            setvbuf(stderr, nil, _IONBF, 0)
        }
        if let path = environment["APPLE_HOT_RELOAD_EVENT_LOG"] {
            if !FileManager.default.fileExists(atPath: path) {
                FileManager.default.createFile(atPath: path, contents: nil)
            }
            handle = FileHandle(forWritingAtPath: path)
            handle?.seekToEndOfFile()
        }
        record(["event": "started", "process": Int(getpid())], at: Date())
        Recompiler.onCompilationEvent = { file, status, detail in
            let occurred = Date()
            DispatchQueue.main.async {
                if status == "compiling" {
                    self.compilingFile = file
                    self.compilationStart = occurred
                }
                var fields: [String: Any] = ["event": status, "file": file]
                if let detail { fields["detail"] = detail }
                self.record(fields, at: occurred)
            }
        }
        NotificationCenter.default.addObserver(forName: Notification.Name("INJECTION_BUNDLE_NOTIFICATION"), object: nil, queue: .main) { _ in
            let occurred = Date()
            guard let file = self.compilingFile else { return }
            let milliseconds = Int(occurred.timeIntervalSince(self.compilationStart) * 1000)
            self.record(["event": "reloaded", "file": file, "milliseconds": milliseconds, "process": Int(getpid())], at: occurred)
            self.refreshInterface()
            self.compilingFile = nil
        }
    }

    private func record(_ fields: [String: Any], at occurred: Date) {
        var entry = fields
        entry["time"] = occurred.timeIntervalSince1970
        guard let handle,
              let data = try? JSONSerialization.data(withJSONObject: entry, options: [.sortedKeys]) else { return }
        handle.write(data + Data("\n".utf8))
    }

    private func refreshInterface() {
        #if os(macOS)
        for window in NSApplication.shared.windows {
            if let content = window.contentView { refresh(content) }
        }
        #else
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            for window in scene.windows { refresh(window) }
        }
        #endif
    }

    #if os(macOS)
    private func refresh(_ view: NSView) {
        view.needsLayout = true
        view.needsDisplay = true
        for child in view.subviews { refresh(child) }
    }
    #else
    private func refresh(_ view: UIView) {
        view.setNeedsLayout()
        view.setNeedsDisplay()
        for child in view.subviews { refresh(child) }
    }
    #endif
}
