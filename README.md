# DemonicMahjong Mods — 我在地府打麻将 模组合集

为《我在地府打麻将》编写的 **BepInEx 6 (IL2CPP)** 模组库，包含信息提示、操作辅助和封禁额度调整。
分数预览读取游戏自身结果，但**不保证**与游戏结算一致。

## 包含的 Mod

| Mod                  | 功能                                       | 说明                                                         | nexusmods ID |
| -------------------- | ------------------------------------------ | ------------------------------------------------------------ | ------------ |
| **ScorePreview**     | 对局左上角实时多行**分数预览**             | `计分: 底分 x 番数 x 倍率 = 预计分`；领取计分按钮 / 听牌面板 / 结算面板的实时数据 | 3            |
| **AutoContinue**     | 自动跳过「等玩家点一下」的环节             | 自动点公告【继续】进入大厅、自动点 Boss 战【点击继续】进入对局、随机模式跳过角色轮播动画、预战面板快捷键（直跳随机角色/开始游戏） | 4            |
| **SLMenuTrigger**    | 牌堆耗尽且对局分数低于 Boss 时自动暂停游戏 | 给予玩家手动执行 SL 的时间；默认开启，可通过 `SLMenuTrigger.yml` 关闭 | 5            |
| **LingPreview**      | 幻灵台附牌灵时提示**变换效果**             | 象/鼠/马灵逐牌对照（`东风 → 西风`）；只在幻灵台出现          | 6            |
| **BanLingYongLimit** | 提高封禁灵俑额度                           | 已解锁的四种禁咒各额外增加 **10**，通过 `count` 配置         | 7            |
| **InventoryStats**   | 牌库与遗物统计 HUD                         | 念灵＋牌灵和宝牌均显示 `总数(负面数)`，另显示诅咒遗物数；默认仅背包显示 | 8            |

各自的详细文档见：
- [ScorePreview/README.md](ScorePreview/README.md)
- [AutoContinue/README.md](AutoContinue/README.md)
- [SLMenuTrigger/README.md](SLMenuTrigger/README.md)
- [LingPreview/README.md](LingPreview/README.md)
- [BanLingYongLimit/README.md](BanLingYongLimit/README.md)
- [InventoryStats/README.md](InventoryStats/README.md)

## 快速开始（一键安装 / 卸载）
1. **下载**  
   下载最新版代码： [**`DemonicMahjongMod.zip`**](https://github.com/wufeng5702/demonicmahjong-mod/releases/latest/download/DemonicMahjongMod.zip)。

2. **解压**  
   将下载的 `DemonicMahjongMod.zip` 文件解压到**任意文件夹**（建议路径不含中文和空格，例如 `D:\`）。

3. **运行**  
   进入解压后的文件夹，**双击** `install_mods.bat`。  
   - 如果 Windows 提示“无法验证发布者”，请点击“仍要运行”。  
   - 脚本会显示菜单，输入要安装的 Mod 编号（多个用逗号隔开，例如 `1,2`），按回车即可。  
   - 全程自动化：自动识别游戏目录 → 自动补装 BepInEx → 自动编译并安装选中的 Mod。  
   - **无需安装 .NET SDK**：release 包内置编译器（`tools\compiler\`，Roslyn csc + net6.0 引用程序集），
     本机装了 .NET SDK 时自动改用 SDK，都没有才报错。

运行后脚本会：

1. **询问你要装哪些 mod**（可多选）；一个都不选则直接退出，连依赖也不安装。
2. **自动探测游戏目录**：Steam 注册表 + `libraryfolders.vdf`（支持多磁盘库）→ 兜底仓库根 `.env`
   的 `DEMONIC_MAHJONG_DIR` → 兜底手动输入。
3. **自动补装/升级 BepInEx**：缺失时从 BepInEx 开发构建页面下载所需依赖（`BepInEx\` + `winhttp.dll` +
   `doorstop_config.ini` + `dotnet\`）；已装但版本低于 `be.791` 时会**询问是否覆盖升级**（只覆盖框架文件，
   `config\`/`plugins\`/`interop\` 保留，回答 `y` 才升级）。完成后会自动隐藏 BepInEx 日志控制台黑窗口。
4. **先安装启动兼容补丁**到 `游戏\BepInEx\patchers\DemonicMahjong.Compatibility.dll`，再启动检查并更新
   `interop\`；旧 mod 在检查期间暂时停用，结束后恢复。检查失败就停止，不会拿过期程序集编译。
5. **逐个编译并安装**选中的 mod 到 `游戏\BepInEx\plugins\`，缺失的配置文件自动生成默认模板。
   编译器选择见 `-Compiler`（默认 `auto`：有 .NET SDK 用 SDK，否则用包内 `tools\compiler` 的 csc；
   SDK 编译失败时也会自动退回包内 csc）。

常用参数（透传给 `install_mods.ps1`）：

```bat
install_mods.bat                      :: 交互式选择
powershell -File install_mods.ps1 -Mods 1,2                        :: 跳过菜单直接装 1+2
powershell -File install_mods.ps1 -u -RemoveBepInEx                :: 卸载并连 BepInEx 框架一起删除
powershell -File install_mods.ps1 -Mods 1,2 -SkipBepInEx           :: 已有 BepInEx，只装 mod
powershell -File install_mods.ps1 -Mods 1,2 -GameDir D:\其他\目录   :: 手动指定游戏目录
powershell -File install_mods.ps1 -Mods 1,2 -Compiler csc          :: 强制用包内编译器（不碰 SDK）
powershell -File install_mods.ps1 -Mods 1,2 -Compiler sdk          :: 强制用本机 .NET SDK
```

在 PowerShell 中也可直接调用脚本：`.\install_mods.ps1 -u -Mods 1,2,3,4,5,6`。
`-Mods` 支持逗号、空格、顿号、分号分隔或 PowerShell 数组；菜单中的无效编号会提示重新输入，
`0` 或空回车取消。若不需要菜单，明确传入 `-Mods` 即可；`-RemoveBepInEx` 仍需确认后才删除框架。

> 安装时会自动进行一次无窗口启动检查，确保框架完成初始化、`interop\` 完整且没有过期，
> 然后关闭安装器自己启动的检查进程，不会进入对局。
> 首次生成可能需要数分钟，请让检查自行结束，不要手动关闭游戏或控制台。
> 自动检查失败时才需要手动启动游戏进入主菜单并退出，再按提示继续。



## Linux（Proton）注意事项

游戏是 Windows 版，Linux 上走 Proton。**默认情况下 BepInEx 不会加载**（Wine 用 builtin 的
`winhttp.dll`，忽略了游戏目录里的 doorstop 代理），表现为：游戏能玩、但所有 mod 静默失效，
`BepInEx/LogOutput.log` 的时间戳也不更新。

解决办法（一次就够，对 Steam 图标启动也生效）：

```bash
# 让 Wine 优先加载游戏目录里的原生 winhttp.dll（= doorstop 代理）
tools/run_game_linux.sh          # 脚本会自动检查并写入前缀的 DllOverrides，然后启动游戏
```

等价的手工做法：

```bash
STEAM_COMPAT_DATA_PATH=~/.local/share/Steam/steamapps/compatdata/3444020 \
  ~/.local/share/Steam/steamapps/common/Proton\ -\ Experimental/proton run reg.exe \
  add "HKCU\Software\Wine\DllOverrides" /v winhttp /d "n,b" /f
```

验证是否生效：启动后 `BepInEx/LogOutput.log` 时间戳应更新，且能看到
`[BepInEx] Loading [ScorePreview 0.3.2]` 之类的行。

## 手动构建 / 安装

环境要求：Windows；`.NET SDK` **仅开发时需要**（改源码后用 `build.bat`/`dotnet build` 编译）。
用 release 包一键安装不需要 SDK。

```bat
# 1) 编译并安装（先关闭游戏，否则文件被占用；在各 mod 目录内执行）
taskkill //F //IM "Demonic Mahjong.exe"
cd ScorePreview && build.bat && install.bat     # 或 cd SLMenuTrigger / cd AutoContinue / cd LingPreview
```

`build.bat` / `install.bat` 从仓库根 `.env`（本地文件，不入库）读取 `DEMONIC_MAHJONG_DIR`，
也可传参数覆盖：`build.bat D:\其他\游戏目录`。

改 `Shared/` 下的纯函数后跑一遍单元测试：

```bat
dotnet test Shared.Tests\Shared.Tests.csproj
```

## 目录约定

```
mod/
  install_mods.ps1 / install_mods.bat   一键安装 / 卸载脚本（仓库根只留这一组入口）
  Shared/                              共享工具库（StringTruncator / NumberParser / TransformPath / YamlConfig /
                                       FanTextParser / ScoreFormula / UiText / LingRules / GitVersion）
  Shared.Tests/                        纯函数单元测试（xunit，不依赖游戏 interop）
  Compatibility/                       HybridCLR 启动兼容补丁（只引用框架，先于普通 mod 加载）
  ScorePreview/                        分数预览 mod（源码 + README + build.bat/install.bat 薄包装）
  SLMenuTrigger/                       自动暂停 mod（源码 + 各自 README）
  AutoContinue/                        自动跳过 mod（源码 + 各自 README）
  LingPreview/                         幻灵台牌灵提示 mod（源码 + README + 薄包装）
  BanLingYongLimit/                     封禁灵俑额度 mod（默认每种稀有度额外增加 10）
  InventoryStats/                      牌库与遗物统计 HUD（默认仅打开背包时显示）
  tools/modbat/                        各 mod build.bat/install.bat 共用的驱动（不放根目录，免得当成入口）
  tools/tests/                         安装器回归测试（模拟进程，不启动游戏）
  tools/dumptypes/                     反编译类型转储工具（开发用）
  tools/compiler-licenses/             捆绑编译器的第三方许可文本（CI 打包时塞进 tools\compiler）
  tools/compiler/                      捆绑编译器（只在 release 包里，不入库）
  .env                                 DEMONIC_MAHJONG_DIR=<游戏安装目录>（不入库，本机才需要）
  AGENT.md                             写给 AI/协作者的开发笔记（架构事实、坑、验证口径）
```

游戏安装目录的真实路径只写在仓库根 `.env`（已被 `.gitignore` 忽略，所以不做成链接）；
代码、脚本、文档一律不含硬编码路径。

## 卸载

```bat
install_mods.bat -u                      :: 只移除已装 mod 的 dll / 配置文件
install_mods.bat -u -RemoveBepInEx       :: 连同 BepInEx 框架与前置（winhttp/doorstop/dotnet）一起删除
```

或手动删除：`游戏\BepInEx\plugins\*.dll`（和对应 yml）；不要 BepInEx 时删掉
`BepInEx\`、`winhttp.dll`、`doorstop_config.ini`、`dotnet\`。游戏本体不受影响。

## 游戏更新后

BepInEx 启动时检查 `interop\` 是否过期，仅在需要时重新生成（`UpdateInteropAssemblies` 应为 `true`）。
游戏更新后建议关闭游戏，重跑 `install_mods.bat`，选择要更新的 mod。
UI 结构调整导致读取不到数字时，看 `BepInEx\LogOutput.log`，各 mod README 的「日志输出」一节列了关键行
（`Diag: uiFanMin=` / `hud ->` / `SLMenuTrigger cfg:` / `AutoContinue cfg:`）。

### 检查和更新 Mod

运行 `install_mods.bat`，在安装菜单输入 **C** 检查更新，或输入 **U** 更新已安装 Mod。
也可以直接运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File install_mods.ps1 -CheckUpdate
powershell -NoProfile -ExecutionPolicy Bypass -File install_mods.ps1 -Update
```

- `-CheckUpdate` 显示当前项目、最新稳定 Release 和已安装 Mod 的版本；可以在游戏运行时检查。
- `-Update` 识别 `BepInEx/plugins` 中本仓库的 Mod，只更新低于最新发布版本或版本无法读取的已安装项。
  执行前需关闭游戏；下载期间若启动游戏，也会停止安装。
- 支持 `-GameDir`、`-Compiler auto|sdk|csc` 和 `-SkipBepInEx`；更新模式不能与 `-Mods` 或卸载参数组合。
- 已有 YAML 配置保留，新增配置键由插件默认值补充。最新 Release 早于当前项目时会跳过，已安装的更高版本也不会降级。

下载依次尝试 **GitHub → gh.monlor.com → git.yylx.win → github.geekery.cn**。
每个代理使用“代理前缀 + 完整 GitHub 下载链接”；请求失败、校验失败或压缩包结构无效时自动换源。
下载包与 `.sha256` 校验文件必须匹配。GitHub API 无法访问时，会通过同样的下载源获取 `latest` 发布包并读取其版本。

更新器从临时目录调用**新版安装器**，结束后清理下载文件；会保留当前 Git/解压项目目录及 `.env`。
需要更新项目源码时，下载新版 Release，或在干净的 Git 工作区切换到 `main` 后执行 `git pull --ff-only`。
源码包更新渠道使用 GitHub **Release**；仅合并代码不会发布新版本，需推送 `vX.Y.Z` 标签触发打包。
各 Mod 单独发布到 NexusMods（含单独发布的启动兼容补丁 Compatibility）：用
`tools/set-mod-version.ps1 <Mod> <版本>` 提升 `<Mod>/GitVersion.cs` 后合入 `main`，`nexus.yml` 只同步版本变了的 Mod
（ID 见上表，file ID 记录在 `.github/workflows/nexus/nexus-mods.json`）。Nexus 版把 Compatibility 设为 Requirement，包内不再附带它。

### 月圆奇谭更新 / `Custom` 目录

此版本引入 HybridCLR 热更新运行时。单独安装 BepInEx `be.791` 仍可能在没有任何插件时崩溃：
`MetadataCache_GetTypeInfoFromTypeDefinitionIndex_Hook.Hook(Int32)` 错把类型句柄当成整数索引。
本仓库的启动兼容补丁只在检测到 Unity 6.3 + HybridCLR + Il2CppInterop 1.5.3 时停用这个不兼容钩子；
不修改游戏本体、DLC 或存档。详情见 [Compatibility/README.md](Compatibility/README.md)。

`Custom/Dlcs`、`Custom/Mods` 是游戏 SDK 的内容目录，**不是 BepInEx 插件目录**。
本仓库的 mod 仍须安装到 `BepInEx/plugins`，不能直接把 DLL 放进 `Custom/Mods`。
脱离 BepInEx 需要按游戏原生 SDK 的入口和包格式另行适配；仅有这些目录不能保证兼容现有插件。
只卸载 mod 时保留启动补丁，直到一并卸载 BepInEx，避免框架自身再次触发上述崩溃。

## Bug 报告

提交 Issue 时请附上以下信息：

1. **Mod 版本**：启动日志中的版本号（如 `[SLMenuTrigger] v0.3.2+abc1234`）
2. **日志文件**：`游戏目录\BepInEx\LogOutput.log`（截取相关段落或整个文件）
3. **复现步骤**：做了什么操作、期望行为、实际行为

## License

[MIT](LICENSE) © 2026 WuFeng
