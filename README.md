# 最后一潮 · Godot 试玩版 0.6.0

用 Godot 4.7.2 打开 [project.godot](project.godot)，按 **F5** 运行。主场景是 [game/main.tscn](game/main.tscn)。封面采用竖排菜单，点击「开始游戏」后依次选择模式和种族。唯一地图是翠绿王境。按 **Enter** 进入模式选择，模式页按 **1～3** 快速选择，按 **J** 进入局域网大厅。

[Windows 试玩包](build/LastTide-Windows.zip) · [操作说明](docs/last-tide/demo/PLAY.txt) · [美术与字体署名](credits/ASSETS.txt) · [前期选材和规则](docs/last-tide/README.md)

![翠绿王境开局，鼠标框选骑马领主与部队](docs/last-tide/demo/box.png)


## 0.4 地图交互更新

- 草地地图保留中央湖、河流、桥梁与四方主城骨架，树林、据点和装饰使用对局种子轻微随机化。相同种子可复现，局域网由房主同步。
- 鼠标贴近战场边缘会平滑滚屏，HUD、弹窗、框选和建筑放置期间不会抢占输入。设置中可关闭。
- 领地页只保留经济建筑、军事建筑和地标入口。城墙与城门不再出现在玩家界面，底层旧模拟仅用于兼容历史测试数据。
- 农民加入卡住检测、等待、重新寻路处理，生产、施工和资源运输继续使用原有真实单位循环。
- 方案 C 的 Tiny Swords 像素风、陆地地图共用同一套建筑、单位、旗帜和特效素材。

## 0.5.1 种族与战场更新

- 开局增加人类、精灵、兽族、亡灵四种族选择。四族都显示 8 个独立单位定义，旧版三族仍沿用兼容战斗机制。
- 大厅升级采用 I、II、III 级门槛。市场、雷塔、魔法学院和高级单位需要达到对应大厅等级。
- 单位加入攻击标签、防御标签和独立的固定反制加伤，单位卡读取内容定义中的最终属性。
- 人类和兽族每 8 秒自动补充劳动力，精灵和亡灵不生成农民。精灵获得生命树式自然产出，亡灵通过击杀积累魂质并使用地下召唤队列。
- 兵营和魔法学院分别显示对应的部队卡，点击后扣除资源并加入生产队列。训练单位只占用军事人口，平民人口保持不变，右侧队列条目可以取消并退款。
- 主城上方的环形进度条表示自动劳动力周期，资源或人口不足时会显示暂停原因。自动劳动力可以关闭，并能选择金币、木材、矿石或粮食焦点。
- 选中领主时，个人面板显示种族领主名、等级、经验、一个被动、两个主动技能和一个终极技能。领主名称不再放在战场右上角。名称、生命和属性使用独立行，技能和装备不会覆盖身份信息。
- 四个种族都拥有独立的地标页。每族在时代 II 和时代 III 各有二选一地标。缺少专用建筑图时统一使用人类民居模型，地标仍可正常放置和建造。
- 选中单个单位时，右侧信息栏读取该单位的唯一内容定义，显示种族对应名称、单位简介、攻击、射程、移速和供给。
- 亡灵资源栏的第四项显示魂质，不再显示粮食。魂质使用独立的紫色资源图标。
- 选中单个兵种或领主只显示当前单位状态，不再提供“双击选择同类”或“右键下令”提示。框选和地图指令仍保留实时战术操作。
- 据点增加中立守护者和 5 秒清理阶段。守护者未清除时不能占领，清理和占领都会给领主经验。
- 领主击杀和占点获得经验，等级上限为 5 级。阵亡复活时间按等级为 20、28、36、44、52 秒。
- LAN 房间同步种族选择、地图种子和新版本协议。种族素材评估见 [docs/race-assets.md](docs/race-assets.md)。
- 中央巨兽现在是草地地图敌方波次的唯一出生源。波次从巨兽周围的内、中、外环向各领地推进，狂暴和终焉阶段逐步收拢到中央。
- 草地地图的部队直接火力必须抵达中央湖岸线，岸边雷塔才会产生近距离雷击。内陆堡垒、守卫塔和未到岸的军队只处理附近入侵者。城镇中心只承担经济、修复和驻军功能，不会自动攻击中央巨兽。
- 兴趣点守护者使用统一 Tiny Swords 角色比例显示。未侦察据点只显示中性轮廓，当前视野外不会泄露队伍、占领进度或守护者数量。
- 精灵、兽族和亡灵的 8 个单位卡已经接入 `art/sucai` 的四向像素素材。素材在导入时统一裁成 192 像素动画条带并清理深色展示背景，缺少素材时由人类长枪兵图回退。映射表见 [art/generated_units/manifest.json](art/generated_units/manifest.json)。
- 军事标签统一使用“军事”命名，手册与试玩说明同步更新。
## 单张陆地战场

- **翠绿王境** 是默认战场。128 × 128 格，四角开局，中央湖、河流、林带、岩台与四座桥组成多条交战路线。林带与岩台阻挡行军。单位共用地图寻路，军队和建筑提供视野，已探索的区域保留地形记忆。
- 当前只保留「翠绿王境」陆地地图。海上远征、港口和袭港入口已移除。

| 操作 | 效果 |
| --- | --- |
| WASD、滚轮、中键 | 移镜、缩放、拖动镜头 |
| 空格、Tab、C | 回到主城、切换全图、聚焦巨兽 |
| 左键拖框、Shift 点选 | 选择领主与士兵、增减选择 |
| 右键地图或小地图 | 移动、跟随、集火、占点或讨伐巨兽 |
| Ctrl + 数字、数字 | 保存编队、选组 |
| B、T、G、K、L | 领地、军事、练兵、科技、地标。当前种族的地标页独立显示时代 II/III 的二选一地标。Alt + 1～6 激活当前分类的卡片 |
| Q、R、X、P、F1 | 落雷、陨星、终潮裁决、暂停单机、打开手册 |

进入草地图，框选士兵后右键小地图上的金色矿场。1～3 名士兵分别需要 15、7.5、5 秒完成占领。双方同时在圈内时暂停占领，领主可以随队鼓舞士兵。矿场、雇佣兵营地、远古瞭望塔、魔法遗迹、前线堡垒合计 12 处。占领会提供金币和矿石、兵员、视野、法力或自动火力，并开放周围的建设区域。

[占领矿场](docs/last-tide/demo/capture.png) · [战略全图](docs/last-tide/demo/strategic.png) · [联机大厅](docs/last-tide/demo/host_lobby.png)

## 在 Godot 中修改

选中场景树的 **Archipelago**。检查器的 **Preview Stage** 切换开局与终焉，**Preview Time** 改变预览的动画帧。**Launch Mode** 让 F5 调试直接进入指定单人模式。速战、长战生命值可分别修改。**Opening Resources** 的四个分量为金币、木材、矿石、粮食。联机和终焉练习使用统一预设。

| 场景节点或脚本 | 用途 |
| --- | --- |
| Archipelago/Tide、Meadow、FogOfWar | 陆地水面、草原地形与战争迷雾 |
| Archipelago/Layers、StrategyCamera、Interface/HUD、Audio | 单位和效果分层、镜头、交互界面和声音 |
| game/valley.gd、game/meadow.gd | 64 像素格坐标、地形与据点布局、可通行区、视野和地表绘制 |
| game/tactics.gd | 队形、战斗、据点收益、AI 进军和反击 |
| game/main.gd、game/hud.gd | 陆地地图的选择、输入和战场界面 |
| game/rules.gd、game/match.gd | 资源、兵种、建筑、科技，20 Hz 固定步长推演和尾刀判定 |
| game/room.gd | 局域网房间、地图与指令同步，地图字段固定为 0 |

人类单位的动画图集见 [art/human](art/human)。其中包含 warrior、archer、lancer、monk 和 pawn 的移动、完整攻击和八帧死亡条带；`art/0` 到 `art/3` 也各有对应队伍色的 `*_death.png`、`*_move.png` 和合并攻击图集。单帧尺寸和帧率记录在 [art/human/manifest.json](art/human/manifest.json)。

三族兼容单位使用 [art/generated_units](art/generated_units) 中的标准化素材。原始四向图仍保留在 [art/sucai](art/sucai)，生成脚本为 [tools/process_sucai_assets.ps1](tools/process_sucai_assets.ps1)。

## 试玩范围

四阵营、单张陆地地图、四种资源、十二种可放置建筑和一只中央巨兽。四族各有 8 个独立单位定义，旧版三族继续使用兼容战斗机制。四族都有 3 个时代和 4 座二选一地标。人类另外拥有 3 条科技线、3 件装备和终潮裁决。粮食只用于生产，军队供给超过阈值时从符合条件的金币收入中扣除维持费。巨兽依次经过苏醒、侵袭、狂暴，最后 10% 进入终焉。按预计命中时刻结算，时间完全相同的攻击按对局种子决定的阵营顺序处理，同一阵营再按发射编号处理。第一击使生命归零的阵营获胜。

单人由蓝湾对抗三位电脑领主。局域网支持 2～4 人，TCP 24931，地图字段保留为兼容协议但始终为 0，空位或断线席位由电脑接管，房主离开则对局结束。暂未制作公网匹配、断线重连、外交、其他巨兽或存档续局。

## 验证与导出

在根目录用本机 Godot 控制台程序执行下列命令。当前机器的 Godot 4.7.2 可执行文件位于 `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`。建议使用完整路径运行测试，或使用项目内的测试脚本自动发现它。

```powershell
$godot = 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe'
& $godot --headless --path . --script tests/v2_data.gd
& $godot --headless --path . --script tests/v2_economy.gd
& $godot --headless --path . --script tests/v2_human.gd
& $godot --headless --path . --script tests/v2_verdict.gd
& $godot --headless --path . --script tests/unit_art_assets.gd
# 也可以让项目脚本自动寻找本机 Godot
& .\\tools\\run-godot-test.ps1 -Test tests/v2_data.gd
```

```powershell
& $godot --headless --path . --script tests/grass.gd
& $godot --headless --path . --script tests/walls.gd
& $godot --headless --path . --script tests/simulation.gd
& $godot --headless --path . --script tests/lan.gd
& $godot --headless --path . --script tests/acceptance_requirements.gd
& $godot --headless --path . --script tests/menu_flow.gd
& $godot --path . --audio-driver Dummy --fixed-fps 30 --script tests/inputs.gd
```

联机测试使用本机回环。也可以先后启动两个图形进程运行 tests/room_ui.gd，末尾分别加上 `-- host` 和 `-- peer`。两端应显示相同的结算摘要。跨设备和跨系统联机尚未实测。

[tools/export.ps1](tools/export.ps1) 的 -Godot 接收控制台路径，-Template 可指定同版本 Windows x86_64 release 模板。-Zip 会将独立程序、说明和署名压缩到 build/LastTide-Windows.zip。脚本在临时目录导出，编辑器插件和素材原包不随游戏分发。请保留许可和署名。








