import AppKit
import Darwin
import Foundation

@MainActor
public final class SingleInstanceController {
    public var onActivationRequest: (() -> Void)?

    private let lockFileURL: URL
    private let notificationName: Notification.Name
    private let notificationCenter: DistributedNotificationCenter

    private var lockFileDescriptor: Int32 = -1
    private var isListening = false

    public init(
        appIdentifier: String = Bundle.main.bundleIdentifier ?? "ClipboardPanel",
        fileManager: FileManager = .default,
        notificationCenter: DistributedNotificationCenter = .default()
    ) {
        self.notificationCenter = notificationCenter
        self.notificationName = Notification.Name("\(appIdentifier).activate-existing-instance")

        let supportDirectory = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        let appDirectory = supportDirectory.appendingPathComponent(appIdentifier, isDirectory: true)
        self.lockFileURL = appDirectory.appendingPathComponent("app.lock", isDirectory: false)
    }

    public func acquireOrActivateExisting() -> Bool {
        do {
            try FileManager.default.createDirectory(
                at: lockFileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
        } catch {
            return true
        }

        lockFileDescriptor = open(lockFileURL.path, O_CREAT | O_RDWR, S_IRUSR | S_IWUSR)
        guard lockFileDescriptor >= 0 else {
            return true
        }

        if flock(lockFileDescriptor, LOCK_EX | LOCK_NB) == 0 {
            startListeningIfNeeded()
            return true
        }

        postActivationRequest()
        releaseLock()
        return false
    }

    public func stop() {
        if isListening {
            notificationCenter.removeObserver(self)
            isListening = false
        }
        releaseLock()
    }

    private func startListeningIfNeeded() {
        guard !isListening else { return }

        notificationCenter.addObserver(
            self,
            selector: #selector(handleActivationRequest),
            name: notificationName,
            object: nil
        )
        isListening = true
    }

    private func postActivationRequest() {
        notificationCenter.postNotificationName(
            notificationName,
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
    }

    @objc private func handleActivationRequest() {
        NSApp.activate(ignoringOtherApps: true)
        onActivationRequest?()
    }

    private func releaseLock() {
        guard lockFileDescriptor >= 0 else { return }
        flock(lockFileDescriptor, LOCK_UN)
        close(lockFileDescriptor)
        lockFileDescriptor = -1
    }
}
