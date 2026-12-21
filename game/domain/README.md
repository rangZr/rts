# 对局领域

model 保存实体、结算状态和队列。systems 包含经济、施工、生产、战斗、移动、目标、技能、波次、AI 和视野规则。world 维护地形、路径与视野格。

step 的系统顺序和随机数消耗影响回放。先跑 tests/golden/replay.gd，再运行四族流程和性能基准。领域不依赖节点、输入、网络或音频。

[工程验收与回滚](../../docs/architecture/README.md)
