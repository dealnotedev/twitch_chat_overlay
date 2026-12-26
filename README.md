<div align="center">

<img src="windows/runner/resources/app_icon.png" width="80" alt="Twitch Chat Overlay icon">

# Twitch Chat Overlay

### 🎮 Alt+Tab is a terrible dodge roll.

Keep your Twitch chat right where the action is.<br>
No second monitor. No switching windows. Just you, your game, and your chat.

**[⬇ Download for Windows](https://github.com/dealnotedev/twitch_chat_overlay/releases/latest/download/Release.zip)** · [What's new](https://github.com/dealnotedev/twitch_chat_overlay/releases/latest)

</div>

![DealnoteDev lunges with a sword outside a burning building in Hunt: Showdown. Twitch chat warns of a second hunter on the stairs.](docs/images/chat-overlay.png)

<sub>My Hunt: Showdown gameplay with sample chat. I lasted about one more second.</sub>

## 💜 Built for streamers

- **Stay in the game.** Click straight through chat.
- **Catch the raid.** Spot mentions, subs, Bits, and Channel Points redemptions.
- **Let chat cook.** Enable 7TV and BetterTTV alongside Twitch emotes.
- **Own your screen.** Tweak fonts, opacity, and how long messages stick around.
- **Keep chat off stream.** Hide the overlay from compatible capture apps.

## ⚡ Ready up

1. Unzip `Release.zip` and run `twitch_chat_overlay.exe` from the extracted folder.
2. Press `Ctrl+Shift+O`, select **Sign in with Twitch**, and confirm the code in your browser.
3. Drag your chat into place and resize it to fit your HUD.
4. Press `Ctrl+Shift+O` again to lock it. Game on.

## 🛠 Under the hood

| Category | Details |
|---|---|
| 🖥️ Platform | Windows x64 |
| ⚡ Rendering | Flutter + Skia · No WebView |
| 🔌 Twitch | EventSub WebSocket + Helix API |
| 🎮 Overlay | Native Win32 · Always on top · Click-through |
| 📦 Installation | Portable · Built-in updater |
| 🌍 Languages | English & Ukrainian |

[Developer documentation](docs/README.md) · [Changelog](CHANGELOG.md)
