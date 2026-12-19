# 《鹽風》1.0.0　驗證紀錄

[啟動與操作](../README.md) · [效能數據與實機門檻](PERFORMANCE.md) · [進度](PROGRESS.md) · [0.10.0 的功能與平衡測試](V10-QA.md)

本次先驗證低配置，再比較中、高配置。所有軟體測試在 Linux x86_64 執行。Windows 的程式以 Wine 執行。Mac 玩家包可以檢查檔案、雙架構、簽章資料及 PCK。在 Linux 上載入這份 PCK 時使用相同版本的 Linux Release 匯出範本。**兩平台各三檔的原生實機結果皆待驗。**

## 怎麼判讀

| 檢查方式 | 可以確認 | 仍需另外驗證 |
|---|---|---|
| Godot 4.8 Standard 的 headless 測試 | 對戰、碰撞、槍械、AI、導航、切換設定與動作狀態 | 原生繪圖、輸入延遲、音效聽感 |
| 固定時間步的畫面與骨架對照 | 相同時刻的物件、姿勢、介面和繪製負載 | 即時 FPS、顯示器上的幀時間 |
| Release 固定路線，實際開窗 | 同一虛擬機的相對負載、卡頓、有效路線、模擬速度 | 實體顯示卡、Metal、原生驅動、熱降頻 |
| 匯出檔案與雜湊 | 玩家包內容、架構、共用資料與下載完整性 | SmartScreen、Gatekeeper、下載後首次啟動 |

## 自動回歸

| 環境 | 執行結果 | 檢查紀錄 |
|---|---|---|
| Linux 4.8 Standard，headless | 20 組、749 項全部通過 | [逐項日誌](evidence/v100/linux) |
| Windows 4.8 Standard，Wine 10、headless | 20 組、749 項全部通過 | [逐項日誌](evidence/v100/win-wine) |
| Python 標準函式庫 | 5 組通過。包含錯誤硬體、重複幀資料、錯誤時間步與超標案例 | [測試程式](../tests/test_frames.py) |

[逐組核對](evidence/v100/checks.txt)確認兩個編輯器每組的檢查名稱和順序一致。兩邊另有 4 組故意觸發失敗、空組、無效參數與逾時，分別回傳 1、3、2、124，均符合預期且未計入 749 項。

- 30／60／120 FPS 上限跑相同 300 個物理步，兩邊六次位移都是 27.500050 m。阻擋測試每邊 1,824 次，最慢 175 tick，停滯重試 0 次。連續 20 次離開對戰回主選單，節點數維持 23。
- 每邊包含 41 項爆頭、38 項 ADS、80 項手勢、136 項場景與動作、61 項戰術和 28 項效能設定測試。低檔涵蓋單一尖峰、穩定 30 Hz、不足時降檔、負載下降後分段復原與暫停重設。

## 匯出與啟動器檢查

**分發狀態**　v1.0.0 的兩個 ZIP 為公開測試包，Windows 未簽署，Mac 只有 ad hoc 簽章，尚未完成 Developer ID 簽署和 Apple 公證。亦可使用[原始專案及本機建置腳本](../README.md#從原始碼啟動與重建)。

更新舊標籤的連結後重新封裝，逐檔確認只有 README.md 的內容變更，兩個執行檔、簽章資料、PCK 和所有權限維持一致。下表為最終 ZIP 的校驗值。

以相同 Git 來源乾淨匯入，Godot 4.8.stable.official.6b1d9928d、官方標準版 Export Templates。Windows 包含 18 個檔案，macOS 包含 22 個。驗證 ZIP 的 CRC、路徑、執行權限、每個解壓檔的雜湊及兩份 PCK 內 277 個項目的長度與摘要。兩個 PCK 完全一致，與 0.10.0 相比，264 個項目位元相同，新增低檔自動比例腳本及 remap，既有 `assets/` 沒有變化。

| 檔案 | SHA-256 |
|---|---|
| [Windows x64](https://raw.githubusercontent.com/ZnPlay/saltwind/v1.0.0/players/Saltwind-Windows-x64.zip) | `6a6d0a320469fa5653727175f9aa3626cef7eb11bdc6bb4a7ea882590ae2baff` |
| [macOS Universal 2](https://raw.githubusercontent.com/ZnPlay/saltwind/v1.0.0/players/Saltwind-macOS-Universal.zip) | `49f52be46aabe004fac371ba7f4970feff1779d256fc9e74fff1c900ce7b462f` |
| 兩平台的 `Saltwind.pck` | `5a1c517d14594e29a829b3e07e56328e8f37e16fc27c2b4153a3f623c7fd925c` |

- [封裝檢查](evidence/v100/packages/packages.txt) · [執行檔相依項](evidence/v100/packages/deps.txt) · [PCK 項目表](evidence/v100/packages/pck-files.txt)。Windows 檢查 x64 PE、直接匯入和獨立 PCK。macOS 檢查最低 OS 版本、雙架構 Mach-O、CodeResources 與 ad hoc CodeDirectory 的 SHA-1 及 SHA-256。arm64 包含 17,049 頁，x86_64 包含 18,917 頁。Linux 端逐頁驗證，不代表通過 Gatekeeper。
- 以兩包內原始啟動腳本配合 Linux 測試環境的啟動轉接程式，跑[18 輪整合快測](evidence/v100/launchers.csv)。PowerShell 調用 Wine 下的 Windows 程式。Bash 分別走 Intel 與 Apple Silicon 的選項選擇，執行 Linux Release 範本及 Mac 包的 PCK，後者使用 Vulkan 模擬 Mobile 設定，未執行 Metal。三檔兩模式的視窗、內部解析度、批次資料夾及 CSV／JSON 配對都正確。423 筆幀間隔全部可重算，18 輪快測都會被正式檢查器拒收。
- [時間步檢查](evidence/v100/clock.csv)在 Linux Release 範本實測。正常測試兩版都完成。從引擎參數指定 `--fixed-fps 30` 時，0.10.0 仍記為完成，1.0.0 記為不合格並回傳 5。即使畫面正常顯示，固定步長回放仍無法作原生效能驗收。
- Wine 10 的視窗啟動記有 `CreateDispatcherQueueController` 回傳 `0x80004001`、SDR 白階與執行緒偏好設定訊息。測試用 PowerShell 在 Linux 也無法取得 Windows 電源狀態，記為 unknown。這些現象保留在相容環境紀錄中，待原生確認。

## 離線玩家操作

使用已解壓的 Windows 程式和 Mac 包內的 PCK，後者搭配 Linux Release 範本。每輪使用獨立的本機設定，在 Xvfb 開 1280 × 720 視窗，用鍵盤與滑鼠事件操作。阻止遊戲程序新建對外網路 socket，保留本機視窗通訊。所有測試使用 Dummy 音訊，未檢驗實體輸出。完整操作都從「低、自動」開始，確認 ADS 與退鏡、Tab 計分板、失焦自動暫停、等待十秒、繼續、結算、再戰十人、返回主選單與正常離開。

| 實際執行環境 | 玩法與玩家陣營 | 結算畫面，CT 比 T | 再戰 |
|---|---|---|---|
| [Windows／Wine，OpenGL](evidence/v100/input/play-wgl.txt) | 中等死鬥 CT | [49 比 50](evidence/v100/input/play-wgl-result-01.png) | [十人](evidence/v100/input/play-wgl-ten-01.png) |
| [Windows／Wine，Vulkan](evidence/v100/input/play-wvk.txt) | 困難爆破 T | [5 比 0，目標解除](evidence/v100/input/play-wvk-result-01.png) | [十人](evidence/v100/input/play-wvk-ten-01.png) |
| [Linux，OpenGL](evidence/v100/input/play-lgl.txt) | 中等爆破 CT | [1 比 5，倒數結束](evidence/v100/input/play-lgl-result-01.png) | [十人](evidence/v100/input/play-lgl-ten-01.png) |
| [Linux，Vulkan](evidence/v100/input/play-lvk.txt) | 中等死鬥 T | [44 比 50](evidence/v100/input/play-lvk-result-01.png) | [十人](evidence/v100/input/play-lvk-ten-01.png) |

這四場和額外的狙擊槍操作用來驗證[遊戲流程](evidence/v100/input/players.csv)。試玩腳本沒有扮演熟練射手，比分不適合用來判斷難度。Linux 兩場載入的是共用遊戲資料，無法由此推論 Mac 原生相容性。

### 狙擊槍換彈與切槍

首次對戰中，[換彈完成](evidence/v100/input/first-reloaded.jpg)後未能在 145 秒內確認手槍準星。[逾時畫面](evidence/v100/input/first-timeout.png)已換到另一個出生點，備彈也恢復為 15。重生會重設武器，原始記錄不足以判定切換當下的狀態。這次逾時單獨列出。

- 同一份 Windows 玩家包、相同設定[再測](evidence/v100/input/snipe-wgl-b.txt)。狙擊槍從 5 發打到 4 發，換回 5 發。手槍從 12 發打到 11 發，換彈途中切刀，切回手槍仍為 11 發，最後可再切回狙擊槍。
- [練習場切換腳本](evidence/v100/switch_path.gd)透過實際 InputMap，在換彈完成前兩步、前一步、剛完成、後一步、後兩步送入 `2`，確認抽出手槍後再按 `1`。每個時間點改變 8 次起始步數。過早切換會中斷補彈，完成後才轉移，總彈數始終維持 19。使用兩個 Godot 編輯器分別載入同一個 Release PCK，在固定 15／30／60／120 FPS 下 [320 組均通過](evidence/v100/switch-path.jsonl)。直接嘗試用 Linux 匯出執行檔載入外部測試腳本時未取得結果，另以編輯器執行。這組測試不計入幀率驗收。

## 畫面、武器和角色動作

- [固定場景對照](PERFORMANCE.md#畫面和繪製成本)以兩版原始 PCK、同一版 Linux 編輯器及 Mesa 比較。3D 畫面 30／30 組像素相同，HUD 標記有局部差異。另以新 PCK 產生 Vulkan 1080p 和 OpenGL 720p 各 51 張遊戲與選單截圖，未見執行錯誤。Vulkan 的 51 張與打包前用同一視角擷取的 51 張 JPEG 位元完全相同。
- [呈現邊界回放](evidence/v100/pose_path.gd)使用有視窗的編輯器，建好遊戲攝影機、裝備和完整角色，但在這個姿勢檢查關閉 3D 光柵化。每版各兩種模式、三檔畫質、15／30／60 FPS 固定呈現頻率，跑到首個至少 2,400 tick 的畫面。15 FPS 為第 2,402 tick，其餘為 2,400。每版共 25,206 幀、43,212 tick、1,494 次射擊、2,400 個換彈畫面。低檔有 266 次從身後回到更新範圍。
- [18 對回放](evidence/v100/poses.csv)的攝影機、視角、槍鏡、彈匣、槍機、雙手、槍口、各 Bot 的生命值與命中區等狀態摘要都一致。彈匣在歸位時有浮點正零和負零的位元差，統一精確零向量的符號後比較。共 176,146 個需呈現的角色樣本，其全身骨架的逐幀序列摘要均相同。另有 [30 對 9 人骨架負載測試](PERFORMANCE.md#動作和模擬成本)確認最終姿勢。

[另四場完整對戰的動作檢查](evidence/v100/live-poses.jsonl)把九名 Bot 的實際骨架放回 headless 測試，沿用 [live_pose.gd](evidence/v10/live_pose.gd)，抽樣 214,301 個姿勢，含 186,476 筆移動、1,733 筆斜坡。無效姿勢與 `head_out` 計數均為 0。除版本識別摘要以外，四場的對戰與動作欄位均與 [0.10.0](evidence/v10/poses-final.jsonl)一致。

### 射擊、移動追蹤與手套

Linux 與 Windows（Wine）兩個編輯器各自載入相同的 Release PCK，重跑下表。前三組輸出逐位元比對 0.10.0 的 CSV，兩邊均一致。檢查分項與 SHA-256 可見[量測摘要](evidence/v100/probes.txt)。

| 檢查 | 每個編輯器的數量 | 內容與判定 |
|---|---:|---|
| [瞄準、停步與首發](evidence/v10/sight_window.gd) | 59,904 發 | 8、16、28 m，[舊版 CSV](evidence/v10/sight-window.csv) 全部相同 |
| [連發後補射](evidence/v10/follow_up.gd) | 40,960 組 | AR-30、SR-5、P-12 的時機與分布，[舊版 CSV](evidence/v10/follow-up.csv) 全部相同 |
| [橫移頭部追蹤](evidence/v10/tracking.gd) | 34,560 筆 | 三檔合計，使用動態關節和實際命中區，[舊版 CSV](evidence/v10/tracking.csv) 全部相同 |
| [雙手與動作](evidence/v10/glove_path.gd) | 5,127 個姿勢，3,235,280 個三角形 | 三檔、四種武器、一般與超寬視角，異常數為 0 |

中高檔 P-12 換彈第 26 步的最近距離，Windows 與 Linux 最大差異約 0.0000031 mm。用同一個 Windows 編輯器回測 0.10.0，確認兩版本在各自編輯器的手套輸出逐項相同。原生顯示、輸入延遲與真人手感另驗。

## 十人完整對局

使用兩個 Godot 4.8 編輯器，以 headless 固定 60 Hz 推進。每邊各 288 場，涵蓋 48 場一般對戰與 120 對同種子交換陣營的難度比較。每場都檢查十人、唯一結算訊號、比分、回合數、命中和爆頭計數。這組測試記錄遊戲邏輯，不含每幀的視覺輸出。

| 執行環境 | 場數 | 物理步 | 射擊 | 命中 | 爆頭擊敗 | 出界回復 |
|---|---:|---:|---:|---:|---:|---:|
| [Linux](evidence/v100/matches-linux.jsonl) | [288](evidence/v100/matches-linux.txt) | 2,333,597 | 162,025 | 60,392 | 6,075 | 0 |
| [Windows／Wine](evidence/v100/matches-windows-wine.jsonl) | [288](evidence/v100/matches-windows-wine.txt) | 2,333,597 | 162,025 | 60,392 | 6,075 | 0 |

- [逐場比對](evidence/v100/match-comparison.txt)涵蓋全部欄位，這次兩份 JSONL 的 SHA-256 完全相同。各自與 0.10.0 比對時，去掉識別測試版本的 `signature` 欄位，其餘數值和事件全部一致。每邊 144 場爆破共 818 回合。A 點啟動 271 次、解除 100 次，B 點啟動 294 次、解除 106 次。
- 在交換陣營的組別中，兩模式各三組相鄰難度，較高難度一方每組取得 40／40 分。這代表相鄰級別的 AI 隊伍在本組種子上差距明顯。玩家對戰是否過難仍需真人試玩。

### 連續 30 分鐘離線遊玩

用解壓後的 Windows 程式與載入 Mac 玩家包 PCK 的 Linux 範本，在獨立視窗操作。兩組皆採低檔自動、1280 × 720、CT、中等對手與步槍，封鎖遊戲程序對外連線。開局確認 ADS、移動、裝彈和計分板。Alt+Tab 後核對自動暫停和 10 秒畫面不變，恢復後計時。持續在對戰中移動、開火、換彈，每場結束都選再戰並確認十人計分板，最後回首頁、正常離開。

| 路徑與模式 | 對戰時間 | 完成 | 對戰時 RSS 首次／最高／最後，MiB | 完整紀錄 |
|---|---:|---:|---:|---|
| Windows 程式，Wine／Vulkan 死鬥 | 1,950.4 秒 | 11 場 | 883.0／962.6／953.8 | [事件](evidence/v100/input/soak-wv.txt) · [各場](evidence/v100/input/soak-wv.json) · [結算](evidence/v100/input/soak-wv-result-last.png) · [再戰](evidence/v100/input/soak-wv-ten-last.png) |
| Linux 範本，OpenGL 爆破 | 2,015.2 秒 | 7 場 | 443.4／465.2／445.5 | [事件](evidence/v100/input/soak-lg.txt) · [各場](evidence/v100/input/soak-lg.json) · [結算](evidence/v100/input/soak-lg-result-last.png) · [再戰](evidence/v100/input/soak-lg-ten-last.png) |

這兩次都沒有崩潰或永久卡住，退出碼為 0。RSS 為遊戲程序取樣，包含軟體算圖記憶體。Wine 的末次讀值高於首次，單次長測無法排除持續增長，後續應在 Windows 原生環境追蹤。此處未執行 macOS 程式、Command+Tab 或實體 GPU。

## 實時渲染與低檔自動

- 兩個 Release 版本共 [252 輪](evidence/v100/FRAMES.md)，原始間隔逐筆重算通過。低、中檔皆走完路線。高檔有 16 輪 OpenGL 因模擬跟不上牆鐘時間而未完成，其中新版 8 輪。程式都輸出 JSON 和 CSV，回傳 5 的輪次保留且不計入成效比較。
- 另在兩個編輯器跑 [24 輪低檔自動實玩](PERFORMANCE.md#低檔自動實玩)。新的 12 輪全部在安全時機分兩段縮小 3D 畫面，保留指定 HUD 大小、九名 Bot 與正常武器操作。軟體算圖平均幀率仍低於 30 FPS。Windows、macOS 實機均未驗收。

## 重跑檢查

建置需 Godot 4.8-stable Standard、同一版官方 Export Templates 和 Python 3.9 以上。使用乾淨的專案資料夾。在 Windows 亦可使用 `tools/verify.ps1`。原生效能測試請使用玩家包內的啟動器，[量測指引](PERFORMANCE.md#在實機執行)列有完整命令及解析度。

```sh
bash tools/verify.sh all
python3 tools/matches.py --workers 3
python3 tools/matches.py --check build/reports/matches/matches-42001.jsonl
```

- `tools/verify.sh test` 只做匯入和回歸測試。`all` 另匯出兩個 Release，掃描 PCK、檢查 ZIP，並保留 `build/reports/`。
- `tools/matches.py` 以十名 AI 實際推進每個物理步，涵蓋兩模式、兩方、四級難度及交換陣營的對局。每次重測請用空的測試目錄。中斷後才加 `--resume`。
- 比較原生畫面時，請另外記錄首局進場、首次開鏡、首次射擊與切換偏好設定時的卡頓。正式量測和真人試玩的紀錄應分開。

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
| [參考機效能](PERFORMANCE.md)，每模式至少 3 次 | Iris Xe、GTX 1650、高檔獨顯待驗 | M1、中高檔待驗 | Iris Plus、中高檔待驗 |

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
