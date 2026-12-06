import AppKit
import SwiftUI

struct KeymapSheet: View {
    @ObservedObject var engine: LauncherEngine
    @Environment(\.dismiss) private var dismiss

    @State private var draftMap: [String: String] = [:]
    @State private var draftMouseCam: Bool = true
    @State private var draftMouseSens: Double = 100
    @State private var listeningAction: String? = nil
    @State private var eventMonitor: Any? = nil

    var body: some View {
        let t = engine.l10n
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(t.keymapTitle)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(BasaraTheme.gold)
                Text(t.keymapSubtitle)
                    .font(.system(size: 12))
                    .foregroundColor(BasaraTheme.muted)
            }

            HStack(spacing: 16) {
                Toggle(t.mouseCameraToggle, isOn: $draftMouseCam)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 12.5))
                    .foregroundColor(BasaraTheme.fg)

                Spacer()

                HStack(spacing: 8) {
                    Text(t.sensitivityLabel)
                        .font(.system(size: 12))
                        .foregroundColor(BasaraTheme.muted)
                    Slider(value: $draftMouseSens, in: 20...300, step: 5)
                        .frame(width: 130)
                        .disabled(!draftMouseCam)
                    Text("\(Int(draftMouseSens))%")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(BasaraTheme.gold)
                        .frame(width: 42, alignment: .trailing)
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 8).fill(BasaraTheme.panelElevated))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(BasaraTheme.border, lineWidth: 1))

            ScrollView {
                LazyVStack(spacing: 6) {
                    ForEach(KeymapDefaults.orderedKeys, id: \.self) { actionKey in
                        let (desc, psLabel) = t.actionLabel(actionKey)
                        let isListening = (listeningAction == actionKey)
                        let bound = draftMap[actionKey] ?? KeymapDefaults.bindings[actionKey] ?? ""

                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(desc)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundColor(BasaraTheme.fg)
                                Text(psLabel)
                                    .font(.system(size: 11))
                                    .foregroundColor(BasaraTheme.muted)
                            }
                            Spacer()
                            Button {
                                startListening(for: actionKey)
                            } label: {
                                Text(isListening ? t.pressAKeyPrompt : formatDisplay(bound))
                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                    .foregroundColor(isListening ? .white : BasaraTheme.gold)
                                    .frame(width: 160)
                                    .padding(.vertical, 6)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(isListening ? BasaraTheme.crimson : BasaraTheme.panelElevated)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .stroke(isListening ? BasaraTheme.crimsonHover : BasaraTheme.border, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 8).fill(BasaraTheme.bg))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(BasaraTheme.border.opacity(0.75), lineWidth: 1))
                    }
                }
            }
            .frame(height: 360)

            HStack(spacing: 6) {
                Image(systemName: "info.circle")
                    .foregroundColor(BasaraTheme.muted)
                Text(t.wasdNotice)
                    .font(.system(size: 11.5))
                    .foregroundColor(BasaraTheme.muted)
            }

            Divider().background(BasaraTheme.border)

            HStack {
                Button(t.resetDefaultsButton) {
                    stopListening()
                    draftMap = KeymapDefaults.bindings
                    draftMouseCam = true
                    draftMouseSens = 100
                }
                .buttonStyle(BasaraSecondaryButtonStyle())

                Spacer()

                Button(t.cancelButton) {
                    stopListening()
                    dismiss()
                }
                .buttonStyle(BasaraSecondaryButtonStyle())

                Button(t.saveButton) {
                    stopListening()
                    engine.keymap = draftMap
                    engine.mouseCamera = draftMouseCam
                    engine.mouseSensitivity = Int(draftMouseSens)
                    engine.saveConfiguration()
                    dismiss()
                }
                .buttonStyle(BasaraSecondaryButtonStyle(accent: true))
            }
        }
        .padding(22)
        .frame(width: 650)
        .background(BasaraTheme.panel)
        .onAppear {
            var merged = KeymapDefaults.bindings
            for (k, v) in engine.keymap { merged[k] = v }
            draftMap = merged
            draftMouseCam = engine.mouseCamera
            draftMouseSens = Double(engine.mouseSensitivity)
        }
        .onDisappear {
            stopListening()
        }
    }

    private func formatDisplay(_ key: String) -> String {
        if key.isEmpty { return "None" }
        return key.count <= 3 ? key.uppercased() : key
    }

    private func startListening(for action: String) {
        stopListening()
        listeningAction = action
        // Delay slightly so the click that triggered this button isn't captured immediately.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            guard listeningAction == action else { return }
            eventMonitor = NSEvent.addLocalMonitorForEvents(
                matching: [.keyDown, .flagsChanged, .leftMouseDown, .rightMouseDown, .otherMouseDown]
            ) { event in
                guard let current = listeningAction else { return event }
                if let mapped = Self.sdlKeyName(from: event) {
                    draftMap[current] = mapped
                    stopListening()
                    return nil
                }
                return event
            }
        }
    }

    private func stopListening() {
        listeningAction = nil
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }

    private static func sdlKeyName(from event: NSEvent) -> String? {
        switch event.type {
        case .leftMouseDown:
            return "Mouse Left"
        case .rightMouseDown:
            return "Mouse Right"
        case .otherMouseDown:
            return event.buttonNumber == 2 ? "Mouse Middle" : "Mouse \(event.buttonNumber + 1)"
        case .flagsChanged:
            switch event.keyCode {
            case 56: return "Left Shift"
            case 60: return "Right Shift"
            case 59: return "Left Ctrl"
            case 62: return "Right Ctrl"
            case 58: return "Left Alt"
            case 61: return "Right Alt"
            case 57: return "CapsLock"
            default: return nil
            }
        case .keyDown:
            switch event.keyCode {
            case 36: return "Return"
            case 53: return "Escape"
            case 49: return "Space"
            case 51: return "Backspace"
            case 48: return "Tab"
            case 126: return "Up"
            case 125: return "Down"
            case 123: return "Left"
            case 124: return "Right"
            case 43: return "Comma"
            case 47: return "Period"
            case 44: return "Slash"
            case 41: return "Semicolon"
            case 27: return "Minus"
            case 24: return "Equals"
            case 122: return "F1"
            case 120: return "F2"
            case 99: return "F3"
            case 118: return "F4"
            case 96: return "F5"
            case 97: return "F6"
            case 98: return "F7"
            case 100: return "F8"
            case 101: return "F9"
            case 109: return "F10"
            case 103: return "F11"
            case 111: return "F12"
            default:
                if let chars = event.charactersIgnoringModifiers, !chars.isEmpty {
                    let ch = chars.uppercased()
                    if ch.count == 1 { return ch }
                }
                return nil
            }
        default:
            return nil
        }
    }
}
