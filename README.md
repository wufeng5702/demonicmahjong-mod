[中文](README.md) | [English](README.en.md)

# DemonicMahjong Mods — 我在地府打麻将 模组合集

为《我在地府打麻将》编写的 **BepInEx 6 (IL2CPP, x64)** 模组合集：分数预览、操作辅助、幻灵台提示、统计 HUD 等。

> 分数预览读取游戏自身结果，但**不保证**与游戏结算一致。

## 包含的 Mod

| Mod | 功能 | 说明 |
| --- | --- | --- |
| **ScorePreview**<br>[README.md](ScorePreview/README.md) | 对局左上角实时多行**分数预览** | `计分: 底分 x 番数 x 倍率 = 预计分`；领取计分按钮 / 听牌面板 / 结算面板的实时数据 |
| **AutoContinue**<br>[README.md](AutoContinue/README.md) | 自动跳过「等玩家点一下」的环节 | 公告【继续】、Boss 战【点击继续】、随机模式角色轮播加速、预战面板快捷键 |
| **SLMenuTrigger**<br>[README.md](SLMenuTrigger/README.md) | 牌堆耗尽且分数低于 Boss 时自动暂停 | 留出手动 SL 的时间；默认开启，可通过 `SLMenuTrigger.yml` 关闭 |
| **LingPreview**<br>[README.md](LingPreview/README.md) | 幻灵台附牌灵时提示**变换效果** | 象/鼠/马灵逐牌对照（`东风 → 西风`）；只在幻灵台出现 |
| **BanLingYongLimit**<br>[README.md](BanLingYongLimit/README.md) | 提高封禁灵俑额度 | 已解锁的四种禁咒各额外增加 **10**，通过 `count` 配置 |
| **InventoryStats**<br>[README.md](InventoryStats/README.md) | 牌库与遗物统计 HUD | 念灵＋牌灵、宝牌＋负面宝牌均显示 `总数(负面数)`，另显示诅咒遗物数；默认仅背包显示 |
| **Compatibility**<br>[README.md](Compatibility/README.md) | 启动兼容补丁（月圆奇谭版本必需） | 避免 BepInEx 在 Unity 6.3 + HybridCLR 下启动崩溃；安装器会自动处理 |

## 快速开始

1. **下载**  
   下载最新源码包：[**`DemonicMahjongMod.zip`**](https://github.com/wufeng5702/demonicmahjong-mod/releases/latest/download/DemonicMahjongMod.zip)。
   想要直接装编译好的单个 Mod，也可以从各 Mod 的 NexusMods 页面下载。

2. **解压**  
   解压到任意文件夹（建议路径不含中文和空格，例如 `D:\`）。

3. **安装**  
   进入解压目录，双击 **`install_mods.bat`**。Windows 提示「无法验证发布者」时选「仍要运行」。  
   在菜单里输入要安装的 Mod 编号（多个用逗号隔开，例如 `1,2`）后回车。

脚本会自动完成：探测游戏目录 → 补装/升级 BepInEx → 安装启动兼容补丁 → 检查并更新 `interop\` → 编译并安装选中的 Mod。
**无需安装 .NET SDK**：包内已带编译器；本机有 SDK 时优先用 SDK。

> 安装时会自动做一次无窗口启动检查，确保 BepInEx 与 `interop\` 完整且不过期，随后关闭检查进程，不会进入对局。
> 首次生成 `interop\` 可能需要几分钟，请让检查自行结束。检查失败时按提示手动进入一次主菜单再退出。

## 在游戏中使用

- Mod 安装到 `游戏\BepInEx\plugins\`，启动补丁在 `游戏\BepInEx\patchers\`。
- 每个 Mod 的配置文件会在 `BepInEx\plugins\<Mod>.yml` 自动生成，改完重启游戏生效。
- 某个 Mod 没生效或读数不对，先看该 Mod 的 README「排错」一节，再看 `游戏\BepInEx\LogOutput.log`。

### Linux（Proton）

Linux 下默认 BepInEx 不会加载（所有 Mod 静默失效），需要写一次 Wine 的 DllOverrides。
详见 [docs/linux-proton.md](docs/linux-proton.md)。

## 卸载

```bat
install_mods.bat -u                      :: 只移除已装 Mod 的 dll / 配置
install_mods.bat -u -RemoveBepInEx       :: 连 BepInEx 框架与前置一起删除
```

也可以手动删除 `游戏\BepInEx\plugins\*.dll`（及对应 yml）。不需要 BepInEx 时再删 `BepInEx\`、
`winhttp.dll`、`doorstop_config.ini`、`dotnet\`。游戏本体不受影响。

## 检查与更新

在安装菜单输入 **C** 检查更新，或输入 **U** 更新已安装的旧版 Mod；也可直接运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File install_mods.ps1 -CheckUpdate
powershell -NoProfile -ExecutionPolicy Bypass -File install_mods.ps1 -Update
```

- 源码包通过 GitHub **Release** 发布，需推送 `vX.Y.Z` tag 才会打包；合并代码本身不会发版。
- 各 Mod 单独发布到 NexusMods：提升 `<Mod>/GitVersion.cs` 的版本并合入 `main` 后，`nexus.yml`
  只同步版本变了的 Mod。Compatibility 是独立 Mod，不作为其他包的附件。
- 游戏更新后关闭游戏、重跑 `install_mods.bat` 即可；BepInEx 会在 `interop\` 过期时自动重建。

## Bug 报告

提交 Issue 时请附上：

1. **Mod 版本**：启动日志里的版本号（如 `[SLMenuTrigger] v<版本>`）
2. **日志文件**：`游戏目录\BepInEx\LogOutput.log`（相关段落或整个文件）
3. **复现步骤**：做了什么、期望结果、实际结果

## 更多文档

- [Linux / Proton](docs/linux-proton.md)
- [开发与进阶（手动构建、目录约定、更新器细节、月圆奇谭）](docs/development.md)
- [AGENTS.md](AGENTS.md) — 架构事实与开发注意事项

## License

[MIT](LICENSE) © 2026 WuFeng
