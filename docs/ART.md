# 白井市集　0.9.0 美術與渲染

## 遊戲畫面

[**比較 0.8.0 和 0.9.0 的低畫質**](evidence/v09/compare/README.md)　從相同位置看 A、B 兩區的掩體、隊友、步槍和開鏡畫面。兩版都固定 1280 × 720 內部解析度。

[**觀看 26 秒操作影片**](https://raw.githubusercontent.com/ZnPlay/saltwind/v0.9.0/docs/evidence/v09/play/handling.mp4)　先看步槍腰射、開鏡與換彈，接著是手槍與小刀。第 11 秒走上 A 區高台狙擊，第 18 秒進入 B 區，在窯牆後蹲下裝設。Godot 以固定輸入逐幀錄製，目標站位已安排。[操作紀錄](evidence/v09/play/handling.txt)附有對應的命中、彈量和後座力。實際幀率另見[效能量測](PERFORMANCE.md)。

使用 Godot 4.8 在同一關卡取景。`tools/capture.gd` 固定鏡位和角色姿勢，比較裝備、光影和地形。一般視角、開鏡及選單保留原介面。俯視圖和雙人近照用於檢查場景與模型，對戰無法切換到這些鏡位。Mobile 視窗為 1920 × 1080，Compatibility 為 1280 × 720。點圖可開啟 JPEG 原尺寸。這些畫面未用於效能採樣。

![兩隊裝備。左為 CT，右為 T](evidence/v09/mobile-high-operators.jpg)

| 低　流暢 | 中　均衡 | 高　精細 |
|---|---|---|
| ![低畫質西廊](evidence/v09/mobile-low-hip.jpg) | ![中畫質西廊](evidence/v09/mobile-medium-hip.jpg) | ![高畫質西廊](evidence/v09/mobile-high-hip.jpg) |
| [步槍紅點](evidence/v09/mobile-low-ads.jpg) | [步槍紅點](evidence/v09/mobile-medium-ads.jpg) | [步槍紅點](evidence/v09/mobile-high-ads.jpg) |
| [Compatibility 西廊](evidence/v09/gl_compatibility-low-hip.jpg) | [Compatibility 西廊](evidence/v09/gl_compatibility-medium-hip.jpg) | [Compatibility 西廊](evidence/v09/gl_compatibility-high-hip.jpg) |

| SR-5　一般視角 | SR-5　開鏡 |
|---|---|
| ![狙擊槍](evidence/v09/mobile-high-sniper.jpg) | ![狙擊鏡](evidence/v09/mobile-high-sniper-ads.jpg) |
| [狙擊槍換彈](evidence/v09/mobile-high-sniper-reload.jpg) | [步槍換彈](evidence/v09/mobile-high-unit-reload.jpg) |

| P-12　手槍 | K-1　小刀 |
|---|---|
| ![手槍](evidence/v09/mobile-high-pistol.jpg) | ![小刀](evidence/v09/mobile-high-blade.jpg) |
| [手槍瞄準](evidence/v09/mobile-high-pistol-ads.jpg) | [揮刀](evidence/v09/mobile-high-slash.jpg) |

| A　藍釉水塔 | B　陶窯廣場 |
|---|---|
| ![木箱掩體、裝卸平台和斜坡](evidence/v09/mobile-high-site-A.jpg) | ![磚窯掩體、平台與雙側斜坡](evidence/v09/mobile-high-site-B.jpg) |

[白井中庭](evidence/v09/mobile-high-well.jpg) · [主選單](evidence/v09/mobile-menu.jpg) · [對戰設定](evidence/v09/mobile-setup.jpg) · [畫質](evidence/v09/mobile-settings.jpg) · [按鍵](evidence/v09/mobile-keys.jpg) · [0.8.0 美術紀錄](https://github.com/ZnPlay/saltwind/blob/v0.8.0/docs/ART.md)

## 角色、裝備和掩體

- `tools/skin_uniform.gd` 讓關節附近的頂點由相鄰骨骼共同帶動，手肘、腰部和膝蓋隨動作彎曲。兩隊各有連續蒙皮的身體，加上獨立武器。每人用 13 根骨骼、5 段簡化網格。`game/visual/operator_rig.gd` 按照步態與坡面的法線調整腳踝和髖部高度。
- 第一人稱使用同一台相機。瞄準時調整槍位與視角，狙擊鏡加上遮罩與分劃線。四種武器共用一組可動節點，按換彈進度移動手、彈匣與槍機。`game/visual/impacts.gd` 循環使用最多 24 個表面痕跡和 10 組特效，最後一個短時特效結束即停止更新。
- 白井市集面積仍為 112 × 80 m。兩個直徑 8 m 的爆破區增加 2.12 m 的全身掩體與 1.26 m 的半身掩體。站穩後可蹲著操作，對側高台仍可能看見你。兩個 1.68 m 裝卸平台各有一段矮牆，兩側坡道都能通行。`data/maps/whitewell.json` 的 `cover` 與 `terraces` 同時提供碰撞、導航與美術座標。

## 畫質與效能

| 設定 | 低 | 中 | 高 |
|---|---:|---:|---:|
| 3D 自動像素預算 | 518,400 | 1,440,000 | 3,686,400 |
| 4K 視窗下的自動比例 | 25% | 約 41.7% | 約 66.7% |
| 裝飾細節範圍 | 10 m | 28 m | 52 m |
| 動態陰影 | 關閉 | 1024，單區 28 m | 2048，兩區 52 m |
| Mesh LOD 切換閾值 | 2.00 | 1.00 | 0.65 |
| 抗鋸齒 | 關閉 | 僅 Mobile 使用 FXAA | 2× MSAA |

預設選低畫質與自動縮放。比例取 `sqrt(像素預算 ÷ 視窗像素數)`，限制在 10% 至 100%。介面、準星與滑鼠輸入維持視窗解析度。關閉自動後，可手動選擇 50–100%。三檔都有九名 Bot，維持相同物理頻率、視野檢查與命中判定。

低畫質使用建置時算好的日照、地面遮蔽與磨耗，腳下有簡化的接觸陰影。遠處略去細框等小型裝飾，細線可能出現鋸齒。中、高畫質會載入 LightmapGI 及法線貼圖，切回低畫質時會釋放對應資源。更遠的細節與陰影需要較多繪圖時間，實測條件見[效能報告](PERFORMANCE.md)。

主選單載入一張靜態背景。`tools/build_cover.gd` 在地圖內用 Forward+ 和景深拍攝兩名 CT，輸出 1920 × 1080 JPEG。對戰時沒有景深、動態模糊或即時全域光照。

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

### 3. 中、高畫質的間接光

當 `Masonry`、`Well`、`Awnings`、UV2 或光線改變時，請在專案副本中以支援烘焙的 Godot 4.8 編輯器開啟 `game/maps/whitewell.tscn`，選取 `Lightmap` 後執行 Bake Lightmaps，儲存為 `game/maps/whitewell.lmbake`。確保 `whitewell.exr` 使用 VRAM Uncompressed，重新匯入並完成烘焙。將 `.exr`、`.exr.import` 及 `.lmbake` 一起更新。

**正式場景的 `Lightmap.light_data` 需留空。** `game/maps/market.gd` 在切到中或高畫質時載入這份資料，若儲存編輯器自動填入的參照，低畫質也會載入光照貼圖。`presentation` 測試有檢查這個情況。

### 4. 選單和驗證

有 3D 渲染裝置時可以重拍選單，並用固定鏡位輸出三段畫質到 `build/screens`。最後執行規則及場景測試。

```sh
godot --path . --rendering-method forward_plus --resolution 2560x1440 --script res://tools/build_cover.gd
godot --headless --path . --import
godot --path . --rendering-method mobile --resolution 1920x1080 --fixed-fps 60 --script res://tools/capture.gd
godot --path . --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 60 --script res://tools/capture.gd
python3 tools/verify.py test
```

[回到首頁](../README.md) · [開發進度](PROGRESS.md) · [測試報告](QA.md)
