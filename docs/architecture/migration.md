# 迁移登记

## P1

- ContentRegistry 暂为 ContentCatalog 的只读访问入口。生产、AI、HUD、测试统一使用目录，旧名册断言迁移且旧 LAN 命令转换测试通过后在 P8 删除。
- 长枪兵先经 BattleSession、CommandRouter、ProductionSystem 和 BattleReadModel。其他生产命令走原入口。P2 接通所有命令后移除按长枪兵 ID 分流的判断。
- P1 的技能、科技、建筑定义已导入目录。旧规则表在 P3 至 P8 分组切换调用方，切换后删除重复表。经典科技队列保持原来的倍率和时长。
- 单位缺少行军图集时由资源解析器选择定义中的 fallback_visual_id。地标外观沿用民居。登记文件为 artifacts/fallback-assets.json。补齐对应图集并通过四向、透明通道与渲染验证后移除该记录。
