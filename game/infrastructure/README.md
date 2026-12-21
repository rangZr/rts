# 基础设施

net/tcp_transport.gd 负责 TCP 生命周期和限长分帧。protocol.gd 保留 TIDE4 字段并构建 BattleCommand。lan_session.gd 维护席位、时钟和校验和。

音频服务在无头环境不加载资源。storage/preferences.gd 只保存窗口选项。联机验收覆盖大厅重入、双进程界面、四席回环和断线接管。

issue 返回本次发送是否成功。房主队列沿用每席每帧八条的上限，写入失败不会产生成功反馈。命令是否执行由同步帧中的 BattleSession 判定。没有额外的确认报文。

[工程验收与回滚](../../docs/architecture/README.md)
