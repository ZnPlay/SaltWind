# 《鹽風》0.10.0 測試紀錄

**這版先驗證操作與平衡。** 自動測試可以檢查手與裝備的接觸、落腳位置、命中規則、準度和勝負。實際按滑鼠的回饋、聽感、人物是否自然，以及文書機能否穩定遊玩，都要由真人在目標硬體上確認。[原生實機待驗表](#原生實機待驗表)列出尚未完成的項目。

[下載與操作](../README.md) · [動作和模型對照](ART.md) · [射擊與難度](BALANCE.md) · [效能驗收計畫](V10-PERFORMANCE.md) · [上一版測試](V09-QA.md)

## 手部與互動

[新舊版動作對照](https://raw.githubusercontent.com/ZnPlay/saltwind/c2c7b94a512c999c7ba6180848e2e9c939045134/docs/evidence/v10/compare.mp4) · [對照時間點](evidence/v10/compare.txt) · [觀看固定輸入示範](https://raw.githubusercontent.com/ZnPlay/saltwind/c2c7b94a512c999c7ba6180848e2e9c939045134/docs/evidence/v10/handling.mp4) · [錄製腳本](evidence/v10/handling.gd) · [逐段事件](evidence/v10/handling.txt)

| 影片起點 | 場景 |
|---:|---|
| 0.00 s | AR-30 爆頭，步槍換彈，切 P-12 連續扣三次扳機，換彈及揮刀 |
| 9.65 s | 從側面看移動、側身接敵和蹲姿 |
| 14.40 s | 在 B 點掩體後使用裝置，起身用步槍反擊 |
| 21.17 s | 上 A 點平台，SR-5 開鏡射擊和操作槍機 |

### 兩段畫面如何對齊

兩份 PCK 各自執行相同的腳本，每秒 60 個物理步，從相同的步數切入。比對時若要求座標字串完全相同，走跑段在第 121、181、241 步的紀錄會不符。因此另用相同腳本加入逐步輸出，分別在無畫面模式重跑三段情境，保留遊戲算出的座標。

- 每版共 1,282 步，涵蓋比較片段前後的完整動作。兩版武器、彈匣及備彈數逐步一致，各自也重現了錄影紀錄的 19 個事件取樣。新版的爆頭可能改變命中結果。
- [走跑段的 289 步](evidence/v10/gait-alignment.csv)中，兩版隊員都從第 95 步改跑、第 165 步橫移並瞄準、第 219 步停止移動指令、第 241 步蹲下。表中動作欄為兩版逐項相同的值，座標以公尺分列。角色根節點的水平距離最大 0.06104 mm，三維距離最大 4.87408 mm（第 140 步）。鏡頭跟隨角色，各自保留原始物理結果，未調整播放速度。

[原始錄影核對](evidence/v10/film-check.txt)使用同一份 `handling.gd`，用本次匯出包重錄四段。最初重錄 SR-5 時得 339 幀，與原片 338 幀不同，該次未通過完整檔案比對。兩次結束標記都在第 337 幀、第 333 個遊戲步。退出時[音訊收尾等待 120 ms](../game/main.gd)按真實時間計算，可能影響尾幀數。這段在影片中只用第 7 到 335 幀（從 0 計）。重試後四段 AVI 的整檔 SHA-256 都與原始剪輯來源相同，兩支 MP4 也已解碼至結尾。影片由腳本指定動作，未用來測幀率。

### 手指與握姿

- **手套**　在每檔逐一檢查左右手網格閉合、手指朝向、形狀權重、扳機、握把、彈匣和按鍵接觸點。三檔換彈時的支撐手都要通過相機前方的距離和投影範圍限制。以步槍高檔為例，修正拉柄動作後，支撐手最近點從 22.8 mm 移到 39.7 mm。相機近裁切為 23 mm。
- **雙手穿插**　左手的虎口有一處指根穿過手掌，另有幾個雙手距離很近的動作會交疊。分別比較[修正虎口前](evidence/v10/thumb-before.txt)、[修正虎口後](evidence/v10/thumb-after.txt)，以及[調整握姿前](evidence/v10/grip-before.txt)、[調整後](evidence/v10/grip-after.txt)。兩組測試都先在原模型重現問題，再用相同的測試腳本驗證修正。最後的 `gloves` 套件會在三檔各取 8 個時刻，用當下的手腕與手指位置重建兩手表面，交叉檢查左手的邊線與右手的三角面，反向再驗一次。
- **動作**　換彈包含移出、插入和上膛。裝置使用九次按鍵動作。測試每次按壓與離開的位置，隨時取消後必須能射擊。這些檢查覆蓋指定動作和過渡，仍可能有未測到的指節或衣袖穿插。
- **動作中間的手形**　[額外測試](evidence/v10/glove_path.gd)直接載入匯出的 PCK，取出拔槍、跑動、開鏡、開火、空彈匣換彈、揮刀及收放裝置等 [5,127 個雙手姿勢](evidence/v10/play/gloves.txt)。每檔得到左手 138 種、右手 47 種不同的形狀權重，檢查 3,235,280 個三角形的朝向與法線一致。16:9 和 3440 × 1440 視角內，兩手最靠近相機的頂點深度均為 39.65 mm。這是投影計算，未測超寬螢幕上完整介面的排版。
- **顯示差異**　[低、中、高同鏡位](ART.md#遊戲畫面)對照兩隊外觀、握持、按鍵和二樓街景。角色近距離模型的面數、手套細分、裝備和地圖幾何都會改變。切回低檔時檢查選用的資源已釋放，並比對地圖碰撞、可視路徑與導航。

## 落腳與頭部位置

[取樣程式](evidence/v10/stance.gd)在同一平面用固定速度驅動 CT 骨架。每版五種動作各 240 步、每步取兩腳，共 2,400 筆。排除前 46 步，取同一隻腳連續兩步的腳踝低於 99.5 mm 且鞋底傾角正弦絕對值小於 0.01 的樣本。把模型局部位移加上角色位移，量測鞋底平貼時在地面上的水平滑動。每物理步為 1/60 秒。

| 動作 | 合格取樣對，舊 → 新 | [0.9.0 平均滑動](evidence/v10/stance-090.csv) | [0.10.0 平均滑動](evidence/v10/stance-0100.csv) | 新版最大滑動 |
|---|---:|---:|---:|---:|
| 慢走 3 m/s | 186 → 97 | 36.08 mm | 0.06 mm | 0.90 mm |
| 前跑 5.5 m/s | 178 → 38 | 46.85 mm | < 0.01 mm | < 0.01 mm |
| 後退 5.5 m/s | 178 → 38 | 46.85 mm | < 0.01 mm | < 0.01 mm |
| 橫移 5.5 m/s | 178 → 38 | 56.71 mm | < 0.01 mm | < 0.01 mm |
| 蹲行 2 m/s | 189 → 104 | 30.00 mm | 0.07 mm | 0.76 mm |

新版有腳跟著地和腳尖離地的階段，平貼時間較短。表格無法推論所有時刻的滑動。另以 `presentation` 檢查腳尖、腳跟、膝關節、轉向、斜坡及騰空時間。穩定平移段中，骨架頭心與命中區中心距離最大為 28.48 mm。甩動視角、起跳和姿勢轉換仍需要實機目視。

### 對局中的蹲起與命中區

[重播程式](evidence/v10/live_pose.gd)為四場自動對戰中的九名 Bot 加上實際骨架，每檔畫質各三名。玩家欄位也由 AI 操控。每個物理步在作戰中取樣存活 Bot，測量頭部關節中心與命中膠囊的距離。對同一個姿勢另算一次舊版瞬間切換的膠囊位置，保留實際碰撞和控制器邏輯。四場結算欄位都與對應的正式測試一致。

| 編號與模式 | 姿勢 | 其中在斜坡 | 其中在蹲起過渡 | 過渡時中心在命中區外，瞬間切換 → 漸變 |
|---|---:|---:|---:|---:|
| 9　死鬥 | 53,626 | 197 | 0 | — |
| 27　爆破 | 63,683 | 339 | 39 | 26 → 0 |
| 30　爆破 | 53,381 | 372 | 30 | 20 → 0 |
| 42　爆破 | 43,611 | 825 | 12 | 8 → 0 |
| 合計 | 214,301 | 1,733 | 81 | 54 → 0 |

[四場紀錄](evidence/v10/poses-final.jsonl)中，舊算法會讓頭部命中區先到終點，過渡時中心最大偏差 423.68 mm。現在骨架、頭部及軀幹命中區和 Bot 觀察點一起變化，最大偏差降為 22.14 mm。移動碰撞仍立即縮低。其餘姿勢中心偏差最大 99.47 mm，全部 214,301 筆頭部關節中心都在命中區內。

調整期間也曾在兩場對戰分別跑[舊版](evidence/v10/poses-before.jsonl)和[漸變版](evidence/v10/poses-stance.jsonl)。各有 114,554 筆取樣，39 筆過渡中超出的次數從 26 降至 0。這兩場早於出生位置同步修正，與上表分開計算。

這些是物理步內的數據。過渡以骨架還沒有到達完全站立或蹲下為準。斜坡以地面法線的 Y 分量小於 0.999 為準。檢查的部位是頭部骨架中心，頭盔、面罩和肢體輪廓仍可能超出簡化的命中區。輸出保留總數和極值，可用相同種子重跑。

## 爆頭判定與介面

[截圖檢查](evidence/v10/play/frames.txt)使用雙平台共用的 PCK。分別以 Compatibility 與 Mobile 各取 51 張場景和 3 張介面，共 108 張。場景沿用 [capture.gd](../tools/capture.gd) 的姿勢與取景，只調整存檔位置並輸出品質 0.95 的 JPEG。美術頁和下表所用的 39 張圖片都已逐位元組核對。

| 命中 | 按住 Tab | 結算 |
|---|---|---|
| ![步槍頭部命中和橘環](evidence/v10/headshot.jpg) | ![Tab 新增爆頭欄](evidence/v10/tab.jpg) | ![爆頭擊敗一次](evidence/v10/results.jpg) |

[固定站位測試](evidence/v10/hudshots.gd)把死鬥計時移至結束前，讓 AR-30 打中一名對手的頭部，依序擷取命中環、擊敗訊息、計分板與結算。在 960 × 540 的 Compatibility 和 1920 × 1080 的 Mobile 視窗，三張畫面均只計入一次爆頭擊敗，小尺寸也可讀到十人欄位。短場檢查不計入勝率。三檔共用頭部和身體命中區。自動測試涵蓋轉身、蹲姿、高低差、牆壁、隊友、重生保護、小刀、非致命頭部命中及同一步的重複傷害。傷害和擊敗計數方式見[武器表](BALANCE.md#什麼算爆頭)。

[開鏡與停步的首發測試](BALANCE.md#開鏡與停步的第一發)另以實際命中區驗證 234 組固定輸入。Linux 與 Wine 下的 Windows 版 Godot 各執行 59,904 發，[CSV](evidence/v10/sight-window.csv) 的 SHA-256 同為 `f8af5932fb97f2aef00e2bad0f4c44079179e2680d8c3fcc030722781ec63dbd`。

### 準星下的角色和命中位置

角色物理每秒更新 60 次，顯示時會在兩次位置之間插值。原本的開火流程會讓 Bot 先走下一步，才檢查射線。這使得全速橫移的角色在畫面與判定之間最多能相差約兩步，足以讓對準頭心的理想射線落空。現在玩家的槍擊使用剛顯示的視點和角色位置。只在該幀之後的第一個物理步採用，重生後、超過這一步或改用小刀，都不沿用舊位置。

[測試程式](evidence/v10/displayed_hits.gd)在練習場讓角色距離射手約 12 m，以 5.5 m/s 向右橫移。將綠點掛在頭部骨骼上，Linux OpenGL 以 640 × 360、垂直視角 18° 渲染。讀回畫面裡的綠色像素，取中心，以及相同深度下左右各 7 與 19 cm 的位置。以每個物理步前最後顯示的畫面為準。停用槍械散布和後座的影響，直接查詢五條射線。每條射線都先按玩家畫面查詢，再等角色移動後用原流程查詢，故可逐條比較。

| 指定畫面更新率 | 取樣畫面 | 頭心命中，原流程 → 修正後 | 左右 7 cm 命中 | 左右 19 cm 誤中 |
|---|---:|---:|---:|---:|
| 30 | 16 | 0 → 16 | 16 → 32 | 16 → 0 |
| 60 | 32 | 0 → 32 | 32 → 64 | 32 → 0 |
| 90 | 32 | 16 → 32 | 32 → 64 | 32 → 0 |
| 120 | 32 | 16 → 32 | 32 → 64 | 32 → 0 |
| 144 | 32 | 32 → 32 | 32 → 64 | 32 → 0 |

[720 條射線](evidence/v10/displayed-hits.csv)中，修正後 432 條內側及中心射線全部命中頭部，288 條外側都未算成爆頭。測得標記中心和骨骼投影最多差 0.21 像素。固定更新率只控制取樣時機，不代表電腦能以該 FPS 運行。這項測試未涵蓋滑鼠硬體、顯示器延遲和任意角度的身體姿勢。

使用匯出的 PCK [重跑上述測試](evidence/v10/packages/handling-checks.txt)。Compatibility 的五組原始紀錄與原始專案逐位元組相同。再以 Mobile／Vulkan 重跑 60 這一組，32 個時刻的標記中心座標及 160 條射線判定，逐項與 Compatibility 相同。這是相同情境的交叉驗證，沒有多算 160 個樣本。

另在對戰流程測試重生與同一步交火。初次出現[重生後舊位置仍會擋子彈](evidence/v10/respawn-before.txt)，改成重生時立即同步射擊碰撞後，[全部 41 項通過](evidence/v10/respawn-after.txt)。確認查詢結束時已還原即時位置，受擊 Bot 在這個物理步仍可反擊，雙方已開的槍會一起結算。

## Godot 4.8 回歸測試

使用 4.8.stable.official.6b1d9928d Standard、GodotPhysics3D、白井市集 v2。Linux x86_64 編輯器與 Windows x64 編輯器各執行 20 組正向測試，各 **723 項通過**。同一組在兩邊的檢查名稱、順序、數量均一致。測試機為 Debian 13 x86_64、4 vCPU、16 GiB，Windows 程式以 Wine 10 執行，專案路徑包含中文及空白。所有 Linux 和 Wine 渲染皆為 CPU 軟體渲染。

| 涵蓋範圍 | 每個編輯器的檢查數 | Linux 紀錄 | Windows 編輯器，Wine |
|---|---:|---|---|
| 設定及基礎操作 | 52 ＋ 28 | [smoke](evidence/v10/linux/smoke.txt)、[controller](evidence/v10/linux/controller.txt) | [smoke](evidence/v10/win-wine/smoke.txt)、[controller](evidence/v10/win-wine/controller.txt) |
| 移動一致性 | 2 × 3 | [30](evidence/v10/linux/movement-30.txt)、[60](evidence/v10/linux/movement-60.txt)、[120](evidence/v10/linux/movement-120.txt) | [30](evidence/v10/win-wine/movement-30.txt)、[60](evidence/v10/win-wine/movement-60.txt)、[120](evidence/v10/win-wine/movement-120.txt) |
| 射擊、瞄準及爆頭 | 45 ＋ 38 ＋ 41 | [weapons](evidence/v10/linux/weapons.txt)、[ads](evidence/v10/linux/ads.txt)、[headshots](evidence/v10/linux/headshots.txt) | [weapons](evidence/v10/win-wine/weapons.txt)、[ads](evidence/v10/win-wine/ads.txt)、[headshots](evidence/v10/win-wine/headshots.txt) |
| 手套、骨架、畫質與街景 | 75 ＋ 130 | [gloves](evidence/v10/linux/gloves.txt)、[presentation](evidence/v10/linux/presentation.txt) | [gloves](evidence/v10/win-wine/gloves.txt)、[presentation](evidence/v10/win-wine/presentation.txt) |
| 地形、動線與避讓 | 69 ＋ 19 | [navigation](evidence/v10/linux/navigation.txt)、[obstruction](evidence/v10/linux/obstruction.txt) | [navigation](evidence/v10/win-wine/navigation.txt)、[obstruction](evidence/v10/win-wine/obstruction.txt) |
| 感知、反應與協作 | 32 ＋ 61 | [bots](evidence/v10/linux/bots.txt)、[tactics](evidence/v10/linux/tactics.txt) | [bots](evidence/v10/win-wine/bots.txt)、[tactics](evidence/v10/win-wine/tactics.txt) |
| 勝負、目標及時間 | 37 ＋ 62 ＋ 4 ＋ 8 | [rules](evidence/v10/linux/rules.txt)、[demolition](evidence/v10/linux/demolition.txt)、[clock](evidence/v10/linux/clock.txt)、[rounds](evidence/v10/linux/rounds.txt) | [rules](evidence/v10/win-wine/rules.txt)、[demolition](evidence/v10/win-wine/demolition.txt)、[clock](evidence/v10/win-wine/clock.txt)、[rounds](evidence/v10/win-wine/rounds.txt) |
| 場景切換與量測工具 | 3 ＋ 13 | [transitions](evidence/v10/linux/transitions.txt)、[benchmark](evidence/v10/linux/benchmark.txt) | [transitions](evidence/v10/win-wine/transitions.txt)、[benchmark](evidence/v10/win-wine/benchmark.txt) |

- [測試總表](evidence/v10/checks.txt)另列刻意失敗的退出碼。`self_fail` 為 1、`self_empty` 為 3、`invalid` 為 2、`self_timeout` 為 124，全部符合預期。這四組不列入 723 項。
- **移動和避讓**　30、60、120 三種幀率上限的 300 個物理步位移均為 27.500050 m。出生出口逐一排列阻擋者，初測有一例擠在角落，碰撞只回報地面。增加停滯時的短距離探測，沿用原本的側移流程。相同六秒期限下，兩邊各 1,824／1,824 通過，最慢 175 步（2.92 秒），沒有停滯重試。
- **離開箱角**　[種子 44004 的實際接觸位置](evidence/v10/corner.txt)在六組地面掩體的 24 個角落重播。每角使用七個細微偏移、八種方向或阻擋情境、三種速度，分立即起步與先停步兩種。開放方向需在十步內走出至少八步的距離，容許 1 mm 誤差。逐步檢查有無超速、進入牆體或穿過隊友。修正前 Linux 有 5,347／8,064 組通過，修正後 Linux 及 Wine 下的 Windows 各 8,064／8,064。這些排列分六項計入測試總表。
- **難度**　各 100 次首次可見事件，簡單、中等、困難、專家反應延遲中位數分別為 38、25、17、11 個物理步。另檢查無法透牆追蹤、通報延遲與失效、換彈與副武器、遠距離點射間隔、CT 無法提前得知選點。見[實際走位](BALANCE.md#戰術在對局中如何運作)。
- **生命週期**　20 次場景切換後各回到 23 個節點。暖機後靜態記憶體差值小於 2 MiB。`benchmark` 檢驗量測路線、計時和統計功能，沒有執行參考機 FPS 驗收。

## 標準對局與例外重播

[Linux 逐場紀錄](evidence/v10/matches-linux.jsonl)與[檢查結果](evidence/v10/matches-linux.txt)使用 Godot 4.8、60 Hz，固定 seed 從 42001 起算。第 0–47 號檢查兩種模式、兩個陣營和四級難度各三次。第 48–287 號為相鄰難度各 20 對交換陣營。分開看[代替真人位置的中等隊](BALANCE.md#用中等-bot-代替玩家時)及[五人同級隊伍](BALANCE.md#相鄰難度交手)。

| 模式 | 場數 | CT 勝 | T 勝 | 單場物理步數最少／中位／最多 |
|---|---:|---:|---:|---:|
| 死鬥 | 144 | 71 | 73 | 6,341／7,924／10,551 |
| 爆破 | 144 | 70 | 74 | 3,561／8,147.5／15,442 |

另用 Wine 10 啟動 [Windows x64 版 Godot](evidence/v10/matches-windows-wine.txt)，獨立重跑全套。兩邊都使用 36 批、每批八場，沒有讀入舊場次。[Windows 逐場檔](evidence/v10/matches-windows-wine.jsonl)和 Linux 逐位元組相同，[每場所有欄位](evidence/v10/cross-platform.txt)都相同，包括雙方射擊、命中與爆頭擊敗、每回合結算、最後物理步及路徑重查。這是 288 個情境的重複測量，未將場數相加。無法用它推論原生 Windows、macOS 或不同 CPU 架構的每一個物理步都相同。

爆破 818 回合，A 點啟動 271 次、解除 100 次，B 點啟動 294 次、解除 106 次。啟動前 CT 預備隊增援 33 次，啟動或解除任務交接 1,551 次。沒有任務逾期、換目標重規劃、擴大範圍重生或出界回復。這批對局混合多種難度，不能單用總勝場比較地圖兩端的優勢。

- [第 57 號死鬥](evidence/v10/last-tick.json)在第 8,566 步有兩次不同的擊敗。比分從 25 比 49 變成 25 比 51，只結算一次。
- [另外四場重播](evidence/v10/paths.jsonl)觀察控制器，不改輸入。第 21、159、180 號共觸發五次停滯重查。查路前 120 個有導航意圖的更新步沒有離開原檢查點 0.7 m 以上。查路後分別經 8、8、8、12、8 步，原角色都移出重查位置 0.7 m 以上。這是位移量，不代表已到目的地。
- 第 261 號爆破第三回合，B 點已啟動。第 5,365 步只剩角色 0 和 7，第 5,366 步兩人互相擊敗，依 R05 判 T 勝。上述重播的逐場資料全都與原批次相同，不重複計入統計。

### 同級對戰的路徑重查

[重播十場](evidence/v10/peer-paths.jsonl)，含[曾卡在箱角的死鬥](evidence/v10/corner.txt)和九場爆破。簡單死鬥種子 44004，玩家欄位在 T。修正後全場沒有路徑重查或重選目標，比分由 CT 43 比 T 50 變成 50 比 47。單次勝負改變無法衡量整體難度。

九場爆破共有十次重查，九次在八個物理步後位移超過 0.7 m。另一次在簡單爆破種子 44017 的第二回合。T 方角色 7 在第 3,111 步重查，第 3,117 步 CT 全員出局，角色 7 還活著，已移動 0.55 m。第一次觀測跨到了下回合，把重生誤記為出局。修正[觀測腳本](evidence/v10/follow_paths.gd)後，一旦回合結束就停止追蹤該次位移，這筆歸為回合結束。以相同腳本再驗標準對局四場，原本的逐步結果不變。

## 匯出與版本核對

| 0.10.0 檔案 | SHA-256 |
|---|---|
| Saltwind-Windows-x64.zip | `00f3f086d8dec17642a9fa641ad054140f32e9ccbe6970c2b8275208a9215213` |
| Saltwind-macOS-Universal.zip | `f6997b30fe14db2554a78091bf3252c68c94f779ab73ac98d2dccd226a9bf5ad` |
| 兩包的 Saltwind.pck | `ddea7d7ea0b4561cf290dee479ce1c1e1aab434203e3a932b6c2e06c616c1b94` |

解壓後比對 PCK 的 [275 個檔案](evidence/v10/packages/pck-files.txt)，逐項雜湊和完整 PCK 相同。[封包檢查](evidence/v10/packages/packages.txt)包含 ZIP 路徑、長度、Windows x64、macOS 13+ 的 arm64 和 x86_64。逐頁比對兩個架構的 ad hoc 簽章與三個 CodeResources 資源。[靜態相依項](evidence/v10/packages/deps.txt)只涵蓋直接載入項，沒有驗證作業系統安全政策或真機驅動。

取出 Mac App 內的 PCK，配合同版本 Linux x86_64 release template [啟動主場景](evidence/v10/packages/mac-data.txt)。以無畫面模式載入 360 幀後正常退出，已讀入主程式與首頁背景。這一項只驗證遊戲資料，沒有執行 Mac App。

## Windows 玩家包的實際操作

從 ZIP 解到中文與空白路徑。用 Wine 10、Xvfb、xfwm4、Mesa llvmpipe 和 Dummy 音訊驅動啟動 `Saltwind.exe`，拒絕 IPv4／IPv6 的 TCP 和 UDP socket。以鍵盤滑鼠事件操作，讀取畫面、視窗焦點和結束碼。未改動玩家包。

- [AR-30、CT、中等、團隊死鬥](evidence/v10/play/win-rifle.txt)用 Compatibility／OpenGL，[SR-5、T、專家、爆破](evidence/v10/play/win-scope.txt)用 Mobile／Vulkan。兩者以低檔自動比例，1280 × 720 視窗進入對戰。已驗證開鏡、退出開鏡、射擊扣彈、換滿主武器、手槍長按只扣一發、換彈中切刀、滾輪換回手槍仍只有 11 發、切回主武器。
- 兩邊開啟 Tab 均辨識到 10 列名稱和統計欄。用 Alt+Tab 切出再回來，暫停畫面隔十秒的像素一致，繼續後畫面恢復變化。可返回首頁，正常結束碼為 0。
- 重測以上兩輪操作和下方四輪設定時，先把同機進行的背景模擬限制在三個邏輯 CPU 上。六次均無按鍵佇列錯誤，退出碼都是 0。此前候選包在高負載下的異常另列於[長按測試](#wine-中的異常退出與長按測試)。
- Wine 回報 WinRT `CreateDispatcherQueueController` 未實作及無法取得 SDR 白階。使用上述路徑可繼續對戰，遊戲沒有回報腳本錯誤或未釋放物件。Dummy 不輸出實際揚聲器聲音。

### 安裝與拆除

使用 Linux 版 Godot 執行實際匯出的 PCK。[測試腳本](evidence/v10/terminal.gd)讓玩家到達指定位置，CT 測試先將目標設為已啟動，停用場上 Bot 的決策。兩個站點各以 T 和 CT 蹲下操作。前 65 步按住互動，第 66 步同時開火，要求進度歸零、步槍餘彈 30 → 29 並能收回裝置。重新按住後，T 需 180 步，CT 需 300 步。確認由玩家本人啟動或解除。

提示區放在計時器下方，操作時隱藏一般準星。每次收錄空閒提示及進度約 24%、68%、94% 的畫面。從 JPEG 讀取進度條中線的金色像素數，檢查是否隨操作步數改變。寬度預測值為 `262 × min(視窗寬 ÷ 1440, 視窗高 ÷ 810) × 操作步數 ÷ 所需步數`。像素取整和 JPEG 顏色邊緣允許相差 3 像素。

| 畫質 | 視窗 | 渲染器 | 完成中斷後重試 | 12 個取樣最大差距 |
|---|---|---|---:|---:|
| 低 | 960 × 540 | Compatibility | 4／4 | 1.99 px |
| 中 | 1280 × 800 | Compatibility | 4／4 | 1.85 px |
| 高 | 1920 × 1080 | Compatibility | 4／4 | 0.63 px |
| 高 | 1920 × 1080 | Mobile | 4／4 | 0.63 px |

[16 組啟動、解除與 48 個進度取樣](evidence/v10/play/terminal.txt)均在容許範圍內。較早的候選包曾因軟體渲染超時中止。提高測試時間上限後重跑完成。本次四組都以雜湊開頭為 `ddea7d7e` 的匯出資料重跑，無需修改遊戲計時。

| A 區啟動 24%　低 | B 區解除 68%　中 | A 區解除 94%　高 |
|---|---|---|
| ![蹲姿啟動，低畫質](evidence/v10/play/device-low-T-A-key-24.jpg) | ![中畫質，指尖操作按鍵](evidence/v10/play/device-medium-CT-B-key-68.jpg) | ![高畫質，接近解除](evidence/v10/play/mobile-full-CT-A-key-94.jpg) |

### Wine 中的異常退出與長按測試

本節保留修正箱角前的候選包紀錄，供追蹤 Wine 的退出和輸入行為。該包的 PCK 雜湊開頭為 `89b65def`，與本次匯出包相比，只有 `game/actors/actor.gdc` 的內容改變。以下的退出異常仍需在原生 Windows 驗證。

- **哪些失敗**　重載舊設定時有一次讀圖過早，仍停留在首頁，改用畫面出現按鈕作為下一步的條件。另有首次步槍操作、兩次載入改鍵設定，以及一次載入舊版高畫質設定，都在回到首頁按下離開後收到 Linux 訊號 9。這四輪列為失敗。當時執行環境的記憶體不足終止計數是 0。
- **訊號來源**　其中一次[行程追蹤](evidence/v10/play/wine-shutdown.txt)顯示，`wineserver` 先檢查行程四次，接著送出 `SIGKILL`，同一行程幾乎同時呼叫 `exit_group(0)`。這與 [Wine 10 的退出計時](https://github.com/wine-mirror/wine/blob/wine-10.0/server/process.c#L609-L635)一致。追蹤輪另有 Wine 輔助行程錯誤，這份追蹤只能確認該次訊號的來源。錯開兩個視窗測試後，步槍以原指令重跑退出碼 0。將背景模擬移出一個 CPU 核心後，舊版改鍵設定、再次載入及高畫質重跑也能正常結束。
- **Windows 端的檢查**　另以 `cmd.exe` 的 `start /wait` 取得子程式結果，先用刻意回傳 23 的對照程式核對，再啟動未修改的玩家包。一次高負載測試雖回傳 0，從換彈畫面到辨識計分板花了 40.9 秒，Godot 記錄 902 筆 `KEY_EVENT_BUFFER_SIZE`。該輪列為失敗。重跑同一改鍵流程後，等待縮為 2.4 秒，沒有佇列訊息。
- **長按**　再於自動重複輸入啟用、延遲 660 ms、每秒 25 次的私有 Xvfb 視窗按住 Tab 45.39 秒。九次畫面取樣都辨識到計分板，放開後收起。恢復對局、回首頁與退出皆成功，子程式及外層行程退出碼都是 0。這一輪未出現鍵盤佇列錯誤。原生 Windows 在高負載下的退出與輸入仍待驗。
- **較早的死鬥測試**　修正箱角前的玩家包首次未通過。在 Wine 與其他測試共用 CPU，第二次點再戰到辨識 Tab 計分板相隔 69.5 秒，期間已記錄 2,090 筆 `KEY_EVENT_BUFFER_SIZE`。之後仍能完成三場並正常退出。Windows 版 Godot 在 [Win32 訊息處理階段](https://github.com/godotengine/godot/blob/4.8-stable/platform/windows/display_server_windows.cpp#L7015-L7036)就可能超過 512 筆上限，此時事件尚未傳到遊戲。記錄無法確認哪些按鍵受影響，或延遲的根因。將背景模擬限制在三個邏輯 CPU，重跑九場和再次長按 75.76 秒都沒有佇列訊息。詳見[兩輪時間軸](evidence/v10/play/held-scoreboard.txt)。

### 長時間操作與再戰

從 Windows ZIP 直接啟動 `Saltwind.exe`，使用 1280 × 720 視窗、低檔自動解析度。背景的對局模擬限制在三個邏輯 CPU，玩家包可使用全部五個。每場定時送出前進、跳躍或蹲下、射擊和換彈。辨識結算畫面後點「再戰」，逐次確認計分板十列姓名和統計欄，最後暫停、回首頁並離開。

| 模式、裝備與對手 | 對局與再戰 | 測試程式在對局中的時間 | 遊戲內時鐘合計 | 按鍵佇列錯誤 | 退出碼 |
|---|---:|---:|---:|---:|---:|
| [死鬥](evidence/v10/play/round-tdm.txt)　T、AR-30、中等、Vulkan | 8 場、8 次 | 1,863.1 秒 | 23 分 53 秒 | 0 | 0 |
| [爆破](evidence/v10/play/round-demo.txt)　CT、SR-5、困難、OpenGL | 7 場、7 次 | 2,015.5 秒 | 26 分 39 秒 | 0 | 0 |

- 死鬥第二次再戰點下 Tab 到放開，包含等待放開事件共 1.48 秒。最後一次再戰在辨識計分板後又按住 75.22 秒，每五秒取樣共 15 次都能看到表格，放開後收起。兩輪都沒有觸發路徑重規劃或任務逾期。
- [15 張結算畫面](evidence/v10/play/scorecards.jpg)依序由左至右排列。前八場死鬥，我方兩勝。後七場爆破，我方六場 0 比 5、一場 1 比 5。固定間隔的按鍵只能驗證操作流程，沒有用於估計真人勝率。
- 外部計時由每場開始送出操作，到辨識結算為止，包含取圖和等待。連同再戰選單，兩輪分別經過 1,929.2 和 2,066.7 秒。首場開始計時前已做過失焦與恢復檢查，軟體渲染期間遊戲時鐘也可能落後。兩輪遊戲內時間都未達 30 分鐘，原生 Windows 仍須分別在一般和高負載下驗證。

### 設定升級與畫質切換

另以 Wine 10 在 Xvfb 120 dpi 下執行，每次使用獨立設定副本。比較存檔與畫面，保留原本的測試設定。這些結果無法確認 Windows 原生 125% 或 macOS Retina 行為。

| 來源與項目 | 實測結果 |
|---|---|
| [0.9.0 自訂設定](evidence/v10/play/saved-keys.txt) | 用 OpenGL 和 SR-5 進場，按住 F 開鏡，放開退出。跳躍 K、主武器 V、反轉 Y、0.53 瞄準靈敏度倍率及 90% 手動比例在存檔中保留。 |
| [第二次開啟](evidence/v10/play/reopen-keys.txt) | 初次存檔僅將數字版本號 3 寫成 3.0，所有 JSON 值相同。重開後再測按住 F，二次存檔與第一次逐位元相同。 |
| [0.9.0 高檔設定](evidence/v10/play/high-checked.txt) | OpenGL、AR-30、右鍵切換、3D 自動比例。核對視窗焦點、暫停、恢復、回首頁和結束。 |
| [中檔與全螢幕](evidence/v10/play/medium-window.txt) | 用 Vulkan 從 1280 × 720 視窗切成 1600 × 1000 全螢幕，再回原視窗。維持中檔 90% 手動比例，進場開鏡、暫停、恢復、回首頁和結束。 |

高檔首次測試在切回後太早讀取焦點，第二次把滑鼠停在「繼續」時的變色當作遊戲恢復，過早發送下一次操作。改成等待切出及切回的視窗 ID、暫停選單和未遮蔽的計分條，逐步重跑通過。舊截圖也重新核對了計分條。只有自動輸入程式需要更改。

### 切換角色模型後能否釋放

用 Wine 10 下的 Windows 版 Godot 和同一份遊戲 PCK，1280 × 720 視窗。[再戰腳本](evidence/v10/replay/sessions.gd)讓每場死鬥正常載入十人，將對局時鐘推到最後一步，再由結算畫面送出「再戰」訊號。每場輪換畫質，交替使用 AR-30 和 SR-5。兩個渲染器各 40 次再戰、41 次結算，最後回首頁。這些快轉短場不計入難度或長時間對戰測試。

| 結算畫質 | 節點 | 資源 | 選用街景層 | OpenGL 繪圖資源 | Vulkan 繪圖資源 |
|---|---:|---:|---:|---:|---:|
| 低 | 584 | 498 | 0 | 71.93 MiB | 99.48 MiB |
| 中 | 600 | 518 | 1 | 93.21 MiB | 126.16 MiB |
| 高 | 617 | 535 | 2 | 106.87 MiB | 141.36 MiB |

- 上表為第 10–40 次再戰結算的中位數。繪圖資源取自 Godot 的 `RENDER_VIDEO_MEM_USED`，測試環境使用 CPU 軟體渲染。無法據此估算實體顯示卡的 VRAM 需求。詳見 [OpenGL 原始紀錄](evidence/v10/replay/gl_compatibility.csv)、[Vulkan 原始紀錄](evidence/v10/replay/mobile.csv)和[統計](evidence/v10/replay/summary.txt)。
- 84 個取樣都沒有孤立節點。各次結算的上一個對戰場景都已被釋放，結算與再戰訊號各只有一個連線。角色與兩手只保留當前檔次的資源。低檔和首頁都沒有快取 Lightmap 與兩張法線貼圖。兩次回首頁均剩 23 個節點，之前的對戰與結果畫面已釋放。
- 再戰第 10–40 次，按畫質分組後 Godot 靜態配置量的最大差距為 OpenGL 1,656 bytes、Vulkan 16,056 bytes。這段期間的行程常駐記憶體包含 Wine 及軟體渲染器，OpenGL 為 563.54–566.79 MiB，Vulkan 為 937.32–953.89 MiB。沒有出現每一場疊加一組模型或節點的情況。仍需在原生系統追蹤長時間使用量。

- 在這兩次 Wine 執行中，標準輸出各記錄兩次 `SetThreadIdealProcessorEx failed`，無法確認引擎偏好的執行緒排程是否生效。兩次皆正常結束，未發現場景持續累積。這些資料只用於檢查物件釋放。

## 槍聲、腳步和提示音

- [Windows 離線混音](evidence/v10/play/audio.txt)另開啟 WASAPI，使用 Wine 10 和隔離的 PulseAudio 虛擬音效裝置。只接收 Saltwind 的單一播放串流，每種情境取四秒 48 kHz PCM，沒有連接麥克風。OpenGL 和 Vulkan 各載入 27 個遊戲音效，使用預設音量、調至最大及重設時均有雙聲道輸出，首頁、暫停、靜音和回首頁均為零。遊戲隨時有不同聲音，不能按不同片段的音量比推算滑桿曲線。第一次自動執行時，在畫面仍顯示游標懸停狀態時就傳送了下一次點擊。測試程式改為等到選單、對戰設定或滑桿實際出現才繼續，兩種渲染器均重跑通過。
- [定位檢查](evidence/v10/play/spatial.txt)在 Linux 上以匯出的 PCK 載入真實遊戲音效節點。[測試場景](evidence/v10/spatial.gd)讓角色在鏡頭前方 2 m、左右各 4 m 發出聲音。各取 0.4 秒，記錄 RMS 和兩聲道差值。左方步槍左聲道高 4.46 dB，右方步槍右聲道高 4.35 dB。腳步在相同側高 0.53 和 0.37 dB，保留風聲。玩家自己的槍聲置中。距離超過 30 m 的槍聲沒有取得空間音源。第一次獨立測試未先移除場景，退出時仍有播放資源。測試改用正常的節點釋放流程，重跑無殘留，量測值相同。
- 在[示範影片的音軌](evidence/v10/play/feedback.txt)比對命中、擊敗、換彈和揮刀提示。示範用 Linux OpenGL 高檔逐幀錄製，兩個玩家包共用的 PCK 已重現原始片段。合併四段後共 1,599 幀、26.65 秒，音訊為 48 kHz 雙聲道 AAC。以原始遊戲音效分別按正常速度和 1.34 倍速比對，七次命中都能辨識對應音高。一次一般擊敗的第二聲峰值為 1,842 Hz，三次爆頭擊敗為 2,468–2,469 Hz。步槍與手槍各三段換彈音及揮刀音的起點與指定事件均相差不到一幀。這是錄影片段的同步檢查，不含作業系統、顯示器和耳機延遲。

## 重跑診斷

使用 Godot 4.8 Standard 與 Python 3.11 以上版本。在專案根目錄執行。以下是 Linux 的 Bash 範例。用另一個使用者資料目錄，避免更新自己的遊戲設定。若只想核對統計，最下段只讀檔，不會啟動遊戲。

```bash
export GODOT_BIN=godot
export XDG_DATA_HOME="$PWD/build/replay-profile"
proof="$PWD/docs/evidence/v10"
out="$PWD/build/replay"
mkdir -p "$out"
touch build/.gdignore
bash tools/verify.sh test
python3 tools/matches.py --workers 3 --resume
godot --headless --fixed-fps 60 --path . --script "$proof/glove_path.gd"
godot --headless --fixed-fps 60 --path . --script "$proof/live_pose.gd" -- "$out/poses.jsonl"
godot --headless --fixed-fps 60 --path . --script "$proof/stance.gd" -- "$out/stance.csv"
godot --headless --fixed-fps 60 --path . --script "$proof/aim_trials.gd" -- "$out/aim.csv" 32
godot --headless --fixed-fps 60 --path . --script "$proof/sight_window.gd" -- "$out/sight-window.csv"
godot --headless --fixed-fps 60 --path . --script "$proof/tracking.gd" -- "$out/tracking.csv"
godot --headless --fixed-fps 60 --path . --script "$proof/follow_up.gd" -- "$out/follow-up.csv"
godot --headless --fixed-fps 60 --path . --script "$proof/sidearm.gd" -- "$out/sidearm.csv"
godot --headless --fixed-fps 60 --path . --script "$proof/groups.gd" -- "$out/groups.csv" "$out/points.csv"
godot --headless --fixed-fps 60 --path . --script "$proof/last_tick.gd" > "$out/last-tick.txt"
godot --headless --fixed-fps 60 --path . --script "$proof/follow_paths.gd" > "$out/follow-paths.txt"
godot --headless --fixed-fps 60 --path . --script "$proof/follow_paths.gd" -- peers > "$out/peer-paths.txt"
godot --headless --fixed-fps 60 --path . --script "$proof/squad_trace.gd" -- "$out/squad.jsonl"
for mode in 0 1; do
  for level in 0 1 2 3; do
    godot --headless --fixed-fps 60 --path . --script "$proof/peers.gd" -- "$mode" "$level" 20 > "$out/$mode-$level.txt"
  done
done
for level in 2 3; do
  godot --headless --fixed-fps 60 --path . --script "$proof/squad_pairs.gd" -- "$level" 20 > "$out/pairs-$level.txt"
  godot --headless --fixed-fps 60 --path . --script "$proof/squad_pairs.gd" -- "$level" 20 controls > "$out/controls-$level.txt"
  godot --headless --fixed-fps 60 --path . --script "$proof/retakes.gd" -- "$level" > "$out/retakes-$level.txt"
done
```

`groups.gd` 的第二個輸出路徑可以省略。指定後會留下步槍三種打法、每發相對靶心的水平及垂直距離，單位為公分。[彈著圖](evidence/v10/groups.svg)直接繪製這 9,216 筆，沒有新增亂數。

`squad_pairs.gd` 的 `advanced` 欄位以 −1 代表雙方基本配置、0 代表僅 CT 開啟、1 代表僅 T 開啟、2 代表雙方都開啟進階配置。加上 `controls` 取得 −1 和 2，不加時取得 0 和 1。兩個版本的命令保留相同陣營、種子和等級。

`retakes.gd` 重播雙方進階配置的 20 個種子，每一行 `RETAKE ` 後面是整場結算與各回合取樣。`follow_paths.gd` 每行用 `FOLLOW ` 標記重查資料。加上 `peers` 時，重播同難度對戰中曾經出現路徑重查的案例。

`peers.gd` 的輸出含 `SIGNATURE` 一行、每場一行 `MATCH` 加 JSON。批次需時長，可先試一對種子。將最後一個參數 20 改為 1。若要對照 0.9.0，將舊版另行匯入，在舊專案目錄以新版腳本的絕對路徑執行 `stance.gd`、`aim_trials.gd`、`groups.gd`。

影像測試需要支援圖形的環境。以下以匯出的 PCK 為例，用同一個 Bash 工作階段，先執行 `bash tools/verify.sh all` 或把變數 `pack` 指向解壓後的 `Saltwind.pck`。測試腳本放在遊戲包外。這些短場用固定輸入、指定站位、停用自主 Bot 決策，影片保留遊戲音效。逐幀輸出速度不代表遊戲效能。

```bash
pack="$PWD/build/windows/Saltwind.pck"
for pair in gl_compatibility:960x540 mobile:1920x1080; do
  method=${pair%:*}
  resolution=${pair#*:}
  mkdir -p "$out/hud-$resolution"
  godot --main-pack "$pack" --rendering-method "$method" --resolution "$resolution" \
    --disable-vsync --fixed-fps 60 --audio-driver Dummy \
    --script "$proof/hudshots.gd" -- "$out/hud-$resolution/"
done
for rate in 30 60 90 120 144; do
  godot --main-pack "$pack" --rendering-method gl_compatibility --resolution 640x360 \
    --disable-vsync --fixed-fps "$rate" --audio-driver Dummy \
    --script "$proof/displayed_hits.gd" -- "$out/displayed-$rate.csv"
done
godot --main-pack "$pack" --rendering-method gl_compatibility --resolution 1280x800 \
  --fixed-fps 60 --audio-driver Dummy --script "$proof/terminal.gd" -- "$out" 1
godot --main-pack "$pack" --rendering-method gl_compatibility --resolution 1280x720 \
  --fixed-fps 60 --write-movie "$out/spatial.avi" --script "$proof/spatial.gd"
godot --main-pack "$pack" --rendering-method gl_compatibility --resolution 1280x720 \
  --disable-vsync --audio-driver Dummy --script "$proof/replay/sessions.gd"
for take in 0 1 2 3; do
  godot --main-pack "$pack" --rendering-method gl_compatibility --resolution 1280x720 \
    --fixed-fps 60 --write-movie "$out/$take.avi" --script "$proof/handling.gd" -- "--take=$take"
done
```

`terminal.gd` 的最後一個參數由 0 到 2 依序選擇低、中、高。請為每檔建立不同的輸出目錄，以免覆蓋同名圖檔。核對封存資料可執行下列指令。第三行的結果可與[逐項統計](evidence/v10/summary.txt)對照。

```bash
python3 tools/matches.py --check docs/evidence/v10/matches-linux.jsonl
python3 tools/matches.py --check docs/evidence/v10/matches-windows-wine.jsonl
python3 docs/evidence/v10/summarize.py
```

## 原生實機待驗表

請在沒有安裝 Godot 的乾淨環境測試公開 ZIP，記錄 SHA-256、機型、OS、記憶體、GPU、驅動和螢幕縮放。保留遊戲日誌及 `reports/`。下表各格均需原生系統與實際硬體操作。

| 檢查 | Windows x64 | Apple Silicon | Intel Mac |
|---|---|---|---|
| 中文路徑、首次啟動、斷網重開與作業系統安全提示 | 待驗 | 待驗 | 待驗 |
| 不同陣營各一場死鬥與爆破，結算和再戰 | 待驗 | 待驗 | 待驗 |
| 16:9、16:10、全螢幕、縮放、滑鼠擷取 | 125% 待驗 | Retina 待驗 | Retina 待驗 |
| 改鍵、按住／切換瞄準、切出視窗、回首頁、30 分鐘穩定性 | Alt+Tab 待驗 | Command+Tab 待驗 | Command+Tab 待驗 |
| 低中高、主要與相容渲染器、坡道動作和敵我辨識 | 待驗 | 待驗 | 待驗 |
| 四種武器的手感、聲音定位、觸發到畫面的延遲 | 待驗 | 待驗 | 待驗 |
| [參考機效能](V10-PERFORMANCE.md)，每模式至少 3 次 | GTX 1650、Iris Xe 待驗 | M1 待驗 | Iris Plus 待驗 |

### 先看哪些動作

1. **換彈與按鍵**　分別用步槍、狙擊槍和手槍換彈。留意左手抽回時是否穿過握槍手，右手虎口是否明顯變形。到 A、B 點蹲下，按住互動鍵，在半途放開，再操作到完成。觀察按鍵、食指和進度條能否同時看清楚。
2. **落腳與爆頭**　從隊友側面觀察跑動、急停和斜坡轉身。再以步槍開鏡跟隨橫移的對手單點。留意橘色命中環、擊敗訊息和 Tab 的爆頭欄，分開記錄打到頭部和以爆頭擊敗。
3. **反應和戰術**　先在中等難度確認壓槍和點射節奏，再切困難或專家打爆破。分開記錄進攻和防守回合、哪段接敵最難還擊，以及難度是否來自射擊太準或隊伍被交叉火力夾擊。

### macOS 套件檢查

macOS 原生 `verify.sh package` 有 `lipo` 和 `codesign` 檢查。也可在解壓後的目錄執行下列命令。

```sh
lipo -archs Saltwind.app/Contents/MacOS/Saltwind
codesign --verify --deep --strict --verbose=2 Saltwind.app
spctl --assess --type execute --verbose Saltwind.app
```

前兩項驗證架構和簽章完整性。第三項查詢系統的執行政策。正式分發前，還需要使用有效的 Developer ID 憑證簽署、向 Apple 公證、附加票證，再從乾淨的 Mac 重新下載啟動。
