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
