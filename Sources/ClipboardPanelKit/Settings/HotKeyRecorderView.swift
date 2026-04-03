import AppKit
import Carbon
import SwiftUI

public struct HotKeyRecorderView: View {
    @Binding private var hotKey: HotKeyConfiguration
    @State private var isRecording = false
    @State private var eventMonitor: Any?

    public init(hotKey: Binding<HotKeyConfiguration>) {
        self._hotKey = hotKey
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Button(action: toggleRecording) {
                    Text(isRecording ? "按下新的组合键" : hotKey.displayString)
                        .frame(minWidth: 140)
                }
                .keyboardShortcut(.defaultAction)

                Button("恢复默认") {
                    hotKey = .default
                    stopRecording()
                }
            }

            Text(isRecording ? "请按下包含 Command / Option / Control / Shift 的组合键，Esc 取消。" : "修改后会立即重新注册全局热键。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .onChange(of: isRecording) { newValue in
            newValue ? installMonitor() : removeMonitor()
        }
        .onDisappear {
            removeMonitor()
        }
    }

    private func toggleRecording() {
        isRecording.toggle()
    }

    private func installMonitor() {
        removeMonitor()

        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == UInt16(kVK_Escape) {
                stopRecording()
                return nil
            }

            guard let hotKey = HotKeyConfiguration(event: event) else {
                NSSound.beep()
                return nil
            }

            self.hotKey = hotKey
            stopRecording()
            return nil
        }
    }

    private func removeMonitor() {
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
            self.eventMonitor = nil
        }
    }

    private func stopRecording() {
        isRecording = false
    }
}
