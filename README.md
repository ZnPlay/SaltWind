# 鹽風　Saltwind

**1.0.1 手部動作開發分支　｜　Godot 4.8 Standard　｜　繁體中文　｜　單機離線 5 對 5**

[下載本分支原始專案](https://github.com/ZnPlay/SaltWind/archive/refs/heads/hands-v1.0.1.zip) · [手部對照與動作預覽](docs/HANDS.md) · [效能資料與待驗項目](docs/PERFORMANCE.md) · [開發進度](docs/PROGRESS.md)

解壓後用 Godot 4.8 stable Standard 匯入 `project.godot`，等待匯入完成再按 F5。建議從「低」搭配「自動」開始。只在持續掉幀時降低 3D 解析度，保留準星與文字的解析度、角色輪廓、射擊判定、步態和九名 Bot。中、高畫質和手動比例維持固定預算。

本分支從 [1.0.0 效能復原稿](https://github.com/ZnPlay/SaltWind/tree/performance-v1.0.0) 延伸。修正手腕反折和袖口拉伸，重塑雙手握姿，讓手指跟隨扳機、槍栓、彈匣與按鍵。三檔手套的三角形數都維持原有預算。

**目前僅提供原始專案。** 已完成離線網格與姿勢檢查。Godot 匯入、引擎測試、雙平台匯出及原生 FPS 待驗。下方兩張圖由模型離線繪製，更多動作和數據見[手部說明](docs/HANDS.md)。

[![1.0.1 步槍換彈的模型預覽](docs/evidence/v101/reload.gif)](docs/HANDS.md) [![1.0.1 裝置操作的模型預覽](docs/evidence/v101/terminal.gif)](docs/HANDS.md)

[下載 1.0.0 原始專案供比較](https://github.com/ZnPlay/SaltWind/archive/refs/heads/performance-v1.0.0.zip)

穿過西廊，到白井中庭找隊友。沿藍釉水塔往北是 A 點，沿紅陶窯牆往南是 B 點。在原創地圖「白井市集」選擇反恐方 CT 或恐怖方 T，和 4 位中等 Bot 一起挑戰 5 位對手。可選團隊死鬥、爆破，以及簡單、中等、困難、專家四級難度。

**步槍命中頭部，一發就能擊敗滿血對手。** 困難、專家會分路進攻並依隊友通報增援。首次啟動採用低畫質和自動 3D 解析度。

## 已發布的 0.10.0 玩家包

這一節中的執行檔、遊戲截圖與影片都屬於 **0.10.0**，不包含開發分支的改動。

| 下載 | 系統 | 解壓整包後 |
|---|---|---|
| [**Windows x64**](https://raw.githubusercontent.com/ZnPlay/saltwind/downloads-v0.10.0/Saltwind-Windows-x64.zip) | Windows 10 或 11 | 雙擊 `Saltwind.exe`。請保留同一目錄的 `Saltwind.pck` |
| [**macOS Universal 2**](https://raw.githubusercontent.com/ZnPlay/saltwind/downloads-v0.10.0/Saltwind-macOS-Universal.zip) | macOS 13 以上，Apple Silicon 與 Intel | 開啟 `Saltwind.app` |
| [**原始專案、文件與測試紀錄**](https://github.com/ZnPlay/saltwind/archive/refs/tags/v0.10.0.zip) | Godot 4.8 stable Standard | 匯入 `project.godot`，等匯入完成後按 F5 |

[下載頁](https://github.com/ZnPlay/saltwind/releases/tag/v0.10.0) · [雙平台整包下載](https://github.com/ZnPlay/saltwind/archive/refs/heads/downloads-v0.10.0.zip) · [SHA-256](https://raw.githubusercontent.com/ZnPlay/saltwind/downloads-v0.10.0/SHA256SUMS.txt) · [上一版 0.9.0](https://github.com/ZnPlay/saltwind/releases/tag/v0.9.0)

玩家包已包含引擎、繁中字型、地圖及音效。下載後無需安裝 Godot 或登入帳號。完整開發文件與驗證資料另隨原始專案附上。建議解壓至新資料夾，避免舊版 PCK 混用。個別連結無法下載時，請改用「雙平台整包下載」，再解開其中一個 ZIP。

**發行狀態**　Windows 與 macOS 皆為測試包，原生硬體驗收尚未完成。Windows 未簽署。macOS 使用 ad hoc 簽章，尚未用 Developer ID 簽署或經 Apple 公證，Gatekeeper 可能阻擋首次開啟。受阻時可用原始專案在本機執行。

![白井市集，西廊看中庭。左側是 CT，右側是 T。高畫質遊戲截圖](docs/evidence/v10/mobile-high-hip.jpg)

[新舊版手勢與步態對照](https://raw.githubusercontent.com/ZnPlay/saltwind/v0.10.0/docs/evidence/v10/compare.mp4) · [換彈、裝置和爆頭示範](https://raw.githubusercontent.com/ZnPlay/saltwind/v0.10.0/docs/evidence/v10/handling.mp4) · [比較三檔畫質](https://github.com/ZnPlay/saltwind/blob/v0.10.0/docs/ART.md#遊戲畫面) · [查看射擊與難度測試](https://github.com/ZnPlay/saltwind/blob/v0.10.0/docs/BALANCE.md)

## 3 分鐘上手

1. 點「開始對戰」，選模式、陣營、對手難度和主武器，再按「開始」。建議先試「團隊死鬥、反恐方、簡單、AR-30」。載入後有 3 秒倒數。
2. WASD 移動，滑鼠轉向。雷達上的金色箭頭是你，圓點和畫面中的藍色小箭頭是隊友。中間的白井必須繞行。
3. 按右鍵開鏡，停步約 0.1 秒讓散布收穩，再用左鍵打 2–3 發短點射。連發會讓槍口上揚，放開後逐漸回穩。移動、跳躍、腰射與長按連發會加大散布。蹲下可降低散布和後座力。打中對手有準星與聲音回饋，受擊會提示方向。
4. 彈匣未滿時按 R 換彈。切換武器會中斷換彈，完成後才會從備彈扣除實際補入的數量。來不及換彈可按 2 取出手槍。每人 100 HP，牆壁、貨箱、窯牆和隊友都會擋住子彈。友傷關閉。
5. 按 Tab 看比分和爆頭擊敗數，Esc 暫停。切換視窗會自動暫停，回到遊戲時點「繼續」。結算後可再戰、重新選擇對戰設定或回首頁。你的模式、陣營、難度和主武器會自動儲存。

| 武器 | 彈匣 ＋ 備彈 | 身體 | 頭部 | 換彈 | 操作 |
|---|---:|---:|---:|---:|---|
| AR-30 步槍 | 30 ＋ 90 | 25 | 100 | 1.90 秒 | 全自動，右鍵紅點瞄具 |
| SR-5 狙擊槍 | 5 ＋ 15 | 100 | 200 | 2.50 秒 | 左鍵單發，射後操作槍機，右鍵放大瞄準 |
| P-12 手槍 | 12 ＋ 48 | 34 | 68 | 1.45 秒 | 左鍵單發，右鍵對齊照門與準星 |
| K-1 小刀 | — | 55 | 55 | — | 左鍵揮刀，距離 1.85 m 以內，有揮動時間 |

**橘色圓環**和較高的提示音代表子彈擊中頭部。擊敗紀錄、Tab 計分板和結算的「爆頭」只算最後一擊。手槍打頭再補一發身體可擊敗滿血對手，這種情況計為一般擊敗。小刀沒有頭部加成。角色的頭部判定會跟隨轉向和蹲姿，三種畫質都相同。

**跟槍時把準星留在目標上。** 玩家開火時，遊戲會用剛顯示的角色位置檢查射線。無須為子彈飛行時間預留距離。射擊仍會受移動散布、後座力、隊友和掩體影響。

![SR-5 開鏡，中央紅點與距離分劃線](docs/evidence/v10/mobile-high-sniper-ads.jpg)

### 勝負與裝設

| 模式 | 如何取勝 |
|---|---|
| 團隊死鬥 | 每擊敗一人得 1 分。先得 50 分或 8 分鐘到時領先者勝，同分和局。出局 3 秒後重生，保護 1.5 秒，主動攻擊即解除。 |
| 爆破 | 每回合一命，先贏 5 回合。T 在 105 秒內進入 A 或 B 的標線範圍，停下按住 E 3 秒啟動裝置。啟動後換成 35 秒倒數，CT 在同一圈內按住 E 5 秒解除。 |

爆破的互動進度屬於個人。放開、離圈、移動、改做其他動作或出局都會中止。啟動前 T 全員出局或逾時由 CT 勝，只有 CT 全員出局則由 T 勝。啟動後就算 T 全員出局，倒數仍會繼續。CT 成功解除才獲勝，倒數結束或 CT 全員出局由 T 勝。每回合結束後有 4 秒查看勝因。

藍釉水塔下的 **A 區** 有木箱，陶窯旁的 **B 區** 有磚牆。兩區都有可完全遮身的掩體和能蹲下躲避、起身反擊的矮牆。裝置互動仍以腳下位置落在半徑 4 m 的圈內為準。站穩後可以蹲著操作。後方裝卸平台有兩側坡道，可以從另一邊繞上去。

| A　藍釉水塔 | B　陶窯廣場 |
|---|---|
| ![A 區的貨箱與雙側坡道](docs/evidence/v10/mobile-high-site-A.jpg) | ![B 區的磚窯與高台](docs/evidence/v10/mobile-high-site-B.jpg) |

### 對手難度

| 等級 | 可觀察到的行為 |
|---|---|
| 簡單 | 索敵後需要較長時間反應，近距離仍有威脅。 |
| 中等 | 此次只調整槍法，保留原本的反應、記憶、追擊及守位方式。你的四名隊友固定是這個難度。 |
| 困難 | 開局分路，會在掩體旁守點、交替短連射與側移，根據目擊報告轉防。 |
| 專家 | 反應更快、會更積極跟槍瞄頭，縮短連射間隔，靠隊友的目擊資訊支援。 |

通報有延遲且會過期。隊友能提示最後位置，Bot 仍須自己看到目標才會進入射擊狀態。四級都使用相同血量、武器傷害和移動上限。

### 操作與開鏡

| 功能 | 預設鍵鼠 |
|---|---|
| 移動、轉向 | W A S D、滑鼠 |
| 跳躍、慢走、蹲下 | Space、按住 Shift、按住 C |
| 射擊或揮刀、換彈 | 左鍵、R |
| 主武器、手槍、小刀 | 1、2、3，亦可用滾輪輪換 |
| 開鏡瞄準 | 右鍵切換，可改成按住開鏡 |
| 爆破互動 | 在目標區內停下，按住 E |
| 切換觀戰隊友 | 爆破出局後按 ← 或 → |
| 記分板、暫停 | 按住 Tab、Esc |

「設定 → 開鏡瞄準」可調整開鏡方式與滑鼠靈敏度。預設比例為一般視角的 68%，狙擊鏡再乘 0.38，方便微調。腰射 FOV 為 75°，開鏡後步槍 48°、狙擊槍 18°、手槍 56°。換彈、切槍、操作目標、暫停與出局時會退出開鏡。小刀沒有開鏡功能。

「設定 → 按鍵配置」點選欄位後，按新鍵或滑鼠按鈕。Esc 可取消改鍵，完成後按「套用設定」。還可調整垂直反轉、音量、全螢幕、3D 解析度和畫質。恢復預設不會改變上次開局的選擇。

## 畫質與啟動問題

| 畫質 | 適用情境 | 自動 3D 上限，16:9 | 主要差別 |
|---|---|---:|---|
| 低　流暢 | 文書機、內顯，建議先試 | 960 × 540 | 簡化手套和人物、基本街景、固定日照與接觸陰影 |
| 中　均衡 | 一般電腦 | 1600 × 900 | 加細衣袖和手套、加入陽台、近景動態陰影與法線貼圖，Mobile 加上 FXAA |
| 高　精細 | 顯示卡與記憶體有餘裕 | 2560 × 1440 | 更細的角色裝備、百葉窗、遮陽架、掛毯和盆栽，遠景陰影與 2× MSAA |

- 「設定 → 操作與畫面」可在主選單或暫停時切換畫質，選好後按「套用設定」。三檔的遊戲規則、Bot 人數、命中判定完全相同。選擇建議尚待原生 Windows 和 Mac 顯示卡驗收。
- 預設視窗為 1280 × 720。自動模式依視窗像素與畫質決定比例，不會放大小視窗，也不會降低文字或準星的解析度。低畫質自動模式在 16:9 視窗依負載採用 960 × 540、864 × 486 或 768 × 432。穩定時逐步恢復，開鏡與射擊中延後切換。關閉「自動」可自行設定 50–100%。既有玩家的手動比例和自訂按鍵會保留。
- 若移動不順，先選「低」和「自動」。仍不順時可將視窗調為 1280 × 720 並手動選 50%。4K 視窗的手動 50% 仍有 1920 × 1080，比低檔自動比例更吃效能。
- Windows 預設 Mobile / Vulkan。舊顯示卡可試同目錄的 `Compatibility.cmd`。macOS 預設 Mobile / Metal，Intel Mac 可先試 `Compatibility.command`。兩者均選用 `gl_compatibility`。
- 使用此原始碼建置的玩家包量測死鬥時，Windows 執行 `Benchmark.cmd`，macOS 執行 `Benchmark.command`。量測爆破可從包內目錄執行 `.\Benchmark.cmd demolition` 或 `./Benchmark.command demolition`。保持視窗在前景且不改大小，每次暖機 30 秒後採樣 120 秒，共 3 次。Esc 中止。詳見[效能報告](docs/PERFORMANCE.md)。

| 平台 | 設定、日誌與報表根目錄 `user://` |
|---|---|
| Windows | `%APPDATA%\Godot\app_userdata\Saltwind\` |
| macOS | `~/Library/Application Support/Godot/app_userdata/Saltwind/` |
| Linux 開發機 | `~/.local/share/godot/app_userdata/Saltwind/`，依 XDG_DATA_HOME 調整 |

`settings.json` 儲存偏好。若檔案損壞，會備份為 `settings.json.broken-*` 後載入預設。`logs/godot.log` 為引擎紀錄，`reports/` 放測試摘要、對局 JSONL 及逐幀 CSV 和 JSON。測試與 benchmark 不會覆寫玩家設定。

## 從原始碼啟動與重建

執行專案需要 [Godot 4.8 stable Standard](https://godotengine.org/download/archive/4.8-stable/)。要匯出雙平台玩家包時，另裝同版官方 Export Templates。開發使用 GDScript，建置包裝腳本只需 Python 3.9 以上的標準函式庫。以下命令均在根目錄執行，`godot` 代表編輯器執行檔。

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
| `test` | 匯入、正負退出碼、操作、武器、爆頭、移動、地圖、Bot 戰術、規則、觀戰、時鐘、重開、ADS、手套、步態、材質與採樣路徑 |
| `build` | 匯入、雙平台 Release 匯出、檢查及打包 |
| `all` | 預設值，依序測試與建置 |
| `package` | 沿用原始匯出包，重新加入說明、授權與啟動腳本 |
| `source` | 封裝專案、工具、測試、文件和素材 |

長時間的 288 場對局另跑 `python3 tools/matches.py --workers 4 --resume`。測試紀錄在 `build/reports/`，原始匯出在 `build/windows/` 和 `build/macos/Saltwind.zip`。Windows 建置時保留這份 Mac 原始 ZIP。請在 macOS 或 Linux 使用 `package` 封裝最後的 Universal 2 玩家包，以保留 Unix 權限。在 macOS 還會執行 `lipo` 和 `codesign` 檢查。

### 素材與地圖

地圖、LightmapGI、角色網格、材質、音效和字型都已隨專案附上。一般匯出不需下載原始照片或重新烘焙。修改模型或地圖時，請依[素材重建說明](https://github.com/ZnPlay/saltwind/blob/v0.10.0/docs/ART.md)更新對應檔案。地圖座標以 `data/maps/whitewell.json` 為準。

[三段畫質與裝備畫面](https://github.com/ZnPlay/saltwind/blob/v0.10.0/docs/ART.md#遊戲畫面) · [開發計畫](https://github.com/ZnPlay/saltwind/blob/v0.10.0/Saltwind-Plan.md) · [進度](docs/PROGRESS.md) · [測試報告](https://github.com/ZnPlay/saltwind/blob/v0.10.0/docs/QA.md) · [效能](docs/PERFORMANCE.md) · [素材來源](assets/SOURCES.csv) · [授權全文](assets/licenses)

由 [ZnPlay](https://github.com/ZnPlay) 維護。若持有署名更新前的舊 clone，請先保留本機修改。可在新目錄只下載遊戲專案，略過存放歷代執行檔的分支。

```sh
git clone --single-branch --branch hands-v1.0.1 https://github.com/ZnPlay/saltwind.git
```
