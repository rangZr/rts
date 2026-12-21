# 内容目录

八类定义的数据脚本各自提供只读 ROWS。目录自动发现脚本并校验跨类 ID、生产依赖、领主技能和地标。RaceDef.roster 决定可玩单位，sort_order 决定卡片次序。

增加图集时同步核对 visuals.gd 和 artifacts/fallback-assets.json。执行 python tools/check_content.py，检查缺项、重复、四向帧、透明通道、替代资源与过期记录。

[工程验收与回滚](../../docs/architecture/README.md)
