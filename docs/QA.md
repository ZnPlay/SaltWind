# 鹽風 0.7.0　M4–M7 驗證紀錄

**Godot 4.8.stable.official.6b1d9928d Standard　｜　whitewell_v1　｜　起始 seed 42001**

## 哪些環境已驗證

**0.7.0 是首批試玩包。** 兩種模式、兩個陣營、四級對手與 ADS 均已實作。兩套編輯器的 330 項檢查、R01–R11 和 288 場完整對局均通過。Windows x64 額外由 Wine 執行，macOS Universal 2 只做靜態檢查。離線長測在隊友擋住轉角時發現 Bot 可能原地反覆尋路，後續將用修正版驗證。原生實機驗收待驗。

舊版 M3 另有[原始報告](M3-QA.md)與[灰盒量測](M3-PERFORMANCE.md)。使用者曾親自確認 M3 可玩，未指定機種。下列結果只描述本次版本。

## 乾淨重建與規則

由乾淨的候選版原始碼建立新目錄，使用官方 4.8 stable Standard 編輯器及同版 Export Templates。遊戲、測試與工具對應 [d55ed68](https://github.com/ZnPlay/saltwind/commit/d55ed68c59e76603f9483fc3e09adb9b08162b4f) 的內容。用下列兩組環境獨立匯入、測試和匯出。

| 建置環境 | 檢查與結果 | 輸出 |
|---|---|---|
| Debian 13 x86_64，Godot Linux | [330 項通過](evidence/m7/tests)，另 4 項退出碼正確 | [Windows 與 macOS Release](evidence/m7/tests/packages.txt)，用於交付 |
| Debian 13，Wine 10，Godot Windows x64 | [330 項通過](evidence/m7/windows-editor)，另 4 項退出碼正確 | [兩份交叉匯出](evidence/m7/windows-editor/packages.txt)，供比對 |

- 每次建置中兩平台的 PCK 均完全相同。[179 項封包明細](evidence/m7/tests/pck-files.txt)逐一核對長度和 MD5。另查核 JSON、素材清單、授權原文。預先製造 4 份標頭或資料損毀的測試包，全部遭到拒絕。公布的玩家包以 SHA-256 供下載後核對。
- [跨編輯器比較](evidence/m7/windows-editor/comparison.txt)顯示 176 項逐位元組相同，另外 3 項差異為 31 個類別與 46 個 UID 的快取順序，以及主場景匯出資料 4 bytes。兩邊的類別屬性、UID 和路徑都相符。所有遊戲腳本、資料、白井市集場景、圖像、音效和授權完全一致。重建時請核對內容，時間戳記、簽章與封裝雜湊可能變動。
- 將兩份玩家包解壓到含繁體中文及空白的路徑，檢查 Windows PE x64、Mac 兩種 Mach-O、Info.plist、啟動權限、相容模式、授權及[靜態相依項目](evidence/m7/tests/deps.txt)。Mac 的 ad hoc 簽章以程式核對 CodeResources、arm64 的 17,049 個頁面和 x86_64 的 18,917 個頁面，各含 SHA-1 和 SHA-256。此步驟仍需在 Mac 上重驗 Gatekeeper 政策。
- [啟動參數及門檻工具](evidence/m7/input/launcher-check.txt)在 Linux 用 Bash 和 PowerShell 測試替身驗證傳參。效能檢查工具接受 4 組符合目標的合成數據，拒絕 32 組不合條件或低於目標的數據。這項測試未代替實際量測。
- 從 GitHub 重新下載 [Windows 及 Mac 的兩個 ZIP](evidence/m7/tests/public-packages.txt)。逐項比對乾淨建置時解壓的檔案和公開版。Windows 的 14 項和 Mac 的 18 項在內容和權限上都一致。重包後部分項目的 ZIP 時間戳記有變，請以[下載清單](https://raw.githubusercontent.com/ZnPlay/saltwind/downloads-v0.7.0/SHA256SUMS.txt)的 SHA-256 核對。
- [Windows 批次腳本](evidence/m7/input/windows-batch.txt)另用 Wine 10 的 `cmd.exe` 從中文及空白路徑啟動 GitHub 下載的 `Benchmark.cmd`。用獨立的 Godot 小程式記錄傳入參數、實際視窗及 VSync。兩種模式各啟動 3 次，皆收到指定模式、seed、低畫質及 1280 × 720、VSync 關閉。無效模式回傳 2，模擬量測失敗時只跑 1 次並回傳 1。這項測試只驗證啟動與錯誤處理。

```sh
godot --version
godot --headless --path . --import
bash tools/verify.sh all
python3 tools/matches.py --workers 4 --resume
```

`verify.ps1` 與 `verify.sh` 共用 `tools/verify.py`。Windows 建置時請另在 macOS 或 Linux 執行 `package` 封裝 Mac 玩家包。單一測試可使用 `godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=demolition --seed=42001`。移動上限測試使用 `--disable-vsync --max-fps 30`、`60`、`120`，不使用固定 FPS。headless 結果只驗證規則與資料。

[Linux 完整測試輸出](evidence/m7/tests)包括 15 組、330 項成功檢查。各組都回傳 0。下表的 4 組負向測試不計入 330 項。

| 類別 | 正向測試組與成功項數 |
|---|---|
| 介面與操作 | [smoke 42](evidence/m7/tests/smoke.txt)、[controller 28](evidence/m7/tests/controller.txt)、[ADS 30](evidence/m7/tests/ads.txt) |
| 遊戲時鐘與規則 | [rules 37](evidence/m7/tests/rules.txt)、[clock 4](evidence/m7/tests/clock.txt)、[demolition 58](evidence/m7/tests/demolition.txt)、[rounds 8](evidence/m7/tests/rounds.txt) |
| 地圖與 Bot | [navigation 43](evidence/m7/tests/navigation.txt)、[bots 32](evidence/m7/tests/bots.txt) |
| 移動上限 | [30 FPS 2](evidence/m7/tests/movement-30.txt)、[60 FPS 2](evidence/m7/tests/movement-60.txt)、[120 FPS 2](evidence/m7/tests/movement-120.txt) |
| 重開與呈現 | [transitions 3](evidence/m7/tests/transitions.txt)、[presentation 31](evidence/m7/tests/presentation.txt)、[benchmark 8](evidence/m7/tests/benchmark.txt) |
| 驗證失敗處理 | [刻意失敗 1](evidence/m7/tests/self_fail.txt)、[無案例 3](evidence/m7/tests/self_empty.txt)、[無效參數 2](evidence/m7/tests/invalid.txt)、[逾時 124](evidence/m7/tests/self_timeout.txt) 各回傳所列退出碼 |

### 計畫第 10 節

| 編號 | 檢查重點 | 測試 |
|---|---|---|
| R01 | 49 比 49 同步加分，50 比 50 和局，只提交一次 | [rules](evidence/m7/tests/rules.txt) |
| R02 | 重複事件與跨越終場的重生，不重複計分且不再重生 | [rules](evidence/m7/tests/rules.txt) |
| R03 | 啟動剛好在截止步得到完整 2,100 tick，晚一步則逾時 | [demolition](evidence/m7/tests/demolition.txt) |
| R04 | 解除準時、晚一步、完成當步出局，只有準時且存活者成功 | [demolition](evidence/m7/tests/demolition.txt) |
| R05 | 啟動前後雙方同時全員出局，以及已啟動、只有 T 全員出局 | [demolition](evidence/m7/tests/demolition.txt) |
| R06 | 同時完成 A 和 B、放鍵、離圈、指定成員出局及 Bot 接手 | [demolition](evidence/m7/tests/demolition.txt) |
| R07 | 第九回合先達五勝，阻止第十回合 | [demolition](evidence/m7/tests/demolition.txt) |
| R08 | 準備、互動、倒數和重生等待暫停各 600 個模擬步，檢查時鐘、恢復與輸入 | [controller](evidence/m7/tests/controller.txt) · [demolition](evidence/m7/tests/demolition.txt) · [rules](evidence/m7/tests/rules.txt) |
| R09 | 四級反應、遮蔽、記憶過期、路徑失效、換目標 | [bots](evidence/m7/tests/bots.txt) · [navigation](evidence/m7/tests/navigation.txt) |
| R10 | 交錯模式、重開、回首頁 20 次，檢查角色、有效訊號、計時器、節點及記憶體 | [transitions](evidence/m7/tests/transitions.txt) |
| R11 | 105 秒截止步僅 CT 全員出局，全滅判定在超時之前 | [demolition](evidence/m7/tests/demolition.txt) |

- 三種 FPS 上限的 300 個物理步都走了 27.500050 m，組間差 0%。導航實走 20 條路徑，最慢 13.583 秒。開場 25 對眼高視線都被阻擋。死鬥禁用得分的測試跑完 28,800 tick，和局只結算一次，結算後再等 200 tick 沒有重生或推進。
- 首次有效偵測後，每級 100 次反應延遲，依序為 33–45、21–30、14–20、9–13 tick，中位數 38、25、17、11 tick。進入視野到排程偵測另需 0–5 tick。每級均驗證靜音遮蔽與記憶過期。
- 交錯開局 20 次，每次回首頁節點都是 24。第 3 次與第 20 次的 Godot 靜態記憶體分別為 141,079,852 和 141,085,480 bytes，增加 5,628 bytes，低於 2 MiB 門檻。玩家包長時間試跑另外記錄程序的 RSS。
- [爆破雙陣營流程](evidence/m7/tests/rounds.txt)將玩家欄位交由中等 Bot 操作，9 名 Bot 同樣參與。CT 場採 seed 42001，T 場採 42002。CT 玩家場的 CT–T 為 5–3，T 玩家場為 0–5。這是固定 seed 的流程測試，用其他樣本觀察平衡。

### 完整對局與難度

正常規則下，每場 1 個玩家欄位與 9 名 Bot。批次測試由程式操作玩家欄位。前 48 場為 2 模式 × 2 陣營 × 4 難度 × 3 個 seed，玩家欄位和 4 名隊友皆為中等。其餘 240 場的兩隊各使用同一難度，每組相鄰難度及模式以相同 20 個 seed 各交換一次陣營。高一級的隊伍勝 1 分、和 0.5 分、負 0 分。

**288 / 288 皆結算成功，耗時 21 分 03 秒。** 每場都是 10 名角色、只送出一次結算訊號。無出界回復、擴展出生點搜尋、路徑失效改道或任務逾時改派。停滯後重查路徑 16 次。完整資料可在 [逐場 JSONL](evidence/m7/matches-42001.jsonl)、[配對及分數](evidence/m7/matches.txt)和[逐回合核對](evidence/m7/full-coverage.txt)查看。

下表是前 48 場中，玩家欄位所屬隊伍的勝場數。每格共 3 場，使用 seed 42001、42002、42003。每個選項都能正常選隊、開局並結算。此處由中等 Bot 操作玩家，結果不能用來推估真人玩家的勝率。

| 模式與玩家陣營 | 對簡單 | 對中等 | 對困難 | 對專家 |
|---|---:|---:|---:|---:|
| 死鬥 CT | 3 | 2 | 0 | 0 |
| 死鬥 T | 3 | 2 | 0 | 0 |
| 爆破 CT | 3 | 1 | 0 | 0 |
| 爆破 T | 3 | 1 | 0 | 0 |

接下來 240 場採 seed 42001–42020。每一格為高一級的隊伍得分，每組換邊後各有 20 場，通過門檻為 24 / 40。

| 配對 | 團隊死鬥 | 爆破 |
|---|---:|---:|
| 中等對簡單 | 40 / 40 | 40 / 40 |
| 困難對中等 | 40 / 40 | 40 / 40 |
| 專家對困難 | 40 / 40 | 40 / 40 |

- 死鬥 144 場都以 50 分上限結束。另用 [clock](evidence/m7/tests/clock.txt) 跑滿 8 分鐘。爆破 144 場共 739 回合，CT 367 勝、T 372 勝。A 啟動 87 次、B 啟動 227 次，CT 成功解除 126 次。任務交接 1,095 次。結局共 372 次 CT 全員出局、241 次 T 全員出局、126 次目標解除。兩種逾時由 R03–R05 與 R11 的情境測試另外驗證。
- 134 場爆破只打了 5 回合，1 場打滿 9 回合。相鄰難度的差距很明顯。若要讓兩隊混戰得更久，下一輪可優先用真人試玩資料，分開看偵測反應和誤差對勝率的影響。全 Bot 的勝場差不能直接換算成玩家感受。
- M5 後另做中等對中等爆破對照。每組以相同 seed 交換兩個玩家欄位的位置。[初期](evidence/m7/balance-before.jsonl) CT 0 / 40 勝，[固定 1 名協助者分開行動](evidence/m7/balance-one.jsonl) CT 2 / 12 勝，[固定 2 名](evidence/m7/balance-two.jsonl) CT 35 / 40 勝。改為由 seed 選擇第一個區域及分工、下一回合輪換後，[CT 26 / 40 勝](evidence/m7/balance-after.jsonl)。這批額外對照使用 0.6.0 版本號，與上面的 288 場分開計算。仍應增加其他 seed 及真人對局，特別留意 CT 勝場與 B 點啟動比例。

`--resume` 只重用相同遊戲邏輯、地圖、引擎和 seed 的成功紀錄。遊戲輸出的分批 JSONL 在 `user://reports/` 下，整併檔在 `build/reports/matches/`。`--workers` 只控制獨立測試程序數量，遊戲本身仍是單機 5 對 5。針對啟動及解除另有隔離情境，避免只看超時結局。

## ADS、光照、動畫與音效

- [ADS 的 30 項檢查](evidence/m7/tests/ads.txt)涵蓋 30、60、120 Hz 下的開合進度，按住與切換、改鍵、視角靈敏度，以及暫停、補充能量、目標互動和觀戰。開鏡改變 FOV、星盤位置、準星和靈敏度，中心方向與脈衝判定一致。
- Windows Release 在 Wine 10 的 120 dpi 顯示環境，切換 1280 × 720 視窗與 1600 × 1000 [全螢幕設定](evidence/m7/input/fullscreen_panel.png)，測試中畫質、3D 90%，再切回視窗。改為低畫質、K 跳躍、F 按住開鏡、開鏡靈敏度 53%、音量 51%、反轉垂直。選 T、爆破、困難，核對[開鏡](evidence/m7/input/04_ads.png)、[退鏡](evidence/m7/input/04_return.png)、[10 人記分板](evidence/m7/input/07_tab.png)與[失焦暫停](evidence/m7/input/08_pause.png)。[重新啟動的按鍵頁](evidence/m7/input/remap_restored.png)及[開鏡頁](evidence/m7/input/ads-restored.png)與設定檔相符。恢復預設仍保留這場的模式、陣營及對手等級。
- 首次檢查時，測試程序在高負載下提早截圖，沒有捕捉到記分板。改為檢查雙方隊色、兩隊姓名及分數欄，準星四臂完全變色後才核對星盤。以畫面中心分別向右、下、左、上，在各 60° 區間每度量取一次深藍外圈半徑。四區中位數依序為 152、152、152.5、152.5 px。[ADS 與設定紀錄](evidence/m7/input/ads.txt) · [暫停與恢復](evidence/m7/input/focus.txt) · [字型 cmap 檢查](evidence/m7/input/fonts.txt)
- Linux 編輯器實際渲染的[兩種畫質與兩個 renderer 對照](PROGRESS.md)包括定點的雙方角色、A 水塔與 B 陶窯。兩張 README 圖有預排的角色與鏡位。玩家包操作截圖則取自正常規則。另有[模型、動畫、材質檢查](evidence/m7/tests/presentation.txt)和[19 種音效及風聲循環驗證](evidence/m6/audio.txt)。聲音使用引擎內部的混音輸出與 Dummy 驅動，實體喇叭與耳機聽感待驗。
- 升級測試從公開的 M3 Windows ZIP 開始，在獨立 Wine 設定檔中用舊版的[按鍵頁](evidence/m7/input/legacy_keys.png)綁定 K 跳躍、F 聚焦，另設垂直反轉、音量 51%、3D 90%。退出後以同一資料夾的設定開啟 0.7.0。[新版按鍵頁](evidence/m7/input/new_keys.png)顯示保留的按鍵，實際進入 CT 死鬥按 F [開鏡](evidence/m7/input/migrated-ads.png)再按一次離開。原有設定逐欄相同，只升級版本欄位並加入 4 個新欄位。[操作及設定比對](evidence/m7/input/migration.txt)
- 下載 GitHub 的 Windows ZIP 再解壓，Wine 10、120 dpi、Compatibility、低畫質、100% 3D、遊戲允許的最小視窗 960 × 540。[16 組開局](evidence/m7/input/minimum.txt)使用同一程序，逐一點選 [2 模式 × 2 陣營 × 4 難度](evidence/m7/input/min-02-selection.png)，確認設定寫入。等比賽時鐘變動後，逐組檢查[開鏡](evidence/m7/input/min-02-dial.png)、退鏡、Tab、Esc 和回首頁。開鏡時四臂均為對應的隊色。退鏡回到小準星時每通道與純白最多差 2 / 255，預設取樣允差為 6。記分板以 [CT](evidence/m7/input/min-01-roster.png) 和 [T](evidence/m7/input/min-16-roster.png) 實際畫面為比對基準，核對 10 組姓名、9 處 Bot 字樣、20 個統計欄與玩家顏色。故意對調兩側的測試都被拒絕。16 組全通過，正常退出。這些是選單與操作檢查，不計入完整對局。

## 解壓、離線對局與穩定性

在 Wine 10 的 Xvfb 環境執行完整 Windows Release，從外部送出鍵鼠事件，保留 [Compatibility.cmd 啟動](evidence/m7/input/compatibility.txt)與[切換視窗](evidence/m7/input/focus.txt)紀錄。測試程序拒絕 IPv4 / IPv6 TCP、UDP 連線，保留顯示服務使用的本機 Unix socket。使用低畫質、100% 3D、Dummy 音訊及 CPU 軟體渲染。每次啟動均檢查 [ADS 與退鏡的準星和星盤位置](evidence/m7/play/ads.txt)、Tab、切出自動暫停超過 10 秒、繼續、結算、再戰的 10 人記分板、回首頁與正常退出。首場有鍵鼠輸入，後續等待 Bot 推進至結算。

| 模式與對手 | 玩家 | Renderer | 場數 | 第一場 CT 對 T | 再戰 |
|---|---|---|---:|---|---|
| [爆破，中等](evidence/m7/play/demo7.txt) | T | Mobile 1280 × 800 | 1 | [5–0，最後解除](evidence/m7/play/demo7-result.png) | [10 人](evidence/m7/play/demo7-replay.png) |
| [死鬥，中等](evidence/m7/play/soak7.txt) | CT | Compatibility 1280 × 720 | 9 | [45–50](evidence/m7/play/soak7-result.png) | [第 9 次仍有 10 人](evidence/m7/play/soak7-last-replay.png) |
| [爆破，困難](evidence/m7/play/demo7gl.txt) | CT | Compatibility 1280 × 720 | 1 | [0–5，最後倒數結束](evidence/m7/play/demo7gl-result.png) | [10 人](evidence/m7/play/demo7gl-replay.png) |
| [死鬥，專家](evidence/m7/play/tdm7vk.txt) | T | Mobile 1280 × 800 | 1 | [50–14](evidence/m7/play/tdm7vk-result.png) | [10 人](evidence/m7/play/tdm7vk-replay.png) |

- [9 場連玩](evidence/m7/play/soak7-clocks.txt)共 1,985.4 秒，扣除結算操作後約 1,921.7 秒，結算畫面時鐘合計 1,670 秒。RSS 在 588.70–611.46 MiB 之間。四次程序都正常退出，無 GDScript 錯誤或節點洩漏訊息。Wine 出現 WinRT `CreateDispatcherQueueController`、SDR 白色亮度及部分執行緒親和性訊息，原生 Windows 仍待驗證。
- 長測中同一名 Bot 在出生區出口的同一位置[連續改道 3 次](evidence/m7/play/corner-events.txt)。獨立測試取相同座標和附近起點，[無障礙對照](evidence/m7/play/corner-clear.txt) 9 次皆可離開。另在 6 種半徑、每 10° 的合法站位放置一名靜止隊友，要求 6 秒內從 X 16.6 通過 X 20。[152 個情境有 59 個未能通過](evidence/m7/play/corner-blocked.txt)。該比例只適用於刻意安排的阻擋情境。此問題列入下一版修正與回歸驗證。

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
| [參考機效能](PERFORMANCE.md)，每模式至少 3 次 | GTX 1650、Iris Xe 待驗 | M1 待驗 | Iris Plus 待驗 |

macOS 另需在對應架構解壓後核實執行檔。原生 Mac 環境中的 `verify.sh package` 已包含 `lipo` 與 `codesign` 檢查，亦可在玩家包目錄執行下列指令。

```sh
lipo -archs Saltwind.app/Contents/MacOS/Saltwind
codesign --verify --deep --strict --verbose=2 Saltwind.app
spctl --assess --type execute --verbose Saltwind.app
```

前兩項驗證架構及簽章完整性。第三項查詢系統的執行政策。此版本未經 Developer ID 簽署或 Apple 公證，可能遭 Gatekeeper 阻擋。正式公開發行前需由擁有憑證者執行簽署、公證、附加公證票證，最後用乾淨的 Mac 重新下載驗證。
