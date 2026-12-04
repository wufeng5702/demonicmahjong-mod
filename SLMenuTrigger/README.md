[中文](README.md) | [English](README.en.md)

# SLMenuTrigger — 自动暂停（SL 辅助）

牌堆耗尽时自动比较玩家与 Boss 的分数；如果玩家落后，就暂停游戏，给你时间执行 SL（存档/读档）或重新规划策略。

![牌堆耗尽时自动暂停](https://raw.githubusercontent.com/wufeng5702/demonicmahjong-mod/main/assets/images/6fcb8624e9e0cfba0f87a12d11ac5a71532fbb5c7595a18ee3230afa25fd7744.jpg)

## 行为

1. 正常对局，牌堆剩余为 `0` 时自动读取双方分数。
2. 玩家分数 < Boss 分数 → 游戏冻结（`Time.timeScale = 0`），屏幕中央显示「当前分数落后，游戏已暂停，按 ESC 打开菜单…」。
3. 按 `ESC` 打开菜单查看分数 / 规划策略，关闭菜单即继续游戏，并进入 2 秒冷却，避免反复触发。

> **卖血策略注意**：如果你故意输分来触发遗物/灵俑效果，暂停会打断操作。按 `ESC` 打开再关闭菜单即可，2 秒冷却内不会再次触发。

暂停只改 `Time.timeScale`，不创建自定义 UI，完全兼容游戏自身菜单。恢复点有三处：菜单关闭、Mod 被禁用/卸载、组件销毁兜底；兜底只在 `timeScale` 仍等于本 Mod 设的值时才恢复，不会覆盖游戏自己的倍速。

## 配置

`BepInEx\plugins\SLMenuTrigger.yml`（首次运行自动生成，改后重启游戏）：

```yaml
enabled: true    # false = 关闭自动暂停
fontsize: 24     # 屏幕提示字体大小
```

## 安装与依赖

- 需要 **BepInEx 6 (IL2CPP, x64)**；建议 `be.791` 或更新版本。
- 把 `SLMenuTrigger.dll` 放进 `BepInEx\plugins\`。
- 月圆奇谭版本需另外安装单独发布的 **Compatibility** 启动补丁，把 `DemonicMahjong.Compatibility.dll` 放进 `BepInEx\patchers\`。
- 与 `ScorePreview`、`AutoContinue` 等插件无已知冲突。

## 排错

```
[SLMenuTrigger] v<版本> loaded
SLMenuTrigger cfg: enabled=True fontsize=24
牌堆耗尽! Player 1254 < Boss 5113. Pausing. TimeScale=0
Game resumed by other means. Restored TimeScale=1. Cooldown 2s.
```

游戏 UI 路径在后续更新中变化时，可能需要调整常量（`PlayerPath` / `AiPath` / `DeckPath` / `BossDeckPath`）。

## 卸载

删除 `BepInEx\plugins\SLMenuTrigger.dll` 和 `SLMenuTrigger.yml`。Mod 卸载时会自动恢复 `TimeScale=1`。

## 源码与反馈

- [GitHub 仓库](https://github.com/wufeng5702/demonicmahjong-mod)
- [提交 Issue](https://github.com/wufeng5702/demonicmahjong-mod/issues)
