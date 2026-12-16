# 鹽風 0.3.0　M0–M3 測試報告

**2026-12-16　｜　Godot 4.8.stable.official.6b1d9928d Standard　｜　whitewell_v1**

這一版可從繁中首頁選 CT 或 T，與 9 名中等 Bot 在白井市集完成死鬥、查看結算並再戰。功能已實作且兩份 Release 包已匯出。Windows 原生硬體與兩種 Mac 尚未實機驗收。

| 階段 | 自動測試與建置結果 | 實機待驗 |
|---|---|---|
| M0 | 首頁、設定、改鍵、備份、乾淨匯入、正負退出碼、Windows / Mac 匯出通過 | 三種目標裝置首次啟動與繁中顯示 |
| M1 | 實際物理移動、跳躍、淨空、視角、能量、遮擋和暫停通過 | 實體鍵鼠、音量、延遲、全螢幕和顯示縮放 |
| M2 | 20/20 路線、25/25 視線、40/40 重生點通過 | 原生 GPU 上的場景辨識與渲染 |
| M3 | 42 場交換陣營模擬、同 tick 和局、完整倒數與 20 次重開通過。交付包在 Wine 的兩種 renderer 皆能離線結算與再戰，Compatibility 連續 8 場超過 30 分鐘 | Windows、Apple Silicon、Intel Mac 各自完成離線對局、長時間遊玩與效能驗收 |

## 可重跑的檢查

使用 Debian 13 x86_64 Cloud。在新的中文加空白路徑解壓原始碼，不帶 .godot 快取或既有設定，使用已核對版本的官方 Export Templates。整合過程中執行 `bash tools/verify.sh all` 與 `./tools/verify.ps1 test` 通過。補入地圖 ID 型別與全程時鐘檢查後，在另一個乾淨目錄用 Linux PowerShell 7.6.11 執行 `pwsh -NoProfile -File tools/verify.ps1 all`，取得下表記錄及交付包。PowerShell 在 Windows 環境的原生執行待驗。建置需求與命令見 [README](../README.md)。

下表是[乾淨建置](evidence/checks/clean-build.txt)的單次結果，可另查[版本](evidence/checks/version.txt)與[匯入紀錄](evidence/checks/import.txt)。同一套件重跑不重複計數。每個連結可查看完整輸出，包括案例名稱、版本、seed、地圖、最後事件和退出碼。建置紀錄第一行的原始碼 ZIP 供當次建置使用，交付的原始碼另加入測試程式修正和報告。下載檔雜湊以交付目錄的 SHA256SUMS.txt 為準。

| 套件 | 通過 | 主要覆蓋 |
|---|---:|---|
| [smoke](evidence/checks/smoke.txt) | 36/36 | 4.8 stable、字型、選邊、改鍵衝突、設定讀寫與壞檔備份、百分位、PCM 循環 |
| [controller](evidence/checks/controller.txt) | 28/28 | 斜移、慢走、蹲行、跳躍、滑鼠、牆面與隊友阻擋、命中、充能、暫停和重置 |
| movement　[30](evidence/checks/movement-30.txt) / [60](evidence/checks/movement-60.txt) / [120](evidence/checks/movement-120.txt) | 6/6 | 三種實時間隔限制各兩項，驗證 300 個物理步的平地位移 |
| [navigation](evidence/checks/navigation.txt) | 43/43 | 地圖資料、實體碰撞、導航、初始視線、阻塞重查、改換路徑 |
| [bots](evidence/checks/bots.txt) | 9/9 | 100 次中等反應、首次察覺、遮擋、視角、短期記憶、聲音到期 |
| [rules](evidence/checks/rules.txt) | 37/37 | 兩種結局、同一步雙方出局、重複事件、重生、保護、暫停和出界 |
| [clock](evidence/checks/clock.txt) | 4/4 | 準備 180 步、實際走完 28,800 步、超時和局、再等 200 步仍凍結 |
| [matches](evidence/checks/matches.txt) | 27/27 | 兩陣營各 3 場、結算與再戰、角色數與生命週期 |
| **合計** | **190/190** | 另外 4 種故意失敗均得到指定非零退出碼 |

負向測試各自獨立。[self_fail](evidence/checks/self_fail.txt) 退出 1，[invalid](evidence/checks/invalid.txt) 退出 2，[self_empty](evidence/checks/self_empty.txt) 退出 3，[self_timeout](evidence/checks/self_timeout.txt) 退出 124。self_fail 的 FAIL 是預期輸出。

另測[參數與異常設定值](evidence/checks/argument-settings.txt)。不支援的模式、無畫面量測、超出範圍的 3D 比例、負 seed 與重複的 suite 參數，都退出 2。補測 183 組型別、範圍或鍵碼不合法的欄位，皆被拒絕。原本有 12 組會在比較時產生腳本錯誤，已修正。smoke 內新增 3 項實際讀檔測試，確認字串版本、陣營陣列與畫質物件會觸發備份，原檔內容完全保留。

修正測試入口的異常處理後，另解壓一份新專案執行 `bash tools/verify.sh test`。[Linux 版複驗](evidence/checks/retest-linux.txt)仍為 190/190，四個預期退出碼正確。6 場對局的記錄與匯出當次完全相同。玩家包排除 tests/，本次變更未改動遊戲。

[Windows 版 Godot 複驗](evidence/checks/retest-wine.txt)使用官方 4.8 Standard x64 的 Godot_v4.8-stable_win64.exe，以 Wine 10 在另一個含有中文和空白的新目錄執行。控制測試的 Shell、Python 仍在 Linux。190/190、4 個負向退出碼、20 條導航和 6 場逐場紀錄與 Linux 建置一致。三種 FPS 上限的實際處理幀數為 141、266、445，300 個物理步位移均為 27.500050 m。Wine 執行 `*_console.exe --version` 時能印出版本，但直接啟動 60 秒、用 cmd.exe 啟動 95 秒都未退出。[Godot 4.8 的 console wrapper](https://github.com/godotengine/godot/blob/4.8-stable/platform/windows/console_wrapper_windows.cpp)會等候整個子程序群結束，這裡未能確定 Wine 停在哪一步。改以主要 EXE 接收輸出後完成驗證。這項限制出現在測試用編輯器。玩家包只啟動遊戲 EXE。Windows 原生兩種編輯器執行檔仍待驗。

另以獨立專案副本測 [9 個異常情境](evidence/checks/failure-paths.txt)。前八個是刻意改壞實際讀入的 JSON，包含 ID 變成數字、null、布林、物件或陣列，以及截斷、缺欄位、變更後未重建場景。navigation 均只記一次失敗，輸出原始原因和摘要，退出 1。第九個讓同名目錄占用報告檔案位置，終端摘要與程序均回報 4。檔案中的 ERROR / FAIL 為預期診斷。這批測試未列入 190 項。

單獨重跑可用以下命令。固定 FPS 的 headless 模擬只用來加速物理與規則。移動比較使用實際幀率上限。效能採樣另見 [PERFORMANCE](M3-PERFORMANCE.md)。

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/run.gd -- --suite=smoke
godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=controller
godot --headless --disable-vsync --max-fps 30 --path . --script res://tests/run.gd -- --suite=movement
godot --headless --disable-vsync --max-fps 60 --path . --script res://tests/run.gd -- --suite=movement
godot --headless --disable-vsync --max-fps 120 --path . --script res://tests/run.gd -- --suite=movement
godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=navigation
godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=bots --seed=42001
godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=rules
godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=clock
godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=matches --seed=42001
```

### 操作、地圖與 Bot

[白井市集導航與出生點俯視圖](evidence/screens/whitewell-layout.png)　·　[A 藍釉水塔](evidence/screens/water-tower.png)　·　[M 白井中庭](evidence/screens/well.png)　·　[B 陶窯廣場](evidence/screens/kiln.png)

俯視圖由 Godot 的 whitewell.tscn 直接正射渲染。隱藏街屋裝飾、啟用 Inspection 與 Zones，把圈線略微抬高並加上房間標籤。青色為實際導航多邊形，米色為地面邊緣。紅藍各 5 點為起始點，連同另外 30 個黃色點組成 40 個重生候選。其餘三圖是固定 1.6 m 視角、Compatibility 中畫質的場景檢查。死鬥不顯示 A/B 圈。

- **字型**　[字型字元表](evidence/checks/fonts.txt)覆蓋 game、data、settings、ui 的 GDScript 中全部 271 個非 ASCII 字元。標題兩字和拉丁大寫、數字、常用符號另驗。此為字形存在性檢查，原生裝置字幕排版另驗。
- **移動**　30、60、120 FPS 上限下分別觀察到 151、295、594 個處理幀。固定向右 5 模擬秒，每次 27.500050 m，差異 0%，目標 ≤ 2%。這些幀數不代表顯示卡的渲染速度。
- **操作**　滑鼠使用 screen_relative，120 px 的水平測試得到 13.8°。4 次有效命中後 HP 依序為 75、50、25、0。冷卻取整為 11 tick，補充為 90 tick。出局時立刻停止碰撞與行動。
- **資料**　[60 組無效欄位](evidence/checks/map-fields.txt)均會回報錯誤，包含數字、物件等非字串 ID。根目錄計畫和附件 SHA-256 同為 `308c75e9f0dc9c0f69f79d3c9af7f9a9df00eb3663892ec6c4df82e7d11e3752`。第 06 節的 JSON 原樣保留，SHA-256 為 `49b1f8ca3d4374ed574490a02c39115ae72e7ee8dc0c5346387c16799111dace`。
- **場景**　112 × 80 m，11 區、18 路、6 m 寬走廊。4,576 格地面均實際命中 Y=0，內縮格 3,444。井座頂 2.5 m，A、B 半徑 4 m 含邊界。5 × 5 組 1.6 m 眼高起點連線全部受阻。40 個候選點都通過角色淨空檢查。
- **導航**　十個出生點各到 A、B，一次只放入一名角色，用 NavigationAgent3D 與 CharacterBody3D 實走。20 條路線皆在距中心 0.57 m 內抵達，9.067–13.583 模擬秒，皆低於 35 秒，未越界或穿牆。測試刻意使 Bot 靜止時，第 120 tick 重查，第 240 tick 記錄 PATH_REPLAN 並改道。
- **公平性**　感知排程每 6 tick 錯開。不同進入視野時序到首次可見觀測分別為 0–5 tick。100 次中等延遲從首次觀測計起，落在 21–30 tick，即 350–500 ms，中間樣本 25 tick。牆後靜音移動不更新最後位置，120 tick 後清除，超過時效的聲音不採用。

## 對局與邊界

### 一般規則的 6 場

測試控制器只代替玩家輸入，使用同一套感知及移動。其餘 9 名 Bot、計時、傷害、重生和勝負均走正常對局。比分一律按 CT 在前、T 在後。

| 玩家陣營 | seed | CT–T | 正式 tick | 玩家擊敗數 |
|---|---:|---:|---:|---:|
| CT | 42001 | 50–49 | 10,355 | 15 |
| CT | 42002 | 50–48 | 9,746 | 9 |
| CT | 42003 | 45–50 | 10,324 | 7 |
| T | 42001 | 50–48 | 10,171 | 10 |
| T | 42002 | 50–47 | 11,326 | 11 |
| T | 42003 | 50–44 | 9,832 | 6 |

6 場均達 50 分，每場結算訊號一次。每次再戰都回到 10 名角色和 0–0，未觸發出界回復、擴展重生點或卡住改道。這 6 場中 CT 贏 5 場，因此增加 18 個 seed，再測 36 場。

### 交換陣營的 42 場

[逐場 JSONL](evidence/checks/medium-games.jsonl)　·　[新增六批的測試摘要](evidence/checks/extra-summaries.txt)

沿用上面的 matches 指令，將參數依序改為 42004、42007、42010、42013、42016、42019。每批取連續 3 個 seed，各測 CT 與 T。含前述 6 場，共 21 個 seed、42 場，兩隊都使用中等設定。表中「玩家」由測試控制器操作，並非 42 場真人體驗。

| 玩家陣營 | 場數 | CT 勝 | T 勝 | 和局 | CT 總得分 | T 總得分 |
|---|---:|---:|---:|---:|---:|---:|
| CT | 21 | 11 | 10 | 0 | 1,009 | 1,005 |
| T | 21 | 11 | 10 | 0 | 1,013 | 1,005 |
| **合計** | **42** | **22** | **20** | **0** | **2,022** | **2,010** |

全部以達到上限結算，正式對局 8,679–11,393 tick，中位數 10,018 tick，約 2 分 47 秒。每場均只有一次結算，計分與個人數據相符，重開皆為 10 人。出界回復和擴展重生均為 0。玩家欄位為 T 的 seed 42013 有一次移動停滯重查，之後無須強制改換目標，正常結束。這批結果可用來檢查卡住與記分風險。抽樣無法證明陣營平衡，亦不涵蓋 M5 的四級難度。

### 規則與生命週期

| 原計畫項目 | M3 的證據與範圍 |
|---|---|
| R01 | 通過。純規則與實際碰撞都測到 49–49 同 tick 雙方各 1 分，50–50 和局，只有一次結果。 |
| R02 | 通過。相同生命序號重送不計第二分，終場清空佇列，另等 181 步仍無重生。 |
| R08 | 準備、進行與重生等待通過。準備及重生各暫停 600 步，恢復後不補算，不殘留移動和發射。目標互動與已啟動留 M4。 |
| R09 | 中等反應、遮擋、記憶、重複與變更目的地、受阻及改道通過。四級比較留 M5。 |
| R10 | 同模式內切陣營、退出重開 20 次通過。每次 10 名角色、1 個有效結算連線，回首頁節點數皆 24。暖機後靜態記憶體差 4,868 bytes，低於 2 MiB 警戒值。跨模式切換待 M4。 |
| R03–R07、R11 | 爆破專屬，M4 待實作。完整 48 場抽測與 240 場難度調校留 M5。 |

另測時間邊界與重生。第 28,799 tick 仍進行，28,800 tick 結束。若截止當步先達 50 分，依分數上限判定。另一次[全程時鐘檢查](evidence/checks/full-timeout.txt)僅延長所有角色的脈衝冷卻以避免提前達標，從 3 秒準備跑完 8 分鐘模擬時間，0–0 和局後多跑 200 步仍只有 1 次結算。

同時重生時先保留各點。測試覆蓋較近的隱蔽點優先、全部可見時取最遠、seed 重現及 40 點全被占用時擴展。出局等 180 tick，重生保護 90 tick，主動發射即解除。最近安全位置無法回復時不給對方分數。

## 視窗測試與匯出

### M3 整合版

以 Wine 10 在 Linux Xvfb 私有視窗執行 Windows x64 Release。使用一般鍵鼠事件點選按鈕、移動、發射、補充、Tab、Esc、繼續及再戰。對局不注入比分、時間或命中。開場操作後讓 Bot 繼續比賽，直到正常結算。音訊使用 Dummy。兩場皆從中文加空白路徑啟動。

| 陣營與畫面 | 結果 | 重新開始 |
|---|---|---|
| CT，Compatibility / OpenGL，1280 × 720，低，100% | [39–50，02:59](evidence/screens/ct-results.png) | [5+5、0–0](evidence/screens/ct-replay.png)，回首頁退出 0 |
| T，Mobile / Vulkan，1280 × 800，低，90% | [50–49，02:56](evidence/screens/t-results.png) | [5+5、0–0](evidence/screens/t-replay.png)，回首頁退出 0 |

[首頁](evidence/screens/menu.png)　·　[T 方倒數](evidence/screens/t-ready.png)　·　[白井市集](evidence/screens/market.png)　·　[補充能量](evidence/screens/charge.png)　·　[重新啟動後的改鍵](evidence/screens/keymap.png)

這兩場是在 M3 整合階段錄下的實際畫面。當時首次切到 3D 有時仍停留在「開始」按鈕，後續已加入先繪出的載入畫面。其餘測試另確認以下行為。

- 暫停後 10 秒畫面逐像素一致。切換開局與首頁後可重新操作選單。
- 鍵位 Space 改 K，音量 51%，反轉垂直視角，3D 比例 90%。重啟後都保留，恢復預設保留 T 陣營。執行短版 benchmark 前後，settings.json 的 SHA-256 相同。
- Wine 搭配 Mesa lavapipe 進 3D 曾發生程序中止。換 Mesa 版本、關閉遮蔽剔除、使用舊版或不同路徑仍發生。在該 Linux 測試程序預先載入系統 libm.so.6 後，Vulkan 短測和完整對局成功。未在玩家包加入這個環境設定。Wine 另回報 WinRT、SDR white level 和處理器親和性警告。Windows 原生是否有相同問題待驗。
- 只在此環境用原生 Linux Release 執行同一份 PCK 做 Vulkan 交叉診斷，未發布 Linux 平台包。原生 Linux 的 Xvfb 畫面也檢查了 16:9、16:10 和兩個 renderer。

### 失焦、設定檔與音訊

- 在沒有視窗管理器的 Xvfb 直接改 X11 焦點，未觀察到暫停。改用私有 Xvfb 與 xfwm4，按住 W 後用 Alt+Tab 切出，確認焦點視窗 ID 改變，在外部放開 W，再切回。遊戲[停於暫停頁](evidence/screens/alt-tab.png)。[另一輪焦點記錄](evidence/checks/focus.txt)包含兩張相隔至少 10 秒的畫面雜湊，恢復後可以操作選單並退出 0。Windows 與 macOS 原生的焦點管理有別，仍需另驗。
- 在測試用 Wine 的 settings.json 將 team 欄位改成陣列後，修正版 Release 顯示[繁中還原提示](evidence/screens/settings-recovery.png)，保留完全相同的異常原檔並用預設值進場。
- [混音取樣](evidence/checks/audio-mix.txt)使用 Linux Godot 4.8、Compatibility、Dummy 輸出，在混音器的 AudioEffectCapture 擷取 6 組立體聲 PCM。風聲 RMS 左右各 0.0131。左側聲源的左右 RMS 為 0.0249 / 0.0163，右側為 0.0147 / 0.0243。暫停兩側都為 0，恢復後兩側為 0.0441。取樣期間未達滿刻度或丟幀。實際音量和辨識度仍需用耳機或揚聲器確認。

### 斷網條件下的連續再戰

Windows Release 使用 Wine 10、Xvfb 和 xfwm4 的私有視窗。僅限制受測程序及其子程序，允許本機 Unix socket。啟動前確認 IPv4 與 IPv6 的 TCP、UDP socket 建立都回傳 ENETUNREACH。每場前段定時送出鍵鼠事件，沒有注入比分或調整遊戲速度。秒數從第一次失焦暫停後按「繼續」開始計算，包含結算、再戰載入和準備倒數。這是經過的實際時間，另與遊戲內固定步進的計時區分。

**先前設定修正版**　[測量值](evidence/checks/soak.txt)　·　[逐場事件](evidence/checks/soak-events.txt)　·　[第九場結算](evidence/screens/soak-results.png)　·　[第九次再戰](evidence/screens/soak-replay.png)

- CT，Compatibility、1280 × 720、低畫質 100%。同一程序連續 2,030.6 秒（33 分 50.6 秒）完成 9 場和 9 次再戰，回首頁後正常退出 0。另確認實際設定壞檔逐位元組備份成功。[與整合版的差異](evidence/checks/revision.txt)包含設定欄位型別驗證。與交付包的[兩項 PCK 差異](evidence/checks/rc-revision.txt)是地圖 ID 型別檢查與重新匯出的主場景。
- 逐張比對 Tab 記分板名單和計時比分區域的亮色字形。9 次再戰皆符合 10 人、0–0、08:00。沒有 SCRIPT ERROR、強制重選目標或擴展重生點紀錄。9 個結算時點的 Wine 遊戲程序 RSS 為 497.30–506.27 MiB，首次 499.01、末次 500.39 MiB。RSS 含引擎與軟體渲染的記憶體，這項取樣無法排除長時間的小幅洩漏。

### 最終交付包的斷網對局

使用上面的離線環境，從含中文和空白的路徑執行交付 ZIP 中的 EXE。使用一般規則和 9 名中等 Bot。兩種 renderer 的視窗流程測試與效能測試分開，前者有同時進行的其他工作，無法用作效能比較。

**CT 方，Compatibility / OpenGL**　[逐場事件與退出碼](evidence/checks/final-ct.txt)　·　[八次字形比對與 RSS](evidence/checks/ct-end.txt)

- 1280 × 720、低畫質 100%。Alt+Tab 後暫停畫面相隔超過 10 秒完全一致。按「繼續」後，同一程序歷時 **1,910.4 秒（31 分 50.4 秒）** 完成 8 場、8 次再戰，再由暫停選單返回首頁，退出 0。未發生崩潰、無法推進的對局、強制改道或擴展重生。這 8 場是交付版的長測，另與前面較早的 9 場分開記錄。
- 依序比分為 [45–50](evidence/screens/final-ct-results.png)、50–45、50–46、45–50、50–48、50–45、50–48、[48–50](evidence/screens/ct-end-results.png)。每次按 Tab 都核對 5+5 人、0–0、08:00，名單和比分時鐘區域的亮色字形差異均為零。[第一次再戰](evidence/screens/final-ct-replay.png)與[第八次再戰](evidence/screens/ct-end-replay.png)。
- 8 個結算時點的 RSS 為 474.89–487.25 MiB，首次 477.55、末次 484.01 MiB。此結果只適用於該 Wine 程序和軟體渲染環境。記憶體與手感仍需在目標裝置確認。

**T 方，Mobile / Vulkan**　[記錄](evidence/checks/final-t.txt)　·　[全螢幕](evidence/screens/fullscreen.png)　·　[載入畫面](evidence/screens/loading.png)　·　[暫停中修改設定](evidence/screens/paused-settings.png)

- 從 1280 × 800 視窗轉為 1600 × 1000 全螢幕，再回到 1280 × 800。中畫質、90% 3D 比例開場，Alt+Tab 切出並切回，暫停畫面相隔超過 10 秒完全相同。恢復預設低畫質 100% 後繼續，保留已選 T 方。最終 [CT 43–T 50，03:10](evidence/screens/final-t-results.png)。點選「再戰一場」後確認[兩邊各 5 人、0–0、08:00](evidence/screens/final-t-replay.png)，再由[暫停頁](evidence/screens/final-t-hover.png)回[首頁](evidence/screens/final-t-home.png)，退出 0。
- 前兩輪的固定延遲未能確認所有操作。第一次[結算 50–43](evidence/screens/vulkan-match.png)，再戰時只截到[準備倒數](evidence/screens/vulkan-countdown.png)。第二次結算 50–45，能看到[十人記分板](evidence/screens/vulkan-roster.png)，但自動點擊後仍停於[暫停頁](evidence/screens/vulkan-pause.png)，測試未通過。最後一輪等待 HUD 顯示，按 Tab 至記分板出現，放開後確認記分板收起，按 Esc 並等到「回首頁」按鈕反白才點擊。沒有更改遊戲程式。原生裝置在低幀率下的點擊、游標重抓與輸入延遲仍需實測。

### 啟動腳本

- 在 Wine 的 cmd.exe 從含中文與空白的解壓目錄實際呼叫 Compatibility.cmd。[引擎記錄](evidence/checks/compatibility-cmd.txt)為 OpenGL 4.5，Compatibility。Wine 的 WinRT 與 SDR 訊息同前。
- [參數測試](evidence/checks/wrappers.txt)在 Linux 以參數記錄器代替遊戲程序，只檢查腳本。Shell 測兩個模擬架構與電源回應、相容模式、短測、非法次數和中止。Linux PowerShell 另測 3 輪預設、單次短測、傳遞 130 後停止。尚未在 macOS 或原生 Windows 上執行這些啟動器。

### 包完整性

[Windows 匯出紀錄](evidence/checks/export-windows.txt)　·　[macOS 匯出紀錄](evidence/checks/export-macos.txt)　·　[靜態檢查](evidence/checks/package-check.txt)　·　[相依檔與簽章](evidence/checks/dependencies.txt)　·　[PCK 清單](evidence/checks/pck-files.txt)

| 項目 | 已驗證內容 |
|---|---|
| Windows | PE32+ x86_64，外置 Saltwind.pck，Compatibility.cmd、Benchmark.cmd、benchmark.ps1、README、來源和授權 |
| macOS | games.saltwind.whitewell，最低版本 13.0。Mach-O 有 arm64、x86_64，.app 主程式及兩份 .command 有執行權限。兩個架構的 ad-hoc CodeDirectory 頁雜湊和 CodeResources 清單均已比對 |
| 共用 | 解壓後 PCK 完全相同，共 126 個有效項目。每項長度與內建摘要皆正確。含 JSON、三個離線字型、13 個音效、地圖、腳本、5 份授權文字及素材清單。未含工作目錄、測試程式、個人設定或建置輸出 |

Windows 的 PE 匯入表含 31 個不同的 DLL 名稱，未列出外部遊戲引擎或第三方遊戲函式庫。Mac 兩個架構在 Mach-O 直接列出的動態函式庫都位於 /System/Library 或 /usr/lib。arm64 的最低版本欄位為 13.0，x86_64 為 11.0，應用程式 Info.plist 對兩個架構都指定最低 13.0。兩個架構的 SHA-1、SHA-256 簽章欄位均符合 Info.plist 和 CodeResources。這些檢查不涵蓋執行中的動態載入或驅動程式。

PCK SHA-256 為 `1cefb5b77130b6168fd46f8b6b0e5f89dfad61855c526f545504ae071c25f73e`。Mac 使用 Godot 內建 ad-hoc 簽署。以上是離線檔案驗證，Apple 的 codesign、lipo 及系統接受狀態仍待原生 Mac 驗證。未使用 Developer ID，沒有公證或附加票證。

另用 Windows 版 Godot 4.8 透過 Wine 獨立匯出兩份 Release，交由 Linux Python 進行 ZIP 封裝及內容核對。[跨編輯器比對](evidence/checks/win-build.txt)顯示同次匯出的兩平台 PCK 完全一致。與交付版相比，Windows EXE 相同。PCK 的 126 個項目中 123 個逐位元組相同，兩個快取的 34 組 UID 對照與 27 個腳本類別只有順序差異，主場景只有 node_ids 中的一個 4-byte 值不同。遊戲程式、白井市集、字型及音效一致。交付 ZIP 使用 Linux 版 Godot 的輸出。

## 原生裝置驗收表

以下均待驗。每個平台各填一份。請記錄 OS 版本、CPU、RAM、GPU、驅動程式、電源、顯示比例、畫質、內部解析度和實際 renderer。保留首啟畫面、結算、再戰記分板、遊戲 log 與每輪效能檔。

| 項目 | Windows 10/11 x64 | Apple Silicon，macOS 13+ | Intel Mac，macOS 13+ |
|---|---|---|---|
| 無 Godot，解壓到中文加空白目錄，首次啟動 | 待驗 | 待驗 | 待驗 |
| 第一次開啟、斷網重啟、TDM 結算與再戰 10 人 | 待驗 | 待驗 | 待驗 |
| Windows 125% / Retina、16:9 / 16:10、全螢幕 | 待驗 | 待驗 | 待驗 |
| Alt+Tab / Command+Tab、滑鼠重抓、改鍵持久化 | 待驗 | 待驗 | 待驗 |
| 腳步、風聲、命中提示、音量、左右聲道 | 待驗 | 待驗 | 待驗 |
| 連續遊玩 30 分鐘與參考機幀時間 | 待驗 | 待驗 | 待驗 |

1. 在沒有 Godot 的機器解壓玩家包。Windows 執行 EXE，Mac 開啟 App。記下系統首次啟動訊息。Mac 可在解壓目錄執行 `lipo -archs Saltwind.app/Contents/MacOS/Saltwind` 和 `codesign --verify --deep --strict --verbose=2 Saltwind.app`。如遇 Gatekeeper 限制，改用本機原始碼建置並保留訊息。
2. 斷網重開，先用預設低畫質，進行一場 CT。看到對方時確認敵我標記、脈衝視覺及左右聲道。分別在準備期、對局中、重生等待時切換視窗 10 秒。回來應停在暫停頁，點繼續後不補算或卡鍵。
3. 中途從暫停頁更改解析度、畫質及一個按鍵。重新進入全螢幕和視窗，檢查繁中字、準星、記分板。打完後檢查勝因、個人統計和再戰歸零，再切換至 T。
4. 重開程式確認設定保留。持續玩滿 30 分鐘，記錄任何閃退、卡住或無法重抓輸入。另測 Compatibility，照效能文件跑三輪。每台機器分別判定合格與否。

## 後續

優先在三種目標機驗證 M3，保留控制器手感、載入停頓和 3D 比例建議。M4 實作爆破狀態、互動與觀戰，先補齊 R03–R08 和 R11，M5 再做四級難度、交換陣營測試與大量對局。M6 尚需正式角色、第一人稱動畫、出局動畫、PBR 材質、LightmapGI、LOD 和音效混音。M7 才能進行正式發行簽署與完整平台驗收。
