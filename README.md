<img src="assets/ui/icon.svg" width="94" height="94" align="right" alt="鹽風 SaltWind · 02B Seabreeze，黑色風紋與紅色鹽晶">

# 鹽風　Saltwind

《鹽風》是一款與 AI 共同開發的單機第一人稱射擊遊戲。

**Windows 與 macOS　｜　繁體中文　｜　單機離線**

**版本選擇**　最新正式版為 **v1.1.1**。`main` 的 **1.2.0-dev** 加入隊友開關、原地安裝和新動作，已通過 Godot 4.8 自動測試並匯出兩個平台的玩家包。原生 Windows 和 macOS 效能仍待實機驗收，詳見[開發版測試結果](docs/PROGRESS.md)。

白井市集的北面是藍釉水塔 A 點，南面是陶窯廣場 B 點。選擇反恐方 CT 或恐怖方 T，進行團隊死鬥或爆破。預設有 4 位 AI 隊友和 5 位對手。開發版可在「對戰設定」關閉「AI 隊友」，改成 **1 對 5**。

**步槍命中頭部，一發就能擊敗滿血對手。** 蹲下能穩住步槍，狙擊槍適合停步開鏡。困難、專家會分路進攻並依隊友通報增援。文書機建議保留首次啟動的「低」和「自動」，3D 負載會隨實際幀時間調整。

**開發版操作**　倒數換主武器時會先收槍再抬槍。蹲下和站起各約 0.17 秒，放開或再按 C 可以從當下高度反向。角色在急停、轉彎和落地時會轉移重心。中、高畫質在敵人受傷時顯示短暫血花。

**1.1.1 更新**　SR-5 配備 10× 狙擊鏡，射擊後會退鏡拉栓、拋殼再回鏡。三種槍聲、著彈音和彈道已更新，移動速度依手持武器調整。完成裝填、裝置倒數與解除成功都有獨立音效。T 方戴上沙色頭盔，雙方傷害規則不變。

**對戰要點**　倒數時按 1 或 2 選主武器，按住 Shift 向前衝刺。試著從織坊露臺掩護隊友去 A 點，或沿染坊貨場的矮牆切向 B 點。接近倒下的隊友或敵人時，停下按住 F 換槍或補充備彈。

## 下載與啟動

### 1.2.0-dev 開發測試版

[Windows x64 · 64.4 MB](https://raw.githubusercontent.com/ZnPlay/SaltWind/a2e5b8894b5f7bdfe966611aca0d7655ac9cec2f/players/v1.2.0-dev/Saltwind-Windows-x64.zip) · [macOS Universal 2 · 85.7 MB](https://raw.githubusercontent.com/ZnPlay/SaltWind/a2e5b8894b5f7bdfe966611aca0d7655ac9cec2f/players/v1.2.0-dev/Saltwind-macOS-Universal.zip) · [SHA-256](https://raw.githubusercontent.com/ZnPlay/SaltWind/a2e5b8894b5f7bdfe966611aca0d7655ac9cec2f/players/v1.2.0-dev/SHA256SUMS.txt)

完整解壓到新資料夾，依下表對應平台啟動。首頁左下角會顯示 1.2.0-dev。若瀏覽器無法直接下載，可到 [GitHub 測試包目錄](https://github.com/ZnPlay/SaltWind/tree/a2e5b8894b5f7bdfe966611aca0d7655ac9cec2f/players/v1.2.0-dev) 選擇 ZIP，再按「Download raw file」。Windows 未簽署，macOS 為 ad hoc 簽章、未公證。詳見[測試與限制](docs/PROGRESS.md)。

### v1.1.1 正式版

| 下載 | 系統 | 解壓後 |
|---|---|---|
| [**Windows x64 · 64.4 MB**](https://raw.githubusercontent.com/ZnPlay/SaltWind/a36ec67310dfebb8546fc0f24104cbf5e3d54744/players/v1.1.1/Saltwind-Windows-x64.zip) | Windows 10 或 11 | 雙擊 `Saltwind.exe`。保留同目錄的 `Saltwind.pck` |
| [**macOS Universal 2 · 85.7 MB**](https://raw.githubusercontent.com/ZnPlay/SaltWind/a36ec67310dfebb8546fc0f24104cbf5e3d54744/players/v1.1.1/Saltwind-macOS-Universal.zip) | macOS 13 以上，Apple Silicon 與 Intel | 開啟 `Saltwind.app` |
| [**v1.1.1 原始碼 ZIP**](https://github.com/ZnPlay/SaltWind/archive/refs/tags/v1.1.1.zip) | Godot 4.8 stable Standard | 匯入 `project.godot`，等匯入完成後按 F5 |

[1.1.1 發行說明](https://github.com/ZnPlay/SaltWind/releases/tag/v1.1.1) · [SHA-256](https://raw.githubusercontent.com/ZnPlay/SaltWind/a36ec67310dfebb8546fc0f24104cbf5e3d54744/players/v1.1.1/SHA256SUMS.txt) · [1.1.0 下載與比較](https://github.com/ZnPlay/SaltWind/releases/tag/v1.1.0)

玩家包內含引擎、遊戲資源、相容模式啟動器與授權聲明。完整解壓至新資料夾即可離線遊玩，無需安裝 Godot。也可以從 [GitHub 檔案頁面](https://github.com/ZnPlay/SaltWind/tree/a36ec67310dfebb8546fc0f24104cbf5e3d54744/players/v1.1.1) 選擇對應的 ZIP，再按「Download raw file」。

開發者可下載 [main 最新原始碼](https://github.com/ZnPlay/SaltWind/archive/refs/heads/main.zip) 或 [1.2.0-dev 測試包對應的程式碼](https://github.com/ZnPlay/SaltWind/archive/91786275771dc1de4e570bf25af0187d57c131f7.zip)。

**發行狀態**　Windows 與 macOS 三檔原生實機效能皆待驗。Windows 未簽署。macOS 使用 ad hoc 簽章，尚未用 Developer ID 簽署或經 Apple 公證，Gatekeeper 可能阻擋首次開啟。受阻時可用原始專案在本機執行。

## 3 分鐘上手

以下操作以 `main` 為準。v1.1.1 固定 5 對 5，隊友為中等，拆除範圍仍是原本的據點圓圈。

1. 點「開始對戰」，選模式、陣營、AI 難度、隊友開關和主武器，再按「開始」。建議先試「團隊死鬥、反恐方、簡單、AR-30」。載入後有 3 秒倒數，可按 1 選 AR-30 或按 2 選 SR-5。
2. WASD 移動，滑鼠轉向。雷達上的金色箭頭是你，圓點和畫面中的藍色小箭頭是隊友。中間的白井必須繞行。
3. 按右鍵開鏡，停步約 0.1 秒讓散布收穩，再用左鍵打 2–3 發短點射。連發會讓槍口上揚，放開後逐漸回穩。移動、跳躍、腰射與長按連發會加大散布。蹲下可降低散布和後座力。打中對手有準星與聲音回饋，受擊會提示方向。
4. 彈匣未滿時按 R 換彈。切換武器會中斷換彈，完成後才會從備彈扣除實際補入的數量。來不及換彈可按 2 取出手槍。每人 100 HP，牆壁、貨箱、窯牆和隊友都會擋住子彈。友傷關閉。
5. 按 Tab 看比分和爆頭擊敗數，Esc 暫停。切換視窗會自動暫停，回到遊戲時點「繼續」。結算後可再戰、重新選擇對戰設定或回首頁。模式、陣營、難度、隊友開關和主武器會自動儲存。

| 武器 | 彈匣 ＋ 備彈 | 身體 | 頭部 | 換彈 | 操作 |
|---|---:|---:|---:|---:|---|
| AR-30 步槍 | 30 ＋ 90 | 25 | 100 | 1.90 秒 | 全自動，右鍵紅點瞄具 |
| SR-5 狙擊槍 | 5 ＋ 15 | 100 | 200 | 2.50 秒 | 左鍵單發，右鍵 10× 瞄準，射後自動拉栓 |
| P-12 手槍 | 12 ＋ 48 | 34 | 68 | 1.45 秒 | 左鍵單發，右鍵對齊照門與準星 |
| K-1 小刀 | — | 55 | 55 | — | 左鍵揮刀，距離 1.85 m 以內，有揮動時間 |

手持 **SR-5** 的水平移速是步槍的 **85%**，**P-12** 為 **108%**，**K-1** 為 **115%**。一般移動、慢走、蹲走與衝刺都受影響。接近轉角前要留出換回主武器的時間。

**橘色圓環**和頭盔撞擊聲代表子彈擊中頭部。擊敗紀錄、Tab 計分板和結算的「爆頭」只算最後一擊。手槍打頭再補一發身體可擊敗滿血對手，這種情況計為一般擊敗。小刀沒有頭部加成。角色的頭部判定會跟隨轉向和蹲姿，三種畫質都相同。

**跟槍時把準星留在目標上。** 玩家開火時，遊戲會用剛顯示的角色位置檢查射線。無須為子彈飛行時間預留距離。射擊仍會受移動散布、後座力、隊友和掩體影響。

### 每局選槍與戰場拾取

爆破每回合倒數、團隊死鬥開場和等待重生時都能重新選槍。倒數結束前可反覆改選。同一場內，沒按鍵就沿用上一次的選擇。另開新場或按「再戰」時，會先套用對戰設定裡的主武器。開戰後，1、2、3 恢復為主武器、手槍和小刀。有 AI 成員的隊伍各有一名 Bot 配備 SR-5。

靠近地上的槍，面向它並停下來，依提示按住 **F**。隊友和對手留下的裝備都能拿。多把槍靠在一起時，轉向要拿的那把，確認金色箭頭、槍名和數量。

| 目前裝備 | 按住 F | 結果 |
|---|---|---|
| 主武器或小刀，地上的主武器型號不同 | 3 秒 | 交換主武器。新槍保留原本的彈匣餘量和備彈，你的原槍留在原地 |
| 主武器或小刀，主武器同型號 | 5 秒 | 取走可用子彈補入備彈，最多補到上限。按 R 才會裝入彈匣 |
| 手槍 | 5 秒 | 補充 P-12 備彈，主武器不變 |

有效距離約 2 m，隔著牆無法拾取。放開 F、移動、跳躍、開鏡、射擊、換彈、切槍、操作裝置或出局都會中斷。下一次拾取前先放開 F。撿來的槍用到當前生命結束，重生會拿回倒數時選定的武器。

爆破每回合會清空地面裝備。死鬥的掉落物通常保留 60 秒，場上最多 24 份。正在拾取的裝備會保留到操作完成或中斷。

### 勝負與裝設

| 模式 | 如何取勝 |
|---|---|
| 團隊死鬥 | 每擊敗一人得 1 分。先得 50 分或 8 分鐘到時領先者勝，同分和局。出局 3 秒後重生，保護 1.5 秒，主動攻擊即解除。 |
| 爆破 | 每回合一命，先贏 5 回合。T 在 105 秒內進入 A 或 B 半徑 6 m 的圈，在想放置的位置站穩，按住 E 3 秒安裝。CT 必須在 35 秒內靠近實際裝置至 1.6 m 內，按住 E 5 秒解除。 |

裝置啟動時開始每秒響一次。剩 10 秒時每秒兩次，剩 3 秒時每秒四次。解除成功會停下倒數並播放兩短聲與關機聲。

爆破的互動進度屬於個人。放開 E、離開操作範圍、移動、改做其他動作或出局都會中止。啟動前 T 全員出局或逾時由 CT 勝，只有 CT 全員出局則由 T 勝。啟動後就算 T 全員出局，倒數仍會繼續。CT 成功解除才獲勝，倒數結束或 CT 全員出局由 T 勝。每回合結束後有 4 秒查看勝因。

藍釉水塔下的 **A 區** 有木箱，陶窯旁的 **B 區** 有磚牆。兩區都有可完全遮身的掩體和能蹲下躲避、起身反擊的矮牆。站穩後可以蹲著操作。裝置會留在安裝者腳下，金色標記會移到該處。解除時會計算高度差，箱角和斜坡都能擋住操作。若裝置在圈邊，站在圈外也能靠近解除。若裝置在箱頂，可以沿後方坡道上裝卸平台，再跳到箱頂。CT 隊友也能沿這條路線回防。

### 白井市集的側路

- **西廊到 A 點**　沿藍綠布料進入織坊露臺。從兩側坡道上高台觀察通道，或走低處繞箱，轉進中庭北面。
- **西廊到 B 點**　往赭紅布料的染坊貨場走。高台可看守出入口，走下坡後可從南巷壓向 B 點，也能轉回中庭。
- **東廊回防**　北秤房通往 A，南窯廊通往 B。窗下有矮牆，先蹲下再起身觀察。穿越中庭時留意兩側射擊窗，中央白井和鹽磚可擋住部分射線。

### AI 難度

雙方 Bot 共用你選的難度，通報各自獨立。舊設定首次升級時會保留隊友。

| 等級 | 可觀察到的行為 |
|---|---|
| 簡單 | 索敵後需要較長時間反應，近距離仍有威脅。 |
| 中等 | 槍法比簡單更穩。 |
| 困難 | 開局分路，會在掩體旁守點、交替短連射與側移，根據目擊報告轉防。 |
| 專家 | 反應更快、會更積極跟槍瞄頭，縮短連射間隔，靠隊友的目擊資訊支援。 |

通報有延遲且會過期。隊友能提示最後位置，Bot 仍須自己看到目標才會進入射擊狀態。四級都使用相同血量、武器傷害和移動上限。

### 操作與開鏡

| 功能 | 預設鍵鼠 |
|---|---|
| 移動、轉向 | W A S D、滑鼠 |
| 向前衝刺、慢走、蹲下、跳躍 | W ＋ 按住 Shift、按住 Ctrl、按住 C、Space |
| 倒數時選 AR-30、SR-5 | 1、2，以畫面標示的綁定為準 |
| 換槍或補充備彈 | 靠近裝備，停下按住 F |
| 射擊或揮刀、換彈 | 左鍵、R |
| 主武器、手槍、小刀 | 1、2、3，亦可用滾輪輪換 |
| 開鏡瞄準 | 右鍵切換，可改成按住開鏡 |
| 爆破互動 | 在目標區內停下，按住 E |
| 切換觀戰隊友 | 爆破出局後按 ← 或 → |
| 記分板、暫停 | 按住 Tab、Esc |

**衝刺時會放低槍口，步幅變大，敵人也能在更遠處聽到你。** 轉為側移、後退、蹲下或開鏡就會退出衝刺。想安靜靠近目標，可按住 Ctrl 慢走。舊版使用預設 Shift 慢走且 Ctrl 未被佔用時，會自動改成 Ctrl。自訂配置以「設定 → 按鍵配置」為準。

「設定 → 開鏡瞄準」可調整開鏡方式與滑鼠靈敏度。預設比例為一般視角的 68%，狙擊鏡再乘 0.184，方便微調。腰射 FOV 為 75°，開鏡後步槍 48°、狙擊槍約 8.776°、手槍 56°。SR-5 拉栓時仍按著右鍵，或維持切換式開鏡，就會自動回鏡。拉栓途中按 R 會在閉鎖後開始換彈。換彈、切槍、操作目標、暫停與出局時會退出開鏡。小刀沒有開鏡功能。

「設定 → 按鍵配置」點選欄位後，按新鍵或滑鼠按鈕。Esc 可取消改鍵，完成後按「套用設定」。還可調整垂直反轉、音量、全螢幕、3D 解析度和畫質。恢復預設不會改變上次開局的選擇。

## 畫質與啟動問題

| 畫質 | 適用情境 | 自動 3D 上限，16:9 | 主要差別 |
|---|---|---:|---|
| 低　流暢 | 文書機、內顯，建議先試 | 960 × 540 | 簡化手套和人物、基本街景、固定日照與接觸陰影 |
| 中　均衡 | 一般電腦 | 1600 × 900 | 加細衣袖和手套、加入陽台、近景動態陰影與法線貼圖，Mobile 加上 FXAA |
| 高　精細 | 顯示卡與記憶體有餘裕 | 2560 × 1440 | 更細的角色裝備、百葉窗、遮陽架、掛毯和盆栽，動態陰影和 2× MSAA |

- 「設定 → 操作與畫面」可在主選單或暫停時切換畫質，選好後按「套用設定」。三檔的遊戲規則、Bot 人數、命中判定完全相同。選擇建議尚待原生 Windows 和 Mac 顯示卡驗收。
- 預設視窗為 1280 × 720。自動模式依視窗像素與畫質決定比例，不會放大小視窗，也不會降低文字或準星的解析度。低檔自動在持續掉幀時可降至約 864 × 486、768 × 432。幀時間穩定且有餘裕後逐級恢復。中、高檔自動只在設定或視窗變動時調整。關閉「自動」可自行設定 50–100%。既有玩家的手動比例和自訂按鍵會保留。
- 開發版的高畫質 OpenGL 使用單區 38 m 動態陰影。Vulkan、Metal 保留 52 m 雙區陰影。實際幀時間需在對應硬體上量測。
- 若移動不順，先選「低」和「自動」。仍不順時可將視窗調為 1280 × 720 並手動選 50%。4K 視窗的手動 50% 仍有 1920 × 1080，比低檔自動比例更吃效能。
- Windows 預設 Mobile / Vulkan。舊顯示卡可試同目錄的 `Compatibility.cmd`。macOS 預設 Mobile / Metal，Intel Mac 可先試 `Compatibility.command`。兩者均選用 `gl_compatibility`。
- 效能量測工具放在原始碼的 `tools/`。請依[實機量測指引](docs/PERFORMANCE.md)執行。一般遊玩不需要安裝這些工具。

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
| `test` | 匯入、正負退出碼、操作、選槍、拾取、武器、爆頭、移動與衝刺、地圖、Bot 戰術、規則、觀戰、時鐘、重開、ADS、拉栓、手套、步態、材質、彈道、音效與採樣路徑 |
| `build` | 匯入、雙平台 Release 匯出、檢查及打包 |
| `all` | 預設值，依序測試與建置 |
| `package` | 沿用原始匯出包，加入相容模式啟動器、素材來源及授權聲明 |
| `source` | 封裝專案、工具、測試、文件和素材 |

長時間的 288 場對局另跑 `python3 tools/matches.py --workers 4 --resume`。測試紀錄在 `build/reports/`，原始匯出在 `build/windows/` 和 `build/macos/Saltwind.zip`。Windows 建置時保留這份 Mac 原始 ZIP。請在 macOS 或 Linux 使用 `package` 封裝最後的 Universal 2 玩家包，以保留 Unix 權限。在 macOS 還會執行 `lipo` 和 `codesign` 檢查。

### 素材與地圖

地圖、LightmapGI、角色網格、材質、音效和字型都已隨專案附上。一般匯出不需下載原始照片或重新烘焙。修改模型或地圖時，請依[素材重建說明](docs/ART.md)更新對應檔案。地圖座標以 `data/maps/whitewell.json` 為準。

[開發計畫](Saltwind-Plan.md) · [開發進度與最近兩版報告](docs/PROGRESS.md) · [動作與畫面檢查](docs/VISUALS.md) · [武器與 Bot 平衡](docs/BALANCE.md) · [素材來源](assets/SOURCES.csv) · [授權全文](assets/licenses)

由 [ZnPlay](https://github.com/ZnPlay) 維護。只需要最新版本時，可使用淺層複製，避免下載過去的測試附件及玩家包。

```sh
git clone --depth 1 https://github.com/ZnPlay/SaltWind.git
```
