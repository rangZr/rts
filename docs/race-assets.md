# 种族与领地素材采购清单

## 文档用途

这份清单用于为四种族、领地建筑、军事建筑、市场、兴趣点和亡灵召唤建筑寻找免费或可免费使用的素材。已取得并校验通过的免费压缩包统一保存在 [`art/external/free_packs`](../art/external/free_packs/)。三族兼容单位的本地四向图已按本轮设计稿导入 `art/generated_units`，其他建筑和 P2 素材仍按本清单的许可证流程管理。

## 本地下载状态

当前 `art/external/free_packs` 中有 23 个真实 ZIP，全部通过打开和 CRC 完整性检查。原始 17 个包的副本保留在 [`docs/last-tide/packs`](last-tide/packs/)，文件大小和 SHA-256 记录见 [`docs/last-tide/assets.csv`](last-tide/assets.csv)。PtDesigns 六个分包的来源记录在 [`art/external/free_packs/ptdesigns_medieval_village/SOURCE.md`](../art/external/free_packs/ptdesigns_medieval_village/SOURCE.md)。

其中 `Full_Pack.zip`、`ship.zip`、`Tiny Swords (Free Pack).zip` 和 `free-medieval-strategy-sampler.zip` 没有独立的完整许可证文件，使用或发布前要回到作者页面复核许可。其余包也以包内 README 或 LICENSE 的较严格条件为准。

## 当前项目的风格基准

本轮已把 `art/sucai` 中可用的四向像素图导入为三族兼容单位素材。原始素材只保留在本地素材目录，游戏运行时读取 `art/generated_units` 的标准化条带，具体映射见其 `manifest.json`。

项目现有素材以 Pixel Frog 的 Tiny Swords Free Pack 为主视觉基准。`art/0` 到 `art/3` 使用同一套角色、建筑和阵营色板，`art/4` 主要包含建筑。现有资源特点如下。

- 低分辨率像素风，透明 PNG 和横向 Sprite Sheet
- 角色为小型斜 45° 或俯视视角
- 建筑为等距或半等距俯视
- 角色和建筑有清晰的深色描边
- 颜色饱和度较高，木材、米色石材和青蓝色高光明显
- 现有单位单帧大多接近 64～192 像素，建筑大多落在 128～320 像素范围
- 现有 Tiny Swords 图块使用 64×64 网格，动画速度通常为 10 fps

外部素材进入项目以前，必须通过视角、图块尺寸、脚底锚点、描边、光照、调色板和动画方向检查。素材包之间不能只因为都叫“像素风”就直接混用。

## 结论摘要

### 第一优先级

1. **Tiny Swords Free Pack** 继续作为人类单位、基础建筑、资源、地形和 UI 的主底图。
2. **Harning Medieval RTS Buildings** 适合补充人类市场、教堂、魔法学校、农田、伐木场、矿场和交易站。
3. **WorthyPie Isometric RTS Pixel Art Pack** 和 **Pixel Kingdom Strategy** 适合做完整 RTS 原型对照，包含单位、建筑、防御、墙体、UI 或 Godot 资源。
4. **PtDesigns Medieval Village** 和 **mmorwynn Medieval Free Sample** 适合补充市场、资源点、树木、农田、墙体和兴趣点环境。

### 第二优先级

1. **DeepDive Undead Asset Pack** 适合亡灵尸体、骷髅和召唤原型。
2. **Pixel Dwarfs** 和 **µFantasy Tileset** 适合人类矮人工程支系的火枪手、坦克和工程师参考。
3. **Clockwork Raven Elves and Orcs** 适合精灵、兽族单位的占位和概念验证。

### 仅作为 3D 方向备选

**KayKit Medieval Hexagon、KayKit Skeletons、LOWPO Free Elf、Dungeon Starter** 都可以用于未来 3D 或低模方案。它们的透视、轮廓和光照与当前 2D 像素主视觉差异较大，不能直接放入现有战场。

## 候选素材总表

| 资源 | 类型 | 适用内容 | 授权摘要 | 风格匹配 | 建议 |
| --- | --- | --- | --- | --- | --- |
| [Tiny Swords Free Pack](https://pixelfrog-assets.itch.io/tiny-swords) | 2D 像素，PNG，Aseprite | 人类战士、长枪兵、弓手、牧师、兵营、城堡、塔、资源、地形、UI | 当前页面允许个人和商业项目使用与修改，不要求署名，禁止单独再分发或再包装。页面将 Free Pack 与付费 Enemy Pack 分开，下载包内许可证优先 | **最高** | 继续作为主视觉基准。只使用标有 Free Pack 的内容 |
| [Medieval RTS Buildings](https://harning.itch.io/medieval-rts-buildings) | 2D 等距像素，64×64 网格 | 教堂、农田、法师屋、市场、伐木场、矿场、交易站、兵营、大学 | 可用于商业和非商业项目，可修改和换色，不要求署名，禁止单独转售或再分发。作者建议署名 Harning | 高 | 优先测试人类领地和军事建筑 |
| [Isometric RTS Pixel Art Pack](https://worthypie.itch.io/isometric-rts-pixel-art-pack) | 2D 等距像素，Godot 4 SpriteFrames | 92 个动画单位、83 个建筑和防御、5 个队伍色、地形、FX、HUD、单位头像 | 页面允许个人和商业项目使用与修改，署名可选，禁止原样转售或作为素材包再发布。页面标注 AI 辅助制作 | 中高 | 适合建立独立 RTS 原型，不建议未经缩放和调色直接混入 Tiny Swords |
| [Pixel Kingdom Strategy](https://riclmbr.itch.io/pixel-kingdom-strategy-351-rts-pixel-art-assets) | 2D RTS 像素，PNG，16×16 系列 | 单位、建筑、墙、旗帜、市场摊位、UI、FX、地块 | 页面和下载包需以最终 README 或 LICENSE 为准。候选信息显示为 CC0，可商用、可修改、无需署名 | 中高 | 适合比较完整的 RTS UI 和墙体方案，导入前保存许可证文件 |
| [PtDesigns Medieval Village](https://ptdesigns.itch.io/medieval-village-pixel-art-props-tiles) | 2D 等距像素，PNG、图集、JSON | 市场、铁匠铺、药剂师、村庄道具、地面、墙、门、窗、围栏 | CC0 1.0，可商用、可修改、无需署名。页面标注 AI 辅助打包，README 有尺寸说明 | 中高 | 适合市场、资源点和兴趣点环境，不适合直接替代战斗单位 |
| [MEDIEVAL Free Sample](https://mmorwynn.itch.io/medieval-free-sample) | 2D 等距像素，PNG | 树木、房屋、市场摊位、农场、城堡瞭望塔、投石机、8 方向村民 | 可用于商业和非商业项目，不要求署名，禁止把原文件作为素材包转售 | 高 | 适合精灵树苗建筑、市场、农田和中立兴趣点原型 |
| [City Builder Village Buildings](https://polyyai.itch.io/city-builder-village-buildings) | 2D 等距建筑，PNG Sprite Sheet | 市场、教堂、法师塔、女巫小屋、农场、铁匠铺、瞭望塔、城门 | CC0 1.0，可商用、可修改和混编，不允许原样打包转售。页面标注 AI 辅助图形 | 中高 | 适合人类魔法学校、市场和建筑界面草案。文件较大，需先筛选尺寸 |
| [Pixel Worlds Buildings & Ruins](https://sdavgha.itch.io/pixel-worlds-buildings-ruins) | 2D 等距像素建筑 | 市场大厅、城门、教堂、墓穴、吸血鬼塔、矮人工坊、精灵亭、巫师塔 | 页面允许商用和修改，禁止单独再分发或用于训练 AI。最终以包内许可证为准，页面标注 AI 辅助 | 中 | 适合亡灵建筑、精灵建筑和人类地标概念，必须统一光照和像素比例 |
| [Undead Asset Pack](https://deepdivegamestudio.itch.io/undead-asset-pack) | 2D 16×16 像素，PNG | 45 个亡灵静态或待机精灵，可作骷髅、尸体和召唤物原型 | 可用于商业和非商业项目，可修改，不要求署名，禁止转售、再包装或再分发 | 中 | 适合亡灵早期原型和尸体视觉，不建议直接替换现有主战单位 |
| [µFantasy Tileset](https://0x72.itch.io/microfantasy) | 2D 像素，等距图块与角色 | 矮人、守卫、骑士、僧侣、法师、武器、旗帜、战略图块 | CC0 1.0，可商用、可修改、无需署名。项目仍在 WIP 状态，动画和方向有限 | 中 | 适合人类矮人工程支系、建筑图块和单位概念 |
| [Pixel Dwarfs](https://vegaboo.itch.io/pixel-dwarfs) | 2D 32×32 像素，PNG 条带和 Aseprite | 4 个矮人角色、移动、工具、炸药、攻击动作 | CC0 1.0，可商用、可修改、无需署名 | 中 | 适合火枪手、坦克驾驶员和炮垒工程师参考。需要与 64×64 主网格统一 |
| [Free Pixel Art Characters — Elves and Orcs](https://clockworkraven.itch.io/free-pixel-art-characters-elves-and-orcs) | 2D 48×48 角色图 | 16 个精灵和兽族角色 | 可用于商业项目，可修改，署名可选，禁止单独出售或分发素材本身 | 中 | 适合精灵、兽族单位占位，视角和动画方向与 Tiny Swords 不同 |
| [Free Orc Pixel Characters](https://free-game-assets.itch.io/free-top-down-orc-game-character-pixel-art) | 2D 像素，PNG、PSD，四方向 | 兽族战士、兽族将领、兽族助手 | 页面明确为免费资源，但未在可见页面完整列出授权条款 | 待定 | 只作为候选参考。下载前必须取得包内许可证或作者许可记录 |
| [Tiny Empires](https://mythrylstudio.itch.io/tiny-empires) | 2D 等距像素，32 像素图块 | 人类、兽族、哥布林、骷髅、单位、建筑、墙、旗帜 | 页面说明完整四阵营包为付费资源，免费版仅可试用部分内容。商业授权允许成品使用，但不能再分发原始文件 | 高 | 只使用页面明确标为免费版的内容，不能把完整四族包当作免费资源 |
| [KayKit Medieval Hexagon](https://kaylousberg.itch.io/kaykit-medieval-hexagon) | 3D 低模，FBX、GLTF、OBJ | 兵营、教堂、市场、铁匠铺、伐木场、矿井、城堡、地形 | CC0，可商用、无需署名。免费标准版与额外版内容分开 | 低 | 仅用于未来 3D 方向或建筑概念验证 |
| [KayKit Skeletons](https://kaylousberg.itch.io/kaykit-skeletons) | 3D 低模，FBX、GLTF | 4 个骷髅、武器、盾、弩、法杖 | CC0，可商用、无需署名。额外版才有更多角色和死灵法师 | 低 | 仅作为亡灵 3D 备选，不直接混入当前 2D 战场 |

## 按种族和系统的匹配建议

### 人类与矮人工程支系

| 内容 | 首选 | 备选 | 使用说明 |
| --- | --- | --- | --- |
| 长枪兵、盾卫、骑士 | Tiny Swords Free Pack | Tiny Empires 免费版、µFantasy | Tiny Swords 已有接近的战斗角色和动作，优先保持原比例 |
| 火枪手 | Pixel Dwarfs、µFantasy | WorthyPie、Tiny Empires | 矮人模型需统一到项目 64×64 图块，火枪动作可以先用攻击帧占位 |
| 坦克、炮垒工程师 | WorthyPie | Pixel Dwarfs、KayKit Medieval Hexagon | 当前免费候选中缺少与 Tiny Swords 完全一致的 2D 坦克，先做机械轮廓和炮塔占位 |
| 女巫、牧师、魔法学校或教堂 | Harning、Polyy.AI | Tiny Swords Monk、Pixel Worlds | Harning 的 Church 和 Mage House 适合领地界面，牧师可沿用现有 Monk 的比例 |
| 市场、兵营、炮垒、驻军堡垒 | Harning、PtDesigns、Polyy.AI | Pixel Kingdom Strategy | 市场优先使用 Harning Trading Post 或 Market，城墙和防御塔再与 Tiny Swords 对齐 |

### 精灵

| 内容 | 首选 | 备选 | 使用说明 |
| --- | --- | --- | --- |
| 精灵近战、游侠、法术单位 | Clockwork Raven Elves and Orcs | WorthyPie、µFantasy Wizard | 现成精灵候选多为 RPG 方向，适合概念或占位，需要重新处理朝向和轮廓 |
| 生命树、根脉庭、树冠工坊 | mmorwynn Trees | Pixel Worlds Elven Pavilion、Polyy.AI Witch Hut | 重点利用树木和生长阶段素材，建筑需要补充“幼苗、成长、成熟”三态 |
| 树苗生长特效 | mmorwynn 的树木和风动画 | Tiny Swords Dust/FX、WorthyPie FX | 不直接拿普通建造尘雾替代树苗生长，需保留根脉、枝叶和发光反馈 |

### 兽族

| 内容 | 首选 | 备选 | 使用说明 |
| --- | --- | --- | --- |
| 裂阵武士、投斧猎手、驭骑 | Clockwork Raven Orcs、Free Orc Pixel Characters | WorthyPie、Tiny Empires 免费版 | 兽族需要更厚重的轮廓和短程冲锋动作，四方向素材只能先做占位 |
| 兽栏、裂阵图腾、祖火台 | Pixel Kingdom Strategy | Harning Farm、mmorwynn Barn | 建筑需要加入战兽、火盆和粗重木石结构，普通农场不能直接当兽栏 |
| 战争巨犀 | WorthyPie 或其他巨型单位候选 | 免费 3D 巨兽包 | 巨兽需要单独测试体积、阴影和碰撞，不与普通单位共用缩放规则 |

### 亡灵

| 内容 | 首选 | 备选 | 使用说明 |
| --- | --- | --- | --- |
| 骸骨卫士、腐毒投手、灵魂引者 | DeepDive Undead Asset Pack | KayKit Skeletons、Tiny Empires 骷髅内容 | DeepDive 只有 16×16 和待机内容，适合先确定色板和轮廓 |
| 墓穴屠夫、幽冥骑士、死灵巫师 | Pixel Worlds Crypt、DeepDive | KayKit Skeletons 额外内容 | 需要补充冲锋、复生和施法动画，不能把静态骷髅直接当完整单位 |
| 尸骸工坊、灵魂尖塔、死灵祭坛 | Pixel Worlds Crypt、Vampire Tower | Polyy.AI Witch Hut、KayKit Church | 建筑应有地下召唤升起、死幕范围和完成状态 |
| 召唤迷雾、尸体、魂火 | DeepDive Undead、WorthyPie FX | Tiny Swords Dust/Fire FX | 迷雾要有半透明层、边缘粒子和魂火锚点，避免只使用普通烟雾 |

### 中立单位、兴趣点和市场

| 内容 | 首选 | 备选 | 使用说明 |
| --- | --- | --- | --- |
| 中立市场、商队和资源摊位 | Harning、PtDesigns、mmorwynn | Polyy.AI、Pixel Kingdom Strategy | 市场需要空摊、装货、出发、抵达和被拦截状态 |
| 野怪营地和守护者 | WorthyPie、DeepDive | KayKit Skeletons、免费兽族候选 | 先保证守护者轮廓和等级差异，再补完整动画 |
| 兴趣点墙、塔、陵寝、法典库 | PtDesigns、Pixel Worlds、Harning | KayKit Medieval Hexagon | 传奇兴趣点需要独立图标和占领前后状态 |

## 许可证和来源要求

### 可以优先进入试装的资源

- Tiny Swords Free Pack
- Harning Medieval RTS Buildings
- PtDesigns Medieval Village
- mmorwynn Medieval Free Sample
- Polyy.AI Village Buildings
- µFantasy Tileset
- Pixel Dwarfs
- DeepDive Undead Asset Pack

这些资源仍需在下载时把 README、LICENSE、下载页面截图和页面 URL 一起保存到项目的素材记录中。页面许可和压缩包内许可不一致时，以压缩包内许可为准，并暂停导入。

### 需要额外核验的资源

- Pixel Kingdom Strategy 的 CC0 信息应以下载包许可证为准
- WorthyPie、Harning、Tiny Empires 使用作者自定义许可，不能按 CC0 处理
- Free Orc Pixel Characters 页面未完整展示授权条款，必须先取得包内许可
- 所有标注 AI 辅助的资源需要记录作者声明，并评估是否符合项目发布平台的素材政策

### 禁止的使用方式

- 不把原始 PNG、Sprite Sheet、模型或修改后的素材单独打包出售
- 不把素材放入素材生成器、模板包、插件包或另一个素材包供他人提取
- 不把作者原始素材声明为项目原创
- 不把付费 Enemy Pack 或 Extra 版本内容误写入免费素材清单
- 不在未确认许可前把素材提交到公开仓库、素材商店或发行包

## 试装验证流程

1. 每个候选包只取一个单位和一个建筑做小场景试装。
2. 统一到 64×64 或项目实际图块尺寸，使用最近邻缩放，禁止平滑插值。
3. 检查脚底锚点、建筑底角、阴影方向、描边颜色、透明边缘和动画帧时长。
4. 分别测试人类蓝色、精灵绿色、兽族橙红和亡灵紫黑的阵营色板。
5. 检查单位在普通地形、树下、墙边、市场和战争迷雾中的可读性。
6. 只保留能在缩小镜头下看清轮廓的素材，细节过多的素材降为领主或巨兽候选。
7. 记录素材包名称、作者、下载地址、许可证、使用文件、导入日期和修改内容。
8. 通过试装后再决定是否进入 `art/`。本轮三族单位已进入 `art/generated_units`，建筑和其余 P2 素材仍需完成试装后再接入。

## 推荐落地顺序

### 阶段一，人类和领地 UI

先用 Tiny Swords 继续保持人类单位，用 Harning、PtDesigns 和 Polyy.AI 补充兵营、火药工坊、魔法学校或教堂、市场、炮垒和驻军堡垒的建筑草案。

### 阶段二，精灵树苗体系

用 mmorwynn 的树木、农田阶段和市场素材验证树苗种下、成长、成熟三态，再制作生命树、根脉庭和树冠工坊的统一色板。

### 阶段三，兽族和矮人工程单位

用 Clockwork Raven、Free Orc、Pixel Dwarfs 和 µFantasy 做单位轮廓研究。火枪手和坦克先保证角色大小、背负武器和队伍识别，再制作专属动作。

### 阶段四，亡灵建筑和尸体系统

用 DeepDive、Pixel Worlds 和 PtDesigns 验证骷髅、墓穴、灵魂尖塔、地下召唤和召唤迷雾的识别度。亡灵的迷雾、魂火和尸体状态需要单独的特效层。

### 阶段五，巨兽和中立守护者

最后再筛选巨兽、骨龙、战争巨犀和传奇兴趣点素材。巨兽不应因为素材尺寸更大而挤占普通单位的视野或改变地图碰撞规则。

## 当前决定

- 三族 8 个单位槽位已直接使用 `art/sucai` 的本地四向图，生成文件与映射表保存在 `art/generated_units`。缺少匹配素材的卡片回退到人类长枪兵图。
- Tiny Swords Free Pack 仍是 2D 主视觉基准。
- 优先验证 Harning、PtDesigns、mmorwynn、Polyy.AI、Pixel Dwarfs 和 DeepDive。
- 3D 低模资源只记录为未来方向，不与当前 2D 战场混用。
- 所有候选素材以下载包内许可证和作者页面为最终依据。
