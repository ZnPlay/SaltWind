# 鹽風　Saltwind

**0.7.1　｜　M7 雙平台交付候選版　｜　繁體中文　｜　單機離線 5 對 5**

穿過西廊，到白井中庭找隊友。沿藍釉水塔往北是 A 點，沿紅陶窯牆往南是 B 點。在原創地圖「白井市集」選擇反恐方 CT 或恐怖方 T，和 4 位中等 Bot 一起挑戰 5 位對手。可選團隊死鬥、爆破，以及簡單、中等、困難、專家四級難度。

本版修正 Bot 在隊友擋住轉角時反覆尋路的問題。由 0.7.0 更新時可直接保留個人設定。

## 下載與啟動

| 下載 | 系統 | 解壓整包後 |
|---|---|---|
| [**Windows x64**](https://raw.githubusercontent.com/ZnPlay/saltwind/downloads-v0.7.1/Saltwind-Windows-x64.zip) | Windows 10 或 11 | 雙擊 `Saltwind.exe`。請保留同一目錄的 `Saltwind.pck` |
| [**macOS Universal 2**](https://raw.githubusercontent.com/ZnPlay/saltwind/downloads-v0.7.1/Saltwind-macOS-Universal.zip) | macOS 13 以上，Apple Silicon 與 Intel | 開啟 `Saltwind.app` |
| [**原始專案、文件與測試紀錄**](https://raw.githubusercontent.com/ZnPlay/saltwind/downloads-v0.7.1/Saltwind-Source.zip) | Godot 4.8 stable Standard | 匯入 `project.godot`，等匯入完成後按 F5 |

[下載頁](https://github.com/ZnPlay/saltwind/releases/tag/v0.7.1) · [三包合併下載](https://github.com/ZnPlay/saltwind/archive/refs/heads/downloads-v0.7.1.zip) · [SHA-256](https://raw.githubusercontent.com/ZnPlay/saltwind/downloads-v0.7.1/SHA256SUMS.txt) · [舊版 M3](https://github.com/ZnPlay/saltwind/releases/tag/v0.3.0)

玩家包已包含引擎、繁中字型、地圖及音效。下載後無需安裝 Godot 或登入帳號。完整開發文件與驗證資料另隨原始專案附上。建議解壓至新資料夾，避免舊版 PCK 混用。個別連結無法下載時，請改用「三包合併下載」，再解開其中一個 ZIP。

**發行狀態**　Windows 與 macOS 皆為測試包，原生硬體驗收尚未完成。Windows 未簽署。macOS 使用 ad hoc 簽章，尚未用 Developer ID 簽署或經 Apple 公證，Gatekeeper 可能阻擋首次開啟。受阻時可用原始專案在本機執行。

![白井市集，西廊通往中庭的遊戲畫面](docs/evidence/m7/market.png)

## 3 分鐘上手

1. 點「開始對戰」，選模式、陣營、對手難度，再按「開始」。第一次載入會準備圖形資源，進場後有 3 秒倒數。新玩家可先試「團隊死鬥、反恐方、簡單」。
2. 用 WASD 移動，滑鼠轉向。小地圖上的金色箭頭是你，圓點和畫面上的角形記號是隊友。中間的白石井座需要繞行。
3. 按左鍵發射鹽晶脈衝，按右鍵開鏡瞄準（ADS）。每人 100 HP，每次有效命中扣 25 HP。牆壁與隊友能擋住脈衝，友傷關閉。按 R 可在 1.5 秒內補滿 20 格能量，備用能量無限。
4. 按 Tab 看比分，Esc 暫停。切到其他視窗會自動暫停，回到遊戲後點「繼續」。結算後可選「再戰一場」、「對戰設定」或「回首頁」。下次沿用上次的模式、陣營及難度。

| 模式 | 如何取勝 |
|---|---|
| 團隊死鬥 | 每擊敗一人得 1 分。先得 50 分或 8 分鐘到時領先者勝，同分和局。出局 3 秒後重生，保護 1.5 秒，主動發射即解除。 |
| 爆破 | 每回合一命，先贏 5 回合。T 在 105 秒內進入 A 或 B 光圈，停下按住 E 3 秒啟動鹽晶。啟動後換成 35 秒倒數，CT 在同一圈內按住 E 5 秒解除。 |

爆破的互動進度屬於個人。放開、離圈、移動、改做其他動作或出局都會中止。啟動前 T 全員出局或逾時由 CT 勝，只有 CT 全員出局則由 T 勝。啟動後就算 T 全員出局，倒數仍會繼續。CT 成功解除才獲勝，倒數結束或 CT 全員出局由 T 勝。每回合結束後有 4 秒查看勝因。

### 操作與開鏡

| 功能 | 預設鍵鼠 |
|---|---|
| 移動、轉向 | W A S D、滑鼠 |
| 跳躍、慢走、蹲下 | Space、按住 Shift、按住 C |
| 發射、補充能量 | 左鍵可按住、R |
| 開鏡瞄準 | 右鍵切換，可改成按住開鏡 |
| 爆破互動 | 在可用光圈內停下，按住 E |
| 切換觀戰隊友 | 爆破出局後按 ← 或 → |
| 記分板、暫停 | 按住 Tab、Esc |

「設定 → 開鏡瞄準」可切換操作方式、調整開鏡靈敏度（一般視角的 20–100%，預設 68%）。開鏡時星盤與準星一起收攏，視野從 75° 變為 48°。補充能量、操作目標、暫停與出局都會退出開鏡。從 M3 升級會保留原有聚焦鍵。

「設定 → 按鍵配置」點選欄位後，按新鍵或滑鼠按鈕。Esc 可取消改鍵，完成後按「套用設定」。還可調整垂直反轉、音量、全螢幕、3D 解析度和畫質。恢復預設不會改變上次開局的選擇。

![星盤開鏡與畫面中心準星](docs/evidence/m7/ads.png)

## 啟動問題與效能

- Windows 預設 Mobile / Vulkan，較舊的 GPU 可試同目錄的 `Compatibility.cmd`。macOS 預設 Mobile / Metal，Intel Mac 可先試 `Compatibility.command`。兩者均選用 `gl_compatibility`。若開啟失敗，請保留日誌與版本資料。
- 預設視窗為 1280 × 720、低畫質、100% 3D 解析度。若移動不順，先將 3D 解析度調至 75%。介面與準星仍維持視窗解析度。低畫質使用接地陰影與較短的裝飾顯示距離，中畫質增加陰影細節與抗鋸齒。
- 量測死鬥時，Windows 執行 `Benchmark.cmd`，macOS 執行 `Benchmark.command`。量測爆破可從包內目錄執行 `.\Benchmark.cmd demolition` 或 `./Benchmark.command demolition`。保持視窗在前景且不改大小，每次暖機 30 秒後採樣 120 秒，共 3 次。Esc 中止。詳見[效能報告](https://github.com/ZnPlay/saltwind/blob/v0.7.1/docs/PERFORMANCE.md)。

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

專案已包含地圖、光照、材質及音效，一般啟動或匯出可直接使用。只有在修改對應素材或生成器後才需要重建。

- 表面材質使用 `godot --headless --path . --script res://tools/build_surfaces.gd`。音效使用 `godot --headless --path . --script res://tools/build_audio.gd`。
- 街區座標唯一來源為 `data/maps/whitewell.json`。修改後執行 `godot --headless --path . --script res://tools/build_map.gd`，這會重建場景、UV2、碰撞和導航，清除舊場景的光照連結。
- 接著在支援烘焙的 Godot 4.8 編輯器開啟 `game/maps/whitewell.tscn`，選 `Lightmap`，執行 Bake Lightmaps，儲存為 `game/maps/whitewell.lmbake` 並儲存場景。確認 `whitewell.exr` 的匯入設定為 VRAM Uncompressed，再匯入並執行 `test`。連同 EXR、匯入設定及烘焙資料一起納入版本控制。

[開發計畫](https://github.com/ZnPlay/saltwind/blob/v0.7.1/Saltwind-Plan.md) · [進度](https://github.com/ZnPlay/saltwind/blob/v0.7.1/docs/PROGRESS.md) · [測試報告](https://github.com/ZnPlay/saltwind/blob/v0.7.1/docs/QA.md) · [效能](https://github.com/ZnPlay/saltwind/blob/v0.7.1/docs/PERFORMANCE.md) · [素材來源](assets/SOURCES.csv) · [授權全文](assets/licenses)

由 [ZnPlay](https://github.com/ZnPlay) 維護。若持有署名更新前的舊 clone，請先保留本機修改。可在新目錄只下載遊戲專案，略過存放歷代執行檔的分支。

```sh
git clone --single-branch --branch main https://github.com/ZnPlay/saltwind.git
```
