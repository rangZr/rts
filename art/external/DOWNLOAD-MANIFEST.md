# 外部素材下载记录

## 已下载并验证

真实素材包统一放在 [`free_packs`](free_packs/)。共 23 个 ZIP，全部通过 ZIP 打开和 CRC 完整性检查。原始 17 个包的来源和 SHA-256 在 [`docs/last-tide/assets.csv`](../../docs/last-tide/assets.csv)，PtDesigns 六个分包的来源记录在 `free_packs/ptdesigns_medieval_village/SOURCE.md`。

| 数量 | 状态 | 目录 |
| ---: | --- | --- |
| 23 | 已下载，校验通过 | `art/external/free_packs/` |
| 17 | 原始副本 | `docs/last-tide/packs/` |

已下载的文件包括 Tiny Swords Free Pack、Gridwright 的四个免费样包、Isometric Kingdom、Terrain & Nature、Medieval Strategy Sampler、Isometric Strategy、Tiny Islands、Farm Crops、Spell Effects、Boss Monsters、Tiny Empires、Scallywag Ships、Onfe 骑手、Viking ship，以及 PtDesigns Medieval Village 的六个免费分包。

## 未取得或不可导入的响应

以下目录中的页面和响应仅用于来源记录。它们不是有效 ZIP，不应导入项目。

- `itch_2d/Tiny_Swords_Free_Pack/` 中的 itch.io HTML 响应
- `race_assets/clockworkraven-elves-orcs/` 中的 HTML 响应
- `race_assets/free-orc-pixel-characters/` 中的错误文本
- `3d_misc/` 中 KayKit、Pixel Worlds 等页面返回的 HTML 响应
- `free_packs/worthypie/isometric_rts_pixel_art_pack.response.html` 是 WorthyPie 496 MB 免费包的限流网页响应，不是 ZIP

这些响应文件已使用 `.response.html` 或 `.error.txt` 后缀保存，避免误用。付费完整版没有绕过购买限制。

## 使用要求

- 只使用各包明确免费的内容。
- 发布前以包内 README、LICENSE 和作者页面中较严格的条件为准。
- `Full_Pack.zip` 需要保留 Onfe 署名。`ship.zip`、`Tiny Swords (Free Pack).zip` 和 `free-medieval-strategy-sampler.zip` 缺少独立许可证文件，使用前复核作者页面。
- 不修改游戏代码，不把原始素材单独发布或再打包出售。
