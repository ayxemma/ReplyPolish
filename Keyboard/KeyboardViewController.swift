import SwiftUI
import UIKit

final class KeyboardModel: ObservableObject {
    @Published var status = "Type your message, then tap a style."
    @Published var busy = false
    @Published var canUndo = false
    @Published var hasKey = false
    @Published var fullAccess = true
    @Published var showGlobe = true
    /// True when copied text is waiting to be used as context.
    @Published var contextReady = false
}

struct KeyboardActions {
    let rewrite: (Tone) -> Void
    let undo: () -> Void
    let deleteBackward: () -> Void
    let send: () -> Void
    let nextKeyboard: () -> Void
    let pasteKey: () -> Void
    let dismissContext: () -> Void
}

final class KeyboardViewController: UIInputViewController {
    private let model = KeyboardModel()
    /// The user's own text before the first rewrite, for Undo.
    private var original: String?
    /// The last text this keyboard put in the box.
    private var lastResult: String?

    override func viewDidLoad() {
        super.viewDidLoad()
        let actions = KeyboardActions(
            rewrite: { [weak self] tone in self?.rewrite(tone) },
            undo: { [weak self] in self?.undo() },
            deleteBackward: { [weak self] in self?.textDocumentProxy.deleteBackward() },
            send: { [weak self] in self?.send() },
            nextKeyboard: { [weak self] in self?.advanceToNextInputMode() },
            pasteKey: { [weak self] in self?.pasteKey() },
            dismissContext: { [weak self] in self?.dismissContext() }
        )
        let host = UIHostingController(rootView: KeyboardView(model: model, actions: actions))
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(host)
        view.addSubview(host.view)
        host.didMove(toParent: self)

        let height = host.view.heightAnchor.constraint(equalToConstant: 260)
        height.priority = UILayoutPriority(999)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            height,
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refresh()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        model.showGlobe = needsInputModeSwitchKey
        checkClipboard()
    }

    private func refresh() {
        model.fullAccess = hasFullAccess
        model.hasKey = !RewriteSettings.load().apiKey.isEmpty
        model.showGlobe = needsInputModeSwitchKey
        checkClipboard()
    }

    // MARK: - Clipboard context

    /// Copied text counts as context for this long after the keyboard first sees it.
    static let contextLifetime: TimeInterval = 15 * 60
    static let contextMaxLength = 2000

    /// Checks whether there is fresh copied text, without reading it.
    private func checkClipboard() {
        let pb = UIPasteboard.general
        let d = SharedDefaults.store
        let count = pb.changeCount
        guard hasFullAccess, count != 0, pb.hasStrings,
              count != d.integer(forKey: SettingsKey.contextDoneCount) else {
            model.contextReady = false
            return
        }
        if d.integer(forKey: SettingsKey.contextSeenCount) != count {
            d.set(count, forKey: SettingsKey.contextSeenCount)
            d.set(Date().timeIntervalSince1970, forKey: SettingsKey.contextSeenAt)
        }
        let age = Date().timeIntervalSince1970 - d.double(forKey: SettingsKey.contextSeenAt)
        model.contextReady = age < Self.contextLifetime
    }

    /// Reads the copied text to use as context, or nil if there is none worth using.
    private func readContext(draft: String) -> String? {
        checkClipboard()
        guard model.contextReady else { return nil }
        let raw = (UIPasteboard.general.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let skip: Set<String> = [
            draft.trimmingCharacters(in: .whitespacesAndNewlines),
            original ?? "", lastResult ?? "", RewriteSettings.load().apiKey,
        ]
        guard !raw.isEmpty, !raw.hasPrefix("sk-"), !skip.contains(raw) else {
            dismissContext()
            return nil
        }
        return raw.count > Self.contextMaxLength ? String(raw.suffix(Self.contextMaxLength)) : raw
    }

    /// Stops using the current copied text as context.
    private func dismissContext() {
        SharedDefaults.store.set(UIPasteboard.general.changeCount, forKey: SettingsKey.contextDoneCount)
        model.contextReady = false
    }

    // MARK: - Actions

    private func rewrite(_ tone: Tone) {
        guard !model.busy else { return }
        refresh()
        guard model.fullAccess else {
            model.status = "Turn on Allow Full Access first."
            return
        }
        Task { @MainActor in
            let text = await readAllText()
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                model.status = "Type a message first."
                return
            }
            let context = readContext(draft: text)
            model.busy = true
            model.status = context == nil ? "Rewriting…" : "Rewriting with your copied message…"
            defer { model.busy = false }
            do {
                let result = try await RewriteClient.rewrite(text, tone: tone, context: context)
                // Keep the user's own words for Undo, even after several rewrites in a row.
                if original == nil || text != lastResult { original = text }
                await replaceAll(with: result)
                lastResult = result
                model.canUndo = true
                model.status = context == nil
                    ? "Done. Check it, then tap Send."
                    : "Done, using your copied message. Check it, then tap Send."
            } catch {
                model.status = error.localizedDescription
            }
        }
    }

    private func undo() {
        guard let original, !model.busy else { return }
        Task { @MainActor in
            await replaceAll(with: original)
            self.original = nil
            lastResult = nil
            model.canUndo = false
            model.status = "Back to your original text."
        }
    }

    private func send() {
        textDocumentProxy.insertText("\n")
        // The copied message was for this reply only.
        if model.contextReady { dismissContext() }
        original = nil
        lastResult = nil
        model.canUndo = false
    }

    private func pasteKey() {
        let key = (UIPasteboard.general.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty, !key.contains(" ") else {
            model.status = "Copy your API key first, then tap Paste key."
            return
        }
        SharedDefaults.store.set(key, forKey: SettingsKey.apiKey)
        dismissContext()
        refresh()
        model.status = "API key saved."
    }

    // MARK: - Reading and replacing the text box

    private func pause() async {
        try? await Task.sleep(nanoseconds: 60_000_000)
    }

    /// Moves the cursor to the end of the text box.
    @MainActor private func moveToEnd() async {
        let proxy = textDocumentProxy
        var rounds = 0
        while let after = proxy.documentContextAfterInput, !after.isEmpty, rounds < 30 {
            proxy.adjustTextPosition(byCharacterOffset: after.utf16.count)
            rounds += 1
            await pause()
        }
    }

    /// Reads everything in the text box without changing it.
    @MainActor private func readAllText() async -> String {
        let proxy = textDocumentProxy
        await moveToEnd()
        // Some apps only give part of the text at a time, so step backwards in pieces.
        var collected = ""
        var moved = 0
        var rounds = 0
        while let before = proxy.documentContextBeforeInput, !before.isEmpty, rounds < 30 {
            collected = before + collected
            let step = before.utf16.count
            proxy.adjustTextPosition(byCharacterOffset: -step)
            moved += step
            rounds += 1
            await pause()
        }
        if moved > 0 {
            proxy.adjustTextPosition(byCharacterOffset: moved)
            await pause()
        }
        await moveToEnd()
        return collected
    }

    /// Clears the text box and puts in new text.
    @MainActor private func replaceAll(with newText: String) async {
        let proxy = textDocumentProxy
        await moveToEnd()
        var rounds = 0
        while let before = proxy.documentContextBeforeInput, !before.isEmpty, rounds < 60 {
            for _ in 0..<before.count { proxy.deleteBackward() }
            rounds += 1
            await pause()
        }
        proxy.insertText(newText)
    }
}
