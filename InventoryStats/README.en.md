[中文](README.md) | [English](README.en.md)

# InventoryStats — Inventory & Relic Stats

Displays three totals on the left side of the screen, hidden by default until you open the bag / map:

- **Mind Spirits + Tile Spirits**: `18(8)` means 18 tile types in your deck permanently carry a Mind Spirit or Tile Spirit, 8 of which are Mind Spirits.
- **Treasure Tiles + Cursed Tiles**: `12(3)` means 12 tile types permanently carry a Treasure Tile, 3 of which are cursed tiles.
- **Cursed Relics**: the number of relics you currently hold that have the "Curse" tag.

When a single tile type has both a Tile Spirit and a Treasure Tile, it counts in both totals; temporary attachments are not counted; duplicate relics are counted per copy.

## Configuration

`BepInEx\plugins\InventoryStats.yml` (generated on first run; restart the game after editing):

```yaml
display: bag     # bag = show only in bag/map; always = always visible on the map and table during a run, hidden in the lobby
yoffset: 0       # position along the left edge, from bottom to top: 0 = bottom-left, 0.5 = middle-left, 1 = top-left
fontsize: 24     # font size, 8–96
```

If the window is too small, the HUD scales down proportionally to keep all three lines visible. Missing keys in older configs use their default values.

## Installation & Dependencies

- Requires **BepInEx 6 (IL2CPP, x64)**; `be.791` or newer is recommended.
- Place `InventoryStats.dll` in `BepInEx\plugins\`.
- The Full Moon Fable version also needs the separately released **Compatibility** startup patch: place `DemonicMahjong.Compatibility.dll` in `BepInEx\patchers\`.
- No known conflicts with other mods in this repository.

## Troubleshooting

The startup log should contain:

```
[InventoryStats] v<version> loaded, display=bag
```

If a count looks wrong, first check the counting rules: only permanent attachments count, temporary ones do not; relics count per copy held.

## Uninstall

Delete `BepInEx\plugins\InventoryStats.dll` and `InventoryStats.yml`.

## Source & Feedback

- [GitHub Repository](https://github.com/wufeng5702/demonicmahjong-mod)
- [Report an Issue](https://github.com/wufeng5702/demonicmahjong-mod/issues)
