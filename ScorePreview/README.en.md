[中文](README.md) | [English](README.en.md)

# ScorePreview — Score Preview

Shows the **estimated score** in the top-left corner during a match. It reads the game's own results directly and does not modify game logic.

![Score preview HUD during a match](https://raw.githubusercontent.com/wufeng5702/demonicmahjong-mod/main/assets/images/8d38e5136841cd22a86ea27e9b6f3efdc06fcedd8cc986d900a977d020e821a8.jpg)

```
计分: 底分 x 番数 x 倍率 = 预计分     (shown when the Claim Score button is available; mirrors the real settlement once the score panel opens)
和牌1/2/3: 底分 x 番数 x 倍率 = 预计分 (shown when listening; top 3 by score, smallest first)
```

## Features

- **No fan guessing**: Score fan values are read from the game UI; win-hand fan values primarily come from the tenpai hook that reuses the game's own settlement result, with the tenpai panel's `FanNum` as fallback.
- **Exact base score**: Prefers `PlayerRoundStatistics` buff data; the UI's `K`/`M` abbreviated text is only a fallback.
- **Live multiplier**: Prefers the player's individual multiplier text.
- **Settlement mirror**: Once the score panel opens, the score line mirrors the real settlement numbers directly.
- **Movable HUD**: The position adjusts by a fraction of the screen height, so it stays correct at different resolutions.

The "Win 1/2/3" lines come from the same tenpai hook, sorted by **fan × multiplier ascending** and limited to the top three. The display order is therefore "cheapest first", not by fan pattern or number of waits.

## Configuration

`BepInEx\plugins\ScorePreview.yml` (generated on first run; restart the game after editing):

```yaml
yoffset: 0.1    # HUD downward offset = screen height × this ratio
fontsize: 24    # font size
debug: false    # true = log diagnostics (enable when tracking down reading issues)
```

## Installation & Dependencies

- Requires **BepInEx 6 (IL2CPP, x64)**; `be.791` or newer recommended.
- Put `ScorePreview.dll` in `BepInEx\plugins\`.
- The Full Moon Fable edition also requires the separately released **Compatibility** startup patch: put `DemonicMahjong.Compatibility.dll` in `BepInEx\patchers\` (otherwise startup may crash).
- No known conflicts with other mods from this repository.

## Troubleshooting

Check `BepInEx\LogOutput.log`:

```
[ScorePreview] v<version> loaded
ScoreHud active yoffset=0.1 fontsize=24 debug=False
Diag: uiFanMin=15 from [15,16]        # win fan taken from the tenpai panel
hud -> 计分: 150 x 6 x 2.25 = 2025 ...
```

If `计分:` shows `--` for a long time, enable `debug` and check the `[diag]` / `[scene]` / `[deep]` logs. Settlement numbers animate, so the score line is only trusted after the numbers settle; during the animation it may briefly show `x 0`.

## Uninstall

Delete `BepInEx\plugins\ScorePreview.dll` and `ScorePreview.yml`. The Compatibility patch is a separately released mod — uninstall it separately if needed.

## Source & Feedback

- [GitHub repository](https://github.com/wufeng5702/demonicmahjong-mod)
- [Report an issue](https://github.com/wufeng5702/demonicmahjong-mod/issues)
