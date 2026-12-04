## 改动 / What changed

<!-- 简述改动；如涉及 Mod，请写清版本号变化 / Short summary; if a mod changed, note the version bump. -->

## 验证 / Verification

- [ ] `dotnet build <Mod>/<Mod>.csproj -c Release` —— 0 警告 0 错误 / 0 warnings, 0 errors
- [ ] `dotnet test Shared.Tests/Shared.Tests.csproj` 全绿 / all green
- [ ] 改 `Shared/` 纯函数时已补/改单测 / Tests added or updated for pure-function changes
- [ ] 改 Mod 时已用 `tools/set-mod-version.ps1 <Mod> <版本>` 提升版本 / Mod version bumped
- [ ] 实机验证并贴出关键日志 / In-game verified with relevant log lines

## Nexus 影响 / Nexus impact

<!-- 该 PR 是否会让某个 Mod 版本变化并触发同步？/ Does this PR bump a mod version and trigger sync? -->
