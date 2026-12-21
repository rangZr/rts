# 最后一潮工程验收

从工程根目录执行。Godot 按 GODOT_BIN、当前 PATH 中的 godot 的顺序解析。Windows 如有 python 商店占位程序，可先在当前 PowerShell 窗口执行 `Set-Alias -Name python -Value (py -3 -c "import sys; print(sys.executable)") -Scope Local`。

```powershell
powershell -ExecutionPolicy Bypass -File tools/run_godot_test.ps1 -Script tests/simulation.gd
powershell -ExecutionPolicy Bypass -File tools/run_all_tests.ps1
python tools/check_architecture.py
python tools/check_content.py
$engine = if ($env:GODOT_BIN) { $env:GODOT_BIN } else { 'godot' }
& $engine --headless --path . --script tools/benchmark.gd
```

每项须返回 0。全量测试递归发现 tests 下每个 gd 脚本，分别启动引擎，完整输出保存在 artifacts/test-results.json。异常或超时单独留档。Golden 只读 tests/golden/v060.json，实际值写入 artifacts/golden-actual.json。禁止按当前结果更新基准。先比较随机数、系统调用顺序、对象排序、命令与 tick、数值类型。

基准使用 9911、4 队、1000 个固定步长。一轮热身，七轮计时，取中位数，排除建图和序列化。P7 和 P8 需要低于 P0 的 105%。模拟顺序保持据点、潮汐、分离、视野、怪物、空间索引、四队、投射物。

## 迁移顺序

P0 建立基线。P1 先打通人类长枪兵。P2 统一命令。P3 按经济、生产、施工拆分。P4 按战斗、移动、技能、目标、波次、AI 拆分。P5 将状态类型化。P6 以只读模型拆 HUD。P7 分离渲染、地图、网络和音频。P8 清理旧入口。每一步独立验证、提交。本目录保留各阶段的验收记录。

## 当前目录

| 入口 | 模块职责 |
| --- | --- |
| [场景装配](../../game/app/README.md) | main.gd 组合场景，app_root 连接节点，game_flow 控制菜单、开局和结算 |
| [应用](../../game/application/README.md) | 会话步进、路由、结果、只读模型 |
| [内容](../../game/content/README.md) | definitions、data、text、名册、定义验证与模型解析 |
| [领域](../../game/domain/README.md) | model、systems、world 三部分都可脱离渲染和输入 |
| [表现](../../game/presentation/README.md) | screens、hud、theme、widgets、render、world_view |
| [基础设施](../../game/infrastructure/README.md) | net、audio、storage |
| tests/ | unit、integration、flows、golden、architecture 与原有顶层场景用例 |

每阶段的文件清单、命令、退出码和失败复测记录保存在同目录 P0 至 P8 报告内。通过 [基线](baseline.md) 和 [兼容登记](migration.md) 核实回滚点与旧协议边界。

双进程测试由 PowerShell 同时管理房主和客户端。当前仅验证本机 TCP 回环。无头环境不截图、不加载音频。需要复验历史时运行 `python tools/verify_golden_history.py`，它在 artifacts 的独立临时目录中读取 Git 原版并比对基准，不写参考文件。
