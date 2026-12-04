[中文](README.md) | [English](README.en.md)

# ScorePreview — 分数预览

对局中在屏幕左上角显示**预计得分**，直接读取游戏自己的结果，不修改游戏逻辑。

![对局中的分数预览 HUD](https://raw.githubusercontent.com/wufeng5702/demonicmahjong-mod/main/assets/images/8d38e5136841cd22a86ea27e9b6f3efdc06fcedd8cc986d900a977d020e821a8.jpg)

```
计分: 底分 x 番数 x 倍率 = 预计分     （领取计分按钮可用时显示；计分面板打开后镜像真实结算）
和牌1/2/3: 底分 x 番数 x 倍率 = 预计分 （听牌时显示，按得分从小到大取前三）
```

## 主要功能

- **番数不靠估算**：计分番数读游戏 UI；和牌番数优先用听牌钩子复用游戏结算结果，并以听牌面板 `FanNum` 兜底。
- **底分精确**：优先读 `PlayerRoundStatistics` Buff 数据，UI 的 `K/M` 缩写文本只作后备。
- **倍率实时**：优先读玩家独立倍率文本。
- **结算镜像**：计分面板打开后直接镜像真实结算数字。
- **HUD 可下移**：按屏幕高度比例调整位置，换分辨率不变形。

「和牌1/2/3」来自同一个听牌钩子，按**番数 × 倍率升序**排列取前三，所以显示顺序是「便宜的在上」，不是按番型或听牌张数排。

## 配置

`BepInEx\plugins\ScorePreview.yml`（首次运行自动生成，改后重启游戏）：

```yaml
yoffset: 0.1    # HUD 距顶部下移量 = 屏幕高度 × 该比例
fontsize: 24    # 字体大小
debug: false    # true = 输出诊断日志（定位读数问题时开）
```

## 安装与依赖

- 需要 **BepInEx 6 (IL2CPP, x64)**；建议 `be.791` 或更新版本。
- 把 `ScorePreview.dll` 放进 `BepInEx\plugins\`。
- 月圆奇谭版本需另外安装单独发布的 **Compatibility** 启动补丁，把 `DemonicMahjong.Compatibility.dll` 放进 `BepInEx\patchers\`（否则启动可能崩溃）。
- 本 Mod 与其他同仓库插件无已知冲突。

## 排错

看 `BepInEx\LogOutput.log`：

```
[ScorePreview] v<版本> loaded
ScoreHud active yoffset=0.1 fontsize=24 debug=False
Diag: uiFanMin=15 from [15,16]        # 和牌番数取自听牌面板
hud -> 计分: 150 x 6 x 2.25 = 2025 ...
```

`计分:` 长期显示 `--` 时把 `debug` 打开，看 `[diag]` / `[scene]` / `[deep]` 日志。结算数字是动画的，计分行只在数字稳定后才采信，动画途中可能短暂显示为 `x 0`。

## 卸载

删除 `BepInEx\plugins\ScorePreview.dll` 和 `ScorePreview.yml`；Compatibility 补丁是单独发布的 Mod，按需单独卸载。

## 源码与反馈

- [GitHub 仓库](https://github.com/wufeng5702/demonicmahjong-mod)
- [提交 Issue](https://github.com/wufeng5702/demonicmahjong-mod/issues)
