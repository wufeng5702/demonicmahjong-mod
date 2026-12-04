[中文](README.md) | [English](README.en.md)

# DemonicMahjong Mods — BepInEx mods for Demonic Mahjong

A collection of **BepInEx 6 (IL2CPP, x64)** mods for *Demonic Mahjong* — score previews, input helpers, spirit-altar hints and inventory statistics.

> The score preview reads the game's own results but is **not guaranteed** to match the final settlement.

## Included mods

| Mod | Description | Details |
| --- | --- | --- |
| **ScorePreview**<br>[README.en.md](ScorePreview/README.en.md) | Live multi-line **score preview** in the top-left corner | `Score: base x fan x multiplier = estimated`; reads the score button, ting panel and settlement panel |
| **AutoContinue**<br>[README.en.md](AutoContinue/README.en.md) | Skips the "click once" steps | Announcement [Continue], Boss battle [Click Continue], random character roll speed-up, pre-battle hotkeys |
| **SLMenuTrigger**<br>[README.en.md](SLMenuTrigger/README.en.md) | Auto-pauses when the tile wall runs out and the player trails the Boss | Leaves time for Save/Load; enabled by default, configurable in `SLMenuTrigger.yml` |
| **LingPreview**<br>[README.en.md](LingPreview/README.en.md) | Shows **tile transformations** on the Spirit Altar | Xiang/Shu/Ma spirit per-tile comparison (e.g. `East Wind → West Wind`); Spirit Altar only |
| **BanLingYongLimit**<br>[README.en.md](BanLingYongLimit/README.en.md) | Raises the ban quota | Adds **10** to each unlocked curse rarity, configurable with `count` |
| **InventoryStats**<br>[README.en.md](InventoryStats/README.en.md) | Inventory and relic statistics HUD | Shows `total(negative)` for spirit/treasure tiles plus cursed relic count; bag-only by default |
| **Compatibility**<br>[README.en.md](Compatibility/README.en.md) | Startup compatibility patch (required for the DLC the Full Moon Fable update) | Prevents BepInEx from crashing on Unity 6.3 + HybridCLR; handled by the installer |

## Quick start

1. **Download** the latest source package: [**`DemonicMahjongMod.zip`**](https://github.com/wufeng5702/demonicmahjong-mod/releases/latest/download/DemonicMahjongMod.zip).
   You can also download a single compiled mod from its NexusMods page.

2. **Extract** it to any folder (a path without spaces or non-ASCII characters is recommended, e.g. `D:\`).

3. **Install**: open the extracted folder and double-click **`install_mods.bat`**. If Windows warns about an unknown publisher, choose "Run anyway". Enter the numbers of the mods you want (comma-separated, e.g. `1,2`) and press Enter.

The installer automatically detects the game directory, installs/upgrades BepInEx, installs the startup compatibility patch, checks and refreshes `interop\`, then compiles and installs the selected mods.
**No .NET SDK is required** — a compiler is bundled; a locally installed SDK is preferred when present.

> Installation runs a one-off headless launch check to make sure BepInEx and `interop\` are complete and up to date, then closes the checker. It never enters a match.
> The first `interop\` generation can take several minutes — let the check finish on its own. If it fails, follow the prompt to enter the main menu once manually.

## In game

- Mods go to `<GameFolder>\BepInEx\plugins\`; the compatibility patch goes to `<GameFolder>\BepInEx\patchers\`.
- Each mod creates `BepInEx\plugins\<Mod>.yml` on first run. Restart the game after editing.
- If a mod does nothing or shows wrong numbers, check its README "Troubleshooting" section and `<GameFolder>\BepInEx\LogOutput.log`.

### Linux (Proton)

BepInEx does not load by default on Linux — all mods silently fail. See [docs/linux-proton.md](docs/linux-proton.md) (Chinese).

## Uninstall

```bat
install_mods.bat -u                      :: remove installed mod DLLs and configs
install_mods.bat -u -RemoveBepInEx       :: also remove BepInEx and its prerequisites
```

Or delete `<GameFolder>\BepInEx\plugins\*.dll` (and the matching yml files) manually. The game itself is never modified.

## Check & update

In the installer menu choose **C** to check for updates or **U** to update installed mods. You can also run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File install_mods.ps1 -CheckUpdate
powershell -NoProfile -ExecutionPolicy Bypass -File install_mods.ps1 -Update
```

- Source packages are released on GitHub **Release**; only a `vX.Y.Z` tag triggers a build. Merging code alone does not publish a version.
- Mods are published individually on NexusMods: bump `<Mod>/GitVersion.cs` with `tools/set-mod-version.ps1 <Mod> <version>` and merge into `main`; `nexus.yml` only syncs mods whose version changed.
- After a game update, close the game and rerun `install_mods.bat`. BepInEx regenerates `interop\` when it is outdated.

## Bug reports

Please include:

1. **Mod version** from the startup log (e.g. `[SLMenuTrigger] v<version>`)
2. **Log file**: `<GameFolder>\BepInEx\LogOutput.log` (relevant section or the whole file)
3. **Reproduction steps**: what you did, expected result, actual result

## More documentation

- [Linux / Proton](docs/linux-proton.md) (Chinese)
- [Development & advanced topics](docs/development.md) (Chinese)
- [AGENTS.md](AGENTS.md) — architecture notes and caveats (Chinese)

## License

[MIT](LICENSE) © 2026 WuFeng
