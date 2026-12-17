# 鹽風 0.7.1　M4–M7 驗證紀錄

**Godot 4.8.stable.official.6b1d9928d Standard　｜　whitewell_v1　｜　起始 seed 42001**

## 哪些環境已驗證

**0.7.1 為 M7 交付候選版，原生硬體驗收仍待進行。** 可在白井市集從兩種模式、兩個陣營和四級難度中選擇，並以切換或按住方式使用 ADS。本版處理了首批 0.7.0 中出現的 Bot 轉角停滯，以及 0.7.1 第一輪測試發現的回合結束提示問題。

| 範圍 | 已取得的結果 | 仍缺的驗證 |
|---|---|---|
| 遊戲規則和行為 | Godot 4.8 Linux 與 Windows 編輯器各完成 347 項檢查、4 項退出碼檢查和 288 場自動對局，涵蓋 R01–R11 | 真人操作時的難度落差及長期勝率 |
| Windows x64 Release | Wine 10 下完成 23 場斷網對局和再戰、兩段超過 30 分鐘的連玩、視窗及輸入檢查、[28 輪基本測量與 8 輪對照](M71-PERFORMANCE.md) | Windows 10、11 原生機器的顯示、音效、幀率、輸入與簽署 |
| macOS Universal 2 Release | 解壓、雙架構、權限、PCK 內容和 ad hoc 簽章資料均已核對 | Apple Silicon、Intel Mac 實際啟動和遊玩，Developer ID 簽署、公證與 Gatekeeper |

所有 Wine 測試都在 Debian 上執行。此處記錄的是已封存的 [0.7.1 原始碼](https://github.com/ZnPlay/saltwind/tree/v0.7.1)及當時的試玩包。現有玩家包請見[下載頁](https://github.com/ZnPlay/saltwind/releases)。下文註明哪些紀錄來自先前候選包，哪些直接來自更新後的檔案。

舊版 M3 另有[原始報告](M3-QA.md)與[灰盒量測](M3-PERFORMANCE.md)。使用者曾親自確認 M3 可玩，未指定機種。[0.7.0 首批試玩報告](https://github.com/ZnPlay/saltwind/blob/v0.7.0/docs/QA.md)記錄當時長測發現的轉角問題，下列結果以修正版為主。

## 乾淨重建與規則

由乾淨的候選版原始碼建立新目錄，使用官方 4.8 stable Standard 編輯器及同版 Export Templates。遊戲、測試與匯出設定對應 [0ea5a0d](https://github.com/ZnPlay/saltwind/commit/0ea5a0da111778d1f6a893b46e54b991aa76b76e) 的內容。用下列兩組環境獨立匯入、測試和匯出。

| 建置環境 | 檢查與結果 | 輸出 |
|---|---|---|
| Debian 13 x86_64，Godot Linux | [347 項通過](evidence/m71/linux-final)，另 4 項退出碼正確 | [Windows 與 macOS Release](evidence/m71/linux-final/packages.txt)，用於交付 |
| Debian 13，Wine 10，Godot Windows x64 | [347 項通過](evidence/m71/windows-final)，另 4 項退出碼正確 | [兩份交叉匯出](evidence/m71/windows-final/packages.txt)，供比對 |

- 每次建置中兩平台的 PCK 均完全相同。[179 項封包明細](evidence/m71/linux-final/pck-files.txt)逐一核對長度和 MD5。一併查核 JSON、素材清單與授權全文。另製作 [4 份標頭或資料損毀的測試包](evidence/m71/linux-final/damaged.txt)，全部遭到拒絕。公布的玩家包以 SHA-256 供下載後核對。
- [跨編輯器比較](evidence/m71/windows-final/comparison.txt)顯示 176 項逐位元組相同，另外 3 項差異為 31 個類別與 46 個 UID 的快取順序，以及主場景匯出資料 4 bytes。兩邊的類別屬性、UID 和路徑都相符。所有遊戲腳本、資料、白井市集場景、圖像、音效和授權完全一致。重建時請核對內容，時間戳記、簽章與封裝雜湊可能變動。
- 將兩份玩家包解壓到含繁體中文及空白的路徑，檢查 Windows PE x64、Mac 兩種 Mach-O、Info.plist、啟動權限、相容模式、授權及[靜態相依項目](evidence/m71/linux-final/deps.txt)。Mac 的 ad hoc 簽章以程式核對 CodeResources、arm64 的 17,049 個頁面和 x86_64 的 18,917 個頁面，各含 SHA-1 和 SHA-256。此步驟仍需在 Mac 上重驗 Gatekeeper 政策。
- [啟動參數及門檻工具](evidence/m71/input/launcher-check.txt)在 Linux 用 Bash 和 PowerShell 測試替身驗證傳參。效能檢查工具接受 4 組符合目標的合成數據，拒絕 32 組不合條件或低於目標的數據。這項測試未代替實際量測。
- 從 GitHub 重新下載 [Windows 及 Mac 的兩個 ZIP](evidence/m71/linux-final/public-packages.txt)。逐項比對乾淨建置時解壓的檔案和公開版。Windows 的 14 項和 Mac 的 18 項在內容和權限上都一致。兩個 ZIP 與測試過的檔案逐位元組相同，可用[下載清單](https://raw.githubusercontent.com/ZnPlay/saltwind/downloads-v0.7.1/SHA256SUMS.txt)的 SHA-256 核對。
- [Windows 批次腳本](evidence/m71/input/windows-batch.txt)另用 Wine 10 的 `cmd.exe` 從中文及空白路徑啟動 GitHub 下載的 `Benchmark.cmd`。用獨立的 Godot 小程式記錄傳入參數、實際視窗及 VSync。兩種模式各啟動 3 次，皆收到指定模式、seed、低畫質及 1280 × 720、VSync 關閉。無效模式回傳 2，模擬量測失敗時只跑 1 次並回傳 1。這項測試只驗證啟動與錯誤處理。
- 在 Linux 用 Git 的 `core.autocrlf=true` 測試原始碼下載。[修正前的 clone](evidence/m71/checkout.txt) 將地圖換行轉為 CRLF，引起雜湊檢查失敗。加入 `.gitattributes` 後再 clone，地圖保持 LF、Windows 腳本保持 CRLF。執行 `navigation` 和 `rounds` 通過，另比對當時原始碼 ZIP 內 556 個檔案。此項與原生 Windows 實機驗收分開。
- [Mac 下載包交叉檢查](evidence/m71/input/mac-launchers.txt)以 LLVM 19.1.7 分別載入 arm64 和 x86_64 的 Mach-O。另自包含中文及空格的路徑，以 Linux sh、Bash 及測試替身執行公開版 `Compatibility.command` 和 `Benchmark.command`。檢查指定架構、外接電源／電池／狀態不明、兩種模式和各跑三輪的所有組合。此處只測腳本傳參、權限與失敗處理。Mac 原生驗證項目另列於頁尾。

```sh
godot --version
godot --headless --path . --import
bash tools/verify.sh all
python3 tools/matches.py --workers 4 --resume
```

`verify.ps1` 與 `verify.sh` 共用 `tools/verify.py`。Windows 建置時請另在 macOS 或 Linux 執行 `package` 封裝 Mac 玩家包。單一測試可使用 `godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=demolition --seed=42001`。移動上限測試使用 `--disable-vsync --max-fps 30`、`60`、`120`，不使用固定 FPS。headless 結果只驗證規則與資料。

[Linux 完整測試輸出](evidence/m71/linux-final)包括 16 組、347 項成功檢查。各組都回傳 0。下表的 4 組負向測試不計入 347 項。

| 類別 | 正向測試組與成功項數 |
|---|---|
| 介面與操作 | [smoke 42](evidence/m71/linux-final/smoke.txt)、[controller 28](evidence/m71/linux-final/controller.txt)、[ADS 30](evidence/m71/linux-final/ads.txt) |
| 遊戲時鐘與規則 | [rules 37](evidence/m71/linux-final/rules.txt)、[clock 4](evidence/m71/linux-final/clock.txt)、[demolition 62](evidence/m71/linux-final/demolition.txt)、[rounds 8](evidence/m71/linux-final/rounds.txt) |
| 地圖與 Bot | [navigation 43](evidence/m71/linux-final/navigation.txt)、[obstruction 13](evidence/m71/linux-final/obstruction.txt)、[bots 32](evidence/m71/linux-final/bots.txt) |
| 移動上限 | [30 FPS 2](evidence/m71/linux-final/movement-30.txt)、[60 FPS 2](evidence/m71/linux-final/movement-60.txt)、[120 FPS 2](evidence/m71/linux-final/movement-120.txt) |
| 重開與呈現 | [transitions 3](evidence/m71/linux-final/transitions.txt)、[presentation 31](evidence/m71/linux-final/presentation.txt)、[benchmark 8](evidence/m71/linux-final/benchmark.txt) |
| 驗證失敗處理 | [刻意失敗 1](evidence/m71/linux-final/self_fail.txt)、[無案例 3](evidence/m71/linux-final/self_empty.txt)、[無效參數 2](evidence/m71/linux-final/invalid.txt)、[逾時 124](evidence/m71/linux-final/self_timeout.txt) 各回傳所列退出碼 |

### 計畫第 10 節

| 編號 | 檢查重點 | 測試 |
|---|---|---|
| R01 | 49 比 49 同步加分，50 比 50 和局，只提交一次 | [rules](evidence/m71/linux-final/rules.txt) |
| R02 | 重複事件與跨越終場的重生，不重複計分且不再重生 | [rules](evidence/m71/linux-final/rules.txt) |
| R03 | 啟動剛好在截止步得到完整 2,100 tick，晚一步則逾時 | [demolition](evidence/m71/linux-final/demolition.txt) |
| R04 | 解除準時、晚一步、完成當步出局，只有準時且存活者成功 | [demolition](evidence/m71/linux-final/demolition.txt) |
| R05 | 啟動前後雙方同時全員出局，以及已啟動、只有 T 全員出局 | [demolition](evidence/m71/linux-final/demolition.txt) |
| R06 | 同時完成 A 和 B、放鍵、離圈、指定成員出局及 Bot 接手 | [demolition](evidence/m71/linux-final/demolition.txt) |
| R07 | 第九回合先達五勝，阻止第十回合 | [demolition](evidence/m71/linux-final/demolition.txt) |
| R08 | 準備、互動、倒數和重生等待暫停各 600 個模擬步，檢查時鐘、恢復與輸入 | [controller](evidence/m71/linux-final/controller.txt) · [demolition](evidence/m71/linux-final/demolition.txt) · [rules](evidence/m71/linux-final/rules.txt) |
| R09 | 四級反應、遮蔽、記憶過期、路徑失效、換目標、轉角與迎面通行 | [bots](evidence/m71/linux-final/bots.txt) · [navigation](evidence/m71/linux-final/navigation.txt) · [obstruction](evidence/m71/linux-final/obstruction.txt) |
| R10 | 交錯模式、重開、回首頁 20 次，檢查角色、有效訊號、計時器、節點及記憶體 | [transitions](evidence/m71/linux-final/transitions.txt) |
| R11 | 105 秒截止步僅 CT 全員出局，全滅判定在超時之前 | [demolition](evidence/m71/linux-final/demolition.txt) |

- 三種 FPS 上限的 300 個物理步都走了 27.500050 m，組間差 0%。導航實走 20 條路徑，最慢 13.583 秒。開場 25 對眼高視線都被阻擋。死鬥禁用得分的測試跑完 28,800 tick，和局只結算一次，結算後再等 200 tick 沒有重生或推進。
- 首次有效偵測後，每級 100 次反應延遲，依序為 33–45、21–30、14–20、9–13 tick，中位數 38、25、17、11 tick。進入視野到排程偵測另需 0–5 tick。每級均驗證靜音遮蔽與記憶過期。
- 交錯開局 20 次，每次回首頁節點都是 24。第 3 次到第 20 次的 Godot 靜態記憶體，[Linux](evidence/m71/linux-final/transitions.txt) 從 141,103,913 升到 141,109,541 bytes，[Windows 版編輯器](evidence/m71/windows-final/transitions.txt)從 140,834,961 升到 140,840,589 bytes。兩者都增加 5,628 bytes，低於 2 MiB 門檻。玩家包長時間試跑另外記錄程序的 RSS。
- [爆破雙陣營流程](evidence/m71/linux-final/rounds.txt)將玩家欄位交由中等 Bot 操作，9 名 Bot 同樣參與。CT 場採 seed 42001，T 場採 42002。CT 玩家場的 CT–T 為 4–5，T 玩家場為 5–0。這是固定 seed 的流程測試，用其他樣本觀察平衡。
- 新增的 [obstruction](evidence/m71/linux-final/obstruction.txt) 以實體角色檢查迎面交會，並在兩個出生區共 12 個轉角各放置 152 組站位。共 1,824 次通行，最慢 161 個物理步（2.683 秒），沒有觸發停滯重查。另測[其他角度](evidence/m71/corner-angles.txt) 594 次及[隨機偏移](evidence/m71/corner-jitter.txt) 1,627 次。可在匯入後用 `godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=obstruction` 重跑固定站位。

### 完整對局與難度

正常規則下，每場 1 個玩家欄位與 9 名 Bot。批次測試由程式操作玩家欄位。前 48 場為 2 模式 × 2 陣營 × 4 難度 × 3 個 seed，玩家欄位和 4 名隊友皆為中等。其餘 240 場的兩隊各使用同一難度，每組相鄰難度及模式以相同 20 個 seed 各交換一次陣營。高一級的隊伍勝 1 分、和 0.5 分、負 0 分。

兩次執行使用相同的 288 組條件。跨系統重跑用於檢查結果是否穩定，分析勝率時只計一組樣本。

| 執行環境 | 整場結果 | 檢查 |
|---|---|---|
| Godot Linux | [288 / 288 場，29 分 15 秒](evidence/m71/matches-42001.jsonl) | [配對、分數](evidence/m71/matches.txt) · [逐回合核對](evidence/m71/full-coverage.txt) |
| Godot Windows x64，Wine 10 | [288 / 288 場，26 分 22 秒](evidence/m71/windows-matches-42001.jsonl) | [配對、分數](evidence/m71/windows-matches.txt) · [逐回合核對](evidence/m71/windows-full-coverage.txt) |

Linux 的完整模擬以 [6dd433e](https://github.com/ZnPlay/saltwind/commit/6dd433ee1fa8fa35aa97ee5ab2bc46fb58f9ca34) 執行。隨後的 HUD 修正沒有更動 `game/`、`data/` 或 `tests/matches.gd`。在修正版本上以 `--resume` [重新核對全部 36 批](evidence/m71/resume.txt)，模擬簽章和整併的 JSONL 都相同。Windows 編輯器以修正版獨立進行物理模擬。啟動用的 Python 程式在 Linux 執行，為 Wine 轉換日誌及回傳報表路徑。[逐欄比對](evidence/m71/cross-platform.txt)確認兩套編輯器各產生 288 筆新的對局紀錄，沒有重用任何批次。兩份整併檔的 SHA-256 一致。

下表列出前 48 場中玩家所屬隊伍的勝場數，兩次結果相同。每格共 3 場，使用 seed 42001、42002、42003。此處由中等 Bot 操作玩家，結果不能用來推估真人的勝率。

| 模式與玩家陣營 | 對簡單 | 對中等 | 對困難 | 對專家 |
|---|---:|---:|---:|---:|
| 死鬥 CT | 3 | 2 | 0 | 0 |
| 死鬥 T | 3 | 1 | 0 | 0 |
| 爆破 CT | 3 | 1 | 0 | 0 |
| 爆破 T | 3 | 0 | 0 | 0 |

接下來 240 場採 seed 42001–42020。高一級的隊伍每組各當 20 場 CT 和 20 場 T，目標為至少 24 / 40。各組[勝差與回合分布](evidence/m71/margins.txt)另列。

| 配對 | 死鬥得分 | 死鬥勝差中位數 | 爆破得分 | 爆破以 5 比 0 結束 |
|---|---:|---:|---:|---:|
| 中等對簡單 | 40 / 40 | 23 | 40 / 40 | 37 場 |
| 困難對中等 | 40 / 40 | 23 | 40 / 40 | 37 場 |
| 專家對困難 | 40 / 40 | 20 | 40 / 40 | 38 場 |

- 144 場死鬥都達到 50 分上限。[clock](evidence/m71/linux-final/clock.txt) 另跑滿 8 分鐘。144 場爆破共 740 回合，CT 贏 377 回合，T 贏 363 回合。A 啟動 100 次、B 啟動 195 次、CT 成功解除 130 次。任務交接 1,038 次。勝因為 CT 全員出局 363 次、T 全員出局 247 次、目標解除 130 次。兩種逾時由 R03–R05 與 R11 的情境測試另外驗證。每場均維持 10 位角色，結算只送出一次。兩組均無路徑失效、停滯重查、任務逾時、出界回復或額外的重生搜尋。
- **難度落差仍大。** 120 場相鄰難度爆破中，有 112 場以 5 比 0 結束。用其他 seed 做了小規模節奏實驗。[原版](evidence/m71/pace-reference.jsonl)與[增加隨機停頓](evidence/m71/pace-pause.jsonl)各跑 36 場。較高等級皆全勝，爆破 5 比 0 次數從 16 / 18 變成 17 / 18。[這項實驗](evidence/m71/pace.txt)未顯示改善，交付版維持原有節奏。
- **同級比較。** M5 後另做中等對中等爆破對照。[初期](evidence/m7/balance-before.jsonl) CT 贏 0 / 40 場，[固定一名協助者分開行動](evidence/m7/balance-one.jsonl)贏 2 / 12 場，[固定兩名](evidence/m7/balance-two.jsonl)贏 35 / 40 場。改為用 seed 選第一個區域與分工，再輪換目標，[CT 贏 26 / 40 場](evidence/m7/balance-after.jsonl)。0.7.1 繞行修正後[再測 40 場](evidence/m71/equal-42001.jsonl)，CT 贏 23 場、T 贏 17 場。僅 5 場為 5 比 0，10 場打到第 9 回合。這組含 6 場與正常開局相同的條件，單獨分析。下輪建議觀察新玩家的參與情形、相鄰難度的勝差及 B 點比 A 點常啟動的原因。

`--resume` 只重用相同遊戲邏輯、地圖、引擎和 seed 的成功紀錄。遊戲輸出的分批 JSONL 在 `user://reports/` 下，整併檔在 `build/reports/matches/`。`--workers` 只控制獨立測試程序數量，遊戲本身仍是單機 5 對 5。針對啟動及解除另有隔離情境，避免只看超時結局。

## ADS、光照、動畫與音效

- [ADS 的 30 項檢查](evidence/m71/linux-final/ads.txt)涵蓋 30、60、120 Hz 下的開合進度、按住與切換、改鍵、視角靈敏度，以及暫停、補充能量、目標互動和觀戰。開鏡改變 FOV、星盤位置、準星和靈敏度。相機中心與脈衝判定共用同一方向。
- [修正版 Windows Release](evidence/m71/input/focus-final.txt)在 Wine 10、120 dpi 下切換 1280 × 720 視窗與 1600 × 1000 全螢幕，試中畫質、3D 90%，再切回視窗。設定低畫質、K 跳躍、F 按住開鏡、開鏡靈敏度 53%、音量 51% 及垂直反轉，選 T、爆破、困難。確認[開鏡](evidence/m71/input/ads-final.png)、[退鏡](evidence/m71/input/return-final.png)、Tab、切出暫停、重開後保留設定、恢復預設仍保留這場的選隊和難度。以畫面中心分別向右、下、左、上各取 60° 區間，每度量取一次深藍外圈半徑。四區中位數為 151.5、152、153、152.5 px。[準星、設定與重啟紀錄](evidence/m71/input/ads-final.txt)。
- 從 M3 Windows 版用[舊按鍵頁](evidence/m71/input/legacy_keys.png)綁定 K 跳躍、F 聚焦，另設垂直反轉、音量 51%、3D 90%。兩版 0.7.1 候選包各自讀取同一份舊設定。[第一批](evidence/m71/input/migration.txt)與[修正後](evidence/m71/input/migration-final.txt)皆保留原值、升級版本欄位並加入 4 個新欄位。進入 CT 死鬥，按 F 開鏡再按一次退出。
- GitHub 重新下載的 Windows 包在 Wine 10、120 dpi、Compatibility、低畫質、100% 3D 下使用最小視窗 960 × 540。[16 組開局](evidence/m71/input/minimum.txt)使用同一程序，逐一點選 [2 模式 × 2 陣營 × 4 難度](evidence/m71/input/min-02-selection.png)，確認設定寫入。等比賽時鐘推進後，逐組檢查[開鏡](evidence/m71/input/min-02-dial.png)、退鏡、Tab、Esc 和回首頁。準星四臂開鏡時顯示隊色。記分板以 [CT](evidence/m71/input/min-01-roster.png) 與 [T](evidence/m71/input/min-16-roster.png) 畫面為基準，核對 10 組姓名、9 處 Bot 字樣、20 個統計欄與玩家顏色。故意對調兩側的結果均遭拒絕。這些選單與操作檢查不計入完整對局。
- [200% 縮放測試](evidence/m71/input/scale200.txt)在 Wine 設定 192 dpi。把 3D 比例調至 50%，介面仍以視窗解析度繪製。[2560 × 1600 爆破](evidence/m71/input/scale200.png)和 1920 × 1080 死鬥的開鏡準星四臂都在視窗中心，星盤相對兩側的半徑中位數相差最多 1.5 px。用[普通視角、退鏡畫面及故意錯開 6 px 的取樣中心](evidence/m71/input/centering.txt)作為反例，全部能排除。這項檢查使用 Windows 程式，Mac Retina 仍待測。
- Linux 編輯器實際渲染的[畫質與 renderer 對照](PROGRESS.md#m6正式畫面與操作複測)包含定點的雙方角色、A 水塔與 B 陶窯。README 的兩張圖有預排的角色與鏡位。另有[字型 cmap](evidence/m71/input/fonts.txt)、[模型、動畫與材質](evidence/m71/linux-final/presentation.txt)、[19 種音效及風聲循環](evidence/m6/audio.txt)的檢查。M6 的音效測試使用引擎內部混音與 Dummy 驅動。
- 另以修正版 Windows 玩家包執行 [WASAPI 音訊測試](evidence/m71/input/audio.txt)。使用獨立的 PulseAudio 17.0 虛擬裝置，只接收遊戲的播放輸出，每次量測 4 秒。Mobile 與 Compatibility 各跑一次。遊戲以 48 kHz 雙聲道輸出。開局時兩聲道都有聲音訊號，暫停後靜音。音量設為 0 再繼續，按鍵操作期間保持靜音。調成 100% 及恢復預設 68% 都再次產生訊號，回到首頁後靜音。只驗證音訊輸出路徑與靜音行為。不同片段中播放的音效不相同，不能用峰值比較音量比例。實體喇叭與耳機聽感待驗。

### 開鏡與互動的畫面檢查

以 Windows 編輯器的 `--main-pack` 開啟公開包內未修改的 PCK。測試程式在準備階段把 T 玩家放在 A 圈，或把 CT 玩家放在已啟動的 B 圈。每種情境各用 Mobile 和 Compatibility 跑一次。9 名 Bot 正常更新。以 X11 送出右鍵和 E，獨立檢查物理步、視角、進度條及畫面。這四組是受控情境，另有從正常出生點開始的 Release 對局。

1. [A 區開鏡](evidence/m71/hud/t-lens.png)時視角為 48°，按 E 後回到 75°，[手套動作與個人進度](evidence/m71/hud/t-first.png)出現。[放開 E](evidence/m71/hud/t-released.png)清空。再按 180 個物理步後，玩家本人[啟動 A](evidence/m71/hud/t-complete.png)，另計完整的 2,100 個物理步。
2. CT 在 B [重新按住](evidence/m71/hud/ct-progress.png) 300 個物理步後成功解除。第一批包[中央已顯示勝因，頂端仍有舊提示](evidence/m71/hud/before.png)。修正後 [Compatibility](evidence/m71/hud/after.png) 和 [Mobile](evidence/m71/hud/after-vulkan.png) 皆在頂端顯示「回合結束」與勝因，地圖取消啟動標記。[進度條像素與事件紀錄](evidence/m71/hud/interaction.txt)。
3. [修正前後封包比對](evidence/m71/hud/delta.txt)確認只變更 HUD 腳本和主場景中 4 bytes。受控測試之外，第一批候選包也在正常出生點出發，確認[抵達 B 圈提示](evidence/m71/input/arrival.png)，出局後可在[風鈴](evidence/m71/input/view-left.png)和[琥珀](evidence/m71/input/view-right.png)的視角間切換。

## 解壓、離線對局與穩定性

在 Debian 13、Wine 10、Xvfb 與 xfwm4 上，以外部鍵鼠事件在 Windows x64 Release 玩家包操作選單與對局。測試程序拒絕 IPv4 / IPv6 TCP、UDP 連線，保留本機顯示服務需要的 Unix socket。低畫質、100% 3D、CPU 軟體渲染、Dummy 音訊。另有[實際播放串流的測試](evidence/m71/input/audio.txt)。

從含中文和空白的路徑啟動五次。最後一組直接用 GitHub 下載後解壓的檔案。每次進場確認 [ADS 與退鏡](evidence/m71/play/ads.txt)、[星盤中心](evidence/m71/play/centering.txt)和 Tab 記分板。按著 W 切到別的視窗，放開 W 再切回來。停留在暫停畫面 10 秒以上，兩次擷取的畫面須完全相同。按「繼續」後每隔約 32 秒送出移動、蹲下或跳躍、發射和補充能量等操作，讓 9 名 Bot 照正常規則推進。在每場結算後點「再戰一場」，核對 Tab 顯示 10 位角色及 20 個統計欄。每組最後回首頁再離開程式。

| 模式與對手 | 玩家 | Renderer | 場數 | 第一場 CT–T | 最後一次再戰 |
|---|---|---|---:|---|---|
| [爆破，中等](evidence/m71/play/demo71.txt) | T | Mobile 1280 × 800 | 1 | [5–1](evidence/m71/play/demo71-result.png) | [10 人](evidence/m71/play/demo71-replay.png) |
| [爆破，困難](evidence/m71/play/demo71gl.txt) | CT | Compatibility 1280 × 720 | 1 | [0–5](evidence/m71/play/demo71gl-result.png) | [10 人](evidence/m71/play/demo71gl-replay.png) |
| [死鬥，中等](evidence/m71/play/soak71.txt) | CT | Compatibility 1280 × 720 | 10 | [36–50](evidence/m71/play/soak71-result.png) | [10 人](evidence/m71/play/soak71-replay.png) |
| [死鬥，中等](evidence/m71/play/soak71vk.txt) | T | Mobile 1280 × 720 | 10 | [50–43](evidence/m71/play/soak71vk-result.png) | [10 人](evidence/m71/play/soak71vk-replay.png) |
| [死鬥，專家](evidence/m71/play/tdm71vk.txt) | T | Mobile 1280 × 800 | 1 | [50–15](evidence/m71/play/tdm71vk-result.png) | [10 人](evidence/m71/play/tdm71vk-replay.png) |

共完成 23 場，在每次再戰後都取得新的十人記分板。以 Tesseract 從原始結算畫面讀取[逐場比分和遊戲時間](evidence/m71/play/scores.txt)，分別核對勝負標題色、比分上限及時鐘。表中比分均按 CT–T 排列。這些是輸入與穩定性測試，無法推估真人勝率。

最後一組檢查退鏡顏色時，外部程式最初要求第一個退鏡畫面四臂均為 RGB (255, 255, 255)。實際擷取為 (255, 253, 252)，因而失敗。在同一組原始畫面重做高 DPI 測試所用的兩步檢查。第一幀的各分量與白色差距都在 6 / 255 內，暫停後繼續時為純白。這次遊戲本身退出碼仍為 0。

### 兩段不重啟程式的死鬥長測

| Renderer | 場數 | 總時長（秒） | 場內觀察（秒） | 遊戲時間 | 結算時 RSS 範圍 (MiB) |
|---|---:|---:|---:|---:|---:|
| [Compatibility](evidence/m71/play/soak71-clocks.txt) | 10 | 2,043.7 | 1,969.0 | 30 分 31 秒 | 574.35–606.43 |
| [Mobile](evidence/m71/play/soak71vk-clocks.txt) | 10 | 2,297.6 | 2,216.0 | 31 分 35 秒 | 1,118.30–1,289.49 |

總時長自首次恢復對戰後算到最後一次結算，包括操作再戰按鈕的時間。「場內觀察」扣除兩場之間操作再戰、開局及檢查 Tab 的時間，只計每段觀察至結算實際經過的秒數。「遊戲時間」是各場結算畫面所列時間直接加總。三者起算點不同，低幀率下遊戲時間也可能走得較慢。RSS 是每場結算時從 `/proc` 讀出的程序常駐記憶體，包含 Wine 與軟體渲染成本。這些讀數只用來觀察趨勢，另有上方 R10 對節點、訊號與 Godot 靜態記憶體的檢查。

五次啟動都可再戰並回首頁，程式退出碼為 0。遊戲日誌中沒有 GDScript 錯誤或節點洩漏訊息。未記錄停滯重查、任務逾時或擴大重生搜尋。Wine 出現 WinRT `CreateDispatcherQueueController` 和 SDR 白色亮度查詢訊息。原生 Windows 仍需另測。

0.7.0 曾在出生區出口[連續重查路徑](evidence/m7/play/corner-events.txt)。當時放置一名靜止隊友測試，152 個阻擋位置中[有 59 個未能在 6 秒內通過](evidence/m7/play/corner-blocked.txt)。修正後相同的 152 個位置與另外 11 處轉角都納入 [obstruction 回歸測試](evidence/m71/linux-final/obstruction.txt)。

### 有畫面的再戰與資源釋放

Vulkan 死鬥長測的結算 RSS 從 1,118.30 MiB 升到第 8 場的 1,289.49 MiB，最後兩場降至 1,279.83 及 1,275.89 MiB。為了確認每次進入新場景後是否仍有舊物件，另用 Wine 10 與 Windows 編輯器載入公開版 PCK，執行[連續再戰檢查](evidence/m71/replay/sessions.gd)。用 1280 × 720、T 對中等、死鬥、seed 42001，每個 renderer 各做 1 次開局、40 次直接再戰、1 次回首頁。這裡用最後一個 tick 觸發結算，等待 12 個渲染幀後取樣，接著透過結算 UI 的再戰訊號進入下一場。這些受控轉場不列入前述 23 場。

| 測量結果 | [Mobile](evidence/m71/replay/mobile.csv) | [Compatibility](evidence/m71/replay/gl_compatibility.csv) |
|---|---:|---:|
| 41 個結算畫面的場景節點數 | 592 | 592 |
| 孤立節點數、資源數 | 0、413 | 0、413 |
| 第 10 至 40 次再戰的 Godot 靜態記憶體淨變化 | +6,384 bytes | −20,824 bytes |
| 同期間的 Godot 顯示記憶體計數變化 | 0 bytes | 0 bytes |
| 程序 RSS，第 10 → 40 次再戰 | 1,264.85 → 1,299.93 MiB | 597.09 → 573.48 MiB |
| 回首頁的節點數 | 24 | 24 |

[兩組的記憶體與物件摘要](evidence/m71/replay/summary.txt)包括首次進場、重開及回首頁。每次進入新一場時都確認前一個場景的弱參照已失效，結束及再戰訊號各只有一個連接。測試前後 `settings.json` 相同。RSS 與引擎回報的資源消耗範圍不同。尤其是 Vulkan 軟體渲染，需另在原生機器用相同版本追蹤。

因 Mobile 在 40 次內的 RSS 仍有增加，再用全新的程序把同一腳本中的 `REPLAYS` 設為 200，其他條件保持相同。[延長檢查的 201 個結算畫面](evidence/m71/replay/mobile-200.csv)仍各有 592 個節點、413 份資源及 0 個孤立節點。每次都釋放前一個場景，最後回首頁為 24 個節點。[第 40 到 200 次再戰](evidence/m71/replay/extended.txt)，程序 RSS 從 1,272.74 降至 1,254.69 MiB，顯示記憶體、貼圖、buffer 的計數都沒有改變。Godot 靜態記憶體淨增加 38,072 bytes。這次未見程序 RSS 隨再戰次數持續增加，仍需在實機檢查長時間下的小幅記憶體變化。

## 原生實機待驗表

請在沒有安裝 Godot 的乾淨環境測試公開下載的 ZIP，記錄 SHA-256、機型、OS、記憶體、GPU、驅動與螢幕縮放。保留每次測試對應的 `logs/godot.log` 和 `reports/`。表內項目需逐平台實測，Wine、Linux 和靜態檢查不代填。

| 項目 | Windows x64 | Apple Silicon | Intel Mac |
|---|---|---|---|
| 中文含空白路徑、初次啟動、字型和實際聲音 | 待驗 | 待驗 | 待驗 |
| 斷網重開，兩種模式打至結算、各用不同陣營，並再戰 | 待驗 | 待驗 | 待驗 |
| 16:9、16:10、全螢幕、視窗切換、準星和按鈕 | 125% 待驗 | Retina 待驗 | Retina 待驗 |
| ADS 切換與按住、改鍵、重啟、切出暫停、回首頁 | Alt+Tab 待驗 | Command+Tab 待驗 | Command+Tab 待驗 |
| 連玩至少 30 分鐘，無崩潰、持續卡住或輸入遺失 | 待驗 | 待驗 | 待驗 |
| 低、中畫質及兩個 renderer 的陰影、提示、敵我辨識 | 待驗 | 待驗 | 待驗 |
| [參考機效能](M71-PERFORMANCE.md)，每模式至少 3 次 | GTX 1650、Iris Xe 待驗 | M1 待驗 | Iris Plus 待驗 |

macOS 另需在對應架構解壓後核實執行檔。原生 Mac 環境中的 `verify.sh package` 已包含 `lipo` 與 `codesign` 檢查，亦可在玩家包目錄執行下列指令。

```sh
lipo -archs Saltwind.app/Contents/MacOS/Saltwind
codesign --verify --deep --strict --verbose=2 Saltwind.app
spctl --assess --type execute --verbose Saltwind.app
```

前兩項驗證架構及簽章完整性。第三項查詢系統的執行政策。此版本未經 Developer ID 簽署或 Apple 公證，可能遭 Gatekeeper 阻擋。正式公開發行前需由擁有憑證者執行簽署、公證、附加公證票證，最後用乾淨的 Mac 重新下載驗證。
