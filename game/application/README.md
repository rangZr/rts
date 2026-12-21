# 应用服务

BattleSession 负责本地、AI 和网络帧。submit 先调用 CommandRouter.validate，校验成功才交给 MatchState.apply_command。CommandResult.code 驱动逻辑，text 供显示。

BattleReadModel 在每次读取时复制实体、选择、卡片和队列，并递归冻结容器。测试见 integration/router、architecture/isolation 和 flows/hud_layout。

无效内容返回 unknown_content，未知编组动作返回 invalid_group。两者都保留对应的帧序号，不进入对局逻辑。LAN 协议层只负责语法与编解码。

resolved 向本地控制器提供最终的 BattleCommand、CommandResult 和 AI 标记。成功或失败由 ok 和 code 表示，text 只供显示。菜单和生产页通过只读模型从同一名册获取训练场所与兵种数量。

[工程验收与回滚](../../docs/architecture/README.md)
