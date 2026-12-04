[中文](README.md) | [English](README.en.md)

# DemonicMahjong Compatibility — 启动兼容补丁

修复《我在地府打麻将》**月圆奇谭**版本在只装 BepInEx 时也会崩溃的启动问题。它是 BepInEx 的 **Preloader 补丁**（不是普通插件），必须在插件加载之前生效。

## 症状

Unity `6000.3.21f1` / IL2CPP metadata v39 / HybridCLR 环境下，即使没有任何插件，也可能启动时崩溃：

```text
MetadataCache_GetTypeInfoFromTypeDefinitionIndex_Hook.Hook(Int32)
Class_FromName_Hook.Hook(...)
IL2CPPChainloader.SetupUnityLogging()
```

HybridCLR 改动了类型句柄路径，Il2CppInterop 1.5.3 的 xref 遍历误把句柄当成整数索引函数，钩子截断原生指针后导致崩溃。

## 作用范围

补丁只在 Preloader 的 `Finalizer()` 中移除 `InjectorHelpers.Setup` 里那一个钩子的安装调用，其他注入路径和 Harmony 功能都不变；不替换框架 DLL、不修改游戏文件。

仅对 **Unity 6.3 + `ScriptingAssemblies.json` 含 `HybridCLR.Runtime.dll` + Il2CppInterop 1.5.3** 生效。普通运行时或未来版本不会应用补丁；目标 IL 结构不匹配时拒绝猜测。启动日志里的 `Class::Init ... using a substitute` 警告与本次崩溃无关，未为消除它改动其他原生钩子。

## 安装与依赖

- 需要 **BepInEx 6 (IL2CPP, x64)**，建议 `be.791` 或更新版本。
- 把 `DemonicMahjong.Compatibility.dll` 放进 **`BepInEx\patchers\`**（不是 `plugins\`）。
- 月圆奇谭版本的其他 Mod 应把本 Mod 设为 **Requirement**，用户安装那些 Mod 时会看到提示。
- 不要放进 `Custom/Mods`，那是游戏 SDK 目录，BepInEx 不读。

## 验证

启动日志应出现：

```text
HybridCLR detected: incompatible metadata-index hook disabled before Chainloader startup.
Chainloader startup complete
```

只有 `Chainloader initialized` 不算成功；必须看到 `Chainloader startup complete` 且关键程序集完整。

## 卸载

删除 `BepInEx\patchers\DemonicMahjong.Compatibility.dll`。只卸载其他 Mod 时可以保留本补丁，避免框架自身再次触发上述崩溃。

## 源码与反馈

- [GitHub 仓库](https://github.com/wufeng5702/demonicmahjong-mod)
- [提交 Issue](https://github.com/wufeng5702/demonicmahjong-mod/issues)
