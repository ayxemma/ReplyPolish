import SwiftUI

struct KeyboardView: View {
    @ObservedObject var model: KeyboardModel
    let actions: KeyboardActions

    private let columns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

    var body: some View {
        VStack(spacing: 8) {
            statusBar

            if !model.fullAccess {
                notice("Turn on Allow Full Access:\nSettings → General → Keyboard → Keyboards → Rewrite.")
            } else if !model.hasKey {
                HStack(spacing: 8) {
                    notice("No API key yet. Copy it, then tap Paste key.")
                    KeyButton(title: "Paste key", prominent: true, action: actions.pasteKey)
                        .frame(width: 100)
                }
            } else if model.contextReady {
                contextNotice
            }

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(Tone.allCases) { tone in
                    KeyButton(title: tone.label, prominent: true) { actions.rewrite(tone) }
                        .disabled(model.busy)
                }
            }

            HStack(spacing: 8) {
                if model.showGlobe {
                    KeyButton(systemImage: "globe", action: actions.nextKeyboard)
                        .frame(width: 52)
                }
                KeyButton(title: "Undo", action: actions.undo)
                    .disabled(!model.canUndo || model.busy)
                KeyButton(systemImage: "delete.left", action: actions.deleteBackward)
                    .frame(width: 60)
                KeyButton(title: "Send 发送", prominent: true, action: actions.send)
                    .disabled(model.busy)
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var statusBar: some View {
        HStack(spacing: 6) {
            if model.busy { ProgressView().controlSize(.small) }
            Text(model.status)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
        .frame(minHeight: 28)
    }

    private var contextNotice: some View {
        HStack(spacing: 6) {
            Image(systemName: "doc.on.clipboard")
            Text("Copied text will be used as context 复制内容作为上下文")
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            Button(action: actions.dismissContext) {
                Image(systemName: "xmark.circle.fill")
                    .frame(width: 32, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Don't use copied text")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    private func notice(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.orange)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct KeyButton: View {
    var title: String? = nil
    var systemImage: String? = nil
    var prominent = false
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Group {
                if let systemImage {
                    Image(systemName: systemImage)
                } else {
                    Text(title ?? "").lineLimit(1).minimumScaleFactor(0.7)
                }
            }
            .font(.system(size: 16, weight: prominent ? .semibold : .regular))
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(prominent ? Color.accentColor.opacity(0.15) : Color(.systemBackground))
                    .shadow(color: .black.opacity(0.2), radius: 0, y: 1)
            )
            .foregroundStyle(prominent ? Color.accentColor : Color.primary)
            .opacity(isEnabled ? 1 : 0.4)
        }
        .buttonStyle(.plain)
    }
}
