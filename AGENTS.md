# AGENT.md — DemonicMahjong Mod 工作区

本目录承载该游戏的 **BepInEx 6 (IL2CPP)** 插件开发。本文件只记录 mod 工作本身的架构事实、
坑与流程，供后续会话快速上手。

## 现状

现有四个 Mod 稳定运行；新增 BanLingYongLimit 调整封禁额度：

| Mod | 功能 | 关键文件 |
|-----|------|----------|
| **ScorePreview** | 左上角 IMGUI 四行 HUD：`计分:` 镜像结算 / `和牌1/2/3:` 听牌预测 | `ScoreHud.cs` / `Prediction.cs` |
| **SLMenuTrigger** | 牌堆耗尽且分数低于 Boss 时自动暂停游戏，给玩家手动 SL 时间 | `SLMenuTrigger.cs` / `Plugin.cs` |
| **AutoContinue** | 自动跳过公告【继续】、对局【点击继续】与随机模式角色轮播（`random_scroll_enabled`/`random_scroll_time`）；预战面板快捷键：↑/↓ 直跳随机角色卡、空格开始游戏（`random_jump_key`/`start_game_key`） | `AutoSkip.cs` |
| **LingPreview** | 幻灵台附牌灵时提示变换效果（象/鼠/马灵逐牌对照） | `LingPanel.cs` / `LingTai.cs` |
| **BanLingYongLimit** | 已解锁禁咒的四种稀有度封禁额度各额外增加 10（配置 count） | `Plugin.cs` / `QuotaPatch.cs` |

启动兼容补丁在 `Compatibility/`，安装到 `BepInEx/patchers/DemonicMahjong.Compatibility.dll`；
由安装器自动安装。它只引用框架，所以可以在 interop 生成前编译。

`DlcBugFix/` 已移除：官方游戏更新已修复该 DLC 交互问题（歌声麒麟进度 / 殉道之剑复活扣血），
不再需要对应修复。`install_mods.ps1` 会在安装/卸载时顺带从游戏目录删除 `DlcBugFix.dll` 与
`DlcBugFix.yml`（`Remove-ObsoleteMods`）；`DlcBugProbe` 探针随项目一起删除，发现该 dll 时只会提示手动删除。

共享工具库在 `Shared/`（`StringTruncator` / `NumberParser` / `TransformPath` / `YamlConfig` /
`FanTextParser` / `ScoreFormula` / `UiText` / `LingRules` / `GitVersion`），各 `.csproj` 通过
`<Compile Include="..\Shared\*.cs" />` 引入，其中只有 `TransformPath` 依赖 UnityEngine。
纯函数另有 `Shared.Tests/`（xunit，net8.0，不依赖 interop），见下「验证口径」。

**版本双轨**：`Shared/GitVersion.cs` 只代表源码包 / 安装器 `-Update` 的版本，由 `vX.Y.Z` tag 在
release.yml 里写入，本地用 `set-version.ps1`。各 Mod 自己的版本在 `<Mod>/GitVersion.cs`（初值 1.0.0，
不带 v），`<Mod>/<Mod>.csproj` 的 `<Version>` 同值，由 `tools/set-mod-version.ps1 <Mod> <版本>` 同步。
`nexus.yml` 在 push 到 main 时比较 `<Mod>/GitVersion.cs` 的版本，只构建 / 上传版本变了的 Mod 到
NexusMods（共 7 个，含单独发布的 Compatibility）；`.github/workflows/nexus/nexus-mods.json` 存 `modId` / `fileId`
（草稿页手工首传后填 `fileId`）。Compatibility 是 Preloader patcher，单独成包放 `BepInEx/patchers/`，
其余 6 个 Mod 的 zip 只放 `BepInEx/plugins/`，Nexus 页面把它设为 Requirement。
CI 编译用的 interop 来自 `build-deps-v1` Release 资产（`NEXUS_BUILD_DEPS_SHA256` 校验），不在仓库里。
各插件 csproj 已从 `..\Shared\*.cs` 中排除 `GitVersion.cs`，避免与自己的版本类重名。
`nexus.yml` 版本 bump 时还会用 `tools/md2bb.ps1` 把 `<Mod>/README.md` 转成 BBCode，
连同同一个 JSON 里的 `summary` 字段一起 `PATCH /v3/mods/{modId}` 同步描述（summary 只写不读）。

个人路径全部走 `.env`（仓库根 `mod/.env`，已 gitignore）：`DEMONIC_MAHJONG_DIR`。
日志：`%DEMONIC_MAHJONG_DIR%\BepInEx\LogOutput.log`。

## 目录

```
mod/
  AGENT.md                 本文件（唯一交接文档）
  .env                     <本机可改，不入库> 个人路径（DEMONIC_MAHJONG_DIR=游戏目录）
  Shared/                  共享工具库（StringTruncator / NumberParser / TransformPath / YamlConfig /
                           FanTextParser / ScoreFormula / UiText / LingRules / GitVersion）
  Shared.Tests/            纯函数单元测试（xunit，不编 mod、不碰 interop）
  Compatibility/           HybridCLR 启动兼容补丁（Preloader Finalizer，早于插件 Load）
  ScorePreview/            分数预览 mod（csproj/ScoreHud/Prediction/README）
  SLMenuTrigger/           自动暂停 mod（csproj/SLMenuTrigger/Plugin/README）
  AutoContinue/            自动跳过 mod（公告【继续】/Boss 战【点击继续】/随机模式角色轮播/预战快捷键；csproj/AutoSkip/README）
  LingPreview/             幻灵台牌灵提示 mod（csproj/LingPanel/LingTai/README）
  BanLingYongLimit/         封禁额度 mod（TalentInt Postfix；保留原额度为 0 的未解锁天赋）
  assets/images/           文档图片统一目录；文件名为图片内容的 SHA-256 + 原格式扩展名
  install_mods.ps1         一键安装/卸载脚本（仓库根只留这一组入口）
  tools/modbat/            四个 mod 的 build.bat/install.bat 共用驱动；不放根目录，免得被当成入口
                           （包装里只传 mod 名；注意别用 shift —— shift 会连 %0 一起移，%~dp0 就错了）
  tools/dumptypes/         类型探查工具（Mono.Cecil 读 interop 公有成员；libs/ 为本地拷贝库，不入库）
  tools/tests/             安装器回归测试（用假进程，不启动/停止真实游戏）
  tools/run_game_linux.sh  Linux(Proton) 启动脚本：确保 winhttp=n,b 生效，否则 BepInEx 不加载（见坑 17）
  tools/compiler-licenses/ 捆绑编译器许可文本（release.yml 打包时复制进 tools\compiler\）
  tools/compiler/          捆绑编译器（release 包内才有，不入库；csc.exe + ref\<tfm>\ 引用程序集）
```

## 构建 / 安装 / 验证循环

```powershell
# 游戏目录来源：命令行参数 > 环境变量 DEMONIC_MAHJONG_DIR > .env 同名字段 > 旧硬编码兜底
# 1) 一键安装/卸载（交互式选 mod + Steam 自动探测 + BepInEx 依赖自动补装）
#    BepInEx 版本探测：读 core\BepInEx.Core.dll 的 ProductVersion 取 be 构建号，低于 be.791 会询问
#    是否覆盖升级（升级前清 core/patchers，保留 config/plugins/interop，升级后清 cache 并复核版本）
.\install_mods.bat
#    非交互：.\install_mods.bat   （对 install_mods.ps1 透传参数）
#    powershell -ExecutionPolicy Bypass -File install_mods.ps1 -Mods 1,2 -SkipBepInEx
#    powershell -ExecutionPolicy Bypass -File install_mods.ps1 -u -RemoveBepInEx
#    -Compiler auto|sdk|csc：auto(默认)=有 .NET SDK 用 SDK，否则用包内 tools\compiler 的 csc；
#    SDK 编译失败且 auto 时自动退回包内 csc。csproj 的 HintPath/LangVersion/Nullable/Version
#    全部由 Get-CsprojInfo 从 csproj 解析，csc 用 rsp 传参（-noconfig 必须写在命令行、ref 路径
#    用正斜杠+引号），另生成 AssemblyInfo.generated.cs 对齐 csproj 的 AssemblyVersion。
# 2) 手动编译/安装（需 .NET SDK；用户机器不装 SDK 也能装 mod，见上面 -Compiler）
cd ScorePreview
.\build.bat                 # 或 dotnet build -c Release（编译物在 bin\Release\；四个 mod 目录各有一份）

# 3) 安装（必须先关游戏，否则"另一个程序正在使用此文件"）
taskkill //F //IM "Demonic Mahjong.exe"   # exe 名带空格！勿用错名
.\install.bat               # 拷贝到 游戏\BepInEx\plugins\（根目录没有这两个 bat，必须在 mod 目录内执行）

# 4) 纯函数单元测试（改 Shared/ 后必跑；不需要游戏目录）
dotnet test Shared.Tests/Shared.Tests.csproj
powershell -File tools/tests/installer.Tests.ps1
powershell -File tools/tests/installer-cli.Tests.ps1
powershell -File tools/tests/updater.Tests.ps1

# 5) 启动游戏并验证
start "" "%DEMONIC_MAHJONG_DIR%\Demonic Mahjong.exe"
# 看日志（别直接 tail 整个文件）：
grep -aE "ScorePreview|SLMenuTrigger|AutoContinue|LingPreview|ting hook|Error" "%DEMONIC_MAHJONG_DIR%\BepInEx\LogOutput.log" | tail
# Linux(Proton)：用 tools/run_game_linux.sh 启动，否则 doorstop 不加载、BepInEx 整个不启动（坑 17）
```

验证口径：
- **构建 0 警告 0 错误**；`dotnet test Shared.Tests/` 全绿；install 后 dll 时间戳 = 刚编译
  （装前忘关游戏会残留旧 dll）。
- csc 路径（`-Compiler csc`）：日志有 `编译器: csc` + `用包内 csc 编译（N 源文件，M 引用）`；
  产物与 SDK 产物的引用集、公有 API、AssemblyName/Version 必须逐项一致（Mono.Cecil 对比）。
- ScorePreview：`[ScorePreview] v<版本> loaded` → `ScoreHud active yoffset=… fontsize=… debug=…`；
  开 `debug` 后再看 `[diag] Comp.Try …ms` 与 `hud -> 计分: …`。
- SLMenuTrigger：`[SLMenuTrigger] v<版本> loaded` → `SLMenuTrigger cfg: enabled=True fontsize=24`
  → 牌堆耗尽时 `牌堆耗尽! Player < Boss. Pausing. TimeScale=0`。
- AutoContinue：`[AutoContinue] v<版本> loaded` → `AutoContinue cfg: announce=True/d=2 … random_scroll=False/t=0.05 random_jump=True/UpArrow+DownArrow start_game=True/Space`
  → 点击时 `AutoContinue: clicked …`；随机模式开始时 `AutoContinue: random scroll accelerated randomScrollTime … -> 0.05`；
  直跳随机角色 `AutoContinue: prewar jump -> random card index=N/M`；空格开始 `AutoContinue: clicked Start btn=…`。
- LingPreview：`[LingPreview] v<版本> loaded` → `LingPanel active xoffset=… fontsize=… detail=…`
  → 进幻灵台选灵后看 `ling -> 象灵 … | ▶ 北风 → 南风`；开 `debug` 再看 `[probe] state …`
  （幻灵台当前状态）与 `[probe] ling=…`（该灵在游戏里的配置）。

警惕一坑：BepInEx 6 只作为 **prerelease** 发布，`/releases/latest` 只会命中旧 5.x → 依赖下载必须用
`releases` 列表 + 资产名匹配 `(?i)il2cpp`+`x64`+非 `x86/linux/macos/unix`。
下载到本地一律校验 **SHA256**（`$BepInExZipSha256`；release.yml 也校验 nupkg），解压后还必须
确认 `BepInEx\` + `BepInEx\core\BepInEx.Core.dll` 存在才允许动目标目录——否则坏包会把已有
安装改坏。GitHub 镜像代理（如 gh.ddlc.top）只反代 github.com，对 `builds.bepinex.dev` /
`api.nuget.org` 无意义，不要依赖。首次装 BepInEx 后 interop/ 未生成，mod 编译必失败 →
`install_mods.ps1` 会先安装 Compatibility，再**始终检查/刷新** interop：暂时将目录清单中的旧插件改成
非 DLL 后缀，使用 `-batchmode -nographics` 和游戏根工作目录启动，完整加载后只关闭检查进程；
要求 `Chainloader startup complete`、关键程序集和 assembly-hash.txt 完整（已自然退出还要求退出码 0），
且没有生成失败/过期日志。不能仅看目录或 `Chainloader initialized`。检查后原样恢复旧插件，
失败则停止安装；交互模式可提示手动启动主菜单再退出。也可用同版本开发拷贝的 `BepInEx\interop` +
`unity-libs` + `config` 补齐。

捆绑编译器（release.yml 的 `Fetch bundled compiler` 步骤，打包前执行，产物只进 zip 不入库）：
- `microsoft.net.compilers.toolset` 4.8.0 → 只留 `tasks/net472/` 的 csc.exe + csc.exe.config +
  11 个依赖 dll（不含 VB/DiaSymReader/Scripting）；`microsoft.netcore.app.ref` 6.0.36 →
  `ref/net6.0/*.dll`（159 个）+ 两份 LICENSE/NOTICES，约 19MB。
- 许可：Roslyn 是 MIT，文本在 `tools/compiler-licenses/Microsoft.Net.Compilers.Toolset.txt`（入库），
  打包时复制进 `tools\compiler\`；ref pack 的许可直接从 nupkg 取。
- 新增 TFM/升 Roslyn 版本时要同步 release.yml 的裁剪清单与 `Get-CscDefines`。

## 番数真相与 FanNum（最重要）

- 游戏听牌按钮/结算显示的番数 = `FanZhongPayload.fan` 的逐番种求和（实测四归一2 + 门前清2 +
  七对24 = FanNum 28）。`FanZhongPayload.number` 是另一套数值，**不等于显示番数**
  （同一手 num=20+15+0=35）。别把 `number` 当小番用。
- **权威读法：听牌面板每个候选有 `FanNum` TMP（GO 名为 `FanNum`）**，文本如
  `<color=#75D962>16番`[Count=×4]`。ScoreHud.TryFanNums 直接 FindObjectsOfType<TMP_Text>
  解析「数字+番」，**去重升序** → 和牌行；玩家番加成（FanText）和实时底分/倍率另加。
  面板未打开时才回退到听牌钩子快照。实测钩子按另一套胡型拆解算出的 42/34 番与 UI 的
  48 番不一致，且残留 TopScores 会多出一行，所以 UI 必须优先。
- **显示番数 = `payload.fan` 之和，不是 `payload.number`**（实测：四归一2 + 门前清2 + 七对24 = 28，
  FanNum=28；同一手 `payload.number` 求和却是 35）。玩家番加成（如马面10）已包含在
  `GetTotalScore` 元组 Item2：`28 + 10 = 38`，Item2 就是 38，直接采信。
  `Comp.Try` 用 `GetTotalScore.Item2` 作和牌番数；`FanSum`（`payload.number`）只留 debug 参考。
  「140番」是槽位 stride 猜错读进了 `next` 指针，不是元组番数问题。
- 结算公式（多次实证）：`总 = 底分(MultiplyNumbers[0]) × 番数([1]) × 倍率([2])`，
  倍率 = (1+Σ基础倍率) × Π(1+独立倍率)。样本：`150 x 147 x 2.25 = 49,612`、
  `160 x 29 x 2.25 = 10,440`（均与按钮 FanNum 小番同刻一致）。

## 牌灵与幻灵台（LingPreview 用）

- **牌灵枚举** `MaJiang.DataConstruct.BaoLingPai.BaoLing`：`XiangLing`象 / `ShuLing`鼠 / `MaLing`马 /
  `ShunLing`顺 / `ShanLing`山 / `HuLing`狐 / `WanLing`万 / `TongLing`筒 / `SuoLing`索 / `FengLing`风 /
  `LongLing`龙 / `GuiLing`鬼 / `You1Ling`/`You4Ling` + 念灵 + 宝牌。
- **灵配置** `BaoLingPayload`（ScriptableObject）：`id` / `displayNameTerm` / `descriptionTerm` /
  **`menLei`**（Wan/Tong/Suo/Feng/Jian）/ **`numberDiff`** / `tags` / `resourceType`。
  `numberDiff` 存的是**幅度**（象灵/鼠灵都是 2），**方向由牌灵种类决定**（象 +2 / 鼠 -2）——
  `Shared/LingRules.DiffFor` 对「存幅度」和「存带符号」两种约定都成立。
- **有两个「附牌灵」的界面，别搞混**：
  1. **幻灵台（GameEvent 节点，地图上的那个）= `MaJiang.GameEvent.Runtime.Controller.BaoLingTai`**
     （继承 `NodeStateMachine`→MonoBehaviour）+ 界面 `MaJiang.UI.GameEvent.PaiMianAdditionUI`：
     上排选灵、下排选牌、右下「重抽/确认」。**LingPreview 覆盖的就是它**。
     - 状态：`IsRunning` / `UI` / `CurSelectEnhance`（选中的灵）/ `CurSelectPaiMian`（选中的牌）/
       `curConfirmCount` / `maxConfirmCount`。
     - 灵配置从 `CurSelectEnhance.Enhance`（`IItemInfo`）**原生 `Cast<BaoLingPayload>()`** 取。
     - 判定「界面开着」必须用 `UI.gameObject.activeInHierarchy && !UI.IsHide && !UI.Finished`
       （离开时游戏只是把界面藏起来，`CurSelectEnhance` 不会清空——拿它当判据面板会残留）。
  2. **牌面工作台（背包里的）= `MaJiang.PaiMianWorktable`**（继承 `TabControllerBase`→`BagPlatePanel`
     →`SaintsMonoBehaviour`）+ `MaJiang.UI.PaiMianWorktableUI`：入口
     `OpenForAdd(int count, BaoLing addBao, BaoLing addLing, bool)`（`PopUIManager.WorktableForAdd(...)`
     再转它），状态 `AddLing` / `CurMode`（`WorkMode.Add`）/ `CurSelect` / `markedList` / `CanAddCount`。
     **LingPreview 不覆盖它**（另一套界面）。
  - `PaiMianWorktable.GetData(PaiMianPayload, BaoLing)`（**静态**）返回 `PaiMianUpdateData`
    （含 `payload` / `LingBefore/LingAfter` / `ScoreDelta`）——**但它不做牌面变换**，实测原样
    返回该牌，别拿它当变换函数或交叉校验用。牌面变换的权威只有**玩家实机验证**。
- **牌面显示名**用游戏自己的 `displayName`（红中/白板/发财、东风/南风/西风/北风、四万/六万…），
  字牌另备按枚举的固定名兜底（`Jian`: 中=1/白=2/发=3；`Feng`: 东南西北=1-4）。
  ⚠️ 别再写「游戏里 jian=3 的 displayName 是『白』」——那是**本仓库曾经的兜底串 bug**
  （`"红中白板发财"[index-1]`，但「红中」占 2 个字符），游戏数据本身是对的。
- **牌面结构** `MaJiang.DataConstruct.MaJiang.PaiMian { huaSe, number, feng, jian }`；
  `HuaSe`(None/Wan=1/Tong=2/Tiao=3/Any)、`Feng`(None/Dong=1/Nan=2/Xi=3/Bei=4/Any)、
  `Jian`(None/Zhong=1/Bai=2/Fa=3/Any)。牌面资产 `PaiMianPayload`（ScriptableObject）。
- **规则**（玩家实测 + 与枚举自洽）：象灵 +2、鼠灵 -2，**1 起算循环**（8万→1万、9万→2万；
  东风→西风、北风→南风、红中→发财）；马灵 1↔2 3↔4 5↔6 7↔8、9→8，**风牌/三元牌无效**。
  实现放在 `Shared/LingRules.cs`（纯函数 + 单测），偏移量优先取 `payload.numberDiff`。
- 游戏自己的牌灵详情文本位：`MaJiang.UI.PaiMianDetailContainer._paiLingText` / `_paiLingDetailText`。

## 关键架构事实（实测）

- **封禁额度**：`TalentManager.TalentInt(TalentType)`，400–403 对应普通/稀有/史诗/传说。
  `BanLingYongLimit` 仅对原结果 > 0 的四种禁咒返回原结果 + max(0, count)（默认额外 10）；内部字段为 ExtraCount。
  收藏和战前设置共用此入口。
  `BanLingYong` 保存方案，`SelectBanSchemeList` 才是本局列表；战前索引 0 为推荐方案，正数取方案键 index-1。
  天赋详情的 `CurDescription` 直接读取参数表，仍显示原版额度。

- 游戏主体代码在 **MaJiang.dll**（interop 于 `BepInEx\interop\`，BepInEx 首次启动自动生成）；
  不是 Assembly-CSharp.dll。
- **不存在手牌常驻可胡结果**：`PlayerHandPaiMianContainer.CanHuPaiMianPayloads` 对局内恒为空。
  必须走事件入口。
- **听牌数据入口**：`PlayerPipeline.OnProcessTingResult(IReadOnlyDictionary<PaiMianPayload,
  IReadOnlyList<HuResult>>)`（场景 MonoBehaviour 公有方法）。开牌/未听以空字典调用；真听有数据。
  Harmony：`[HarmonyPatch(typeof(PlayerPipeline), nameof(PlayerPipeline.OnProcessTingResult))]` Prefix。
- Tuple 四元组原生可读：天然 `(底分?, 番, 倍率, …)`，`Item2`=倍率（0.9/2.25/2.81 与结算一致）。
- **结算面板**：`PlayerRoundStatistics._curHuPaiJieSuan`（旧 `HuPaiJieSuan` 属性在月圆奇谭版本已移除），`MultiplyNumbers` 数组 +
  `_curNumbers`(List<Decimal>) + `_totalNumber`(Decimal) + `TweenMultiplyNumbersNumber(int,float,Decimal)`
  数字动画。面板出现时 TMP 含 `sprite name`/`底分`/`倍率`/`Title`/`计分视为打出` 等签名。
- HashSet/HuResult 桶链取值：
  ```csharp
  for (int b = 0; b < set._buckets.Length; b++)
  {
      int i = set._buckets[b];
      while (i >= 0 && i < set._slots.Length)
      {
           // set._slots[i].value 即 FanZhong（interop 可能脏，见关键坑 10）
           i = set._slots[i].next;
      }
  }
  ```

## 关键坑（改代码必读）

1. **泛型接口门面无成员**：新版 Il2CppInterop 的 `IReadOnlyDictionary`/`IReadOnlyList`/
   `IEnumerable` 接口门面不暴露任何成员，不能 foreach/`.Count`。数据从**具体类**取：
   - `Dictionary<K,V>`：`_count` + `_entries[i].key/value`（`Entry{TKey,TValue}` 公开字段）
   - `List<T>`：`Count` / `Item`
   - `HashSet<T>`：见上桶链
2. **interop 对象间转换必须用原生 `Cast<T>()`**（`using Il2CppInterop.Runtime`）。
   托管强转/`as`/`(object)` 对 interop 门面一律失败——即使 T 完全相同。走 `il2cpp_class_is_assignable_from`。
3. **多层泛型参数要求层内 T 与接口完全一致**（旧 GetTotalScore 卡点，现已绕过不删）。
4. `HuResult.FanZhongs` 运行时是 `HashSet<FanZhong>`（非 List）。
5. **别显式调 `AddHarmonySupport`**（BepInEx6 已自动注册，再调抛重复键异常）。只用
   `new Harmony(GUID); harmony.PatchAll(asm);`。
6. `Il2CppSystem.Decimal` 不能直转 CLR `decimal`；用公开字段 `lo/mid/hi/flags` 位重建
   （`flags<0` 为负，`(flags>>16)&0x7F` 为 scale）。
7. `Il2CppSystem.ValueTuple`4` 有 `Item1..Item4`。
8. `PlayerRoundStatistics` 继承 `SaintsMonoBehaviour` → 引 `SaintsField.Runtime.dll`；
   读 `TMP_Text` 引 `Unity.TextMeshPro.dll` + `UnityEngine.UI.dll`。csproj 已配好。
9. **装 dll 前必须关游戏**（文件锁）。
10. **HashSet.Slot 原生布局固定，不要猜 stride**：数组数据从 `Pointer+0x20` 开始
    （klass8 + monitor8 + bounds8 + max_length8）；Slot 为 3 个 int
    `hashCode(0)/next(4)/value(8)`，stride=12。默认比较器下 enum 的 hashCode 就是枚举值，
    `FillFromSet` 固定读 `Pointer+0x20 + 12*i` 的 hashCode，并用 `KnownFanIds`
    （`_fanZhongPayloadList` 的 id 集合）逐个校验。旧版扫 `stride∈{12,16}` 且 stride 大者优先，
    可能把 `next` 指针误当番种 id、凭空多算番；已移除。真值集合为空或验不过 → 返回 false，
    调用方**跳过该胡型**（宁可不出预测也不显示错分数）。`slots raw` 诊断同样用 `+0x20`/stride12。
11. **结算数字动画**：`TweenMultiplyNumbersNumber` 改的是文本，动画中 0/1234567/中间值
    （如 `150 x 0 x 2.81`）。计分行用**稳定后的文本**（含 `sprite name` + ReadyNum 才采信），
    只镜像 `LastSettleFactors`，面板关闭(签名→false)即归 `--`。`_curNumbers`/`_totalNumber`
    RawDecimals 原生读待验证，别依赖。
12. **HUD 中文**：IMGUI 中文可正常渲染（已实测，字体回退到系统字体），`计分/和牌` 标签直接
    上屏。个别机器显示方块属字体回退缺失，不是代码问题。
13. `FanZhong` 枚举 id 前缀匹配：`FanZhongCtr=箭刻2/风刻2/全带幺4…` + `FanNum=X番` 是强旁证。
14. **NumberParser.CleanNumber**：保留逗号（ScorePreview 需要格式化数字）；SLMenuTrigger
    需要 `.Replace(",","")` 后再 `long.TryParse`。
15. **YamlConfig.Load**：接受文件名（如 `"Mod.yml"`），自动从 dll 所在目录加载。配置丢失时
    自动从 `defaults` 生成默认文件。四个 Mod 统一使用此接口。
16. **interop 程序集是存根，别指望反编译**：`BepInEx\interop\MaJiang.dll` 由 Il2CppInterop 生成，
    方法体只是 native 调用桩——Mono.Cecil 看不到游戏逻辑，`dumptypes --xref` 的调用图全是 0
    （原生逻辑在 `GameAssembly.dll`）。所以游戏规则只能「运行时调游戏 API」或「人工实测」，
    不能靠读 dll 猜。
17. **Linux(Proton) 下 BepInEx 可能压根不启动**：Wine 默认用 builtin 的 `winhttp.dll`，
    **忽略**游戏目录里的 doorstop 代理 → BepInEx 不注入，所有 mod 静默失效，而且
    `BepInEx\LogOutput.log` 连时间戳都不更新（看起来像"mod 没装"）。
    症状：游戏能玩、日志停在旧时间、插件列表里没有自己的 mod。
    解法：前缀里写 `HKCU\Software\Wine\DllOverrides` → `winhttp="n,b"`（对所有启动方式生效），
     仓库里 `tools/run_game_linux.sh` 会自动检查并补写。
18. **月圆奇谭引入 HybridCLR**：Unity 6000.3.21f1 / metadata v39，be.791 的 Cpp2IL 能正常生成，
    但无插件也会在 `MetadataCache_GetTypeInfoFromTypeDefinitionIndex_Hook.Hook(Int32)` 崩溃。
    xref 遍历误把 HybridCLR 的类型句柄路径当成整数索引函数，指针被截断。`Compatibility`
    在 Preloader Finalizer 只移除 Setup 中该钩子的安装调用，其他注入路径不变；普通插件 Load 太晚。
    生效范围限定 Unity 6.3 + HybridCLR.Runtime.dll + Il2CppInterop 1.5.3，参见上游 #260。
    `Class::Init ... using a substitute` 警告可保留，不要为消除警告改其他原生钩子。
    `Custom/Dlcs`、`Custom/Mods` 是游戏 SDK 内容目录，不是 BepInEx 插件目录。
    独立播放器不会可靠处理 `-quit`；安装器应等待完整加载标记后关闭自己启动的进程，不要等自然退出。
19. **托管辅助方法不应导出到 IL2CPP**：MonoBehaviour 上使用 CLR List/数组/自定义 enum 的方法
    应加 `[HideFromIl2Cpp]`，否则注册时出现 unsupported parameter / Assembly LingPreview.dll
    is not registered。Unity 的 Awake/Update/OnGUI 等生命周期方法不能隐藏。
20. **复活是异步队列**：`NeedTryRevive` 的 Prefix/Postfix 围绕协程创建，不代表复活完成；
    连续扣命需等原版协程和 `PopUIManager.AddCallBack` 的队列完成屏障，再处理剩余伤害。
    调度期间抑制同一地图管理器的 `OnHpChange` 自动复活，终态才通知原调用者。
21. **HarmonyX 与原生异常**：后续 Prefix 在前一个返回 false 后仍可运行，必要时检查 `__runOriginal`；
    native→managed trampoline 可记录并捕获异常，外层方法仍会返回。验收须检查状态、错误日志及完成回调。

## 工具 / 常用命令

```powershell
dotnet build -c Release                                          # 编译插件（各 mod 目录）
dotnet test Shared.Tests/Shared.Tests.csproj                     # 纯函数单测（任何目录都能跑）
.\build.bat / .\install.bat                                      # 快捷构建/安装（在各 mod 目录内执行，读 .env 游戏目录；
                                                                 #  根目录没有这两个入口，只有 install_mods.bat/.ps1）
   （各 mod 目录内的 build.bat/install.bat 只是调 ..\tools\modbat\build.bat / install.bat 的薄包装）
dotnet run --no-build -c Release -- "<interop.dll>" "<类型全名>"   # mod\tools\dumptypes 探查类型
taskkill //F //IM "Demonic Mahjong.exe"                          # 关游戏（带空格 exe 名）
```

dumptypes 用法细节：
- `*` 前缀 = 包含匹配，**勿带尾 `*`**；泛型全名含反引号，bash 用单引号包裹
  （如 `'Il2CppSystem.Collections.Generic.HashSet`1'`）。
- 可探查 `MaJiang.dll` / `Il2CppSystem.Core.dll`（HashSet 在此）。
- 开发拷贝：`E:\DemonicMahjong\DemonicMahjong\`（GameAssembly/global-metadata 哈希一致，
  可做 interop 试验）——路径走 .env 可加 `DEMONIC_COPY_DIR`。

## 待办（按优先级）

- [x] 和牌行番数 = 听牌按钮 FanNum 小番（多等待取最小）；已验证与结算一致。
- [ ] 交叉核对 `uiFanMin` 与 `payload.number` 求和（fanmap 日志）在若干对局中都相等；
      若总一致，可考虑去掉 UI 扫描（省 0.5s 关卡）。
- [ ] 计分行：`_curNumbers`/`_totalNumber` 原生读验证，替换「稳定文本」拿到权威值；
      确认动画完成前不显示 `x 0`。
- [ ] Boss 分（`RoundStatisticsBase.AiTotalScore`）、每局明细（GetTotalScore 四元组）V2。

## 开发规范

- **阶段性修改及时提交**：完成一个功能/修复后立即 `git commit`
- 提交信息格式：`feat/fix/chore: 简要描述`
- 改 `Shared/` 纯函数 → 补/改 `Shared.Tests/` 用例并跑 `dotnet test`（CI 会跑同一命令）。
- 四个 mod 目录下 `dotnet build` 必须 **0 警告 0 错误** 才算改完。
- 改安装器参数或菜单 → 跑 `tools/tests/installer-cli.Tests.ps1`；它在临时假游戏目录中真实调用
  PowerShell 5.1，验证 `-u/-Uninstall/-RemoveBepInEx/-Mods`、交互输入、取消/重试及 EOF。
  `-Mods` 是 string[]，主流程需用 `@(...)` 收集结果（PS 5.1 单个 PSCustomObject 没有 Count）。
  非 ASCII 的 .ps1 必须保留 UTF-8 BOM，避免 Windows PowerShell 5.1 错解码。
- 更新器在 `install_mods.ps1`：`-CheckUpdate` / `-Update`，安装菜单 C/U；只更新已安装的旧版 Mod。
  下载依次尝试 GitHub、gh.monlor.com、git.yylx.win、github.geekery.cn；API 不通则从校验后的 latest 包读取版本。
  已知 Release 时固定标签下载，核对 SHA256、包路径/结构/版本后从临时目录执行新版安装器；禁止降级当前项目或较新 Mod。
  `tools/tests/updater.Tests.ps1` 用真实 ZIP 和文件、模拟网络/子安装器覆盖失败回退、配置保留与临时目录清理。
