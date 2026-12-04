[中文](README.md) | [English](README.en.md)

# BanLingYongLimit — 封禁灵俑额度

为**已解锁**的四种禁咒稀有度各增加 10 个封禁名额：实际额度 = 游戏内置额度 + `count`。默认满级时变为普通 **40**、稀有 **45**、史诗 **40**、传说 **19**。

![收藏界面的封禁灵俑](https://raw.githubusercontent.com/wufeng5702/demonicmahjong-mod/main/assets/images/e5fa339e348a620aa8889842b4fcc38eea6aaa76ca66b68107ff141c71e0f360.jpg)

## 用法

1. 进入收藏界面的封禁设置，已解锁稀有度的额度应为内置额度 + `count`。
2. 选择灵俑并保存方案。
3. **战前选择刚保存的自定义方案再开局**——角色推荐方案不会自动用满新增额度。

其他注意：

- 禁咒至少升到 1 级才生效；原本额度为 0 的稀有度仍是 0。
- 额度是各稀有度的可选上限，实际能选多少取决于已解锁的灵俑。
- 天赋详情页仍显示原天赋参数；实际额度以收藏 / 战前设置为准。
- 降低 `count` 或关闭 Mod 后，已有方案和当前对局的封禁列表不会被自动裁剪，需要在收藏界面手动取消并重新保存。

## 配置

`BepInEx\plugins\BanLingYongLimit.yml`（改后重启游戏）：

```yaml
enabled: true
count: 10      # 每种稀有度额外增加的额度；负数按 0 处理，0 = 用内置额度
```

非整数或超出整数范围的值回退到 `10`；相加结果最多为 `int.MaxValue`，不会溢出。天赋升级后新增额度会随内置额度一起增加。

## 安装与依赖

- 需要 **BepInEx 6 (IL2CPP, x64)**；建议 `be.791` 或更新版本。
- 把 `BanLingYongLimit.dll` 放进 `BepInEx\plugins\`。
- 月圆奇谭版本需另外安装单独发布的 **Compatibility** 启动补丁，把 `DemonicMahjong.Compatibility.dll` 放进 `BepInEx\patchers\`。

## 排错

```
BanLingYongLimit cfg: enabled=True count=10 (extra quota; unlocked talents only)
harmony patches applied
BanLingYongLimit: BanLingYong1 quota 30 -> 40
```

最后一类日志在每种稀有度首次查到已解锁额度时输出一次。验证重点：额度显示为内置额度 + `count`、满额后不能再加、取消封禁正常、保存重启后方案仍可用。

## 卸载

删除 `BepInEx\plugins\BanLingYongLimit.dll` 和 `BanLingYongLimit.yml`。

## 源码与反馈

- [GitHub 仓库](https://github.com/wufeng5702/demonicmahjong-mod)
- [提交 Issue](https://github.com/wufeng5702/demonicmahjong-mod/issues)
