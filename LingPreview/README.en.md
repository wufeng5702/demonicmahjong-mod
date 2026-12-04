[中文](README.md) | [English](README.en.md)

# LingPreview — Spirit Tile Preview on the Spirit Altar

When attaching a tile spirit at the **Spirit Altar**, a floating panel tells you directly "what this spirit will turn the tile into" — no mental math needed.

![Tile spirit transformation preview at the Spirit Altar](https://raw.githubusercontent.com/wufeng5702/demonicmahjong-mod/main/assets/images/505f3350cb719dbd48a1b74a1cbc718ddb97f871fd8d151b26700360f43e8486.jpg)

```
象灵   确认 1/1
数字 +2 循环（数牌/风牌/三元牌；数牌 9→2）
数牌    1→3 | 2→4 | 3→5 | 4→6 | 5→7 …
风牌    东风→西风 | 南风→北风 | …
三元牌  红中→发财 | 白板→红中 | …
▶ 北风  →  南风
```

**Shown only while the Spirit Altar UI is open** — it never appears in other screens (including during matches). It covers the Spirit Altar GameEvent node on the map (including free spirit-attachment chances granted by Wei Zheng / Jade Rabbit passives, etc.); it does **not** cover the **Tile Worktable** in the bag (a separate UI). It only reads game state and never changes game data.

## Supported Tile Spirits

| Spirit | Rule | Applies to |
|--------|------|------------|
| **Elephant Spirit (象灵)** | +2 to the number (1-based wrap: 8万→1万, 9万→2万) | Number tiles / wind tiles / dragon tiles |
| **Rat Spirit (鼠灵)** | −2 to the number (1-based wrap: 1→8, 2→9) | Number tiles / wind tiles / dragon tiles |
| **Horse Spirit (马灵)** | Swap adjacent pairs: 1↔2, 3↔4, 5↔6, 7↔8, 9→8 | Number tiles only; no effect on winds/dragons |

The Elephant/Rat offsets come from the game's own `numberDiff`, so they follow the game if its values change; the Horse rule is hard-coded. Other spirits (Wan/Tong/Suo/Feng/Shan/Shun/Hu/Gui/Long Ling, etc.) only show the game's built-in description text rather than an expanded per-tile list — random spirits' results depend on the tile wall / hand, so a preview would be meaningless.

## Configuration

`BepInEx\plugins\LingPreview.yml` (generated on first run; restart the game after editing):

```yaml
enabled: true    # whether to show the preview panel
fontsize: 18     # font size
linespacing: 10  # line spacing; larger = looser
xoffset: 0.5     # horizontal anchor = screen width × ratio (0.5 = centered)
yoffset: 0.0     # vertical anchor = screen height × ratio (0 = top)
detail: full     # full = complete mapping table; brief = one-line summary + current tile
debug: false     # true = log diagnostics
```

Anchors use ratios, so there's no need to readjust when changing resolution or switching to windowed mode. Example of `detail: brief`:

```
鼠灵  确认 1/1
数字 -2 循环（数牌/风牌/三元牌；数牌 9→7）
▶ 白板  →  发财
```

## Installation & Dependencies

- Requires **BepInEx 6 (IL2CPP, x64)**; `be.791` or newer recommended.
- Put `LingPreview.dll` in `BepInEx\plugins\`.
- The Full Moon Fable edition also requires the separately released **Compatibility** startup patch: put `DemonicMahjong.Compatibility.dll` in `BepInEx\patchers\`.
- Do not put it in `Custom/Mods`; that is a game SDK directory, not a BepInEx plugin folder.

## Troubleshooting

```
[LingPreview] v<version> loaded
LingPanel active xoffset=0.5 yoffset=0 fontsize=18 detail=full
ling -> 象灵 … | ▶ 北风  →  南风
```

If the panel doesn't appear, first check the `[probe] state ...` line with `debug: true`: it lists four flags — "node running / controller in scene / UI visible / not hidden and not finished" — along with the currently recognized spirit and selected tile. The panel appears about 0.15 s after the Spirit Altar opens (the polling interval), not instantly.

## Uninstall

Delete `BepInEx\plugins\LingPreview.dll` and `LingPreview.yml`.

## Source & Feedback

- [GitHub repository](https://github.com/wufeng5702/demonicmahjong-mod)
- [Report an issue](https://github.com/wufeng5702/demonicmahjong-mod/issues)
