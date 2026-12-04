[中文](README.md) | [English](README.en.md)

# BanLingYongLimit — Increased Ban Quota

Adds 10 extra ban slots to each of the four unlocked ban-spell rarities: effective quota = in-game base quota + `count`. With maxed-out talents, the defaults become Common **40**, Rare **45**, Epic **40**, and Legendary **19**.

![Ban settings in the collection screen](https://raw.githubusercontent.com/wufeng5702/demonicmahjong-mod/main/assets/images/e5fa339e348a620aa8889842b4fcc38eea6aaa76ca66b68107ff141c71e0f360.jpg)

## Usage

1. Open the ban settings in the collection screen; each unlocked rarity should show its base quota + `count`.
2. Select the spirits you want to ban and save the scheme.
3. **Select your newly saved custom scheme before starting a run** — the character's recommended scheme does not automatically use the extra quota.

Other notes:

- A ban spell must be at least level 1 for this to take effect; rarities with a base quota of 0 stay at 0.
- The quota is the selectable limit per rarity; how many you can actually pick depends on which spirits are unlocked.
- The talent detail page still shows the original talent parameters; the effective quota is what appears in the collection / pre-match settings.
- After lowering `count` or disabling the mod, existing schemes and the current run's ban list are not trimmed automatically — remove and re-save them manually in the collection screen.

## Configuration

`BepInEx\plugins\BanLingYongLimit.yml` (restart the game after editing):

```yaml
enabled: true
count: 10      # extra quota per rarity; negative values are treated as 0, 0 = use the base quota
```

Non-integer values or values out of integer range fall back to `10`; the sum is capped at `int.MaxValue` and cannot overflow. The extra quota scales with the base quota as talents are upgraded.

## Installation & Dependencies

- Requires **BepInEx 6 (IL2CPP, x64)**; `be.791` or newer is recommended.
- Place `BanLingYongLimit.dll` in `BepInEx\plugins\`.
- The Full Moon Fable version also needs the separately released **Compatibility** startup patch: place `DemonicMahjong.Compatibility.dll` in `BepInEx\patchers\`.

## Troubleshooting

```
BanLingYongLimit cfg: enabled=True count=10 (extra quota; unlocked talents only)
harmony patches applied
BanLingYongLimit: BanLingYong1 quota 30 -> 40
```

The last type of log line is emitted once when an unlocked quota is first found for each rarity. Things to verify: the quota shows base quota + `count`, no more can be added once full, unbanning works normally, and the scheme is still available after saving and restarting.

## Uninstall

Delete `BepInEx\plugins\BanLingYongLimit.dll` and `BanLingYongLimit.yml`.

## Source & Feedback

- [GitHub Repository](https://github.com/wufeng5702/demonicmahjong-mod)
- [Report an Issue](https://github.com/wufeng5702/demonicmahjong-mod/issues)
