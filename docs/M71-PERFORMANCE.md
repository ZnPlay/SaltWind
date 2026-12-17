# 白井市集　0.7.1 效能報告

**Godot 4.8.stable.official.6b1d9928d Standard　｜　Windows x64 Release　｜　whitewell_v1　｜　seed 42001**

**在 Wine 10 搭配 CPU 軟體渲染下未達 30 FPS，原生 Windows 與 Mac 的結果待驗。** 1280 × 720、低畫質共 12 輪，平均幀率介於 3.95–9.88 FPS，p95 為 141.40–406.17 ms。若本機畫面不順，可先選低畫質、降低 3D 解析度，再比較預設與 Compatibility 模式。

## 原生參考機

計畫第 07 節要求兩個模式各至少三輪，每一輪均要同時達到平均 FPS 下限與 p95 幀時間上限。四組硬體都尚未取得。本頁列出可供重測的設定與交付候選版已量測的數據。

| 機型 | 優先 renderer | 畫質與內部 3D 像素 | 平均 FPS | p95 上限 | 狀態 |
|---|---|---|---:|---:|---|
| Windows 11，i5-9400、GTX 1650、16 GB | Mobile / Vulkan | 中，1920 × 1080 | 60 | 20 ms | 待驗 |
| Windows 11，i5-1135G7、Iris Xe、16 GB 雙通道 | Mobile / Vulkan | 低，1280 × 720 | 30 | 40 ms | 待驗 |
| macOS 13+，M1、8 GB | Mobile / Metal | 低，1600 × 900 | 60 | 20 ms | 待驗 |
| macOS 13+，Intel Mac、Iris Plus、16 GB | Compatibility / OpenGL | 低，1280 × 720 | 30 | 40 ms | 待驗 |

## 本次實測環境與方法

- Debian 13.7 x86_64，Intel Xeon Platinum 8573C，4 vCPU 配額、16 GiB RAM、Xvfb、Wine 10、Mesa 25.0.7、LLVM 19.1.7。Compatibility 使用 OpenGL 4.5 llvmpipe，Mobile 使用 Vulkan 1.4.305 lavapipe。兩者都由 CPU 軟體渲染。Windows 版報表的系統版本及 RAM 由 Wine 回報，不用於硬體認證。無法取得主機電源狀態。音效送到 Dummy 驅動。
- 從玩家 ZIP 解壓實際的 `Saltwind.exe` 和 `Saltwind.pck`，用有視窗的 Release 測試，遊戲專用效能模式在前景執行。不使用 `--fixed-fps`、`--headless` 或 `--quick`。進場完成、準備倒數結束後暖機 30 秒，採樣至少 120 秒。關閉 VSync 與 FPS 上限，固定縮放。進場與暖機的最慢幀另列，與正式採樣分開。每輪另開程序，驅動快取可能沿用。
- [BenchmarkRun](../game/benchmark.gd) 以玩家欄位從西廊 W 出發，依序經中庭 M 的井座旁、A、B 再回到 W。保留 9 名 Bot、HUD、移動、開鏡、補充能量、特效及互動音效。控制器保護玩家鏡頭，死鬥不提前結算。爆破保持 9 名 Bot 在場，若 14 秒仍未啟動，由[量測專用規則](../game/match/benchmark_demolition.gd)啟動區域，重複進入目標階段。玩家一般對局與規則驗收不走此流程。
- 以 `RenderingServer.frame_post_draw` 回呼及 `Time.get_ticks_usec()` 取相鄰幀的實際時間差，以記憶體緩衝後一次寫出。平均 FPS = 間隔數 ÷ 總秒數。p95、p99 為排序後由第 1 個起算，取間隔數乘比例再無條件進位的位置。長幀只計嚴格大於 50 ms 的間隔。未取得獨立 GPU 時間或實體顯示延遲。
- 幀率過低時，Godot 單幀可補算的物理步有限，畫面時鐘有機會慢於真實時間。報表依真實時間採樣，記下 `tick`、`visited` 和 `visits_before_sample`，必須在採樣期間依序到過四個區域。數據檢查另核對 9 名 Bot、玩家事件、爆破啟動、相同視窗、幀間隔及統計量。全程比對玩家設定檔雜湊。

## Release 逐輪結果

原訂 28 輪全數完成。前 24 輪使用 100% 的 3D 解析度，最後 4 輪作為降低解析度的對照。GL 代表 Compatibility。每輪均在固定視窗中通過至少 5 個路線節點。合計採樣 3,363.54 秒，記錄 22,097 個幀間隔，超過 50 ms 的有 21,928 個。每次執行前後均核對設定檔未被修改。

[逐幀重算結果](evidence/m71/frame-check.txt)與遊戲輸出的統計量相符。另以 6 輪 Compatibility、低畫質、1280 × 720 的資料測試 Iris Xe 判斷邏輯，檢查程式[正確拒絕軟體渲染](evidence/m71/renderer-check.txt)並回傳 1。這些計算可驗證報表的完整性，不能替代硬體認證。

| 記錄 | renderer | 畫質 | 3D | 模式 | 間隔數 | 平均 FPS | p95 ms | p99 ms | 最長 ms | > 50 ms |
|---|---|---|---|---|---:|---:|---:|---:|---:|---:|
| [01 JSON](evidence/m71/frames/tdm-mobile-1.json) · [CSV](evidence/m71/frames/tdm-mobile-1.csv) | Mobile | 低 | 1280 × 720 | 死鬥 | 535 | 4.453 | 345.625 | 420.510 | 831.693 | 535 |
| [02 JSON](evidence/m71/frames/tdm-mobile-2.json) · [CSV](evidence/m71/frames/tdm-mobile-2.csv) | Mobile | 低 | 1280 × 720 | 死鬥 | 616 | 5.129 | 319.806 | 371.958 | 536.399 | 616 |
| [03 JSON](evidence/m71/frames/tdm-mobile-3.json) · [CSV](evidence/m71/frames/tdm-mobile-3.csv) | Mobile | 低 | 1280 × 720 | 死鬥 | 546 | 4.542 | 341.343 | 411.597 | 555.010 | 546 |
| [04 JSON](evidence/m71/frames/demolition-mobile-1.json) · [CSV](evidence/m71/frames/demolition-mobile-1.csv) | Mobile | 低 | 1280 × 720 | 爆破 | 732 | 6.098 | 269.885 | 330.015 | 446.215 | 732 |
| [05 JSON](evidence/m71/frames/demolition-mobile-2.json) · [CSV](evidence/m71/frames/demolition-mobile-2.csv) | Mobile | 低 | 1280 × 720 | 爆破 | 610 | 5.077 | 333.703 | 411.313 | 491.085 | 610 |
| [06 JSON](evidence/m71/frames/demolition-mobile-3.json) · [CSV](evidence/m71/frames/demolition-mobile-3.csv) | Mobile | 低 | 1280 × 720 | 爆破 | 474 | 3.948 | 406.165 | 623.157 | 845.365 | 474 |
| [07 JSON](evidence/m71/frames/tdm-gl-1.json) · [CSV](evidence/m71/frames/tdm-gl-1.csv) | GL | 低 | 1280 × 720 | 死鬥 | 903 | 7.523 | 239.347 | 310.090 | 376.312 | 903 |
| [08 JSON](evidence/m71/frames/tdm-gl-2.json) · [CSV](evidence/m71/frames/tdm-gl-2.csv) | GL | 低 | 1280 × 720 | 死鬥 | 739 | 6.157 | 269.848 | 360.508 | 664.839 | 739 |
| [09 JSON](evidence/m71/frames/tdm-gl-3.json) · [CSV](evidence/m71/frames/tdm-gl-3.csv) | GL | 低 | 1280 × 720 | 死鬥 | 1,186 | 9.879 | 141.395 | 184.147 | 257.200 | 1,186 |
| [10 JSON](evidence/m71/frames/demolition-gl-1.json) · [CSV](evidence/m71/frames/demolition-gl-1.csv) | GL | 低 | 1280 × 720 | 爆破 | 908 | 7.565 | 229.772 | 329.113 | 545.321 | 908 |
| [11 JSON](evidence/m71/frames/demolition-gl-2.json) · [CSV](evidence/m71/frames/demolition-gl-2.csv) | GL | 低 | 1280 × 720 | 爆破 | 1,163 | 9.686 | 146.094 | 208.028 | 275.459 | 1,163 |
| [12 JSON](evidence/m71/frames/demolition-gl-3.json) · [CSV](evidence/m71/frames/demolition-gl-3.csv) | GL | 低 | 1280 × 720 | 爆破 | 1,109 | 9.236 | 168.477 | 279.522 | 371.546 | 1,109 |
| [13 JSON](evidence/m71/frames/tdm-mobile-medium-1.json) · [CSV](evidence/m71/frames/tdm-mobile-medium-1.csv) | Mobile | 中 | 1280 × 720 | 死鬥 | 690 | 5.747 | 226.919 | 292.861 | 380.663 | 690 |
| [14 JSON](evidence/m71/frames/tdm-mobile-medium-2.json) · [CSV](evidence/m71/frames/tdm-mobile-medium-2.csv) | Mobile | 中 | 1280 × 720 | 死鬥 | 661 | 5.503 | 261.928 | 340.377 | 434.565 | 661 |
| [15 JSON](evidence/m71/frames/tdm-mobile-medium-3.json) · [CSV](evidence/m71/frames/tdm-mobile-medium-3.csv) | Mobile | 中 | 1280 × 720 | 死鬥 | 724 | 6.027 | 212.182 | 257.820 | 356.430 | 724 |
| [16 JSON](evidence/m71/frames/demolition-mobile-medium-1.json) · [CSV](evidence/m71/frames/demolition-mobile-medium-1.csv) | Mobile | 中 | 1280 × 720 | 爆破 | 538 | 4.477 | 372.874 | 483.374 | 543.494 | 538 |
| [17 JSON](evidence/m71/frames/demolition-mobile-medium-2.json) · [CSV](evidence/m71/frames/demolition-mobile-medium-2.csv) | Mobile | 中 | 1280 × 720 | 爆破 | 715 | 5.955 | 208.581 | 262.868 | 331.623 | 715 |
| [18 JSON](evidence/m71/frames/demolition-mobile-medium-3.json) · [CSV](evidence/m71/frames/demolition-mobile-medium-3.csv) | Mobile | 中 | 1280 × 720 | 爆破 | 725 | 6.035 | 207.761 | 232.719 | 293.849 | 725 |
| [19 JSON](evidence/m71/frames/tdm-gl-medium-1.json) · [CSV](evidence/m71/frames/tdm-gl-medium-1.csv) | GL | 中 | 1280 × 720 | 死鬥 | 335 | 2.785 | 489.841 | 573.934 | 624.275 | 335 |
| [20 JSON](evidence/m71/frames/tdm-gl-medium-2.json) · [CSV](evidence/m71/frames/tdm-gl-medium-2.csv) | GL | 中 | 1280 × 720 | 死鬥 | 354 | 2.942 | 422.541 | 504.341 | 616.558 | 354 |
| [21 JSON](evidence/m71/frames/tdm-gl-medium-3.json) · [CSV](evidence/m71/frames/tdm-gl-medium-3.csv) | GL | 中 | 1280 × 720 | 死鬥 | 345 | 2.867 | 453.821 | 557.546 | 606.271 | 345 |
| [22 JSON](evidence/m71/frames/demolition-gl-medium-1.json) · [CSV](evidence/m71/frames/demolition-gl-medium-1.csv) | GL | 中 | 1280 × 720 | 爆破 | 321 | 2.668 | 574.417 | 697.888 | 816.510 | 321 |
| [23 JSON](evidence/m71/frames/demolition-gl-medium-2.json) · [CSV](evidence/m71/frames/demolition-gl-medium-2.csv) | GL | 中 | 1280 × 720 | 爆破 | 312 | 2.592 | 635.127 | 867.561 | 1003.012 | 312 |
| [24 JSON](evidence/m71/frames/demolition-gl-medium-3.json) · [CSV](evidence/m71/frames/demolition-gl-medium-3.csv) | GL | 中 | 1280 × 720 | 爆破 | 329 | 2.739 | 525.331 | 631.615 | 818.130 | 329 |
| [25 JSON](evidence/m71/frames/tdm-mobile-half.json) · [CSV](evidence/m71/frames/tdm-mobile-half.csv) | Mobile | 低 | 640 × 360 | 死鬥 | 1,474 | 12.279 | 138.426 | 166.972 | 274.034 | 1,474 |
| [26 JSON](evidence/m71/frames/demolition-mobile-half.json) · [CSV](evidence/m71/frames/demolition-mobile-half.csv) | Mobile | 低 | 640 × 360 | 爆破 | 1,551 | 12.919 | 118.426 | 185.168 | 352.317 | 1,551 |
| [27 JSON](evidence/m71/frames/tdm-gl-half.json) · [CSV](evidence/m71/frames/tdm-gl-half.csv) | GL | 低 | 640 × 360 | 死鬥 | 1,819 | 15.158 | 89.356 | 122.237 | 276.166 | 1,685 |
| [28 JSON](evidence/m71/frames/demolition-gl-half.json) · [CSV](evidence/m71/frames/demolition-gl-half.csv) | GL | 低 | 640 × 360 | 爆破 | 1,683 | 14.024 | 108.590 | 153.867 | 217.865 | 1,648 |

### 首次畫面與路徑

啟動欄為 Godot 計時起點至首次選單畫面。進場欄為收到開局要求至首次離開 Loading 的畫面，不含完整 3 秒準備。進場最慢幀則涵蓋 Loading 和 Ready。各欄單位為 ms，最右欄是正式採樣內通過的路線節點數。

| 同一輪次 | 啟動 | 進場 | 進場最慢幀 | 暖機最慢幀 | 採樣秒數 | 路線節點 |
|---|---:|---:|---:|---:|---:|---:|
| 01 Mobile 低 100% 死鬥 | 2,780.22 | 3,399.61 | 3,358.57 | 418.80 | 120.13 | 9 |
| 02 Mobile 低 100% 死鬥 | 2,969.64 | 3,017.06 | 2,850.93 | 297.64 | 120.11 | 11 |
| 03 Mobile 低 100% 死鬥 | 2,744.66 | 3,711.86 | 3,683.11 | 469.92 | 120.21 | 10 |
| 04 Mobile 低 100% 爆破 | 4,183.69 | 4,686.09 | 4,643.59 | 304.98 | 120.04 | 12 |
| 05 Mobile 低 100% 爆破 | 2,587.70 | 3,110.54 | 3,069.51 | 390.33 | 120.14 | 11 |
| 06 Mobile 低 100% 爆破 | 4,236.96 | 3,279.17 | 3,212.47 | 448.65 | 120.06 | 8 |
| 07 GL 低 100% 死鬥 | 2,226.48 | 1,132.84 | 1,089.97 | 750.12 | 120.03 | 14 |
| 08 GL 低 100% 死鬥 | 2,717.52 | 1,408.93 | 803.95 | 422.65 | 120.03 | 12 |
| 09 GL 低 100% 死鬥 | 2,006.94 | 991.60 | 654.25 | 201.28 | 120.05 | 16 |
| 10 GL 低 100% 爆破 | 1,869.83 | 1,357.84 | 913.71 | 398.12 | 120.02 | 14 |
| 11 GL 低 100% 爆破 | 2,271.64 | 1,207.48 | 1,168.91 | 400.84 | 120.07 | 15 |
| 12 GL 低 100% 爆破 | 1,665.70 | 1,115.12 | 625.24 | 301.01 | 120.08 | 15 |
| 13 Mobile 中 100% 死鬥 | 2,631.78 | 3,179.31 | 3,157.01 | 279.36 | 120.06 | 12 |
| 14 Mobile 中 100% 死鬥 | 3,277.97 | 3,171.00 | 3,135.28 | 350.55 | 120.12 | 12 |
| 15 Mobile 中 100% 死鬥 | 2,397.70 | 2,912.35 | 1,536.37 | 232.87 | 120.12 | 13 |
| 16 Mobile 中 100% 爆破 | 2,490.63 | 3,290.31 | 1,830.10 | 825.31 | 120.16 | 9 |
| 17 Mobile 中 100% 爆破 | 2,684.69 | 2,925.72 | 2,899.25 | 318.79 | 120.07 | 12 |
| 18 Mobile 中 100% 爆破 | 2,848.95 | 2,888.77 | 2,858.06 | 423.57 | 120.14 | 13 |
| 19 GL 中 100% 死鬥 | 3,803.60 | 2,226.78 | 2,184.76 | 633.22 | 120.30 | 5 |
| 20 GL 中 100% 死鬥 | 2,968.15 | 2,404.21 | 2,343.39 | 1,138.08 | 120.31 | 5 |
| 21 GL 中 100% 死鬥 | 1,966.31 | 1,428.70 | 805.02 | 706.14 | 120.35 | 5 |
| 22 GL 中 100% 爆破 | 1,967.79 | 1,434.27 | 1,408.19 | 548.78 | 120.33 | 5 |
| 23 GL 中 100% 爆破 | 1,655.21 | 1,382.64 | 771.96 | 553.15 | 120.38 | 5 |
| 24 GL 中 100% 爆破 | 1,985.47 | 1,412.43 | 1,392.68 | 1,081.88 | 120.13 | 6 |
| 25 Mobile 低 50% 死鬥 | 2,799.48 | 3,938.63 | 3,910.71 | 142.74 | 120.04 | 16 |
| 26 Mobile 低 50% 爆破 | 2,848.56 | 3,531.84 | 3,487.59 | 158.15 | 120.05 | 15 |
| 27 GL 低 50% 死鬥 | 1,691.06 | 858.90 | 831.02 | 223.86 | 120.00 | 16 |
| 28 GL 低 50% 爆破 | 1,490.63 | 1,101.59 | 647.01 | 125.08 | 120.00 | 15 |

### 判讀與後續調整

下表以每種模式與 renderer 的 3 輪成績分別取平均 FPS 的中位數和 p95 的中位數。50% 對照採相同的低畫質、視窗和介面，內部 3D 改為 640 × 360，各測 1 輪。最右欄比較 50% 的平均 FPS 和低畫質 100% 的中位數。單輪數據見上表，判斷參考機能否通過時需要每一輪的原始結果。

| Renderer | 模式 | 低畫質 FPS / p95 ms | 中畫質 FPS / p95 ms | 低畫質 50% FPS / p95 ms | 降低 3D 解析度後的 FPS 倍數 |
|---|---|---:|---:|---:|---:|
| Mobile | 死鬥 | 4.54 / 341.34 | 5.75 / 226.92 | 12.28 / 138.43 | 2.70× |
| Mobile | 爆破 | 5.08 / 333.70 | 5.95 / 208.58 | 12.92 / 118.43 | 2.54× |
| Compatibility | 死鬥 | 7.52 / 239.35 | 2.87 / 453.82 | 15.16 / 89.36 | 2.01× |
| Compatibility | 爆破 | 9.24 / 168.48 | 2.67 / 574.42 | 14.02 / 108.59 | 1.52× |

- 低畫質降低 3D 解析度時，4 組的幀率都提升。最好的對照為 15.16 FPS、p95 89.36 ms，仍低於參考機最低要求。這說明軟體渲染的像素處理有相當成本。無法從這台機器推算真實 GPU 的幀率。
- Compatibility 在中畫質下變慢。Mobile 的中畫質反而比低畫質快，但兩批的[虛擬機 CPU 排程](evidence/m71/scheduler.csv)有明顯差別。Mobile 的 6 輪低畫質在遊戲程序執行期間，Linux `/proc/stat` 記錄的 CPU steal time 比例中位數為 21.72%，6 輪中畫質為 9.58%。這是虛擬機等待主機提供 CPU 的時間比例，涵蓋遊戲啟動和關閉，屬於整個環境。各組的差異可能同時受渲染設定及排程波動影響。
- 進場最慢的一幀為 4,643.59 ms。正式採樣最慢的一幀為 1,003.01 ms。進場的重點是素材上傳與 shader 準備。原生驗收時應分開記錄冷啟動和已有快取兩種情況。若硬體上同樣出現長幀，可依序檢查陰影、透明材質疊畫、抗鋸齒與可見距離，保留角色及目標的辨識度。若降解析度無效，再用 CPU profiler 檢查尋路、感知和逐幀配置。每次單獨修改並重測。

## 追加檢查

### 改變測試順序

原本 28 輪先跑低畫質，再跑中畫質。為了釐清 Vulkan 的結果，使用相同的 Windows Release 和測試參數，在 1280 × 720 的 Mobile 上另做 4 對比較。每個模式有一對先低後中、另一對先中後低。每次都重新啟動，暖機至少 30 秒，再採樣 120 秒。這 8 輪有[獨立的逐幀檢查](evidence/m71/quality/paired.txt)和[排程資訊](evidence/m71/quality/scheduling.csv)，與前面 28 輪分開。

| 順序 | 模式 | 畫質 | 平均 FPS | p95 ms | p99 ms | 最長 ms | > 50 ms | 節點 | CPU steal % |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| [1 JSON](evidence/m71/quality/paired/tdm-mobile-low-1.json) · [CSV](evidence/m71/quality/paired/tdm-mobile-low-1.csv) | 死鬥 | 低 | 7.347 | 179.092 | 218.985 | 272.639 | 882 | 15 | 6.37 |
| [2 JSON](evidence/m71/quality/paired/tdm-mobile-medium-1.json) · [CSV](evidence/m71/quality/paired/tdm-mobile-medium-1.csv) | 死鬥 | 中 | 6.408 | 195.452 | 228.928 | 358.952 | 770 | 14 | 5.57 |
| [3 JSON](evidence/m71/quality/paired/demolition-mobile-medium-1.json) · [CSV](evidence/m71/quality/paired/demolition-mobile-medium-1.csv) | 爆破 | 中 | 6.117 | 200.600 | 230.930 | 298.238 | 735 | 12 | 7.08 |
| [4 JSON](evidence/m71/quality/paired/demolition-mobile-low-1.json) · [CSV](evidence/m71/quality/paired/demolition-mobile-low-1.csv) | 爆破 | 低 | 6.710 | 203.112 | 274.013 | 454.949 | 806 | 14 | 8.56 |
| [5 JSON](evidence/m71/quality/paired/tdm-mobile-medium-2.json) · [CSV](evidence/m71/quality/paired/tdm-mobile-medium-2.csv) | 死鬥 | 中 | 5.900 | 225.256 | 282.222 | 365.860 | 708 | 12 | 9.39 |
| [6 JSON](evidence/m71/quality/paired/tdm-mobile-low-2.json) · [CSV](evidence/m71/quality/paired/tdm-mobile-low-2.csv) | 死鬥 | 低 | 6.742 | 191.626 | 229.480 | 292.513 | 810 | 15 | 9.75 |
| [7 JSON](evidence/m71/quality/paired/demolition-mobile-low-2.json) · [CSV](evidence/m71/quality/paired/demolition-mobile-low-2.csv) | 爆破 | 低 | 6.480 | 215.094 | 295.903 | 373.132 | 778 | 14 | 10.41 |
| [8 JSON](evidence/m71/quality/paired/demolition-mobile-medium-2.json) · [CSV](evidence/m71/quality/paired/demolition-mobile-medium-2.csv) | 爆破 | 中 | 6.173 | 200.337 | 259.628 | 362.271 | 741 | 12 | 6.89 |

8 輪共採樣 960.74 秒，6,230 個間隔。每對都是低畫質的平均 FPS 較高。這次低與中畫質各 4 輪的平均 FPS 中位數分別為 6.73 和 6.15。p95 在死鬥的兩對都是低畫質較短，在爆破的兩對則是中畫質較短。先前中畫質平均幀率較高的現象無法穩定重現。考慮到排程、不同路段的可見物件和每輪的幀數均有差異，保留預設的低畫質。

### 固定鏡位拆開比較

以 Godot 4.8 Linux 編輯器檢查一個畫面。凍結在東側 CT 起點，攝影機朝西，10 位角色留在原位。除了低畫質整組，其餘都從中畫質開始，每次只改一項。正序跑一次，再按相反順序跑一次。每次先等 7 幀，再取 36 幀。下表為兩次的平均幀時間，單位 ms，數值愈小愈好。這組資料只用來比較各設定的渲染成本，沒有正常移動與對戰負載。

| 單一變更 | Mobile 平均 ms | Compatibility 平均 ms |
|---|---:|---:|
| 低畫質整組 | 146.55 | 111.29 |
| 中畫質整組 | 175.42 | 425.92 |
| 中畫質第二次對照 | 169.84 | 407.80 |
| 中畫質關閉 2× MSAA | 169.07 | 140.47 |
| 中畫質陰影貼圖改為 1024 | 160.89 | 397.15 |
| 中畫質角色只留接地陰影 | 177.52 | 397.78 |
| 中畫質飾件距離從 46 改為 26 m | 172.63 | 398.67 |
| 中畫質關閉陰影分割混合 | 原已關閉 | 402.97 |

Compatibility 的差異集中在 2× MSAA。只關閉這個選項，正序及反序的每幀平均時間分別降到 142.63 與 138.30 ms。兩次的 draw call 及圖元數與中畫質相同。Mobile 關閉 MSAA 的差異小得多，單獨降低陰影貼圖尺寸帶來的改善較明顯。軟體渲染與真正的 GPU 對多重取樣的成本不同。Intel Mac 及 Windows 內顯若出現同樣的狀況，建議先切回低畫質，後續再用實機比較獨立控制抗鋸齒的效果。

[使用的 GDScript](evidence/m71/quality/compare.gd)沿用專案的 `tools/profile_market.gd` 及同一份場景。原始紀錄包含 [Mobile](evidence/m71/quality/quality-mobile.csv) 及 [Compatibility](evidence/m71/quality/quality-gl_compatibility.csv) 的 draw call、圖元、平均和 p95。匯入專案後，在原始碼根目錄執行下列命令即可重測。請維持 1280 × 720 的視窗。

```sh
godot --path . --disable-vsync --resolution 1280x720 --audio-driver Dummy --rendering-method mobile --script res://docs/evidence/m71/quality/compare.gd
godot --path . --disable-vsync --resolution 1280x720 --audio-driver Dummy --rendering-method gl_compatibility --script res://docs/evidence/m71/quality/compare.gd
```

## M6 對照與做出的選擇

- 保留 1K 材質及預先烘焙的 LightmapGI。西廊固定鏡位在同一個 OpenGL 軟體 renderer，以 1280 × 720、低畫質，等待 7 幀取 13 幀。[光照貼圖 BC6H](evidence/m6/lighting-bc6h.csv) 每幀平均 541.607 ms，關閉光照貼圖為 107.032 ms。只把光照貼圖改為 [RGBH](evidence/m6/lighting-rgbh.csv)，平均 106.618 ms。保留烘焙結果，接受 PCK 增加約 10 MiB。
- 0.6.0 Windows Release 同一死鬥路線，30 秒暖機、120 秒採樣，各 1 輪。[原設定](evidence/m6/frames/tdm-bc6h-full.json)平均 1.769 FPS、p95 758.289 ms。[50% 比例](evidence/m6/frames/tdm-bc6h-half.json)平均 5.172 FPS、p95 252.037 ms。採 [RGBH 全解析度](evidence/m6/frames/tdm-rgbh-full.json)後平均 8.300 FPS、p95 197.391 ms。這是軟體解碼的改善，硬體支援 BC6H 時的相對成本仍需實測。
- 另在 Linux Godot 4.8 檢查 20 m 分區合批、遮蔽剔除和投影，保留 [Compatibility](evidence/m6/scene-gl_compatibility.csv) 和 [Mobile](evidence/m6/scene-mobile.csv) 的靜態數據。分開或合併飾件時，三個視角逐一核對圖元總數。建築轉角的飾件合批令 draw call 從 82 降到 67，啟用遮蔽剔除則由 148 降到 67。短測在不同視角及 renderer 有時間波動。這些耗時只供定位，未用於參考機驗收。
- 低畫質使用接地陰影，保留人物、目標和碰撞。中畫質增加角色完整陰影、遠處的細節與 2× MSAA。調整這些項目後再產生上方 0.7.1 數據。先前資料見 [M3 效能報告](M3-PERFORMANCE.md)。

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

在原始碼根目錄，以 Python 3 重新計算每個 CSV。第二行使用參考機的六組或更多完整跑次，替換最後的資料夾路徑。`--target` 可選 `gtx-1650`、`iris-xe`、`m1` 或 `iris-plus`。自動檢查確認平台、畫質、解析度、組別條件、一致性和數字門檻。實際硬體型號、原生系統、電源、驅動版本與使用感受仍需人工核對。

```sh
python3 tools/check_frames.py docs/evidence/m71/frames
python3 tools/check_frames.py --target gtx-1650 path/to/one-machine
```

[驗收報告](M71-QA.md) · [開發進度](PROGRESS.md) · [回到首頁](../README.md)
