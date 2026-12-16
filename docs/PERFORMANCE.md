# 白井市集　0.7.0 效能報告

**Godot 4.8.stable.official.6b1d9928d Standard　｜　Windows x64 Release　｜　whitewell_v1　｜　seed 42001**

0.7.0 試玩包的長測發現轉角通行問題。先保留本次穩定性與記憶體資料，修正後重新量測完整逐幀資料。M6 對照見下方。

## 原生參考機

計畫第 07 節要求兩個模式各至少三輪，每一輪均要同時達到平均 FPS 下限與 p95 幀時間上限。四組硬體都尚未取得。本頁列出可供重測的設定與交付候選版已量測的數據。

| 機型 | 優先 renderer | 畫質與內部 3D 像素 | 平均 FPS | p95 上限 | 狀態 |
|---|---|---|---:|---:|---|
| Windows 11，i5-9400、GTX 1650、16 GB | Mobile / Vulkan | 中，1920 × 1080 | 60 | 20 ms | 待驗 |
| Windows 11，i5-1135G7、Iris Xe、16 GB 雙通道 | Mobile / Vulkan | 低，1280 × 720 | 30 | 40 ms | 待驗 |
| macOS 13+，M1、8 GB | Mobile / Metal | 低，1600 × 900 | 60 | 20 ms | 待驗 |
| macOS 13+，Intel Mac、Iris Plus、16 GB | Compatibility / OpenGL | 低，1280 × 720 | 30 | 40 ms | 待驗 |

## 試玩包持續執行

Windows x64 Release 經 Wine 10、Mesa 25.0.7 llvmpipe、Compatibility、低畫質 1280 × 720 連打 9 場團隊死鬥。[時間與程序記憶體讀數](evidence/m7/play/soak7-clocks.txt)來自每場結算，含 Wine 及軟體渲染。第一次 610.16 MiB，最後一次 588.70 MiB，範圍 588.70–611.46 MiB。實際在場約 32 分 02 秒，結算時間相加 27 分 50 秒。受每幀物理補算上限及慢速軟體渲染影響，兩個時鐘可能有落差。

同一個 Bot 在同一轉角連續 3 次重新選擇目的地。[QA](QA.md) 列出重現方法與對照。此版未進行完整逐幀量測，參考機表中數字僅為目標。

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
python3 tools/check_frames.py path/to/your/reports
python3 tools/check_frames.py --target gtx-1650 path/to/one-machine
```

[驗收報告](QA.md) · [開發進度](PROGRESS.md) · [回到首頁](../README.md)
