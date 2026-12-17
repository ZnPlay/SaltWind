# 鹽風　Saltwind

**0.8.0　｜　M7 雙平台交付候選版　｜　繁體中文　｜　單機離線 5 對 5**

穿過西廊，到白井中庭找隊友。沿藍釉水塔往北是 A 點，沿紅陶窯牆往南是 B 點。在原創地圖「白井市集」選擇反恐方 CT 或恐怖方 T，和 4 位中等 Bot 一起挑戰 5 位對手。可選團隊死鬥、爆破，以及簡單、中等、困難、專家四級難度。

本版重做白井市集的街景、兩隊制服、第一人稱手套和 SW-20 脈衝發射器。**第一次玩建議保留「低畫質」和「自動」3D 解析度。** 從舊版升級會保留原本的手動比例和按鍵，可到「設定」開啟自動縮放。

## 下載與啟動

| 下載 | 系統 | 解壓整包後 |
|---|---|---|
| [**Windows x64**](https://raw.githubusercontent.com/ZnPlay/saltwind/downloads-v0.8.0/Saltwind-Windows-x64.zip) | Windows 10 或 11 | 雙擊 `Saltwind.exe`。請保留同一目錄的 `Saltwind.pck` |
| [**macOS Universal 2**](https://raw.githubusercontent.com/ZnPlay/saltwind/downloads-v0.8.0/Saltwind-macOS-Universal.zip) | macOS 13 以上，Apple Silicon 與 Intel | 開啟 `Saltwind.app` |
| [**原始專案、文件與測試紀錄**](https://github.com/ZnPlay/saltwind/archive/refs/tags/v0.8.0.zip) | Godot 4.8 stable Standard | 匯入 `project.godot`，等匯入完成後按 F5 |

[下載頁](https://github.com/ZnPlay/saltwind/releases/tag/v0.8.0) · [雙平台整包下載](https://github.com/ZnPlay/saltwind/archive/refs/heads/downloads-v0.8.0.zip) · [SHA-256](https://raw.githubusercontent.com/ZnPlay/saltwind/downloads-v0.8.0/SHA256SUMS.txt) · [舊版 0.7.1](https://github.com/ZnPlay/saltwind/releases/tag/v0.7.1) · [舊版 M3](https://github.com/ZnPlay/saltwind/releases/tag/v0.3.0)

玩家包已包含引擎、繁中字型、地圖及音效。下載後無需安裝 Godot 或登入帳號。完整開發文件與驗證資料另隨原始專案附上。建議解壓至新資料夾，避免舊版 PCK 混用。個別連結無法下載時，請改用「雙平台整包下載」，再解開其中一個 ZIP。

**發行狀態**　Windows 與 macOS 皆為測試包，原生硬體驗收尚未完成。Windows 未簽署。macOS 使用 ad hoc 簽章，尚未用 Developer ID 簽署或經 Apple 公證，Gatekeeper 可能阻擋首次開啟。受阻時可用原始專案在本機執行。

![白井市集，低畫質從西廊看中庭，左側為 CT、右側為 T](docs/evidence/v08/mobile-low-hip.jpg)

## 3 分鐘上手

1. 點「開始對戰」，選模式、陣營、對手難度，再按「開始」。第一次載入會準備圖形資源，進場後有 3 秒倒數。新玩家可先試「團隊死鬥、反恐方、簡單」。
2. 用 WASD 移動，滑鼠轉向。小地圖上的金色箭頭是你，圓點和畫面上的角形記號是隊友。中間的白石井座需要繞行。
3. 按左鍵發射脈衝，按右鍵開鏡瞄準（ADS）。每人 100 HP，每次有效命中扣 25 HP。牆壁與隊友能擋住脈衝，友傷關閉。按 R 可在 1.5 秒內補滿 20 格能量，備用能量無限。
4. 按 Tab 看比分，Esc 暫停。切到其他視窗會自動暫停，回到遊戲後點「繼續」。結算後可選「再戰一場」、「對戰設定」或「回首頁」。下次沿用上次的模式、陣營及難度。

| 模式 | 如何取勝 |
|---|---|
| 團隊死鬥 | 每擊敗一人得 1 分。先得 50 分或 8 分鐘到時領先者勝，同分和局。出局 3 秒後重生，保護 1.5 秒，主動發射即解除。 |
| 爆破 | 每回合一命，先贏 5 回合。T 在 105 秒內進入 A 或 B 的標線範圍，停下按住 E 3 秒啟動裝置。啟動後換成 35 秒倒數，CT 在同一圈內按住 E 5 秒解除。 |

爆破的互動進度屬於個人。放開、離圈、移動、改做其他動作或出局都會中止。啟動前 T 全員出局或逾時由 CT 勝，只有 CT 全員出局則由 T 勝。啟動後就算 T 全員出局，倒數仍會繼續。CT 成功解除才獲勝，倒數結束或 CT 全員出局由 T 勝。每回合結束後有 4 秒查看勝因。

### 操作與開鏡

| 功能 | 預設鍵鼠 |
|---|---|
| 移動、轉向 | W A S D、滑鼠 |
| 跳躍、慢走、蹲下 | Space、按住 Shift、按住 C |
| 發射、補充能量 | 左鍵可按住、R |
| 開鏡瞄準 | 右鍵切換，可改成按住開鏡 |
| 爆破互動 | 在目標區內停下，按住 E |
| 切換觀戰隊友 | 爆破出局後按 ← 或 → |
| 記分板、暫停 | 按住 Tab、Esc |

「設定 → 開鏡瞄準」可切換操作方式、調整開鏡靈敏度（一般視角的 20–100%，預設 68%）。開鏡時 SW-20 會抬到畫面中央，紅點對準原本的命中射線。視野從 75° 變為 48°，鏡頭不跟著步伐晃動。補充能量、操作目標、暫停與出局都會退出開鏡。從 M3 升級會保留原有聚焦鍵。

「設定 → 按鍵配置」點選欄位後，按新鍵或滑鼠按鈕。Esc 可取消改鍵，完成後按「套用設定」。還可調整垂直反轉、音量、全螢幕、3D 解析度和畫質。恢復預設不會改變上次開局的選擇。

![SW-20 開鏡與畫面中心紅點](docs/evidence/v08/mobile-low-ads.jpg)

## 啟動問題與效能

- Windows 預設 Mobile / Vulkan，較舊的 GPU 可試同目錄的 `Compatibility.cmd`。macOS 預設 Mobile / Metal，Intel Mac 可先試 `Compatibility.command`。兩者均選用 `gl_compatibility`。若開啟失敗，請保留日誌與版本資料。
- 預設視窗為 1280 × 720。開啟「自動」時，低畫質的 3D 像素數最多約為 1280 × 720，中畫質約為 1920 × 1080。只在改變視窗大小或套用設定時重算比例，介面和準星照常顯示。低畫質使用預先算好的日照，中畫質加入近景陰影、法線紋理及間接光。
- 若移動不順，先確認已選「低」及「自動」。在 1280 × 720 視窗仍不順時，關閉「自動」再把滑桿降到 75% 或 50%。在 4K 全螢幕建議保留「自動」，因為 4K 手動 50% 仍要算 1920 × 1080。
- 測試環境採 CPU 軟體繪圖，尚無原生 Windows 或 Mac 顯示卡的實測幀率。支援系統與效能目標請分開看。
- 量測死鬥時，Windows 執行 `Benchmark.cmd`，macOS 執行 `Benchmark.command`。量測爆破可從包內目錄執行 `.\Benchmark.cmd demolition` 或 `./Benchmark.command demolition`。保持視窗在前景且不改大小，每次暖機 30 秒後採樣 120 秒，共 3 次。Esc 中止。詳見[效能報告](https://github.com/ZnPlay/saltwind/blob/v0.8.0/docs/PERFORMANCE.md)。

| 平台 | 設定、日誌與報表根目錄 `user://` |
|---|---|
| Windows | `%APPDATA%\Godot\app_userdata\Saltwind\` |
| macOS | `~/Library/Application Support/Godot/app_userdata/Saltwind/` |
| Linux 開發機 | `~/.local/share/godot/app_userdata/Saltwind/`，依 XDG_DATA_HOME 調整 |

`settings.json` 儲存偏好。若檔案損壞，會備份為 `settings.json.broken-*` 後載入預設。`logs/godot.log` 為引擎紀錄，`reports/` 放測試摘要、對局 JSONL 及逐幀 CSV 和 JSON。測試與 benchmark 不會覆寫玩家設定。

## 從原始碼啟動與重建

安裝 [Godot 4.8 stable Standard](https://godotengine.org/download/archive/4.8-stable/) 與同版官方 Export Templates。開發使用 GDScript，建置包裝腳本只需 Python 3.9 以上的標準函式庫。以下命令均在根目錄執行，`godot` 代表編輯器執行檔。

```sh
godot --version
godot --headless --path . --import
godot --path .
# 強制相容模式
godot --path . --rendering-method gl_compatibility
```

```sh
# macOS 或 Linux
export GODOT_BIN="/Applications/Godot.app/Contents/MacOS/Godot"
bash tools/verify.sh all
bash tools/verify.sh source
```

```powershell
# Windows PowerShell
$env:GODOT_BIN = 'C:\Godot\Godot_v4.8-stable_win64_console.exe'
.\tools\verify.ps1 all
.\tools\verify.ps1 source
```

| 腳本參數 | 工作 |
|---|---|
| `test` | 匯入、正負退出碼、操作、移動上限、地圖、轉角通行、Bot、兩模式規則、觀戰、時鐘、重開、ADS、材質與採樣路徑 |
| `build` | 匯入、雙平台 Release 匯出、檢查及打包 |
| `all` | 預設值，依序測試與建置 |
| `package` | 沿用原始匯出包，重新加入說明、授權與啟動腳本 |
| `source` | 封裝專案、工具、測試、文件和素材 |

長時間的 288 場對局另跑 `python3 tools/matches.py --workers 4 --resume`。測試紀錄在 `build/reports/`，原始匯出在 `build/windows/` 和 `build/macos/Saltwind.zip`。Windows 建置時保留這份 Mac 原始 ZIP。請在 macOS 或 Linux 使用 `package` 封裝最後的 Universal 2 玩家包，以保留 Unix 權限。在 macOS 還會執行 `lipo` 和 `codesign` 檢查。

### 素材與地圖

地圖、LightmapGI、角色網格、材質、音效和字型都已隨專案附上。一般匯出不需下載原始照片或重新烘焙。修改模型或地圖時，請依[素材重建說明](https://github.com/ZnPlay/saltwind/blob/v0.8.0/docs/ART.md)更新對應檔案。地圖座標以 `data/maps/whitewell.json` 為準。

[低、中畫質和舊版畫面對照](https://github.com/ZnPlay/saltwind/blob/v0.8.0/docs/ART.md#遊戲畫面) · [開發計畫](https://github.com/ZnPlay/saltwind/blob/v0.8.0/Saltwind-Plan.md) · [進度](https://github.com/ZnPlay/saltwind/blob/v0.8.0/docs/PROGRESS.md) · [測試報告](https://github.com/ZnPlay/saltwind/blob/v0.8.0/docs/QA.md) · [效能](https://github.com/ZnPlay/saltwind/blob/v0.8.0/docs/PERFORMANCE.md) · [素材來源](assets/SOURCES.csv) · [授權全文](assets/licenses)

由 [ZnPlay](https://github.com/ZnPlay) 維護。若持有署名更新前的舊 clone，請先保留本機修改。可在新目錄只下載遊戲專案，略過存放歷代執行檔的分支。

```sh
git clone --single-branch --branch main https://github.com/ZnPlay/saltwind.git
```
