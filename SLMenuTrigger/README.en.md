[中文](README.md) | [English](README.en.md)

# SLMenuTrigger — Auto-Pause (SL Aid)

When the tile wall runs out, automatically compares the player's score with the Boss's. If the player is behind, the game pauses to give you time to save/load (SL) or rethink your strategy.

![Auto-pause when the tile wall runs out](https://raw.githubusercontent.com/wufeng5702/demonicmahjong-mod/main/assets/images/6fcb8624e9e0cfba0f87a12d11ac5a71532fbb5c7595a18ee3230afa25fd7744.jpg)

## Behavior

1. During a normal match, when the deck reaches `0`, read both sides' scores automatically.
2. Player score < Boss score → freeze the game (`Time.timeScale = 0`) and show "Your score is behind; the game is paused. Press ESC to open the menu…" in the center of the screen.
3. Press `ESC` to open the menu and check scores / plan a strategy; closing the menu resumes the game and starts a 2-second cooldown to avoid repeated triggers.

> **Note on "selling points" strategies**: If you deliberately lose points to trigger relic or spirit-puppet effects, the pause will interrupt your operation. Just press `ESC` to open and then close the menu; it won't trigger again during the 2-second cooldown.

The pause only changes `Time.timeScale` and creates no custom UI, so it is fully compatible with the game's own menu. There are three resume paths: closing the menu, disabling/uninstalling the mod, and a component-destroy fallback. The fallback only restores `timeScale` if it still equals the value this mod set, so it never overrides the game's own speed settings.

## Configuration

`BepInEx\plugins\SLMenuTrigger.yml` (generated on first run; restart the game after editing):

```yaml
enabled: true    # false = disable auto-pause
fontsize: 24     # on-screen message font size
```

## Installation & Dependencies

- Requires **BepInEx 6 (IL2CPP, x64)**; `be.791` or newer recommended.
- Put `SLMenuTrigger.dll` in `BepInEx\plugins\`.
- The Full Moon Fable edition also requires the separately released **Compatibility** startup patch: put `DemonicMahjong.Compatibility.dll` in `BepInEx\patchers\`.
- No known conflicts with `ScorePreview`, `AutoContinue`, or other mods from this repository.

## Troubleshooting

```
[SLMenuTrigger] v<version> loaded
SLMenuTrigger cfg: enabled=True fontsize=24
牌堆耗尽! Player 1254 < Boss 5113. Pausing. TimeScale=0
Game resumed by other means. Restored TimeScale=1. Cooldown 2s.
```

If the game UI paths change in a future update, the constants (`PlayerPath` / `AiPath` / `DeckPath` / `BossDeckPath`) may need adjusting.

## Uninstall

Delete `BepInEx\plugins\SLMenuTrigger.dll` and `SLMenuTrigger.yml`. The mod automatically restores `TimeScale=1` when uninstalled.

## Source & Feedback

- [GitHub repository](https://github.com/wufeng5702/demonicmahjong-mod)
- [Report an issue](https://github.com/wufeng5702/demonicmahjong-mod/issues)
