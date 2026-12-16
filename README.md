# 鹽風　Saltwind

**0.3.0　｜　M3 可玩測試版　｜　Godot 4.8 Standard**

在「白井市集」打一場離線 5 對 5 團隊死鬥。你可以選 CT 或 T，與 4 名中等 Bot 合作，對上另 5 名中等 Bot。這版提供完整單場、結算與再戰。爆破模式、其他難度與正式美術留在 M4–M6。

## 下載測試版

| 下載 ZIP | 適用系統 | 解壓後啟動 |
|---|---|---|
| [**Windows x64**　46.8 MB](https://raw.githubusercontent.com/ZnPlay/saltwind/4dc97b7ea4fe713cfacd2de0aed4460a0dd57757/Saltwind-Windows-x64.zip) | Windows 10 / 11 | `Saltwind.exe`，保留同一資料夾裡的 `Saltwind.pck` |
| [**macOS Universal 2**　68.1 MB](https://raw.githubusercontent.com/ZnPlay/saltwind/4dc97b7ea4fe713cfacd2de0aed4460a0dd57757/Saltwind-macOS-Universal.zip) | macOS 13 以上，Apple Silicon 與 Intel | `Saltwind.app` |
| [**完整原始碼與測試紀錄**　30.8 MB](https://raw.githubusercontent.com/ZnPlay/saltwind/4dc97b7ea4fe713cfacd2de0aed4460a0dd57757/Saltwind-Source.zip) | Godot 4.8 Standard | 匯入 `project.godot`，完成後按 F5 |

若個別檔案連結無法開啟，可用 [GitHub 整包下載（167.3 MB）](https://github.com/ZnPlay/saltwind/archive/refs/heads/downloads.zip)。解壓後再展開所需的 ZIP。

遊戲包已包含引擎。兩平台仍待原生硬體驗收，macOS 版尚未經 Apple 公證，Gatekeeper 可能阻擋首次啟動。

[版本說明](https://github.com/ZnPlay/saltwind/releases/tag/v0.3.0) · [M0–M2 歷史版本](https://raw.githubusercontent.com/ZnPlay/saltwind/4dc97b7ea4fe713cfacd2de0aed4460a0dd57757/Saltwind-M0-M2.zip) · [四份 ZIP 的 SHA-256](https://raw.githubusercontent.com/ZnPlay/saltwind/4dc97b7ea4fe713cfacd2de0aed4460a0dd57757/SHA256SUMS.txt) · [開發進度](docs/PROGRESS.md) · [測試報告](docs/QA.md)

![白井市集的鹽車巷，對戰畫面與雷達](docs/evidence/screens/market.png)

## 3 分鐘上手

1. **解壓整包。** Windows 10/11 x64 執行 `Saltwind.exe`，請讓 `Saltwind.pck` 留在同一個目錄。macOS 13 以上執行 `Saltwind.app`，同一個 App 包含 Apple Silicon 及 Intel。玩家不需要安裝 Godot、Python 或額外字型。
2. **選邊。** 點「開始對戰」，選藍色 CT 或橘色 T，按「開始」。地圖與導航載入後倒數 3 秒。首次載入可能需要等候圖形驅動準備著色器。
3. **找隊友。** 左上雷達的金色箭頭代表你，圓點和畫面上的角形標記代表隊友。北街看藍釉水塔，中央看白石井座，南街看紅陶窯牆。井座不可穿越。
4. **完成一場。** 每次擊敗對手得 1 分。先達 50 分或 8 分鐘到時計分，平分為和局。出局 3 秒後重生，保護持續 1.5 秒，主動發射會提早解除。友傷關閉，牆壁和隊友會擋住脈衝。
5. **再來一場。** 結算可選「再戰一場」、「對戰設定」或「回首頁」。選邊會保存到下次開局。暫停選單也可重新開始。

| 操作 | 預設鍵鼠 |
|---|---|
| 移動、轉向 | W A S D、滑鼠 |
| 跳躍、慢走、蹲下 | Space、按住 Shift、按住 C |
| 發射虛構脈衝、切換聚焦 | 左鍵可按住、右鍵切換 |
| 補充能量 | R。容量 20 格，需 1.5 秒，備用能量無限 |
| 記分板 | 按住 Tab |
| 暫停 | Esc。切到其他視窗也會暫停，回來後請點「繼續」 |

「設定」可調整滑鼠靈敏度、垂直反轉、音量、全螢幕、3D 渲染比例與畫質。到「按鍵配置」點選要改的欄位，再按新鍵。Esc 取消改鍵，最後按「套用設定」。E 為預留互動鍵，死鬥沒有目標互動。預設關閉鏡頭晃動與動態模糊。

## 啟動與相容性

- **Windows** 預設 Mobile / Vulkan。若無法開啟、進場時畫面異常或 GPU 較舊，執行同目錄的 `Compatibility.cmd`。
- **macOS** 預設 Mobile / Metal。Intel Mac 可先嘗試 `Compatibility.command`。兩個相容模式腳本都指定 `gl_compatibility`。這是 ad-hoc 簽署的測試包，未做 Developer ID 簽署或 Apple 公證，Gatekeeper 可能限制首次啟動。若系統阻擋，可使用下方原始專案在本機執行或建置。
- **操作流暢度** 預設低畫質、視窗 1280 × 720、3D 比例 100%。若移動時幀率不足，可先保持低畫質並降至 75%。此設定只改 3D，文字和準星維持視窗解析度。按鍵沒反應時，先確認視窗已取得焦點，並在暫停頁點「繼續」。
- 兩平台包皆為離線測試版。Windows 實機、Apple Silicon、Intel Mac 和參考機幀率仍待驗證。已完成的 Wine 視窗與 Linux 測試、已知限制和硬體驗收表收錄在原始碼包的 `docs/QA.md`。

## 設定與紀錄

| 系統 | Godot 的 `user://` 位置 |
|---|---|
| Windows | `%APPDATA%\Godot\app_userdata\Saltwind\` |
| macOS | `~/Library/Application Support/Godot/app_userdata/Saltwind/` |
| Linux 開發機 | `${XDG_DATA_HOME:-~/.local/share}/godot/app_userdata/Saltwind/` |

`settings.json` 儲存個人設定。發現無效內容時會保留 `settings.json.broken-*`，再載入預設值。`logs/godot.log` 記錄引擎訊息，`reports/` 放測試摘要、對局 JSONL 與效能 CSV、JSON。測試與 benchmark 不會讀寫玩家的設定檔。

### 量測效能

Windows 執行 `Benchmark.cmd`，Mac 執行 `Benchmark.command`。請保持視窗在前景、不調整大小。預設連跑 3 次，每次暖機 30 秒、採樣 120 秒，另有進場與倒數。Esc 可中止。每次在 `reports/` 產生同名的 `.csv` 和 `.json`，記錄逐幀間隔、實際 renderer、內部解析度和統計。Windows 包內也有可帶參數的 `benchmark.ps1`。進階參數見原始碼包的 `docs/PERFORMANCE.md`。

## 從原始碼啟動

直接下載上方的原始碼 ZIP，或用 Git 只取得 `main` 分支，略過存放遊戲包的 `downloads` 分支。

```sh
git clone --single-branch --branch main https://github.com/ZnPlay/saltwind.git
cd saltwind
```

安裝 [Godot 4.8-stable Standard](https://godotengine.org/download/archive/4.8-stable/)，以 Project Manager 匯入 `project.godot`，等首次匯入完成後按 F5。也可在專案根目錄執行以下命令。文中的 `godot` 可換成執行檔完整路徑。

```sh
godot --version
godot --headless --path . --import
godot --path .
# 舊 GPU 的相容模式
godot --path . --rendering-method gl_compatibility
```

### 測試與重建

建置腳本使用 Python 3.9 以上的標準函式庫。匯出另需 4.8-stable 官方 Export Templates。將 Godot 放在 PATH 或設定 `GODOT_BIN`。Windows 建議指向 Standard 的 `*_console.exe`，確保能讀取測試摘要。Mac 通常是 `/Applications/Godot.app/Contents/MacOS/Godot`。

```sh
# macOS / Linux
export GODOT_BIN="/Applications/Godot.app/Contents/MacOS/Godot"
bash tools/verify.sh test
bash tools/verify.sh build
```

```powershell
# Windows PowerShell
$env:GODOT_BIN = 'C:\Godot\Godot_v4.8-stable_win64_console.exe'
.\tools\verify.ps1 test
.\tools\verify.ps1 build
```

| 腳本參數 | 動作 |
|---|---|
| `test` | 匯入、正負退出碼、操作、三種 FPS 上限、地圖、Bot、規則、完整 8 分鐘時鐘、6 場死鬥及 20 次重開 |
| `build` | 匯入、雙平台 Release 匯出、檢查、打包 |
| `all` | 依序執行 test 和 build，省略參數時使用 |
| `package` | 沿用已有的原始匯出包，重新加入說明、授權與啟動腳本 |
| `source` | 封裝可匯入專案、測試、工具、文件和素材 |

記錄在 `build/reports/`。匯出結果為 `build/windows/Saltwind.exe`、外置 PCK 與 `build/macos/Saltwind.zip`。玩家包為 `build/Saltwind-Windows-x64.zip`、`build/Saltwind-macOS-Universal.zip`。在 Windows 執行時，保留 Mac 原始 ZIP，將建置樹及兩平台原始輸出移至 macOS 或 Linux 執行 `package`，保留 Unix 權限。在 macOS 會另跑 `lipo` 和 `codesign` 檢查。

專案已附烘焙地圖及合成音效。只在修改產生器或 `data/maps/whitewell.json` 後重建相應資料。

```sh
godot --headless --path . --script res://tools/build_map.gd
godot --headless --path . --script res://tools/build_audio.gd
```

規格見 `Saltwind-Plan.md`。開發紀錄、測試與效能資料在 `docs/`。素材來源與修改記錄見 `assets/SOURCES.csv`，Godot、第三方和字型授權全文見 `assets/licenses/`。
