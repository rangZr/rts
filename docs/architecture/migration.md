# 迁移登记

## P1

- ContentRegistry 暂为 ContentCatalog 的只读访问入口。生产、AI、HUD、测试统一使用目录，旧名册断言迁移且旧 LAN 命令转换测试通过后在 P8 删除。
- 长枪兵先经 BattleSession、CommandRouter、ProductionSystem 和 BattleReadModel。其他生产命令走原入口。P2 接通所有命令后移除按长枪兵 ID 分流的判断。
- P1 的技能、科技、建筑定义已导入目录。旧规则表在 P3 至 P8 分组切换调用方，切换后删除重复表。经典科技队列保持原来的倍率和时长。
- 单位缺少行军图集时由资源解析器选择定义中的 fallback_visual_id。地标外观沿用民居。登记文件为 artifacts/fallback-assets.json。补齐对应图集并通过四向、透明通道与渲染验证后移除该记录。

## P2

- 长枪兵分流已清理。TIDE4 的短键仍表示原价、原工期、原供给，不能直接换成新卡片数值。仅在 CommandRouter 解析旧键，规范 ID 与报价信息分别传递。下一次协议升版且所有旧回放已转换后才能下线短键。当前帧格式不增加字段，序号从主机的有序帧按席位重建。
- match.gd 的 command、apply_order、network_step 仅供原测试入口。待全部断言切换到会话后删除。新调用统一使用 BattleSession。原先的结构体方法在 P3 和 P4 迁移到领域系统。

## P4

- tactics.gd 仅转发旧测试与界面方法。战斗、移动、目标、波次、AI、建筑选址都已有各自系统。测试和界面改用显式接口后移除。
- MatchState 的原有方法只做过渡委托。P5 将实体构造、队伍步进和指令实施继续拆分，消除内部转发。
