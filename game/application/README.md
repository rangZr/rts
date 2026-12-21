# 应用服务

BattleSession 负责本地、AI 和网络帧。submit 先调用 CommandRouter.validate，校验成功才交给 MatchState.apply_command。CommandResult.code 驱动逻辑，text 供显示。

BattleReadModel 在每次读取时复制实体、选择、卡片和队列，并递归冻结容器。测试见 integration/router、architecture/isolation 和 flows/hud_layout。

[工程验收与回滚](../../docs/architecture/README.md)
