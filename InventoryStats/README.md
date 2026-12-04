[中文](README.md) | [English](README.en.md)

# InventoryStats — 牌库与遗物统计

在屏幕左侧显示三项合计，默认只在打开背包 / 地图时出现：

- **念灵＋牌灵**：`18(8)` 表示牌库有 18 种牌永久附有念灵或牌灵，其中 8 种是念灵。
- **宝牌＋负面宝牌**：`12(3)` 表示 12 种牌永久附有宝牌，其中 3 种是负面宝牌。
- **诅咒遗物**：当前持有且带「诅咒」标签的遗物件数。

同一种牌同时有牌灵和宝牌时两项各计 1；临时附着不计入；重复持有的遗物按件计数。

## 配置

`BepInEx\plugins\InventoryStats.yml`（首次运行自动生成，改后重启游戏）：

```yaml
display: bag     # bag = 只在背包/地图显示；always = 本局地图和牌桌常驻，大厅隐藏
yoffset: 0       # 沿屏幕左侧从下往上移动的比例：0 左下角，0.5 左侧居中，1 左上角
fontsize: 24     # 字体大小 8–96
```

窗口放不下时 HUD 会等比缩小以保留完整三行。旧配置缺少的项使用默认值。

## 安装与依赖

- 需要 **BepInEx 6 (IL2CPP, x64)**；建议 `be.791` 或更新版本。
- 把 `InventoryStats.dll` 放进 `BepInEx\plugins\`。
- 月圆奇谭版本需另外安装单独发布的 **Compatibility** 启动补丁，把 `DemonicMahjong.Compatibility.dll` 放进 `BepInEx\patchers\`。
- 与其他同仓库插件无已知冲突。

## 排错

启动日志应有：

```
[InventoryStats] v<版本> loaded, display=bag
```

若某项计数看起来不对，先确认统计口径：只算永久附着，临时附着不算；遗物按持有件数算。

## 卸载

删除 `BepInEx\plugins\InventoryStats.dll` 和 `InventoryStats.yml`。

## 源码与反馈

- [GitHub 仓库](https://github.com/wufeng5702/demonicmahjong-mod)
- [提交 Issue](https://github.com/wufeng5702/demonicmahjong-mod/issues)
