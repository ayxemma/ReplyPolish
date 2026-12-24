# ReplyPolish

**An iPhone keyboard that rewrites your message with AI, right in the text box, before you send it.**

Type a reply in WeChat (or any app), switch to the ReplyPolish keyboard, and tap a style. The keyboard reads what you typed, sends it to an AI model, and replaces the text in place. There's no copying and pasting between apps.

## What it does

- **Four styles:** Polish 润色, Friendly 友好, Polite 礼貌, Shorter 精简.
- **Keeps your meaning:** the prompt tells the model to stay close to your own words. It must not add new ideas, facts or promises.
- **Keeps your language:** Chinese stays Chinese, English stays English, mixed stays mixed.
- **Reply with context:** copy the message you're answering, and the AI uses it to make your reply fit. It still only rewrites your words.
- **Undo:** puts your original text back with one tap.
- **Send button:** sends the message without switching keyboards.
- **Bring your own AI:** works with any OpenAI-compatible API. Presets for OpenAI, DeepSeek and Qwen (the last two work in mainland China without a VPN).

## How it works

- A SwiftUI **settings app** where you choose the AI service, model and API key, and try a rewrite.
- A **custom keyboard extension** that reads the text box through `textDocumentProxy`, calls `/chat/completions`, and writes the result back.
- The app and keyboard share settings through an **App Group**.
- No server of its own. The keyboard talks straight to the AI service you choose.

## Privacy

- Your API key is stored only on your phone, in the App Group's settings. It is not in this repository.
- The text you rewrite, and any copied context, is sent to the AI service you picked. Nothing else is sent.
- The keyboard needs **Allow Full Access** to reach the internet. iOS requires this for any keyboard that makes network calls.

## Requirements

- iPhone with iOS 17 or later.
- A Mac with Xcode, and an Apple developer account. A free account works, but the app then expires after 7 days. A paid account lasts a year.
- An API key from OpenAI, DeepSeek, Qwen or another OpenAI-compatible service. Normal use costs a few cents a month.

## Build it yourself

1. Open `Rewrite.xcodeproj` in Xcode.
2. For both targets (**Rewrite** and **RewriteKeyboard**), open **Signing & Capabilities** and pick your own **Team**.
3. Change the bundle IDs (`com.rewritekb.a7f3.app` and `com.rewritekb.a7f3.app.keyboard`) to your own, for example `com.yourname.replypolish.app` and `com.yourname.replypolish.app.keyboard`.
4. Change the App Group `group.com.rewritekb.a7f3` to your own, in both entitlements files and in `Shared/RewriteSettings.swift` (`AppConfig.appGroup`).

## Install on your iPhone

1. Plug the iPhone into the Mac and unlock it.
2. At the top of Xcode, pick the **Rewrite** scheme and your iPhone.
3. Press **Run** (▶).
4. The first time only: if the phone says "Untrusted Developer", go to
   **Settings → General → VPN & Device Management**, tap your developer account, then tap **Trust**.

## Turn on the keyboard

1. **Settings → General → Keyboard → Keyboards → Add New Keyboard → Rewrite**.
2. Tap **Rewrite** in the list and turn on **Allow Full Access**. The keyboard needs this to reach the AI.

## Add your AI key

Open the **Rewrite** app:

| Service | Works in mainland China | Where to get a key |
|---|---|---|
| OpenAI (ChatGPT) | Needs a VPN | platform.openai.com → API keys |
| DeepSeek | Yes | platform.deepseek.com → API keys |
| Qwen / Alibaba | Yes | bailian.console.aliyun.com → API-KEY |

Paste the key, then use **4. Try it** to check that it works.
If the model name is rejected, change it to one your account lists.

## Use it in WeChat

1. Type your reply with your normal keyboard (pinyin works as usual).
2. Tap 🌐 (bottom left) to switch to **Rewrite**.
3. Tap **Polish 润色**, **Friendly 友好**, **Polite 礼貌** or **Shorter 精简**.
4. Check the new text. Tap **Undo** to get your own words back.
5. Tap **Send 发送**, or switch back with 🌐 and send as usual.

### Reply with context

1. Long-press the message you are replying to and tap **Copy**.
2. The keyboard shows "Copied text will be used as context". Tap ✕ to skip it.
3. Tap a style. The AI reads the copied message so your reply fits it.
4. If iOS asks "Rewrite would like to paste", tap **Allow Paste**. To stop the question, go to Settings → Apps → Rewrite → Paste from Other Apps → **Allow**, if that setting is there.

Copied text is used for one reply (until **Send 发送**) and for at most 15 minutes.

## Files

- `App/` – the settings app.
- `Keyboard/` – the keyboard: reads the text box, calls the AI, replaces the text.
- `Shared/` – settings and the AI request, used by both.
- `Config/` – Info.plist and entitlements (shared App Group `group.com.rewritekb.a7f3`).

## License

MIT. See [LICENSE](LICENSE).
