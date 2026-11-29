# Linux（Proton）注意事项

游戏是 Windows 版，Linux 上走 Proton。**默认情况下 BepInEx 不会加载**：Wine 会用 builtin 的
`winhttp.dll`，忽略游戏目录里的 doorstop 代理。表现为游戏能玩，但所有 Mod 静默失效，
`BepInEx/LogOutput.log` 的时间戳也不更新。

## 解决方式（一次就够，对 Steam 图标启动也生效）

用仓库里的启动脚本，它会自动检查并写入前缀的 DllOverrides，然后启动游戏：

```bash
tools/run_game_linux.sh
```

等价的手工做法：

```bash
STEAM_COMPAT_DATA_PATH=~/.local/share/Steam/steamapps/compatdata/3444020 \
  ~/.local/share/Steam/steamapps/common/Proton\ -\ Experimental/proton run reg.exe \
  add "HKCU\Software\Wine\DllOverrides" /v winhttp /d "n,b" /f
```

## 验证

启动后 `BepInEx/LogOutput.log` 时间戳应更新，并能看到类似：

```
[BepInEx] Loading [ScorePreview <版本>]
Chainloader startup complete
```

只看到 `Chainloader initialized` 不算完整加载。
