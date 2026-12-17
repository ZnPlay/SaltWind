# 白井市集　0.8.0 效能報告

**原生 Windows 及 Mac 的 FPS 待驗。** 在這部沒有實體 GPU 的 Linux 測試機上，透過 Wine 10 執行 Windows x64 Release。低畫質 1280 × 720 的 12 輪平均幀率為 **12.15–18.90 FPS**，p95 幀時間為 **63.48–103.84 ms**。軟體繪圖沒有達到 30 FPS，無法用來判定 Intel 或 Apple 內顯的實際表現。

- 本次採用 Godot 4.8.stable.official.6b1d9928d Standard、白井市集 `whitewell_v1`、seed 42001。兩版各跑 12 輪相同的低畫質移動路線。12 組配對的平均 FPS 全部上升，增幅中位數為 75.9%。p95 幀時間也全部縮短，降幅中位數為 43.8%。
- [直接比較新舊版](#新舊玩家包的低畫質對照) · [各輪 FPS 與逐幀 CSV](#080-逐輪結果) · [原生參考機](#原生參考機) · [如何重測](#如何在參考機重測) · [原始 0.7.1 測試](M71-PERFORMANCE.md)

## 一般電腦建議設定

1. **先選「低畫質」和「自動」3D 解析度**。第一次安裝預設使用這組設定。從 0.7.1 或較早版本升級會保留既有的手動比例，請在「設定」中按「自動」並套用。改動圖形設定時可以保留自己的按鍵和音量。
2. 自動縮放會根據視窗大小限制 3D 的像素數。低畫質約 92 萬像素，中畫質約 207 萬像素，小視窗不放大。4K 視窗在低畫質自動縮放時，3D 渲染像素約為原來的九分之一，HUD 仍以視窗尺寸繪製。只有改變視窗或套用設定時重算比例，對局中幀率下降不會自動再縮小。[視窗、準星和 3D 比例測試](QA.md#對局中縮放與開鏡)。
3. 若 1280 × 720 視窗仍不順，可關閉自動後調至 75% 或 50%。在 4K 視窗手動選 50% 仍有 1920 × 1080，反而高於低畫質自動值。若遇到舊驅動程式問題，可試同一資料夾的 `Compatibility.cmd` 或 `Compatibility.command`。兩種模式的實際快慢取決於顯示卡和驅動。
4. 低畫質用預先計算的牆面和地面日照、簡化的接觸陰影、遠景 LOD 和成批繪製的門窗。只有中畫質才載入 LightmapGI、兩張法線紋理並啟用即時近景陰影。Mobile 中畫質另開 FXAA。低畫質會看見細線鋸齒及小物件切換。兩級都保留 9 名 Bot、每秒 60 個物理步的設定、完整的命中和導航規則。

[低、中畫質畫面和素材說明](ART.md) · [操作與下載](../README.md) · [80 次再戰及記憶體測試](QA.md#反覆切換畫質與資源)

## 新舊玩家包的低畫質對照

固定 1280 × 720、3D 100%、5 對 5。用兩版的 ZIP 交錯執行，在此環境重新建立基準。每列為三輪中位數。**平均 FPS 愈高愈好，p95 幀時間愈低愈好**。當 p95 為 40 ms，約 95% 的測量間隔不超過 40 ms。表內變化率依未四捨五入的中位數計算。

| renderer / 模式 | 平均 FPS，0.7.1 → 0.8.0 | FPS 變化 | p95 ms，0.7.1 → 0.8.0 | p95 變化 |
|---|---:|---:|---:|---:|
| Mobile / 死鬥 | 7.39 → 13.02 | +76.1% | 173.54 → 92.66 | -46.6% |
| Mobile / 爆破 | 6.83 → 12.62 | +84.8% | 182.20 → 95.23 | -47.7% |
| GL / 死鬥 | 10.80 → 18.67 | +73.0% | 116.03 → 64.26 | -44.6% |
| GL / 爆破 | 10.71 → 18.37 | +71.5% | 116.94 → 69.05 | -40.9% |

[12 組逐對比較](evidence/v08/paired.csv)列出相鄰兩次執行、各自的 CPU steal 和實際變化率。逐對百分比的中位數與先取三輪中位數再比較的上表，兩者算法不同。40 次執行的 CPU steal 介於 4.14% 和 12.30%。虛擬主機負載、快取與軟體驅動均會改變計時。相同場景的繪製呼叫、圖元以及貼圖用量另列於[固定視角](#相同視角的繪製成本)。

### 新版的畫質與解析度

以下各格為「平均 FPS / p95 ms」。前兩欄為各三輪的中位數。最後一欄保留視窗和介面，只有 3D 降到 640 × 360，每組只有一輪，作為診斷。比較兩級畫質時鎖定相同尺寸，與全螢幕自動縮放時的情況有別。

| renderer / 模式 | 低 100% | 中 100% | 低 50% |
|---|---:|---:|---:|
| Mobile / 死鬥 | 13.02 / 92.66 | 6.62 / 219.66 | 25.07 / 52.14 |
| Mobile / 爆破 | 12.62 / 95.23 | 6.89 / 169.46 | 23.34 / 54.92 |
| GL / 死鬥 | 18.67 / 64.26 | 11.45 / 107.70 | 29.54 / 42.86 |
| GL / 爆破 | 18.37 / 69.05 | 11.25 / 109.35 | 26.74 / 53.39 |

### 如何解讀這些數字

- 同一台測試機的 12 組低畫質對照中，0.8.0 每一組的 p95、p99、最長幀和首次進場時間都縮短。初次顯示選單則只有 7 組較快。新版低畫質最長的一幀仍達到 250.42 ms。全部 22,141 個間隔中，有 18,334 個超過 50 ms，仍可感受到明顯的卡頓。
- 固定 1280 × 720，開啟中畫質後，四組平均 FPS 的中位數分別比低畫質低 38.7% 至 49.2%。因此一般電腦先用低畫質。兩級的遊戲規則、Bot 人數與更新頻率相同。
- 低畫質的 3D 降為 640 × 360 後，在這四次額外測量中平均為 23.34 至 29.54 FPS。12,563 個間隔中有 665 個超過 50 ms，約 5.3%。遠處輪廓會較模糊。這組數字只供調整解析度時參考，尚無法證明穩定 30 FPS。
- 下一步優先測試 Iris Xe 和 Intel Mac 的低畫質，記下各輪 p95 與第一次看到材質時的長幀。若 50% 與 100% 的幀率很接近，先檢查 CPU 的繪製提交、動畫與導航。若主要瓶頸在像素處理，再評估材質和解析度。保留完整對戰規模。

## 原生參考機

計畫第 07 節要求兩個模式各至少三輪，每一輪均要同時達到平均 FPS 下限與 p95 幀時間上限。四組硬體都尚未取得。本頁列出可供重測的設定與交付候選版已量測的數據。

| 機型 | 優先 renderer | 畫質與內部 3D 像素 | 平均 FPS | p95 上限 | 狀態 |
|---|---|---|---:|---:|---|
| Windows 11，i5-9400、GTX 1650、16 GB | Mobile / Vulkan | 中，1920 × 1080 | 60 | 20 ms | 待驗 |
| Windows 11，i5-1135G7、Iris Xe、16 GB 雙通道 | Mobile / Vulkan | 低，1280 × 720 | 30 | 40 ms | 待驗 |
| macOS 13+，M1、8 GB | Mobile / Metal | 低，1600 × 900 | 60 | 20 ms | 待驗 |
| macOS 13+，Intel Mac、Iris Plus、16 GB | Compatibility / OpenGL | 低，1280 × 720 | 30 | 40 ms | 待驗 |

## 相同視角的繪製成本

在兩版的同一個位置、相同視角及相同角色配置取樣。各輪保留開局時的 10 人、裝備和 HUD，凍結物理推進。每格為 **0.7.1 → 0.8.0** 的三輪中位數。每輪每個鏡位記錄 60 個間隔。貼圖欄是 Godot 監測到的整體貼圖記憶體，會隨渲染方式及已載入的資源改變。圖元及繪製呼叫計入完整影格內的角色和介面。

| renderer | 鏡位 | 繪製呼叫 | 圖元 | 貼圖 MiB | 平均 ms | p95 ms |
|---|---|---:|---:|---:|---:|---:|
| GL | 西廊 | 174 → 150 | 216,267 → 80,586 | 46.85 → 40.95 | 97.03 → 58.58 | 105.29 → 65.13 |
| GL | 開鏡 | 149 → 136 | 208,791 → 75,878 | 46.85 → 40.95 | 95.26 → 58.51 | 112.20 → 65.21 |
| GL | CT 起點 | 205 → 172 | 229,441 → 85,461 | 46.85 → 40.95 | 111.10 → 60.67 | 129.07 → 67.87 |
| GL | A 點 | 84 → 78 | 165,413 → 42,644 | 46.85 → 40.95 | 69.11 → 40.03 | 76.79 → 46.81 |
| GL | B 點 | 84 → 80 | 160,771 → 43,152 | 46.85 → 40.95 | 66.75 → 43.16 | 78.11 → 52.35 |
| Mobile | 西廊 | 174 → 150 | 216,267 → 80,586 | 58.26 → 44.45 | 144.49 → 83.71 | 161.31 → 99.76 |
| Mobile | 開鏡 | 149 → 136 | 208,791 → 75,878 | 58.26 → 44.45 | 151.82 → 89.53 | 178.22 → 102.75 |
| Mobile | CT 起點 | 205 → 172 | 229,441 → 85,461 | 58.26 → 44.45 | 155.93 → 87.98 | 182.07 → 100.44 |
| Mobile | A 點 | 84 → 78 | 165,413 → 42,644 | 58.26 → 44.45 | 99.77 → 63.40 | 114.52 → 80.10 |
| Mobile | B 點 | 84 → 80 | 160,771 → 43,152 | 58.26 → 44.45 | 96.72 → 62.72 | 117.34 → 75.05 |

[60 組鏡位數據](evidence/v08/views/summary.csv) · [3,600 個間隔](evidence/v08/views/timing.csv) · [排程](evidence/v08/views/scheduler.csv)

全圖的原始三角形數（含偵錯用網格）從 215,842 降至 95,132，減少 55.9%。這是整份資源的規模。每幀送出的圖元另受鏡位、遮蔽、批次、LOD、角色和介面影響。要判斷對局中的幀率，請看 Windows Release 的移動測試。

### 低畫質的遮蔽與批次

另以 [profile_market.gd](../tools/profile_market.gd) 在相同的 Linux 版 Godot 4.8 和 1280 × 720 視窗切換單一變因。測低畫質時把分區的顯示距離緩衝設為零，以免在固定位置繼承上個鏡位狀態。每次等待 7 幀，再取 36 個間隔。前三欄讀值表示「繪製呼叫 / 圖元」。拆分時把相同裝飾切成數個網格，保留材質、邊界和三角形總數。末欄重複測量預設值，顯示本環境的計時波動。

| renderer | 鏡位 | 關閉遮蔽 | 保留遮蔽與批次 | 保留遮蔽、拆分裝飾 | 預設首測 / 複測 ms |
|---|---|---:|---:|---:|---:|
| Mobile | 西廊 | 135 / 73,152 | 109 / 68,996 | 118 / 68,996 | 76.66 / 73.98 |
| Mobile | CT 起點 | 153 / 94,777 | 152 / 93,579 | 152 / 93,579 | 93.46 / 88.94 |
| Mobile | 拱廊 | 122 / 87,551 | 63 / 55,212 | 69 / 55,212 | 73.44 / 72.54 |
| GL | 西廊 | 135 / 73,152 | 109 / 68,996 | 118 / 68,996 | 54.89 / 54.38 |
| GL | CT 起點 | 153 / 94,777 | 152 / 93,579 | 152 / 93,579 | 65.88 / 90.00 |
| GL | 拱廊 | 122 / 87,551 | 63 / 55,212 | 69 / 55,212 | 71.20 / 46.27 |

拱廊的可見範圍窄，開啟遮蔽剔除後兩種 renderer 的繪製呼叫都從 122 降為 63，CT 起點則只有 153 降為 152。將西廊的裝飾分開繪製會從 109 次增為 118 次，提交圖元相同，因此保留批次及遮蔽剔除。GL 的拱廊和 CT 起點兩次預設計時差異較大，這些短測的毫秒數主要供診斷。

[Compatibility 低畫質](evidence/v08/views/scene-gl_compatibility.csv) · [Mobile 低畫質](evidence/v08/views/scene-mobile.csv) · [排程](evidence/v08/views/controls-scheduler.csv)

### 中畫質的西廊

在中畫質先測預設，再依序只改一個選項。各欄為 13 個間隔的平均毫秒數。這些短測用來找出後續優先檢查的項目。各組共享相同記憶體快取，停用 LightmapGI 的組別只隱藏光照。真正切換低畫質時會釋放中畫質專用資源，另見[再戰與資源紀錄](QA.md#反覆切換畫質與資源)。

| renderer | 預設 | 隱藏 LightmapGI | 簡化石牆 | 關閉即時陰影 | 50% 解析度 | 預設複測 |
|---|---:|---:|---:|---:|---:|---:|
| Mobile | 135.67 | 135.94 | 118.44 | 115.98 | 75.92 | 138.71 |
| GL | 83.80 | 84.12 | 73.84 | 65.46 | 60.64 | 85.27 |

兩種 renderer 以 50% 解析度時的耗時都低於兩次預設計時，關閉即時陰影次之。只隱藏烘焙光照的計時落在預設測量的波動範圍內，因此低畫質卸載 LightmapGI 的主要考量是節省記憶體。

[Compatibility 中畫質](evidence/v08/views/material-gl_compatibility.csv) · [Mobile 中畫質](evidence/v08/views/material-mobile.csv)

在已匯入的 0.8.0 原始專案重測。省略 `-- --materials` 會測三個低畫質鏡位。可將 `mobile` 改為 `gl_compatibility`。CSV 存於 `build/reports/`。

```sh
godot --path . --resolution 1280x720 --disable-vsync --audio-driver Dummy \
  --rendering-method mobile --script res://tools/profile_market.gd -- --materials
```

## 首頁和暫停時的 CPU 用量

用兩版未修改的 Windows x64 Release 另做靜止畫面檢查。使用各自的全新設定、1280 × 720 視窗、低畫質及一般遊戲的預設 VSync。先停在首頁，再進入 CT 對簡單對手的死鬥，按 Esc 暫停。測完按繼續並移動、發射、補充能量，再從暫停選單回到首頁。每種 renderer 在兩個版本各啟動兩次，第二組交換新舊順序。音訊使用 Dummy。

每次先等 2.25 秒，再靜置約 12 秒。讀取 Linux `/proc/<pid>/stat` 的程序使用者及系統 CPU 時間差，除以經過秒數。**1.000 代表占滿一個邏輯核心的時間**，包括同一遊戲程序中的 Wine 和軟體繪圖執行緒，未含其他程序。各欄保留兩次量測，最右欄比較各版兩次的平均值。這項診斷只代表這部虛擬機在特定畫面等待輸入時的消耗，無法推算耗電量、整機負載或遊戲 FPS。

| renderer | 畫面 | 0.7.1 等效核心數 | 0.8.0 等效核心數 | 平均變化 |
|---|---|---:|---:|---:|
| Mobile | 首頁 | 3.837、3.870 | 0.025、0.018 | -99.4% |
| Mobile | 對局暫停 | 3.705、3.675 | 0.019、0.028 | -99.4% |
| Mobile | 返回首頁 | 3.712、3.874 | 0.032、0.028 | -99.2% |
| GL | 首頁 | 3.929、3.951 | 0.026、0.032 | -99.3% |
| GL | 對局暫停 | 3.155、3.208 | 0.024、0.025 | -99.2% |
| GL | 返回首頁 | 3.930、3.937 | 0.117、0.021 | -98.2% |

24 次取樣的首尾截圖逐像素相同。0.8.0 在顯示選單、暫停和結算時，允許 Godot 略過沒有變化的畫面。繼續遊戲和啟動正式測試時恢復完整更新。[各次 CPU 時間、影像及 RSS 檢查](evidence/v08/views/idle.csv) · [程序排程](evidence/v08/views/idle-scheduler.csv)

## 測量方式

### 實際玩家包

- 取兩版公開 ZIP 對應的 Windows x64 Release 檔案。啟動前核對 [0.7.1](evidence/v08/baseline/build.sha256) 和 [0.8.0](evidence/v08/frames/build.sha256) 的執行檔及 PCK。測試機為 Debian 13.7 x86_64、Intel Xeon Platinum 8573C、4 vCPU 配額、16 GiB RAM。使用 Xvfb、Wine 10、Mesa 25.0.7、LLVM 19.1.7 及 Dummy 音訊。Compatibility（表中簡稱 GL）用 OpenGL 4.5 llvmpipe，Mobile 用 Vulkan 1.4.305 lavapipe。兩者都由 CPU 執行繪圖。
- Wine 回報的 Windows 版本與記憶體容量記在各輪 JSON。此環境無法得知主機實際電源狀態、硬體 GPU 執行時間、實體螢幕更新與輸入延遲。此次各輪都看到 Wine 的 WinRT 佇列建立失敗、SDR 白階查詢及 `SetThreadIdealProcessorEx` 診斷。這些警告代表本環境無法完整重現 Windows 的顯示和執行緒排程。沒有以 `--headless`、`--fixed-fps` 或 `--quick` 產生幀率數據。未與其他遊戲或模擬程序並行。每輪新開一個程序，快取可能沿用。
- 固定 1280 × 720 視窗，關閉 VSync 及 FPS 上限。遊戲在一般對局中依視窗面積調整 3D 比例，benchmark 一律指定固定值。低畫質 100% 先執行兩個模式 × 兩種 renderer × 三次，每組交錯執行 0.7.1 和 0.8.0，輪替誰先執行。另測新版中畫質 100%，最後分別以低畫質 50% 作解析度對照。50% 指長寬各減半，內部 3D 像素數為四分之一。HUD 維持完整尺寸。
- [測試路線](../game/benchmark.gd)使用 seed 42001，經西廊 W、白井中庭 M、藍釉水塔 A、陶窯廣場 B 後返回。玩家欄位沿路移動、開鏡、發射和補充能量，保留 9 名 Bot、HUD、動畫、互動聲音和特效。死鬥不提前結算。[爆破量測規則](../game/match/benchmark_demolition.gd)在 14 秒仍無人啟動時協助進入目標階段，讓負載持續。兩種模式的一般對局都不會使用這些測量用設定。
- 開局倒數後暖機至少 30 秒，再取樣至少 120 秒。以 `RenderingServer.frame_post_draw` 配合 `Time.get_ticks_usec()` 在記憶體記錄相鄰幀間隔，最後輸出。平均 FPS 為間隔數除以實際秒數。百分位數由短到長排序後取 `ceil(間隔數 × 百分比)` 的位置，由 1 開始。長幀判準為嚴格超過 50 ms。比較表的中位數先分別計算每輪數據，再取各輪中位數。
- 低幀率時，Godot 單幀能補算的物理步有限，遊戲時鐘可能慢於實際經過的時間。除時間外，逐一檢查 `visited`、`visits_before_sample`、遊戲 tick、玩家發射、Bot 數及爆破目標。採樣期必須依序經過至少四個節點。初次選單、進場和暖機延遲分開報告。
- 另記錄 [0.7.1](evidence/v08/baseline/schedule.csv) 與 [0.8.0](evidence/v08/frames/schedule.csv) 的 CPU 排程。每一輪前後讀取 `/proc/stat` 前八項非重複計數和 cgroup 的 `cpu.stat`。steal 為該期間虛擬機等待主機讓出 CPU 的 tick 比例，涵蓋啟動及結束。保留所有讀值，FPS 均為實測值。

### 固定鏡位

用 Godot 4.8 Standard Linux 和同一份 [compare_views.gd](../tools/compare_views.gd) 載入各版 Windows ZIP 的 PCK。真實開局後凍結物理，保留 10 名角色、裝備和 HUD。西廊與開鏡的座標相同，視角分別為 75°、48°。每次換點都等待兩個物理步並核對相機座標。每個鏡位等待 6 幀後截圖，再等待 6 幀，取接續的 60 個間隔。截圖時間不計入。此處用引擎監測值比較畫面內容和繪製成本，沒有持續 AI 對戰負載。

在原始專案根目錄，把 `PACK` 設為要檢查的 `Saltwind.pck` 完整路徑，再執行下列範例。0.7.1 的 PCK 也使用 0.8.0 的外部腳本，以免兩版的測量工具不同。

```sh
mkdir -p build/reports
godot --main-pack "$PACK" --resolution 1280x720 --disable-vsync --audio-driver Dummy \
  --rendering-method gl_compatibility --script "$PWD/tools/compare_views.gd" \
  -- "$PWD/build/reports/compare" 60
```

切換成 `mobile` 可重測另一組。關閉 VSync 的請求在這個環境的 Linux OpenGL 驅動會收到不支援切換的警告。正式的 Windows Release 路線另以 JSON 核對 `vsync_mode` 和 `fps_limit` 均為 0。

## 0.8.0 逐輪結果

共 28 輪，採樣 3,361.10 秒，記錄 47,701 個相鄰幀間隔。其中 31,996 個超過 50 ms。每輪在採樣期間依序經過至少 15 個路線節點。每次結束後都核對原有玩家設定檔的雜湊值。原始 CSV 全部經[獨立重算](evidence/v08/frames/check.txt)。以軟體繪圖數據嘗試核對 Iris Xe 門檻時，檢查工具如預期[拒絕認證](evidence/v08/renderer-check.txt)，退出碼為 1。

| 報表 | 渲染和模式 | 畫質 | 3D 尺寸 | 間隔數 | 平均 FPS | p95 ms | p99 ms | 最長 ms | > 50 ms |
|---|---|---|---|---:|---:|---:|---:|---:|---:|
| [01 JSON](evidence/v08/frames/tdm-mobile-1.json) · [CSV](evidence/v08/frames/tdm-mobile-1.csv) | Mobile / 死鬥 | 低 | 1280 × 720 | 1,594 | 13.279 | 90.929 | 111.160 | 144.911 | 1,594 |
| [02 JSON](evidence/v08/frames/tdm-mobile-2.json) · [CSV](evidence/v08/frames/tdm-mobile-2.csv) | Mobile / 死鬥 | 低 | 1280 × 720 | 1,544 | 12.863 | 102.692 | 155.713 | 223.511 | 1,544 |
| [03 JSON](evidence/v08/frames/tdm-mobile-3.json) · [CSV](evidence/v08/frames/tdm-mobile-3.csv) | Mobile / 死鬥 | 低 | 1280 × 720 | 1,563 | 13.020 | 92.663 | 119.254 | 237.741 | 1,563 |
| [04 JSON](evidence/v08/frames/demolition-mobile-1.json) · [CSV](evidence/v08/frames/demolition-mobile-1.csv) | Mobile / 爆破 | 低 | 1280 × 720 | 1,515 | 12.619 | 95.234 | 119.250 | 194.561 | 1,515 |
| [05 JSON](evidence/v08/frames/demolition-mobile-2.json) · [CSV](evidence/v08/frames/demolition-mobile-2.csv) | Mobile / 爆破 | 低 | 1280 × 720 | 1,458 | 12.147 | 103.841 | 126.788 | 250.420 | 1,458 |
| [06 JSON](evidence/v08/frames/demolition-mobile-3.json) · [CSV](evidence/v08/frames/demolition-mobile-3.csv) | Mobile / 爆破 | 低 | 1280 × 720 | 1,526 | 12.709 | 94.685 | 121.045 | 231.763 | 1,526 |
| [07 JSON](evidence/v08/frames/tdm-gl-1.json) · [CSV](evidence/v08/frames/tdm-gl-1.csv) | GL / 死鬥 | 低 | 1280 × 720 | 2,110 | 17.582 | 94.131 | 106.203 | 166.748 | 1,332 |
| [08 JSON](evidence/v08/frames/tdm-gl-2.json) · [CSV](evidence/v08/frames/tdm-gl-2.csv) | GL / 死鬥 | 低 | 1280 × 720 | 2,241 | 18.672 | 64.259 | 76.094 | 151.963 | 1,530 |
| [09 JSON](evidence/v08/frames/tdm-gl-3.json) · [CSV](evidence/v08/frames/tdm-gl-3.csv) | GL / 死鬥 | 低 | 1280 × 720 | 2,269 | 18.904 | 63.484 | 76.692 | 157.652 | 1,457 |
| [10 JSON](evidence/v08/frames/demolition-gl-1.json) · [CSV](evidence/v08/frames/demolition-gl-1.csv) | GL / 爆破 | 低 | 1280 × 720 | 1,901 | 15.839 | 102.138 | 124.842 | 206.320 | 1,712 |
| [11 JSON](evidence/v08/frames/demolition-gl-2.json) · [CSV](evidence/v08/frames/demolition-gl-2.csv) | GL / 爆破 | 低 | 1280 × 720 | 2,215 | 18.451 | 69.053 | 95.672 | 168.511 | 1,439 |
| [12 JSON](evidence/v08/frames/demolition-gl-3.json) · [CSV](evidence/v08/frames/demolition-gl-3.csv) | GL / 爆破 | 低 | 1280 × 720 | 2,205 | 18.369 | 66.024 | 80.346 | 148.987 | 1,664 |
| [13 JSON](evidence/v08/frames/tdm-mobile-medium-1.json) · [CSV](evidence/v08/frames/tdm-mobile-medium-1.csv) | Mobile / 死鬥 | 中 | 1280 × 720 | 854 | 7.112 | 167.673 | 224.495 | 278.632 | 854 |
| [14 JSON](evidence/v08/frames/tdm-mobile-medium-2.json) · [CSV](evidence/v08/frames/tdm-mobile-medium-2.csv) | Mobile / 死鬥 | 中 | 1280 × 720 | 795 | 6.620 | 219.663 | 302.458 | 367.704 | 795 |
| [15 JSON](evidence/v08/frames/tdm-mobile-medium-3.json) · [CSV](evidence/v08/frames/tdm-mobile-medium-3.csv) | Mobile / 死鬥 | 中 | 1280 × 720 | 783 | 6.519 | 244.737 | 277.018 | 298.054 | 783 |
| [16 JSON](evidence/v08/frames/demolition-mobile-medium-1.json) · [CSV](evidence/v08/frames/demolition-mobile-medium-1.csv) | Mobile / 爆破 | 中 | 1280 × 720 | 823 | 6.857 | 182.421 | 220.852 | 277.765 | 823 |
| [17 JSON](evidence/v08/frames/demolition-mobile-medium-2.json) · [CSV](evidence/v08/frames/demolition-mobile-medium-2.csv) | Mobile / 爆破 | 中 | 1280 × 720 | 827 | 6.887 | 169.458 | 193.726 | 274.586 | 827 |
| [18 JSON](evidence/v08/frames/demolition-mobile-medium-3.json) · [CSV](evidence/v08/frames/demolition-mobile-medium-3.csv) | Mobile / 爆破 | 中 | 1280 × 720 | 871 | 7.257 | 163.308 | 185.399 | 274.180 | 871 |
| [19 JSON](evidence/v08/frames/tdm-gl-medium-1.json) · [CSV](evidence/v08/frames/tdm-gl-medium-1.csv) | GL / 死鬥 | 中 | 1280 × 720 | 1,310 | 10.914 | 111.957 | 142.232 | 240.494 | 1,310 |
| [20 JSON](evidence/v08/frames/tdm-gl-medium-2.json) · [CSV](evidence/v08/frames/tdm-gl-medium-2.csv) | GL / 死鬥 | 中 | 1280 × 720 | 1,390 | 11.582 | 103.641 | 129.203 | 265.140 | 1,390 |
| [21 JSON](evidence/v08/frames/tdm-gl-medium-3.json) · [CSV](evidence/v08/frames/tdm-gl-medium-3.csv) | GL / 死鬥 | 中 | 1280 × 720 | 1,374 | 11.450 | 107.698 | 130.676 | 223.146 | 1,374 |
| [22 JSON](evidence/v08/frames/demolition-gl-medium-1.json) · [CSV](evidence/v08/frames/demolition-gl-medium-1.csv) | GL / 爆破 | 中 | 1280 × 720 | 1,261 | 10.505 | 123.764 | 164.382 | 272.486 | 1,261 |
| [23 JSON](evidence/v08/frames/demolition-gl-medium-2.json) · [CSV](evidence/v08/frames/demolition-gl-medium-2.csv) | GL / 爆破 | 中 | 1280 × 720 | 1,359 | 11.318 | 105.774 | 126.856 | 159.841 | 1,359 |
| [24 JSON](evidence/v08/frames/demolition-gl-medium-3.json) · [CSV](evidence/v08/frames/demolition-gl-medium-3.csv) | GL / 爆破 | 中 | 1280 × 720 | 1,350 | 11.246 | 109.353 | 146.219 | 292.976 | 1,350 |
| [25 JSON](evidence/v08/frames/tdm-mobile-half.json) · [CSV](evidence/v08/frames/tdm-mobile-half.csv) | Mobile / 死鬥 | 低 | 640 × 360 | 3,008 | 25.066 | 52.136 | 76.853 | 145.974 | 170 |
| [26 JSON](evidence/v08/frames/demolition-mobile-half.json) · [CSV](evidence/v08/frames/demolition-mobile-half.csv) | Mobile / 爆破 | 低 | 640 × 360 | 2,801 | 23.336 | 54.920 | 75.130 | 165.167 | 254 |
| [27 JSON](evidence/v08/frames/tdm-gl-half.json) · [CSV](evidence/v08/frames/tdm-gl-half.csv) | GL / 死鬥 | 低 | 640 × 360 | 3,545 | 29.541 | 42.860 | 50.530 | 89.036 | 40 |
| [28 JSON](evidence/v08/frames/demolition-gl-half.json) · [CSV](evidence/v08/frames/demolition-gl-half.csv) | GL / 爆破 | 低 | 640 × 360 | 3,209 | 26.740 | 53.387 | 83.798 | 161.317 | 201 |

## 0.7.1 本次重測

共 12 輪，採樣 1,440.87 秒，記錄 12,685 個相鄰幀間隔。其中 12,685 個超過 50 ms。每輪在採樣期間依序經過至少 14 個路線節點。[獨立重算](evidence/v08/baseline/check.txt)已通過。這批 0.7.1 只用於本次配對，保留[上一版當時的獨立報告](M71-PERFORMANCE.md)。

| 報表 | 渲染和模式 | 畫質 | 3D 尺寸 | 間隔數 | 平均 FPS | p95 ms | p99 ms | 最長 ms | > 50 ms |
|---|---|---|---|---:|---:|---:|---:|---:|---:|
| [29 JSON](evidence/v08/baseline/tdm-mobile-1.json) · [CSV](evidence/v08/baseline/tdm-mobile-1.csv) | Mobile / 死鬥 | 低 | 1280 × 720 | 888 | 7.399 | 167.772 | 187.381 | 219.787 | 888 |
| [30 JSON](evidence/v08/baseline/tdm-mobile-2.json) · [CSV](evidence/v08/baseline/tdm-mobile-2.csv) | Mobile / 死鬥 | 低 | 1280 × 720 | 888 | 7.395 | 173.537 | 193.969 | 282.360 | 888 |
| [31 JSON](evidence/v08/baseline/tdm-mobile-3.json) · [CSV](evidence/v08/baseline/tdm-mobile-3.csv) | Mobile / 死鬥 | 低 | 1280 × 720 | 853 | 7.108 | 191.676 | 285.041 | 333.491 | 853 |
| [32 JSON](evidence/v08/baseline/demolition-mobile-1.json) · [CSV](evidence/v08/baseline/demolition-mobile-1.csv) | Mobile / 爆破 | 低 | 1280 × 720 | 835 | 6.955 | 182.199 | 217.191 | 237.206 | 835 |
| [33 JSON](evidence/v08/baseline/demolition-mobile-2.json) · [CSV](evidence/v08/baseline/demolition-mobile-2.csv) | Mobile / 爆破 | 低 | 1280 × 720 | 820 | 6.829 | 181.382 | 205.574 | 301.363 | 820 |
| [34 JSON](evidence/v08/baseline/demolition-mobile-3.json) · [CSV](evidence/v08/baseline/demolition-mobile-3.csv) | Mobile / 爆破 | 低 | 1280 × 720 | 816 | 6.793 | 187.366 | 228.056 | 300.418 | 816 |
| [35 JSON](evidence/v08/baseline/tdm-gl-1.json) · [CSV](evidence/v08/baseline/tdm-gl-1.csv) | GL / 死鬥 | 低 | 1280 × 720 | 1,322 | 11.010 | 116.035 | 148.482 | 250.479 | 1,322 |
| [36 JSON](evidence/v08/baseline/tdm-gl-2.json) · [CSV](evidence/v08/baseline/tdm-gl-2.csv) | GL / 死鬥 | 低 | 1280 × 720 | 1,296 | 10.796 | 114.700 | 143.361 | 199.700 | 1,296 |
| [37 JSON](evidence/v08/baseline/tdm-gl-3.json) · [CSV](evidence/v08/baseline/tdm-gl-3.csv) | GL / 死鬥 | 低 | 1280 × 720 | 1,220 | 10.165 | 129.485 | 166.312 | 244.747 | 1,220 |
| [38 JSON](evidence/v08/baseline/demolition-gl-1.json) · [CSV](evidence/v08/baseline/demolition-gl-1.csv) | GL / 爆破 | 低 | 1280 × 720 | 1,171 | 9.744 | 135.240 | 163.637 | 428.850 | 1,171 |
| [39 JSON](evidence/v08/baseline/demolition-gl-2.json) · [CSV](evidence/v08/baseline/demolition-gl-2.csv) | GL / 爆破 | 低 | 1280 × 720 | 1,290 | 10.741 | 114.108 | 135.084 | 184.766 | 1,290 |
| [40 JSON](evidence/v08/baseline/demolition-gl-3.json) · [CSV](evidence/v08/baseline/demolition-gl-3.csv) | GL / 爆破 | 低 | 1280 × 720 | 1,286 | 10.710 | 116.939 | 145.450 | 197.024 | 1,286 |

## 第一次顯示選單與進場

選單取自引擎啟動後完成第一個首頁畫面的時間，不含啟動 Wine 的時間。進場從呼叫 `start_match` 到場景離開載入狀態為止。進場最長幀從開始載入計到正式進入對局，包含準備倒數。暖機最長幀從倒數結束計到開始採樣。四欄都以毫秒表示。編號與上方兩表對應，實際順序已按 JSON 內的 UTC 時刻記錄。

| 編號 | 版本 | 渲染和模式 | 選單 ms | 進場 ms | 進場最長幀 ms | 暖機最長幀 ms | 取樣節點 | CPU steal |
|---|---|---|---:|---:|---:|---:|---:|---:|
| 01 | 0.8.0 | Mobile / 死鬥 | 2,873.98 | 1,181.03 | 1,143.23 | 172.93 | 16 | 6.19% |
| 02 | 0.8.0 | Mobile / 死鬥 | 1,801.41 | 800.95 | 771.04 | 116.96 | 16 | 6.73% |
| 03 | 0.8.0 | Mobile / 死鬥 | 2,230.83 | 1,057.00 | 1,032.66 | 202.74 | 16 | 6.18% |
| 04 | 0.8.0 | Mobile / 爆破 | 2,419.86 | 1,742.87 | 1,709.80 | 188.96 | 15 | 6.41% |
| 05 | 0.8.0 | Mobile / 爆破 | 2,281.90 | 1,759.06 | 1,722.13 | 190.53 | 15 | 8.50% |
| 06 | 0.8.0 | Mobile / 爆破 | 2,101.09 | 1,370.67 | 1,340.01 | 315.40 | 16 | 6.81% |
| 07 | 0.8.0 | GL / 死鬥 | 2,223.95 | 565.64 | 286.63 | 275.26 | 16 | 8.45% |
| 08 | 0.8.0 | GL / 死鬥 | 1,596.44 | 314.95 | 293.68 | 225.31 | 16 | 6.25% |
| 09 | 0.8.0 | GL / 死鬥 | 1,703.32 | 414.80 | 210.20 | 252.82 | 16 | 6.38% |
| 10 | 0.8.0 | GL / 爆破 | 2,650.29 | 840.61 | 820.31 | 202.12 | 16 | 12.30% |
| 11 | 0.8.0 | GL / 爆破 | 1,708.55 | 392.65 | 207.01 | 177.40 | 15 | 5.68% |
| 12 | 0.8.0 | GL / 爆破 | 1,721.95 | 322.67 | 202.03 | 200.90 | 15 | 6.30% |
| 13 | 0.8.0 | Mobile / 死鬥 | 2,494.15 | 2,202.65 | 2,174.09 | 249.57 | 15 | 7.25% |
| 14 | 0.8.0 | Mobile / 死鬥 | 2,292.85 | 2,235.47 | 2,205.57 | 186.71 | 15 | 9.06% |
| 15 | 0.8.0 | Mobile / 死鬥 | 2,122.52 | 2,032.39 | 2,000.12 | 196.64 | 15 | 9.57% |
| 16 | 0.8.0 | Mobile / 爆破 | 2,227.64 | 3,476.18 | 3,356.12 | 263.34 | 15 | 7.54% |
| 17 | 0.8.0 | Mobile / 爆破 | 2,286.51 | 3,114.16 | 3,079.30 | 270.99 | 15 | 7.27% |
| 18 | 0.8.0 | Mobile / 爆破 | 2,158.46 | 2,942.01 | 2,903.59 | 197.83 | 15 | 4.73% |
| 19 | 0.8.0 | GL / 死鬥 | 1,894.65 | 897.15 | 852.79 | 313.07 | 16 | 8.63% |
| 20 | 0.8.0 | GL / 死鬥 | 1,712.09 | 610.32 | 388.23 | 278.74 | 16 | 5.48% |
| 21 | 0.8.0 | GL / 死鬥 | 1,606.42 | 668.97 | 367.91 | 244.52 | 16 | 5.46% |
| 22 | 0.8.0 | GL / 爆破 | 1,719.50 | 764.29 | 379.71 | 331.44 | 16 | 8.37% |
| 23 | 0.8.0 | GL / 爆破 | 1,887.18 | 905.06 | 873.08 | 146.58 | 15 | 5.92% |
| 24 | 0.8.0 | GL / 爆破 | 1,454.15 | 510.61 | 279.59 | 235.78 | 16 | 5.99% |
| 25 | 0.8.0 | Mobile / 死鬥 | 2,169.59 | 1,304.39 | 1,268.72 | 148.09 | 16 | 5.13% |
| 26 | 0.8.0 | Mobile / 爆破 | 2,158.34 | 1,816.41 | 1,787.29 | 176.10 | 15 | 6.69% |
| 27 | 0.8.0 | GL / 死鬥 | 1,439.57 | 440.08 | 217.73 | 248.81 | 16 | 4.14% |
| 28 | 0.8.0 | GL / 爆破 | 1,419.01 | 313.88 | 247.25 | 121.80 | 15 | 5.45% |
| 29 | 0.7.1 | Mobile / 死鬥 | 2,511.72 | 2,849.62 | 2,810.20 | 228.66 | 15 | 5.20% |
| 30 | 0.7.1 | Mobile / 死鬥 | 2,328.56 | 2,700.55 | 2,656.43 | 262.71 | 15 | 4.99% |
| 31 | 0.7.1 | Mobile / 死鬥 | 2,519.12 | 2,873.07 | 2,841.67 | 328.81 | 15 | 7.17% |
| 32 | 0.7.1 | Mobile / 爆破 | 2,398.39 | 2,175.68 | 2,154.19 | 278.78 | 15 | 6.49% |
| 33 | 0.7.1 | Mobile / 爆破 | 2,514.13 | 2,788.06 | 2,765.05 | 308.39 | 15 | 7.27% |
| 34 | 0.7.1 | Mobile / 爆破 | 2,545.14 | 2,692.05 | 2,670.36 | 394.41 | 14 | 9.09% |
| 35 | 0.7.1 | GL / 死鬥 | 1,279.17 | 848.43 | 826.60 | 223.76 | 16 | 5.63% |
| 36 | 0.7.1 | GL / 死鬥 | 1,652.42 | 1,155.45 | 1,130.62 | 185.28 | 16 | 5.55% |
| 37 | 0.7.1 | GL / 死鬥 | 2,138.51 | 824.67 | 800.23 | 336.72 | 16 | 7.32% |
| 38 | 0.7.1 | GL / 爆破 | 1,720.77 | 1,088.55 | 1,068.49 | 212.48 | 16 | 8.45% |
| 39 | 0.7.1 | GL / 爆破 | 1,807.38 | 925.78 | 544.49 | 187.84 | 15 | 4.71% |
| 40 | 0.7.1 | GL / 爆破 | 1,564.18 | 1,058.25 | 561.71 | 254.10 | 16 | 5.34% |

## 下載與記憶體的取捨

| 項目 | 0.7.1 | 0.8.0 | 變化 |
|---|---:|---:|---:|
| Windows ZIP | 62,744,886 bytes | 59,009,554 bytes | −5.95% |
| macOS ZIP | 84,007,977 bytes | 80,232,191 bytes | −4.49% |
| 兩包共用的遊戲 PCK | 33,621,152 bytes | 36,141,724 bytes | +7.50% |

本版把完整文件與測試證據放在原始專案，保留玩家需要的操作指南、截圖、啟動工具及授權檔。壓縮檔縮小，解壓後的遊戲資料則增加約 2.5 MB。實際載入的貼圖、圖形記憶體和程序的常駐記憶體互有包含，詳見[兩級畫質交替與再戰測試](QA.md#反覆切換畫質與資源)。

## 如何在參考機重測

請使用下載頁的 Release 包並先核對 SHA-256，接上電源，關閉其他高負載程式。兩模式全程保持視窗在前景，不移動或改變尺寸。先記錄首次執行及快取狀態，再跑其餘輪次。一次選一組，勿混合不同版本、機器或 renderer 的檔案。視窗大小以實際 JSON 的 `window_px`、`internal_px` 為準。無法取得完整型號、OS、驅動或電源資料時，請另補紀錄。

Windows 在玩家包內開啟 PowerShell。下例使用 GTX 1650，測 Iris Xe 則改為 `-Quality low -Resolution 1280x720`。

```powershell
foreach ($mode in 'tdm','demolition') {
    .\benchmark.ps1 -Mode $mode -Quality medium -Renderer mobile -Resolution 1920x1080 -Scale 1 -Runs 3
    if ($LASTEXITCODE -ne 0) { break }
}
```

macOS 在玩家包所在目錄開啟終端機。以下各選其一。

```sh
# M1
for mode in tdm demolition; do
  RENDERER=mobile RESOLUTION=1600x900 QUALITY=low SCALE=1 RUNS=3 ./Benchmark.command "$mode" || break
done
# Intel Mac
for mode in tdm demolition; do
  RENDERER=gl_compatibility RESOLUTION=1280x720 QUALITY=low SCALE=1 RUNS=3 ./Benchmark.command "$mode" || break
done
```

結果存於 [README 的 `user://` 目錄](../README.md) 下的 `reports/`。每輪有同名的 CSV 及 JSON，程式回傳 0 表示量測完成。視窗失焦或尺寸改變將中止，請重新跑該輪。若未通過至少四個節點或未進入目標階段，會保留報表並以 5 結束。請另存這類診斷紀錄。若要單獨比較解析度，可用 `-Scale 0.5` 或 `SCALE=0.5`，另外記錄，勿混入原生組別。

在原始碼根目錄，以 Python 3 重新計算每個 CSV。第三行使用參考機的六組或更多完整跑次，替換最後的資料夾路徑。`--target` 可選 `gtx-1650`、`iris-xe`、`m1` 或 `iris-plus`。自動檢查確認平台、畫質、解析度、組別條件、一致性和數字門檻。實際硬體型號、原生系統、電源、驅動版本與使用感受仍需人工核對。

```sh
python3 tools/check_frames.py docs/evidence/v08/frames
python3 tools/check_frames.py docs/evidence/v08/baseline
python3 tools/check_frames.py --target gtx-1650 path/to/one-machine
```

[驗收報告](QA.md) · [開發進度](PROGRESS.md) · [回到首頁](../README.md)
