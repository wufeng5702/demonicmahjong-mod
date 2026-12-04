[中文](README.md) | [English](README.en.md)

# LingPreview — 幻灵台牌灵提示

在**幻灵台**附牌灵时，用悬浮面板直接告诉你「这个牌灵会把牌变成什么」，不用自己心算。

![幻灵台牌灵变换提示](https://raw.githubusercontent.com/wufeng5702/demonicmahjong-mod/main/assets/images/505f3350cb719dbd48a1b74a1cbc718ddb97f871fd8d151b26700360f43e8486.jpg)

```
象灵   确认 1/1
数字 +2 循环（数牌/风牌/三元牌；数牌 9→2）
数牌    1→3 | 2→4 | 3→5 | 4→6 | 5→7 …
风牌    东风→西风 | 南风→北风 | …
三元牌  红中→发财 | 白板→红中 | …
▶ 北风  →  南风
```

**只在幻灵台界面开着时显示**，其他界面（包括对局中）完全不出现。覆盖地图上的幻灵台 GameEvent 节点（含魏征/玉兔被动等送的附灵机会）；**不覆盖**背包里的「牌面工作台」（另一套界面）。只读游戏状态，不改游戏数据。

## 支持的牌灵

| 牌灵 | 规则 | 作用范围 |
|------|------|----------|
| **象灵** | 数字 +2（1 起算循环：8万→1万、9万→2万） | 数牌 / 风牌 / 三元牌 |
| **鼠灵** | 数字 -2（1 起算循环：1→8、2→9） | 数牌 / 风牌 / 三元牌 |
| **马灵** | 相邻两数互换：1↔2、3↔4、5↔6、7↔8，9→8 | 只对数牌，风牌/三元牌无效 |

象/鼠的偏移量取自游戏自己的 `numberDiff`，游戏改数值会自动跟随；马灵规则写死。其他牌灵（万/筒/索/风/山/顺/狐/鬼/龙灵等）只显示游戏自带说明文案，不逐张展开——随机类牌灵的结果依赖牌库/手牌，预览没有意义。

## 配置

`BepInEx\plugins\LingPreview.yml`（首次运行自动生成，改后重启游戏）：

```yaml
enabled: true    # 是否显示提示面板
fontsize: 18     # 字体大小
linespacing: 10  # 行距，越大越松
xoffset: 0.5     # 水平锚点 = 屏幕宽度 × 比例（0.5 = 居中）
yoffset: 0.0     # 垂直锚点 = 屏幕高度 × 比例（0 = 贴顶）
detail: full     # full = 完整映射表；brief = 只一行摘要 + 当前牌
debug: false     # true = 输出诊断日志
```

锚点用比例，换分辨率/窗口化不用重调。`detail: brief` 示例：

```
鼠灵  确认 1/1
数字 -2 循环（数牌/风牌/三元牌；数牌 9→7）
▶ 白板  →  发财
```

## 安装与依赖

- 需要 **BepInEx 6 (IL2CPP, x64)**；建议 `be.791` 或更新版本。
- 把 `LingPreview.dll` 放进 `BepInEx\plugins\`。
- 月圆奇谭版本需另外安装单独发布的 **Compatibility** 启动补丁，把 `DemonicMahjong.Compatibility.dll` 放进 `BepInEx\patchers\`。
- 不要放进 `Custom/Mods`，那是游戏 SDK 目录，不是 BepInEx 插件目录。

## 排错

```
[LingPreview] v<版本> loaded
LingPanel active xoffset=0.5 yoffset=0 fontsize=18 detail=full
ling -> 象灵 … | ▶ 北风  →  南风
```

面板不出现时先看 `debug: true` 下的 `[probe] state ...` 行：它列出「节点在跑 / 控制器在场景里 / 界面可见 / 未被隐藏、未结束」四个旗标，以及当前认到的灵和选中的牌。面板在幻灵台打开后约 0.15 秒出现（轮询间隔），不是零延迟。

## 卸载

删除 `BepInEx\plugins\LingPreview.dll` 和 `LingPreview.yml`。

## 源码与反馈

- [GitHub 仓库](https://github.com/wufeng5702/demonicmahjong-mod)
- [提交 Issue](https://github.com/wufeng5702/demonicmahjong-mod/issues)
