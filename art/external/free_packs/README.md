# 已下载的免费素材包

本目录保存已取得并校验通过的免费素材压缩包。素材包只作为项目开发依赖使用，不能把原始文件或改件单独再发布、转售或重新打包成素材包。

## 校验结果

- 共 23 个 ZIP，均可正常打开，CRC 完整性检查通过。
- 文件来源与详细 SHA-256 记录见 [`docs/last-tide/assets.csv`](../../../docs/last-tide/assets.csv)。
- 原始下载副本仍保留在 [`docs/last-tide/packs`](../../../docs/last-tide/packs)。
- itch.io 页面、作者来源和授权摘要见 [`docs/race-assets.md`](../../../docs/race-assets.md)。

## 文件

| 文件 | 主要用途 | 授权或注意事项 |
| --- | --- | --- |
| `Tiny Swords (Free Pack).zip` | 人类单位、基础建筑、UI | 以 Pixel Frog 作者页许可为准，禁止单独再分发 |
| `isometric-tileset-pixel-art-32x32-blocks-buildings-free-sample.zip` | 地形、道路、自然物 | Gridwright，免署名 |
| `isometric-castle-siege-pixel-art-walls-towers-tileset-free-sample.zip` | 城墙、塔和城防 | Gridwright，免署名 |
| `isometric-harbor-pixel-art-port-ships-docks-lighthouse-free-sample.zip` | 港口、码头和船 | Gridwright，成品中须注明 Art by Gridwright |
| `isometric-army-rts-units-pixel-art-8-directions-team-colors-free-sample.zip` | 八向单位和队伍色 | Gridwright，免署名 |
| `isometric_kingdom_FREE.zip` | 等距地形和建筑 | Tiny Tileset，按包内 README 使用 |
| `free-isometric-terrain-nature-tiles.zip` | 农田、地形和自然物 | 包内含 LICENSE |
| `free-medieval-strategy-sampler.zip` | 民居、道路、运输和村镇 | 仅有 README，发布前复核作者页 |
| `isometricStrategy.zip` | 模块化中世纪建筑图块 | CC BY 4.0，需保留署名 |
| `Tiny-Islands-by-Majadroid.zip` | 小比例岛屿和资源点 | 包内 INFO 标明 CC0 |
| `free-pixel-farm-crops-r2.zip` | 作物生长和农田 | 包内含 LICENSE |
| `free-pixel-spell-effects-v1.0.3.zip` | 法术和技能特效 | 包内含 LICENSE |
| `larchrow-16x16-boss-monsters.zip` | 巨兽和首领特效 | 包内含 LICENSE |
| `tiny-empires-free-godot.zip` | 小比例人类单位和建筑 | 包内含 LICENSE |
| `Foozle_2DT0013_Scallywag_Ships.zip` | 船只、船损和旗帜 | README 标明 CC0 |
| `Full_Pack.zip` | 骑手和马匹 | 包内无许可证文件，按作者页注明须署名 Onfe |
| `ship.zip` | 16 方向长船 | 包内无许可证文件，发布前复核作者授权 |

### PtDesigns Medieval Village

六个分包放在 `ptdesigns_medieval_village/`，分别是 Village Tavern、Blacksmith Workshop、Market Square、Apothecary Herbalist、Village Inn Homes 和 Medieval Village Foundations。它们都含 README.txt 与 LICENSE.txt，页面许可为 CC0 1.0。来源记录见同目录的 [`SOURCE.md`](ptdesigns_medieval_village/SOURCE.md)。

## 尚未取得的候选包

`art/external/itch_2d`、`art/external/race_assets` 和 `art/external/3d_misc` 中保留了来源页面及下载响应记录。部分 itch.io 页面没有公开直链，或返回了 HTML/错误文本，因此没有把它们伪装成 ZIP。对应文件已改为 `.response.html` 或 `.error.txt`，不能作为素材包导入。

WorthyPie 页面显示有一个免费的 496 MB 完整 ZIP，但本次下载请求触发 itch.io 的临时限流，`worthypie/isometric_rts_pixel_art_pack.response.html` 只是网页响应，已明确保留为响应记录，没有计入 23 个有效 ZIP。
