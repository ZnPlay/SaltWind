# 白井市集　0.7.0 效能報告

**Godot 4.8.stable.official.6b1d9928d Standard　｜　Windows x64 Release　｜　whitewell_v1　｜　seed 42001**

正在重建並驗證兩平台交付包。M6 對照見下方。

## 原生參考機

計畫第 07 節要求兩個模式各至少三輪，每一輪均要同時達到平均 FPS 下限與 p95 幀時間上限。四組硬體都尚未取得。本頁列出可供重測的設定與交付候選版已量測的數據。

| 機型 | 優先 renderer | 畫質與內部 3D 像素 | 平均 FPS | p95 上限 | 狀態 |
|---|---|---|---:|---:|---|
| Windows 11，i5-9400、GTX 1650、16 GB | Mobile / Vulkan | 中，1920 × 1080 | 60 | 20 ms | 待驗 |
| Windows 11，i5-1135G7、Iris Xe、16 GB 雙通道 | Mobile / Vulkan | 低，1280 × 720 | 30 | 40 ms | 待驗 |
| macOS 13+，M1、8 GB | Mobile / Metal | 低，1600 × 900 | 60 | 20 ms | 待驗 |
| macOS 13+，Intel Mac、Iris Plus、16 GB | Compatibility / OpenGL | 低，1280 × 720 | 30 | 40 ms | 待驗 |

## 本次實測環境與方法

- Debian 13 x86_64，4 vCPU 配額、16 GiB RAM、Xvfb、Wine 10、Mesa 25.0.7、LLVM 19.1.7。Compatibility 使用 OpenGL 4.5 llvmpipe，Mobile 使用 Vulkan 1.4.305 lavapipe。兩者都由 CPU 軟體渲染。Windows 版報表的系統版本及 RAM 由 Wine 回報，不用於硬體認證。無法取得主機電源狀態。音效送到 Dummy 驅動。
- 從玩家 ZIP 解壓實際的 `Saltwind.exe` 和 `Saltwind.pck`，用有視窗的 Release 測試，遊戲專用效能模式在前景執行。不使用 `--fixed-fps`、`--headless` 或 `--quick`。進場完成、準備倒數結束後暖機 30 秒，採樣至少 120 秒。關閉 VSync 與 FPS 上限，固定縮放。頭兩段的最慢幀另列，與正式採樣分開。每輪另開程序，驅動快取可能沿用。
- [BenchmarkRun](../game/benchmark.gd) 以玩家欄位從西廊 W 出發，依序經中庭 M 的井座旁、A、B 再回到 W。保留 9 名 Bot、HUD、移動、開鏡、補充能量、特效及互動音效。控制器保護玩家鏡頭，死鬥不提前結算。爆破保持 9 名 Bot 在場，若 14 秒仍未啟動，由[量測專用規則](../game/match/benchmark_demolition.gd)啟動區域，重複進入目標階段。玩家一般對局與規則驗收不走此流程。
- 以 `RenderingServer.frame_post_draw` 回呼及 `Time.get_ticks_usec()` 取相鄰幀的實際時間差，以記憶體緩衝後一次寫出。平均 FPS = 間隔數 ÷ 總秒數。p95、p99 為排序後由第 1 個起算，取間隔數乘比例再無條件進位的位置。長幀只計嚴格大於 50 ms 的間隔。未取得獨立 GPU 時間或實體顯示延遲。
- 幀率過低時，Godot 單幀可補算的物理步有限，畫面時鐘有機會慢於真實時間。報表依真實時間採樣，記下 `tick`、`visited` 和 `visits_before_sample`，必須在採樣期間依序到過四個區域。數據檢查另核對 9 名 Bot、玩家事件、爆破啟動、相同視窗、幀間隔及統計量。全程比對玩家設定檔雜湊。

## Release 逐輪結果

正式測量待執行。

### 首次畫面與路徑

啟動欄為 Godot 計時起點至首次選單畫面。進場欄為收到開局要求至首次離開 Loading 的畫面，不含完整 3 秒準備。進場最慢幀則涵蓋 Loading 和 Ready。各欄單位為 ms，最右欄是正式採樣內通過的路線節點數。

待記錄。

### 判讀與後續調整

待重建結果。

## M6 對照與做出的選擇

- 保留 1K 材質及預先烘焙的 LightmapGI。西廊固定鏡位在同一個 OpenGL 軟體 renderer，以 1280 × 720、低畫質，等待 7 幀取 13 幀。[光照貼圖 BC6H](evidence/m6/lighting-bc6h.csv) 每幀平均 541.607 ms，關閉光照貼圖為 107.032 ms。只把光照貼圖改為 [RGBH](evidence/m6/lighting-rgbh.csv)，平均 106.618 ms。保留烘焙結果，接受 PCK 增加約 10 MiB。
- 0.6.0 Windows Release 同一死鬥路線，30 秒暖機、120 秒採樣，各 1 輪。[原設定](evidence/m6/frames/tdm-bc6h-full.json)平均 1.769 FPS、p95 758.289 ms。[50% 比例](evidence/m6/frames/tdm-bc6h-half.json)平均 5.172 FPS、p95 252.037 ms。採 [RGBH 全解析度](evidence/m6/frames/tdm-rgbh-full.json)後平均 8.300 FPS、p95 197.391 ms。這是軟體解碼的改善，硬體支援 BC6H 時的相對成本仍需實測。
- 另在 Linux Godot 4.8 檢查 20 m 分區合批、遮蔽剔除和投影，保留 [Compatibility](evidence/m6/scene-gl_compatibility.csv) 和 [Mobile](evidence/m6/scene-mobile.csv) 的靜態數據。分開或合併飾件時，三個視角逐一核對圖元總數。建築轉角的飾件合批令 draw call 從 82 降到 67，啟用遮蔽剔除則由 148 降到 67。短測在不同視角及 renderer 有時間波動。這些耗時只供定位，未用於參考機驗收。
- 低畫質使用接地陰影，保留人物、目標和碰撞。中畫質增加角色完整陰影、遠處的細節與 2× MSAA。調整這些項目後再產生上方 0.7.0 數據。先前資料見 [M3 效能報告](M3-PERFORMANCE.md)。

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
python3 tools/check_frames.py docs/evidence/m7/frames
python3 tools/check_frames.py --target gtx-1650 path/to/one-machine
```

[驗收報告](QA.md) · [開發進度](PROGRESS.md) · [回到首頁](../README.md)
