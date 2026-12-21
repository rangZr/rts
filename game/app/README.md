# 场景与流程

main.gd 只装配依赖并接收节点回调。app_root.gd 负责启动和退出，game_flow.gd 负责状态切换与帧顺序。screen_state.gd 定义稳定屏幕名。

输入与按钮交给 input_controller、menu_controller、selection_controller 和 battle_interaction。镜头与局域网菜单各自维护交互。界面帧由 hud_inputs 收集窗口值与选择 ID。

battle_interaction 依据 CommandResult.ok 反馈本地操作。联机发送成功只代表请求进入队列或写入连接。面板高亮、攻击巨兽和施法提示等待 BattleSession.resolved，忽略其他席位、AI 和未通过校验的命令。训练与研究提示由生产系统统一发出。

[工程验收与回滚](../../docs/architecture/README.md)
