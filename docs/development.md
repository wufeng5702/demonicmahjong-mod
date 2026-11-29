# 开发与进阶

这里的内容是给改源码 / 排查安装器问题的人看的，普通使用只需要根 README。

## 手动构建 / 安装

环境：Windows；`.NET SDK` 仅开发时需要，release 包一键安装不需要 SDK。

```bat
:: 先关闭游戏，否则文件被占用；在对应 Mod 目录内执行
taskkill //F //IM "Demonic Mahjong.exe"
cd ScorePreview
build.bat
install.bat
```

`build.bat` / `install.bat` 从仓库根 `.env`（本地文件，不入库）读取 `DEMONIC_MAHJONG_DIR`，
也可传参数覆盖：`build.bat D:\其他\游戏目录`。

改 `Shared/` 下的纯函数后跑一遍单元测试：

```bat
dotnet test Shared.Tests\Shared.Tests.csproj
```

## 版本与发布

- **源码包**：`Shared/GitVersion.cs` 是源码包 / 安装器 `-Update` 的版本，由 `vX.Y.Z` tag 触发
  `release.yml` 打包；本地用 `set-version.ps1`。
- **单个 Mod**：版本在 `<Mod>/GitVersion.cs`（初值 `1.0.0`，不带 v），
  `tools/set-mod-version.ps1 <Mod> <版本>` 会同步该文件和 `<Mod>/<Mod>.csproj` 的 `<Version>`。
- **NexusMods**：`nexus.yml` 在 push 到 `main` 时比较各 Mod 的版本，只构建 / 上传版本变了的 Mod。
  `.github/workflows/nexus/nexus-mods.json` 存 `modId` / `fileId` / `summary`；
  `tools/md2bb.ps1` 把 README 转成 BBCode 同步描述。
- CI 编译用的 interop 来自 `build-deps-v1` Release 资产，哈希写在仓库变量 `NEXUS_BUILD_DEPS_SHA256`，
  不在仓库里。

## 检查与更新器细节

安装菜单输入 **C** 检查更新，或输入 **U** 更新已安装 Mod。也可直接运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File install_mods.ps1 -CheckUpdate
powershell -NoProfile -ExecutionPolicy Bypass -File install_mods.ps1 -Update
```

- `-CheckUpdate` 显示当前项目、最新稳定 Release 和已安装 Mod 版本，可在游戏运行时检查。
- `-Update` 只更新低于最新 Release 版本或版本读取失败的已安装项；执行前需关闭游戏。
- 支持 `-GameDir`、`-Compiler auto|sdk|csc` 和 `-SkipBepInEx`；更新模式不能与 `-Mods` 或卸载参数组合。
- 已有 YAML 配置会保留，新增配置键由插件默认值补充。
- 下载依次尝试 GitHub → gh.monlor.com → git.yylx.win → github.geekery.cn；下载包与 `.sha256`
  必须匹配。更新器从临时目录调用新版安装器，结束后清理下载文件。

## 月圆奇谭 / `Custom` 目录

此版本引入 HybridCLR 热更新运行时。单独安装 BepInEx `be.791` 仍可能在没有任何插件时崩溃：
`MetadataCache_GetTypeInfoFromTypeDefinitionIndex_Hook.Hook(Int32)` 错把类型句柄当成整数索引。
启动兼容补丁只在检测到 Unity 6.3 + HybridCLR + Il2CppInterop 1.5.3 时停用这个钩子，
不修改游戏本体、DLC 或存档。详见 [Compatibility/README.md](../Compatibility/README.md)。

`Custom/Dlcs`、`Custom/Mods` 是游戏 SDK 的内容目录，**不是 BepInEx 插件目录**；Mod 必须放进
`BepInEx/plugins`， Compatibility 补丁放进 `BepInEx/patchers`。只卸载 Mod 时保留启动补丁，
避免框架自身再次触发上述崩溃。

## 目录约定

```
mod/
  install_mods.ps1 / install_mods.bat   一键安装 / 卸载入口
  docs/                                使用与开发补充文档
  .github/workflows/nexus/              NexusMods 配置（ID / 摘要 / file ID）
  Shared/                              共享工具库
  Shared.Tests/                        纯函数单元测试
  Compatibility/                       HybridCLR 启动兼容补丁
  ScorePreview/ SLMenuTrigger/ AutoContinue/ LingPreview/
  BanLingYongLimit/ InventoryStats/    各 Mod 源码与 README
  tools/                               构建 / 测试 / 类型探查脚本
  .env                                 DEMONIC_MAHJONG_DIR=<游戏安装目录>（不入库）
  AGENTS.md                            架构事实、坑与验证口径（协作笔记）
```
