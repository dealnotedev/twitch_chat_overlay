# README previews

Both previews use the app's `ChatPanel` widget. The gameplay comes from
DealnoteDev's own recording of *Hunt: Showdown*. The viewer names, messages,
counts, and channel events are fictional examples written for this moment.

- [Gameplay preview](chat-overlay.png) centers click-through chat vertically
  along the right edge. The [source frame](sources/hunt-showdown.jpg)
  comes from 00:20.033 of the December 2, 2026 clip recorded at 01:49:15.
  The original 4K frame was scaled to 1920 × 1080. The game art belongs to Crytek.
- [Chat close-up](chat-highlights.png) shows the interactive panel with a
  subscription, a highlighted message, a Channel Points redemption, a raid,
  and the message composer.

## Regenerating the previews

Run this command from the repository root.

```powershell
flutter test tool/readme_previews.dart
```

The [renderer](../../tool/readme_previews.dart) runs outside the normal test suite.
It uses the bundled Inter fonts, English localization, and local images. It runs
offline without credentials and checks that all messages fit in the visible
chat area. After changing chat widgets, regenerate and inspect both images
before committing them.

## Twitch assets

These unmodified Twitch CDN images illustrate how the app renders chat.
They remain the property of their respective owners.

| Local fixture | Content | Original source |
| --- | --- | --- |
| `sources/kappa.png` | Kappa emote, ID 25 | [Twitch CDN](https://static-cdn.jtvnw.net/emoticons/v2/25/static/dark/2.0) |
| `sources/lul.png` | LUL emote, ID 425618 | [Twitch CDN](https://static-cdn.jtvnw.net/emoticons/v2/425618/static/dark/2.0) |
| `sources/moderator.png` | Moderator badge | [Twitch CDN](https://static-cdn.jtvnw.net/badges/v1/3267646d-33f0-4b17-b3df-f923a41db1d0/2) |
