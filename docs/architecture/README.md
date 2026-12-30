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

每项须返回 0。全量测试递归发现 tests 下每个 gd 脚本，分别启动引擎，完整输出保存在 artifacts/test-results.json。异常或超时单独留档。Golden 校验当前四族工人规则的两份只读基准 `tests/golden/v060_workers.json` 与 `tests/golden/economy_land_workers.json` 的 SHA-256。旧版 `v060.json` 与 `economy_land.json` 继续保留，供历史复验使用。实际值写入 artifacts/golden-actual.json。禁止按当前结果覆盖基准。先比较随机数、系统调用顺序、对象排序、命令与 tick、数值类型。

基准使用 9911、4 队、1000 个固定步长。一轮热身，七轮计时，取中位数，排除建图和序列化。从 P7 起，中位耗时上限为 P0 的 105%。模拟顺序保持据点、潮汐、分离、视野、怪物、空间索引、四队、投射物。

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

每阶段的文件清单、命令、退出码和失败复测记录保存在同目录 P0 至 P8 报告、[R1 移除验收](R1.md) 和 [R2 命令反馈与名册复核](R2.md) 内。通过 [基线](baseline.md) 和 [兼容登记](migration.md) 核实回滚点与旧协议边界。

双进程测试由 PowerShell 同时管理房主和客户端。当前仅验证本机 TCP 回环。无头环境不截图、不加载音频。需要复验历史时运行 `python tools/verify_golden_history.py`，它在 artifacts 的独立临时目录中读取 Git 原版并复算含筑墙命令的 17 个检查点及无墙经济场景的 5 个检查点。追加 --compare-live 还会将三个模式、四个种族分别与当前模拟对照，逐 tick 核对随机状态与指纹，每 25 tick 比较完整快照。此工具需要原版、P0 和 P8 的 Git 对象，不会覆盖参考文件。

## 逐阶段验收记录

以下数字来自各阶段通过门禁的独立运行。测试数量按递归发现的脚本计算。各报告含文件清单、命令、退出码、已知问题和后续安排。

| 阶段 | 提交 | 通过脚本 | 四队 1000 tick 中位毫秒 |
| --- | --- | ---: | ---: |
| [P0 备份与基线](P0.md) | 97f19fd | 22 | 2535.466 |
| [P1 内容与长枪兵](P1.md) | 82e6a8e | 24 | 2481.875 |
| [P2 统一命令](P2.md) | 8dc2125 | 25 | 2518.562 |
| [P3 经济与施工](P3.md) | 9b1879b | 26 | 2573.163 |
| [P4 战斗与移动](P4.md) | 44986ca | 27 | 1177.190 |
| [P5 运行时类型](P5.md) | 6068b99 | 28 | 1113.962 |
| [P6 只读 HUD](P6.md) | 8eff456 | 29 | 1087.050 |
| [P7 表现与基础设施](P7.md) | 3b864b5 | 33 | 1034.477 |
| [P8 清理过渡层](P8.md) | d90b5ba | 35 | 1143.360 |
| [R1 移除城墙和流民](R1.md) | 2dc47bc | 35 | 1136.506 |
| [R2 命令反馈与名册](R2.md) | 见本报告的提交记录 | 36 | 1115.364 |

P0 至 P8 的全量回放文件一致。R1 和 R2 使用相同的无墙经济输入，其余两场回放仍按原版核验。所有阶段架构违例均为 0。
