[中文](README.md) | [English](README.en.md)

# AutoContinue — 自动跳过等待环节

自动点击游戏里那些「等玩家点一下」的按钮，减少重复操作。默认开启公告继续、Boss 战继续和预战面板快捷键；结算自动继续与随机模式轮播加速默认关闭。

## 主要功能

| 场景 | 默认行为 | 配置项 |
|------|----------|--------|
| 启动公告 | 自动点【继续】，延迟 2 秒 | `announce_enabled` / `announce_delay` |
| Boss 战加载 | 自动点【点击继续】，延迟 1 秒 | `battle_enabled` / `battle_delay` |
| 对局结算 | 默认关闭，延迟 5 秒 | `result_enabled` / `result_delay` |
| 随机模式角色轮播 | 默认关闭；开启后把轮播压到 0.05 秒 | `random_scroll_enabled` / `random_scroll_time` |
| 预战面板直跳随机角色 | 默认开启，↑/↓ | `random_jump_enabled` / `random_jump_key` |
| 预战面板开始游戏 | 默认开启，空格 | `start_game_enabled` / `start_game_key` |

预战快捷键只在预战面板生效：↑/↓ 等同点击随机角色卡（走游戏自己的选中路径），空格等同点击【开始游戏】。按键名逗号分隔、大小写不敏感，可用新输入系统的 `Key` 名（如 `UpArrow`、`Space`、`Digit1`）或 `Mouse0`–`Mouse4`（`0` 左键、`1` 右键、`2` 中键、`3` 后退侧键、`4` 前进侧键）。无效名字会在日志里告警并跳过。

## 配置

`BepInEx\plugins\AutoContinue.yml`（首次运行自动生成，改后重启游戏）：

```yaml
announce_enabled: true
announce_delay: 2.0

battle_enabled: true
battle_delay: 1.0

result_enabled: false
result_delay: 5.0

random_scroll_enabled: false
random_scroll_time: 0.05

random_jump_enabled: true
random_jump_key: UpArrow,DownArrow
start_game_enabled: true
start_game_key: Space
```

## 安装与依赖

- 需要 **BepInEx 6 (IL2CPP, x64)**；建议 `be.791` 或更新版本。
- 把 `AutoContinue.dll` 放进 `BepInEx\plugins\`。
- 月圆奇谭版本需另外安装单独发布的 **Compatibility** 启动补丁，把 `DemonicMahjong.Compatibility.dll` 放进 `BepInEx\patchers\`。
- 与 `ScorePreview`、`SLMenuTrigger` 等插件无已知冲突。

## 排错

```
[AutoContinue] v<版本> loaded
AutoContinue cfg: announce=True/d=2 battle=True/d=1 result=False/d=5 ...
AutoContinue: clicked Battle btn=... text=[点击继续]
AutoContinue: prewar jump -> random card index=9/9
```

若日志里始终没有 `AutoContinue: clicked ...`，可能是该版本的按钮不是 `UnityEngine.UI.Button`（自定义点击组件），需要改用 EventSystem 或直接调用面板方法。

## 卸载

删除 `BepInEx\plugins\AutoContinue.dll` 和 `AutoContinue.yml`。

## 源码与反馈

- [GitHub 仓库](https://github.com/wufeng5702/demonicmahjong-mod)
- [提交 Issue](https://github.com/wufeng5702/demonicmahjong-mod/issues)
