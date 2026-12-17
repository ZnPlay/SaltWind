# 白井市集　0.8.0 美術與渲染

## 遊戲畫面

下列對戰畫面取自 Godot 4.8 的實際場景。`tools/capture.gd` 固定鏡位，讓兩隊角色在相同位置踏步，再截取 1280 × 720 畫面。介面和紅點均由遊戲繪製。圖片以 JPEG 收錄，請點開看原尺寸。兩版的角色、材質與光線有變化，地圖、角色碰撞與命中規則相同。

| 0.7.1 | 0.8.0 低畫質 |
|---|---|
| ![前版西廊](evidence/m7/market.png) | ![新版西廊](evidence/v08/mobile-low-hip.jpg) |
| ![前版開鏡](evidence/m7/ads.png) | ![新版開鏡](evidence/v08/mobile-low-ads.jpg) |

| 低畫質，Mobile | 中畫質，Mobile |
|---|---|
| ![北側藍釉水塔](evidence/v08/mobile-low-A.jpg) | ![中畫質 A 區](evidence/v08/mobile-medium-A.jpg) |
| ![南側陶窯廣場](evidence/v08/mobile-low-B.jpg) | ![中畫質 B 區](evidence/v08/mobile-medium-B.jpg) |

| 比較項目 | 低畫質 | 中畫質 |
|---|---|---|
| Mobile 一般視角 | [西廊](evidence/v08/mobile-low-hip.jpg) | [西廊](evidence/v08/mobile-medium-hip.jpg) |
| Mobile ADS | [紅點](evidence/v08/mobile-low-ads.jpg) | [紅點](evidence/v08/mobile-medium-ads.jpg) |
| Compatibility 一般視角 | [西廊](evidence/v08/gl_compatibility-low-hip.jpg) | [西廊](evidence/v08/gl_compatibility-medium-hip.jpg) |
| Compatibility ADS | [紅點](evidence/v08/gl_compatibility-low-ads.jpg) | [紅點](evidence/v08/gl_compatibility-medium-ads.jpg) |

[無 HUD 的西廊](evidence/v08/mobile-low-west.jpg) · [井座](evidence/v08/mobile-medium-well.jpg) · [主選單](evidence/v08/mobile-menu.jpg) · [開局設定](evidence/v08/mobile-setup.jpg)

主選單的背景是另外拍攝的靜態場景。`tools/build_cover.gd` 使用同一張地圖與兩名 CT 角色，以 Forward+ 加景深後輸出 1920 × 1080 JPEG。主選單只載入這張圖。對戰時沒有景深、動態模糊、即時全域光照或第二台裝備相機。

## 一般電腦的預設值

- 新玩家從低畫質、自動縮放開始。自動比例為 `sqrt(像素預算 ÷ 視窗像素數)`，限制在 10% 至 100% 之間。低畫質預算為 921,600 像素，中畫質為 2,073,600 像素。4K 視窗分別採約 33% 和 50%。原生解析度的介面、準星與滑鼠輸入不跟著縮小。舊設定保留手動比例。
- 低畫質的牆面、街道與布料讀取固定方向的日照。地面遮蔽、日照和邊緣磨耗在建置時算好。角色腳下用簡化接觸陰影，進入遮蔭區時減弱投影。近距離裝飾以 16 m 為顯示距離，依分區中心及緩衝距離切換。
- 中畫質載入 LightmapGI、地面與牆面法線紋理，近景裝飾距離增加至 35 m，開啟兩段式近景陰影。Mobile 加入 FXAA。切回低畫質會釋放專用材質及光照資料。
- 建物立面共用貼圖，依畫面投影大小切換不同的索引緩衝區。遠處略去細框和部分小型頂蓋，招牌和門窗保留。角色使用建置時生成的網格 LOD 與頂點遮蔽。改變畫質不會刪減 9 名 Bot、降低物理更新頻率或變更感知與導航。
- 現有取捨包括低畫質細線可能有鋸齒、角色投影較簡單，以及裝飾物在分區交界切換。實測持續更新於[效能報告](PERFORMANCE.md)。

## 重建素材

一般啟動和匯出直接使用版本庫中的完成品。只有修改素材時才需重建相應部分。以下命令從 Godot 專案根目錄執行，使用 4.8 stable Standard。請先保留未提交的美術修改，生成器會覆寫對應檔案。

### 1. 來源照片與圖集

[素材清單](../assets/SOURCES.csv)列出作者、來源及授權。`tools/art/scans.json` 固定 22 個 CC0 來源檔案的網址及 SHA-256。下載器只在開發者主動執行時連線，目標必須位於專案之外。已有相同檔案時只核對內容。

```sh
python3 tools/art/download.py ../saltwind-scans
godot --headless --path . --import
godot --headless --path . --script res://tools/build_surfaces.gd -- ../saltwind-scans
```

如果更新招牌和臂章，安裝 Inkscape 及 SVG 指定的 DejaVu Sans、DejaVu Sans Mono、DejaVu Sans Condensed 和 Noto Kufi Arabic 字型。原始 SVG 放在帶有 `.gdignore` 的 `tools/art`，遊戲只需輸出的點陣圖。不同字型或 Inkscape 版本可能改變字距。

```sh
inkscape tools/art/storefronts.svg --export-filename=assets/materials/signs.png
inkscape tools/art/field_print.svg --export-filename=assets/materials/field_print.png
godot --headless --path . --import
```

### 2. 地圖、角色與聲音

地圖座標取自 `data/maps/whitewell.json`。街景生成器使用獨立固定種子。`build_map.gd` 寫入碰撞、導航、街景網格、UV2、`sun.res` 和 `district.res`。角色生成器在本機計算遮蔽，聲音生成器檢查 PCM 樣本峰值。

```sh
godot --headless --path . --script res://tools/build_map.gd
godot --headless --path . --script res://tools/build_kit.gd
godot --headless --path . --script res://tools/build_audio.gd
godot --headless --path . --import
```

若重建後場景的節點 ID 改變，檢查名稱、資源引用與碰撞是否一致。請勿只更新 JSON 而沿用不同雜湊值的場景。若修改了日照方向，需同步 `game/visual/world_light.gd`、`game/maps/daylight.gdshaderinc` 和烘焙資料。

### 3. 中畫質的間接光

當 `Masonry`、`Well`、`Awnings`、UV2 或光線改變時，請在專案副本中以支援烘焙的 Godot 4.8 編輯器開啟 `game/maps/whitewell.tscn`，選取 `Lightmap` 後執行 Bake Lightmaps，儲存為 `game/maps/whitewell.lmbake`。確保 `whitewell.exr` 使用 VRAM Uncompressed，重新匯入並完成烘焙。將 `.exr`、`.exr.import` 及 `.lmbake` 一起更新。

**正式場景的 `Lightmap.light_data` 需留空。** `game/maps/market.gd` 在切到中畫質時載入這份資料，若儲存編輯器自動填入的參照，低畫質也會載入光照貼圖。`presentation` 測試有檢查這個情況。

### 4. 選單和驗證

有 3D 渲染裝置時可以重拍選單，並用固定鏡位輸出兩級畫質到 `build/screens`。最後執行規則及場景測試。

```sh
godot --path . --rendering-method forward_plus --resolution 2560x1440 --script res://tools/build_cover.gd
godot --headless --path . --import
godot --path . --rendering-method mobile --resolution 1280x720 --fixed-fps 60 --script res://tools/capture.gd
godot --path . --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 60 --script res://tools/capture.gd
python3 tools/verify.py test
```

[回到首頁](../README.md) · [開發進度](PROGRESS.md) · [測試報告](QA.md)
