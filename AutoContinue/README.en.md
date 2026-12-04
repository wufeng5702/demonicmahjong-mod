[中文](README.md) | [English](README.en.md)

# AutoContinue — Skip Waiting Steps Automatically

Automatically clicks the in-game buttons that are just waiting for a player click, cutting down on repetitive input. Announcement continue, Boss-battle continue, and pre-battle panel shortcuts are on by default; auto-continue after results and random-mode scroll acceleration are off by default.

## Features

| Situation | Default behavior | Config keys |
|-----------|------------------|-------------|
| Startup announcement | Auto-click 【Continue】 after a 2-second delay | `announce_enabled` / `announce_delay` |
| Boss battle loading | Auto-click 【Click to Continue】 after a 1-second delay | `battle_enabled` / `battle_delay` |
| Match results | Disabled by default, 5-second delay | `result_enabled` / `result_delay` |
| Random-mode character scroll | Disabled by default; when enabled, shortens the scroll to 0.05 s | `random_scroll_enabled` / `random_scroll_time` |
| Jump straight to a random character on the pre-battle panel | Enabled by default, ↑/↓ | `random_jump_enabled` / `random_jump_key` |
| Start the game from the pre-battle panel | Enabled by default, Space | `start_game_enabled` / `start_game_key` |

The pre-battle shortcuts only work on the pre-battle panel: ↑/↓ act like clicking a random character card (through the game's own selection path), and Space acts like clicking 【Start Game】. Separate key names with commas; matching is case-insensitive. You can use new Input System `Key` names (e.g. `UpArrow`, `Space`, `Digit1`) or `Mouse0`–`Mouse4` (`0` left button, `1` right button, `2` middle button, `3` back side button, `4` forward side button). Invalid names produce a warning in the log and are skipped.

## Configuration

`BepInEx\plugins\AutoContinue.yml` (generated on first run; restart the game after editing):

```yaml
announce_enabled: true
announce_delay: 2.0

battle_enabled: true
battle_delay: 1.0

result_enabled: false
result_delay: 5.0

random_scroll_enabled: false
random_scroll_time: 0.05

random_jump_enabled: true
random_jump_key: UpArrow,DownArrow
start_game_enabled: true
start_game_key: Space
```

## Installation & Dependencies

- Requires **BepInEx 6 (IL2CPP, x64)**; `be.791` or newer recommended.
- Put `AutoContinue.dll` in `BepInEx\plugins\`.
- The Full Moon Fable edition also requires the separately released **Compatibility** startup patch: put `DemonicMahjong.Compatibility.dll` in `BepInEx\patchers\`.
- No known conflicts with `ScorePreview`, `SLMenuTrigger`, or other mods from this repository.

## Troubleshooting

```
[AutoContinue] v<version> loaded
AutoContinue cfg: announce=True/d=2 battle=True/d=1 result=False/d=5 ...
AutoContinue: clicked Battle btn=... text=[点击继续]
AutoContinue: prewar jump -> random card index=9/9
```

If `AutoContinue: clicked ...` never appears in the log, the buttons in that game version may not be `UnityEngine.UI.Button` (a custom click component). In that case, use the EventSystem or call the panel method directly.

## Uninstall

Delete `BepInEx\plugins\AutoContinue.dll` and `AutoContinue.yml`.

## Source & Feedback

- [GitHub repository](https://github.com/wufeng5702/demonicmahjong-mod)
- [Report an issue](https://github.com/wufeng5702/demonicmahjong-mod/issues)
