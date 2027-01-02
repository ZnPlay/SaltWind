# 白井市集　美術資源與重建流程

[專案首頁](../README.tw.md) · [素材來源](../assets/SOURCES.csv) · [授權聲明](../assets/licenses/)

一般開發、試玩和匯出直接使用版本庫內的資源。只有修改素材時才需要執行下列相應步驟。指令從專案根目錄執行，使用 Godot 4.8 stable Standard。生成器會覆寫對應檔案，請先保留手動修改。

## 先選要重建的部分

| 修改內容 | 生成器 | 主要輸出 |
|---|---|---|
| 市集牆面、石板路、織物、天空 | [build_surfaces.gd](../tools/build_surfaces.gd) | `assets/materials/` 下的材質貼圖 |
| 建築、室內陳設、道路、掩體、平台、出生點、光照 | [build_map.gd](../tools/build_map.gd) | `game/maps/whitewell.tscn`、`game/maps/baked/`、日照與地面資料 |
| 手套、袖子、兩隊角色、人質、武器 | [build_kit.gd](../tools/build_kit.gd) | `assets/kit/` 下的模型與材質 |
| 腳步、射擊、裝置提示與風聲 | [field_audio.py](../tools/art/field_audio.py) 與 [build_audio.gd](../tools/build_audio.gd) | `assets/audio/` 下的音效 |
| 主選單背景 | [build_cover.gd](../tools/build_cover.gd) | `assets/ui/whitewell.jpg` |

## 貼圖與圖集

[素材清單](../assets/SOURCES.csv)列出作者、來源及授權。[掃描圖清單](../tools/art/scans.json)固定 22 個 CC0 來源檔案的網址及 SHA-256。下載器只在開發者主動執行時連線，目標必須位於專案之外。檔案已存在時只核對內容。

```sh
python3 tools/art/download.py ../saltwind-scans
godot --headless --path . --import
godot --headless --path . --script res://tools/build_surfaces.gd -- ../saltwind-scans
godot --headless --path . --import
```

遊戲選單、載入、暫停、結算與匯出圖示共用 [02B Seabreeze 原始 SVG](../assets/ui/icon.svg)。更新圖示後，請一併檢查裝備圖集的 [SVG](../tools/art/field_print.svg)，並重新輸出啟動畫面和裝備圖集的點陣圖。

如需更新招牌和臂章，請使用 Inkscape 及 SVG 指定的 DejaVu Sans、DejaVu Sans Mono、DejaVu Sans Condensed 和 Noto Kufi Arabic 字型。原始 SVG 放在帶有 `.gdignore` 的 `tools/art/`，遊戲使用輸出的點陣圖。不同字型或 Inkscape 版本可能改變字距。

```sh
inkscape tools/art/storefronts.svg --export-filename=assets/materials/signs.png
inkscape assets/ui/icon.svg --export-width=300 --export-filename=assets/ui/splash.png
inkscape tools/art/field_print.svg --export-filename=assets/materials/field_print.png
godot --headless --path . --import
```

## 地圖、角色與聲音

白井市集的座標來自 [whitewell.json](../data/maps/whitewell.json)。`cover`、`terraces`、`arcades` 與 `buildings` 同時影響美術、碰撞和導航。地圖場景會記錄 JSON 的 SHA-256。若修改了 JSON，請完整重建地圖，再確認出生點、白井、A／B 區及坡道可通行範圍。

### 室內與街道

地圖把可進入的建築、封閉建築和獨立地標分別列在 `buildings`、`closed`、`landmarks`。白井市集有 24 棟可進入建築、12 棟封閉建築與 8 座地標。即使把水塔、風車、拱廊、三座陶窯和兩座銅槽全計入封閉側，仍有 24／44 可進入。店面招牌、沿街矮牆與遮陽棚不另算一棟。

[建築平面圖](../game/maps/market_building.gd)以兩個對角點及 `rotate` 決定本地座標。先在 `_home()`、`_storefront()` 或 `_storeys()` 定義隔間、家具與區域名稱。`room()` 指定樓層內的安全位置，供導航和人質配置共用。[建築外殼](../tools/interior_art.gd)、[室內陳設](../tools/room_fittings.gd)與[導航網格](../tools/map_navigation.gd)讀取相同的家具範圍。需要阻擋射擊或移動的家具應先加入平面圖，再補上外觀。調整入口與射擊窗時，同時檢查雷達、樓層指示及[炸彈點守備位置](../game/bots/objective_director.gd)。

牆體只保留外露的表面，窗台、門楣和窗框內緣要封閉。門窗相連時，請檢查兩者的高度差與接縫。櫥櫃和鏡面會避開開窗範圍。

完整重建後執行 `navigation`、`obstruction`、`tactics` 和 `hostage` 測試。逐一確認入口可雙向通行，二樓與撤離區相通，守備位站立時能看見炸彈區、蹲下時有窗台遮蔽。最後在不同畫質下確認招牌、室內陳設與掩體輪廓。

[地圖生成器](../tools/market_art.gd)會將完整落在街區邊界內的掩體與窗廊併入該區網格。比較邊界時保留 0.1 毫米容差，避免貼地物件因浮點誤差落入全圖共用網格。跨區物件仍留在共用網格。調整遠景細節時，請把 [LOD 篩選](../tools/art_batch.gd)限制在店面原有的索引範圍，保留所有掩體的外形。

```sh
godot --headless --path . --import
godot --headless --path . --script res://tools/build_map.gd
godot --headless --path . --script res://tools/build_kit.gd
godot --headless --path . --script res://tools/build_audio.gd
godot --headless --path . --import
```

只修改局部外觀時，可從下列命令擇一執行。`--hands` 更新手套、袖子、手套細節與裝置。`--operators` 只更新兩隊人物。`--worker` 更新人質等候與被背負的兩種姿勢。修改槍械模型時請完整執行 `build_kit.gd`，讓第一人稱和第三人稱武器同步。`--balconies` 只儲存額外街景，無法更新碰撞、導航或光照。

```sh
godot --headless --path . --script res://tools/build_kit.gd -- --hands
godot --headless --path . --script res://tools/build_kit.gd -- --operators
godot --headless --path . --script res://tools/build_kit.gd -- --worker
godot --headless --path . --script res://tools/build_map.gd -- --balconies
```

### 調整握姿

第一人稱裝備在材質座標與環境遮蔽烘焙後合併相同的頂點。比較原始幾何與匯出結果時，按三角面索引逐一核對座標、法線、顏色與 UV，頂點編號可能改變。

先修改 [field_glove.gd](../tools/field_glove.gd) 的掌面與虎口控制點。低、中、高檔每手分別為 1,744、6,976、8,768 個三角形，取用同一組姿勢。修改掌面靠近袖口的第二圈時，要同步更新 [field_hand.gd](../game/visual/field_hand.gd) 的手腕中心。護木尺寸在 [field_equipment.gd](../tools/field_equipment.gd)，握點與換彈路徑在 [field_view.gd](../game/visual/field_view.gd)。這些資料放在不同座標系，應把手套轉回槍身座標後再量距離。

小刀的右手用 `Handle` 固定在刀柄上。左手以 `Guard` 收起四指，拇指靠在食指外側。待機時混入 9% 的 `Relax`，揮擊或跑步時逐漸握緊。

手槍的 `Brace` 讓左拇指收在右拇指下方，四指沿握把向下逐漸收攏。長槍的 `Rail` 用 `SUPPORT_PALM` 和 `SUPPORT_WEB` 控制第一人稱的掌根與虎口，四指仍扣住護木。調整腕部時，讓 `SUPPORT_WRIST` 對準第二圈頂點的中心，並用 `gloves` 檢查拇指跨度、指長和護木接觸面。第三人稱制服仍使用 `RAIL_PALM`、`RAIL_WEB` 與 `RAIL_WRIST`。

調整握姿後請用 `--hands` 重建，再執行 `godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=gloves --seed=42001`。檢查三檔畫質下的虎口、手指與握柄接觸、換彈路徑及揮刀時機。

### 重建射擊、著彈和裝備音效

上面的 `build_audio.gd` 無參數時只更新風聲、提示音和揮刀等合成音效。槍聲、彈道破空聲、機械音和撞擊音使用[素材清單](../assets/SOURCES.csv)所列的授權錄音與原創音效。腳步和落地沿用授權錄音。需要重新混音時，另裝 Python 3.9 以上、NumPy、SciPy 和 FFmpeg，確定終端機能執行 `ffmpeg`。請在專案外保留來源和暫存 WAV，避免 Godot 重複匯入。

```sh
python3 tools/art/field_audio.py ../saltwind-audio
godot --headless --path . --script res://tools/build_audio.gd -- --recordings=../saltwind-audio/mix
```

第一次執行會從 OpenGameArt 下載 6 個來源，另從 Freesound 取得 8 段 CC0 錄音的高品質 Ogg 預覽。每次都會核對 SHA-256，已快取的檔案不必重新下載。[field_layers.npz](../tools/art/field_layers.npz) 保存從 Sound 原創音效剪出的 23 段單聲道 PCM。各段移除低頻雜訊後在 44.1 kHz 儲存，線性振幅 1 對應整數 30200。離線重混會產出 55 個 44.1 kHz 與 3 個 16 kHz 的單聲道 WAV，遊戲讀取匯入的 `assets/audio/*.res`。

每種槍有三個戶外版本、三個室內版本與一個遠距離版本。AR-30 混入三次 M4A1 的擊發聲，SR-5 使用三段戶外狙擊槍錄音與一段 .308 近距離錄音，P-12 的三次擊發取自同一段 9 mm 靶場錄音。素材出處及作者列在 [SOURCES.csv](../assets/SOURCES.csv)。其他遊戲的聲音只用來分析起音、頻譜與衰減。

三把槍在 `field_audio.py` 中各有自己的混音。脈衝的頻率是設計參數，不代表實槍的固定音高。

| 武器 | 壓力脈衝 | 近距離的聲音特徵 |
|---|---|---|
| AR-30 | 65–71 Hz | 突出 M4A1 短促的高頻爆裂聲，槍機聲落在連射的兩發之間。 |
| SR-5 | 49–54 Hz | 先聽到 .308 的近距離爆音，緊接著是較慢的低頻隆響與遠牆回音。拉栓跟著遊戲內的武器狀態播放。 |
| P-12 | 94–104 Hz | 保留 9 mm 集中的中頻與短促的低頻，讓滑套後退和復進的聲音分得開。 |

`pressure()` 把脈衝與每次實際擊發的低頻起伏混合，另保留較小喇叭能重現的中低頻。`reflections()` 依槍種調整參與反射的起音長度，避免整個低頻脈衝反覆共振。室內第一道反射約在 6 毫秒後抵達，街道約在 27 毫秒後。較遠的牆面會削弱更多高頻。破空聲的前段、近距離的機械聲和反射都在離線混音時完成，播放時只依開火位置選擇音檔。

其他射手離聽者達 12 公尺時，改用延後 39 毫秒的遠距離音檔。遠音保留濾波後的槍口聲與回音，略去近距離的槍機聲。SR-5 使用第二段錄音，保留較低的頻率，並在較慢的隆響之後才疊入反射聲。峰值正規化後，AR-30、SR-5 和 P-12 各降低 2.5、2.9 和 2.6 dB。重建後執行 `feedback` 測試，比對各版本前 400 毫秒的均方值，確認跨過切換點後槍聲不會突然變大。另從聲音抵達時算起，比較前 30 毫秒與 60 至 110 毫秒的能量，檢查遠近各版的衰減是否仍能區分三種槍聲。

三個 `flyby` 版本用於掠過玩家或觀戰對象的子彈，音源放在實際射線最接近耳朵的位置。穿不過掩體的子彈不會在牆後產生破空聲。

每把槍都有獨立的 `*_wake.res`，用不同頻帶的雜訊、降調速度與衰減模擬氣流。只有這三段尾音以 16 kHz 儲存，每段 80,000 個取樣，長度固定為五秒。槍聲本體的音高變化不會改變尾音的長度。連射時同一射手沿用同一個聲道，從最後一發重新計時。玩家或觀戰對象使用一個本機聲道，其餘射手依編號使用定位聲道，擦身時改用最靠近耳朵的位置。兩者都不占用腳步、裝填或炸彈提示音的聲道。

另有一段使用 Sound 原創的 `assets/audio/detonation.wav`，取代舊的結束和弦，由 Godot 直接匯入，不必另外產生。地表材質由地圖產生器寫入 `game/maps/baked/footing.res`，更動鋪面請連同地圖重建。匯出遊戲時須保留根目錄的 `default_bus_layout.tres` 與授權聲明。

## 中、高畫質的間接光

若修改日照方向，需同步檢查 [world_light.gd](../game/visual/world_light.gd)、[daylight.gdshaderinc](../game/maps/daylight.gdshaderinc) 和烘焙資料。若 `Masonry`、`Well`、`Awnings`、UV2 或光照改變，請在專案副本中重新烘焙。

1. 在烘焙副本執行 `godot --headless --path . --script res://tools/build_map.gd -- --bake-lights`，讓 LightmapGI 納入室內補光。一般建置會省略 `BakeFixtures` 燈具，避免增加遊戲載入負擔。
2. 以支援烘焙的 Godot 4.8 編輯器開啟 `game/maps/whitewell.tscn`，選取 `Lightmap`，執行 Bake Lightmaps，儲存為 `game/maps/whitewell.lmbake`。
3. 確認 `whitewell.exr` 使用 VRAM Uncompressed，重新匯入並完成烘焙。將 `.exr`、`.exr.import` 及 `.lmbake` 一起更新。
4. 請保留一般建置的場景，從副本帶回上述三個光照檔案即可。**提交前將場景的 `Lightmap.light_data` 留空。** [market.gd](../game/maps/market.gd) 只在中、高畫質時載入這份資料。若場景內直接存了參照，低畫質也會載入光照貼圖。

## 主選單與驗證

有 3D 渲染裝置時可在 Forward+ 重拍選單。工具會在地圖中擺放兩名 CT，輸出 1920 × 1080 JPEG。近景角色使用與玩家相同的 AR-30 和手套，瞄具對準角色的慣用眼，制服袖口接到兩隻手腕。修改選單中的武器或握姿時也請重拍。正式選單只讀取這張靜態背景。

```sh
godot --path . --rendering-method forward_plus --resolution 2560x1440 --script res://tools/build_cover.gd
godot --headless --path . --import
```

完成修改後，執行 `python3 tools/verify.py test`。若改了模型或光照，請在相同位置與視角比對三檔畫質，再依[實機測試步驟](../README.tw.md#效能測試)檢查負載。
