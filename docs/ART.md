# 白井市集　美術資源與重建流程

[專案首頁](../README.md) · [人物與武器](VISUALS.md) · [測試紀錄](QA.md)

一般開發、試玩和匯出直接使用版本庫內的資源。只有修改素材時才需要執行下列相應步驟。指令從專案根目錄執行，使用 Godot 4.8 stable Standard。生成器會覆寫對應檔案，請先保留手動修改。

## 先選要重建的部分

| 修改內容 | 生成器 | 主要輸出 |
|---|---|---|
| 市集牆面、石板路、織物、天空 | [build_surfaces.gd](../tools/build_surfaces.gd) | `assets/materials/` 下的材質貼圖 |
| 道路、掩體、平台、出生點、光照 | [build_map.gd](../tools/build_map.gd) | `game/maps/whitewell.tscn`、`game/maps/baked/`、日照與地面資料 |
| 手套、袖子、兩隊角色、武器 | [build_kit.gd](../tools/build_kit.gd) | `assets/kit/` 下的模型與材質 |
| 腳步、射擊、裝置提示與風聲 | [build_audio.gd](../tools/build_audio.gd) | `assets/audio/` 下的音效 |
| 主選單背景 | [build_cover.gd](../tools/build_cover.gd) | `assets/ui/whitewell.jpg` |

## 貼圖與圖集

[素材清單](../assets/SOURCES.csv)列出作者、來源及授權。[掃描圖清單](../tools/art/scans.json)固定 22 個 CC0 來源檔案的網址及 SHA-256。下載器只在開發者主動執行時連線，目標必須位於專案之外。檔案已存在時只核對內容。

```sh
python3 tools/art/download.py ../saltwind-scans
godot --headless --path . --import
godot --headless --path . --script res://tools/build_surfaces.gd -- ../saltwind-scans
godot --headless --path . --import
```

如需更新招牌和臂章，請使用 Inkscape 及 SVG 指定的 DejaVu Sans、DejaVu Sans Mono、DejaVu Sans Condensed 和 Noto Kufi Arabic 字型。原始 SVG 放在帶有 `.gdignore` 的 `tools/art/`，遊戲使用輸出的點陣圖。不同字型或 Inkscape 版本可能改變字距。

```sh
inkscape tools/art/storefronts.svg --export-filename=assets/materials/signs.png
inkscape tools/art/field_print.svg --export-filename=assets/materials/field_print.png
godot --headless --path . --import
```

## 地圖、角色與聲音

白井市集的座標來自 [whitewell.json](../data/maps/whitewell.json)。`cover` 與 `terraces` 同時影響美術、碰撞和導航。地圖場景會記錄 JSON 的 SHA-256。若修改了 JSON，請完整重建地圖，再確認出生點、白井、A／B 區及坡道可通行範圍。

```sh
godot --headless --path . --import
godot --headless --path . --script res://tools/build_map.gd
godot --headless --path . --script res://tools/build_kit.gd
godot --headless --path . --script res://tools/build_audio.gd
godot --headless --path . --import
```

只修改局部外觀時，可從下列命令擇一執行。`--hands` 更新手套、袖子、手套細節與裝置。`--operators` 只更新兩隊人物。修改槍械模型時請完整執行 `build_kit.gd`，讓第一人稱和第三人稱武器同步。`--balconies` 只儲存額外街景，無法更新碰撞、導航或光照。

```sh
godot --headless --path . --script res://tools/build_kit.gd -- --hands
godot --headless --path . --script res://tools/build_kit.gd -- --operators
godot --headless --path . --script res://tools/build_map.gd -- --balconies
```

## 中、高畫質的間接光

若修改日照方向，需同步檢查 [world_light.gd](../game/visual/world_light.gd)、[daylight.gdshaderinc](../game/maps/daylight.gdshaderinc) 和烘焙資料。若 `Masonry`、`Well`、`Awnings`、UV2 或光照改變，請在專案副本中重新烘焙。

1. 以支援烘焙的 Godot 4.8 編輯器開啟 `game/maps/whitewell.tscn`，選取 `Lightmap`，執行 Bake Lightmaps，儲存為 `game/maps/whitewell.lmbake`。
2. 確認 `whitewell.exr` 使用 VRAM Uncompressed，重新匯入並完成烘焙。將 `.exr`、`.exr.import` 及 `.lmbake` 一起更新。
3. **提交前將場景的 `Lightmap.light_data` 留空。** [market.gd](../game/maps/market.gd) 只在中、高畫質時載入這份資料。若場景內直接存了參照，低畫質也會載入光照貼圖。

## 主選單與驗證

有 3D 渲染裝置時可在 Forward+ 重拍選單。工具會在地圖中擺放兩名 CT，輸出 1920 × 1080 JPEG。正式選單只讀取這張靜態背景。

```sh
godot --path . --rendering-method forward_plus --resolution 2560x1440 --script res://tools/build_cover.gd
godot --headless --path . --import
```

完成修改後，執行 `python3 tools/verify.py test`。若改了模型或光照，另依[視覺檢查指南](VISUALS.md)在固定鏡位比對三檔畫質，再按[效能報告](PERFORMANCE.md)中的實機流程檢查負載。
