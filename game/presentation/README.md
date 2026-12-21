# 界面与渲染

hud.gd 向 screens 和 hud 面板分发只读帧。控件在 widgets，配色与字体在 theme。面板通过应用快照读取查询结果。

actors 保留分层排序，render 负责单位、建筑、特效和纹理。world_view 持有当前地图纹理。验收包括两档布局、图集、四方向与换局缓存。

菜单与 HUD 无需按旧实体类型过滤卡片。卡组来自目录，控制器只提交当前动作。纹理测试按定义的 procedural 属性区分程序绘制和图集。

[工程验收与回滚](../../docs/architecture/README.md)
