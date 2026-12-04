[中文](README.md) | [English](README.en.md)

# DemonicMahjong Compatibility — Startup Compatibility Patch

Fixes a startup crash in the **DLC the Full Moon Fable** version of *Demonic Mahjong* that occurs even with BepInEx installed alone. It is a BepInEx **Preloader patch** (not a regular plugin) and must take effect before plugins are loaded.

## Symptoms

Under Unity `6000.3.21f1` / IL2CPP metadata v39 / HybridCLR, the game may crash on startup even with no plugins installed:

```text
MetadataCache_GetTypeInfoFromTypeDefinitionIndex_Hook.Hook(Int32)
Class_FromName_Hook.Hook(...)
IL2CPPChainloader.SetupUnityLogging()
```

HybridCLR changed the type-handle path, and Il2CppInterop 1.5.3's xref traversal mistakes a handle for an integer-index function. The hook then truncates the native pointer, causing the crash.

## Scope

The patch only removes the installation call for that one hook inside `InjectorHelpers.Setup` during the Preloader's `Finalizer()`. All other injection paths and Harmony functionality are unchanged; no framework DLLs are replaced and no game files are modified.

It only applies under **Unity 6.3 + `ScriptingAssemblies.json` containing `HybridCLR.Runtime.dll` + Il2CppInterop 1.5.3**. It is not applied in normal runtime or future versions, and it refuses to guess when the target IL structure does not match. The `Class::Init ... using a substitute` warning in the startup log is unrelated to this crash; no other native hooks were changed to eliminate it.

## Installation & Dependencies

- Requires **BepInEx 6 (IL2CPP, x64)**; `be.791` or newer is recommended.
- Place `DemonicMahjong.Compatibility.dll` in **`BepInEx\patchers\`** (not `plugins\`).
- Other mods for the DLC the Full Moon Fable version should list this mod as a **Requirement** so users see a prompt when installing those mods.
- Do not place it in `Custom/Mods` — that is a game SDK directory and BepInEx does not read it.

## Verification

The startup log should contain:

```text
HybridCLR detected: incompatible metadata-index hook disabled before Chainloader startup.
Chainloader startup complete
```

Seeing only `Chainloader initialized` is not enough — you must see `Chainloader startup complete` and have all key assemblies present.

## Uninstall

Delete `BepInEx\patchers\DemonicMahjong.Compatibility.dll`. You can keep this patch when uninstalling other mods, to prevent the framework itself from triggering the crash described above again.

## Source & Feedback

- [GitHub Repository](https://github.com/wufeng5702/demonicmahjong-mod)
- [Report an Issue](https://github.com/wufeng5702/demonicmahjong-mod/issues)
