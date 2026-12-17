# 鹽風 0.8.0　驗證紀錄

**已完成遊戲功能、軟體環境回歸與雙平台匯出。M7 仍待原生硬體驗收。** 下列結果分為編輯器測試、玩家包執行與靜態檔案檢查。下載、操作及設定位置請看 [README](../README.md)，效能請看[各輪數據](PERFORMANCE.md)，外觀請看[同場景對照](ART.md)。

| 環境 | 驗證內容 | 限制 |
|---|---|---|
| Debian 13.7，Godot 4.8 stable Standard | 乾淨匯入、GDScript、自動對局、實際渲染、匯出 | 圖形測試在 Xvfb 使用 Mesa 軟體渲染 |
| Windows x64 Godot 4.8 Standard，Wine 10 | 另一份乾淨專案，中文含空白的路徑，獨立執行規則及對局檢查 | 未驗證原生 Windows 的視窗、驅動及聲音 |
| Windows x64 Release，Wine 10 | 從 ZIP 解壓，封鎖 TCP 和 UDP，驅動視窗中的鍵鼠操作。另做逐幀量測 | 鍵鼠透過 XTest 輸入。音效平時送至 Dummy，另用 WASAPI 和獨立虛擬音訊裝置檢查輸出。WinRT 佇列 API 和 SDR 白階查詢會輸出相容性診斷 |
| macOS Universal 2 Release | ZIP、架構、相依項、Info.plist、簽章頁面、資源及 PCK | 無 Mac 可執行，未測 Metal、Gatekeeper、實體鍵鼠、聲音或 FPS |

## 原始碼與玩家包

- 引擎 `4.8.stable.official.6b1d9928d`，Standard 版。地圖 `whitewell_v1`，自動測試起始 seed 為 42001。工作副本由版本庫列出的檔案建立，初始無 `.godot` 及 `build`。Linux 執行 `bash tools/verify.sh all`，使用 Windows 執行檔的副本另跑 `tools/verify.sh test`。這兩份專案使用相同資產、GDScript 和設定。
- Windows 與 macOS 的 `Saltwind.pck` 同為 36,141,724 bytes，SHA-256 為 `a17326e81c9b4398b9d7d7d79002dcae6cd0d10478766029e865b18ea3b3f05f`。逐項核對封裝內的[228 個檔案](evidence/v08/packages/pck-files.txt)，包括匯入後的圖集、音效、兩隊制服、場景、繁體中文字型和間接光照。兩邊使用相同的遊戲內容和獨立的平台執行檔。
- [ZIP 及簽章檢查](evidence/v08/packages/packages.txt)涵蓋 Windows 的 15 項、Mac 的 19 項，以及 Mac arm64 的 17,049 頁與 x86_64 的 18,917 頁。各架構均核對 SHA-1 和 SHA-256，最低系統均為 macOS 13。另有[直接相依項清單](evidence/v08/packages/deps.txt)。Windows 未簽署，Mac 僅有 ad hoc 簽章。發行檔案的雜湊另見 [SHA256SUMS.txt](https://raw.githubusercontent.com/ZnPlay/saltwind/downloads-v0.8.0/SHA256SUMS.txt)。

## 規則、輸入與操作時序

Linux 與 Windows 版 Godot 各 **374 項通過**。比對兩份輸出時，逐一核對每個套件的檢查名稱、順序、數量、版本、種子及退出碼。[兩次測試摘要](evidence/v08/checks.txt) · [Linux 原始輸出](evidence/v08/linux) · [Windows 版在 Wine 的原始輸出](evidence/v08/win-wine)

| 套件 | 每個環境的通過數 | 主要覆蓋 |
|---|---:|---|
| [smoke](evidence/v08/linux/smoke.txt) | 48 | 啟動、字型、設定遷移、解析度預算、無效檔案 |
| [controller](evidence/v08/linux/controller.txt) 與 [movement](evidence/v08/linux/movement-60.txt) | 28 + 6 | 移動、跳躍、蹲下及幀率上限 |
| [navigation](evidence/v08/linux/navigation.txt) 與 [obstruction](evidence/v08/linux/obstruction.txt) | 43 + 13 | 11 個區域、18 條路徑、井座、雙人交會、出生點出口 |
| [bots](evidence/v08/linux/bots.txt) | 32 | 四級感知、延遲、視野、隊伍及尋路 |
| [rules](evidence/v08/linux/rules.txt) 與 [clock](evidence/v08/linux/clock.txt) | 37 + 4 | 傷害、重生、比分、倒數及 8 分鐘逾時 |
| [demolition](evidence/v08/linux/demolition.txt) 與 [rounds](evidence/v08/linux/rounds.txt) | 62 + 8 | 裝置、解除、同幀優先順序、雙方勝因、回合與先得 5 勝 |
| [transitions](evidence/v08/linux/transitions.txt) | 3 | 20 次切換、事件連線、節點及記憶體 |
| [ads](evidence/v08/linux/ads.txt) | 33 | 切換、按住、手部邊界、準星、移動和中斷 |
| [presentation](evidence/v08/linux/presentation.txt) | 47 | 外觀、兩級畫質、LOD、動作和音效 |
| [benchmark](evidence/v08/linux/benchmark.txt) | 10 | 兩種模式的移動路線、負載與統計量 |

另有四種預期失敗。`self_fail`、`self_empty`、`invalid`、`self_timeout` 各回傳 1、3、2、124，皆不計入通過數。這可防止空測試或卡住時被誤列成功。

- 兩套引擎在上限 30、60、120 FPS 下，固定輸入走完 300 個物理步的平移距離皆為 27.500050 m，最大差為 0%。這是 5 秒遊戲時鐘的位移測試。`clock` 另驗證完整 180 步倒數、28,800 步死鬥以及和局後 200 步不再改變結果。
- 開鏡時視野從 75° 縮至 48°，瞄具視窗中心及發射射線一致，能量與發射間隔不變。暫停、補充能量、互動、出局時能離開 ADS。慢幀的首發仍保有動作回饋。
- [Compatibility](evidence/v08/scaling/window-gl_compatibility.txt) 和 [Mobile](evidence/v08/scaling/window-mobile.txt) 在 960 × 540、1280 × 720、1920 × 1080、2560 × 1600、3840 × 2160 逐一改變視窗、套用畫質、讀回 viewport 的 3D 比例，核對 70% 手動值及還原預設。測試涵蓋 16:9 和 16:10，Retina 的實體縮放仍待驗。

### 對局中縮放與開鏡

用 [in_match.gd](evidence/v08/scaling/in_match.gd) 直接載入匯出包的 PCK，進入對局後暫停物理推進，保留 10 名角色、ADS 相機和 HUD。每個尺寸都切換低 → 中 → 低，回讀視窗截圖，在紅點的亮色中心周圍計數紅色像素，核對 HUD 中心射線和相機前方的夾角。另測手動 70% 和還原自動。兩個 renderer 各有 17 個檢查點。每次都符合預算，射線內積以 6 位小數顯示均為 1.000000，輸出影像大小均等於視窗大小。也逐次核對中畫質間接光的快取狀態。

| 視窗與最終影像 | 低畫質 3D 目標 | 中畫質 3D 目標 |
|---|---|---|
| 960 × 540 | 960 × 540 | 960 × 540 |
| 1280 × 720 | 1280 × 720 | 1280 × 720 |
| 1920 × 1080 | 1280 × 720 | 1920 × 1080 |
| 2560 × 1600 | 1214 × 758 | 1821 × 1138 |
| 3840 × 2160 | 1280 × 720 | 1920 × 1080 |

3D 目標由視窗尺寸乘 viewport 實際設定的比例後取整，驅動配置的緩衝區邊界可能另有對齊。[Compatibility 讀值](evidence/v08/scaling/match-gl_compatibility.txt) · [Mobile 讀值](evidence/v08/scaling/match-mobile.txt)

在能容納 4K 視窗的桌面、原始碼根目錄，將 `PACK` 指向解壓後的 `Saltwind.pck`，使用同版的 Godot 4.8 Standard 重測。測試不會載入或寫回玩家偏好。

```sh
for renderer in gl_compatibility mobile
do
  godot --main-pack "$PACK" --resolution 1280x720 --audio-driver Dummy \
    --rendering-method "$renderer" --script "$PWD/docs/evidence/v08/scaling/in_match.gd" || break
done
```

### 開發計畫第 10 節

- **R01、R02**　同一物理步雙方達到 50 比 50，只觸發一次和局。重送出局不重計，已排定的重生會在結算時取消。
- **R03 至 R07、R11**　測滿 105 秒的當步和晚一步、解除截止時點及出局順序、全滅、兩處同時啟動、鬆鍵、離圈、成員接手和 4 比 4 的決勝回合。
- **R08**　檢查準備、互動、已啟動及等待重生的時鐘。軟體環境另以 Alt+Tab 切出且相隔 10 秒以上比對畫面。
- **R09**　每級固定場景抽 100 次。由感知事件起算，反應延遲範圍依序為 33–45、21–30、14–20、9–13 個物理步，中位數各為 38、25、17、11 步。另測遮蔽、聽覺、路徑失效與目標改變。
- **R10**　各自動切換 20 次，回首頁後均為 23 個節點。另以兩種實際 renderer 交替畫質及再戰。

### 另一套編輯器的匯出

另外用 Windows x64 Godot 4.8 Standard 搭配 Wine 交叉匯出兩個平台。[兩包內的 PCK 相同](evidence/v08/packages/win-wine.txt)，再與主要下載版本[比對](evidence/v08/packages/rebuilt.txt)。228 個項目中有 225 個逐位元相同，包含所有遊戲腳本、素材、地圖和音效。其餘三項均查明差異。

| 差異位置 | 結果 |
|---|---|
| `global_script_class_cache.cfg` | 31 組類別及屬性相同，排列順序不同 |
| `uid_cache.bin` | 63 組資源編號及路徑相同，排列順序不同 |
| 打包的 `main.scn` | 偏移 500 的 4 bytes 不同。實際從兩包實例化並核對 `PackedScene`，差別是根節點的自動識別碼 |

Windows 執行檔的 SHA-256 相同。Mac 的 arm64 和 x86_64 各有 52 bytes 不同，全都位在 `LC_CODE_SIGNATURE` 範圍內，各包簽章均通過靜態核驗。使用不同編輯器重建的 ZIP 和 PCK 可以有不同雜湊。下載時請以發行檔案本身的校驗值為準。

## 兩套 Godot 各 288 場規則驗證

使用 `tools/matches.py` 分批執行，分別從空白結果目錄開始。以 `--headless --fixed-fps 60` 加速模擬，仍以每秒 60 個物理步更新對局。這一組只驗證遊戲規則、導航與難度。

- 前 48 場由程式操作玩家欄位。死鬥、爆破各有 2 個陣營 × 4 個對手等級 × 3 個 seed（42001、42002、42003），全部正常開局並結算。
- 另 240 場由相鄰難度的兩隊 Bot 交手。每種模式與配對使用 20 個 seed，各交換陣營重跑一次。同一 seed 的兩場，難度較高的一隊分別為 CT 和 T。
- 兩套引擎各自驗證每場都有 10 名角色、只結算一次。卡住後重選路徑、超期任務、越界復位和擴大出生搜尋的次數均為 0。[逐欄比對](evidence/v08/cross-platform.txt)顯示兩個環境的 288 筆紀錄逐一相同。和 [0.7.1](M71-QA.md) 同一環境相比，只有程式與測試檔案產生的簽章改變。兩次執行的 seed 相同，以下統計只計一份。

| 模式 | 場次 | CT 勝 | T 勝 | 和局 | 最少至最多物理步 |
|---|---:|---:|---:|---:|---:|
| 死鬥 | 144 | 73 | 71 | 0 | 6,573–11,837 |
| 爆破 | 144 | 73 | 71 | 0 | 3,156–13,148 |

爆破共 740 回合。A、B 點分別啟動 100、195 次，解除 35、95 次，記錄 1,038 次任務交接。CT 全員出局 363 回合，T 全員出局 247 回合，成功解除 130 回合。批量模擬中沒有靠倒數歸零獲勝的回合，另外以規則測試及下方 CT 對專家的離線遊戲確認此勝因。

**難度和路線仍有調校空間。** 兩種模式各三組相鄰配對，難度較高的一隊每組都拿到 40/40 分，超過計畫設定的 24/40 分。每隊在 CT 和 T 各勝 20 場。數據支持難度排序，也顯示級距可能偏大，爆破的 B 點啟動次數接近 A 點的兩倍。這次先保留原有數值，後續宜以真人對戰和更多不同種子評估。

[Linux 摘要](evidence/v08/matches.txt) · [Linux 逐場結果](evidence/v08/matches-42001.jsonl) · [Windows 版摘要](evidence/v08/windows-matches.txt) · [Windows 版逐場結果](evidence/v08/windows-matches-42001.jsonl)

## 解壓、離線對局與穩定性

這一組直接執行 Windows 玩家 ZIP 解壓後的 `Saltwind.exe`，同一目錄保留 `Saltwind.pck`，所在路徑有中文與空白。使用 Wine 10、Xvfb 和 xfwm4。限制遊戲程序建立 IPv4/IPv6 的 TCP 和 UDP socket，啟動前確認四種建立要求都收到 `ENETUNREACH`。保留用於顯示的本機 Unix socket。全程不連線，也未啟動 Godot 編輯器。

用 XTest 在真實遊戲視窗送入滑鼠和鍵盤事件，選擇模式、陣營及難度。確認準星、開鏡和退鏡的像素，按 W、左鍵、R、Tab，另用 Alt+Tab 切到另一個視窗再切回。每次都核對焦點離開遊戲，暫停畫面間隔超過 10 秒的兩張 PNG 完全相同。恢復後間歇移動、蹲下或跳躍、發射及補充能量，等到正常結算後按「再戰一場」。以 Tab 逐列檢查 10 個名字與數字欄。測試輸入不會主動追蹤對手，比分不代表玩家技術或難度平衡。

| 玩家與模式 | 對手 | renderer 與視窗 | 首場 CT 比 T | 結算與再戰 |
|---|---|---|---|---|
| CT 死鬥 | 簡單 | GL，1280 × 720 | 50 比 24 | [達分](evidence/v08/play/ct-tdm-result.jpg) · [再戰](evidence/v08/play/ct-tdm-replay.jpg) · [長測](evidence/v08/play/long8gl.txt) |
| T 死鬥 | 困難 | Mobile，1280 × 800 | 50 比 26 | [達分](evidence/v08/play/t-tdm-result.jpg) · [紀錄](evidence/v08/play/tdm8vk.txt) |
| T 爆破 | 中等 | Mobile，1280 × 800 | 5 比 2 | [解除](evidence/v08/play/t-demolition-result.jpg) · [再戰](evidence/v08/play/t-demolition-replay.jpg) · [紀錄](evidence/v08/play/demo8vk.txt) |
| CT 爆破 | 專家 | GL，1280 × 800 | 0 比 5 | [倒數結束](evidence/v08/play/ct-demolition-result.jpg) · [紀錄](evidence/v08/play/demo8gl.txt) |

| T 隊開局，低畫質 | 同一次啟動的 ADS |
|---|---|
| ![T 隊開局](evidence/v08/play/t-demolition-start.jpg) | ![開鏡視角](evidence/v08/play/t-demolition-ads.jpg) |

- GL 是 Compatibility。1280 × 800 各場在 Wine 的 [LogPixels 120](evidence/v08/play/dpi.txt) 及 Xvfb 120 DPI 環境，模擬 Windows 125% 顯示縮放。遊戲內另完成[全螢幕](evidence/v08/play/fullscreen.jpg) 1600 × 1000 切回[視窗](evidence/v08/play/window.jpg)，兩邊均保存中畫質、手動 90%。CT 爆破進場前改為低畫質、手動 90%，另外三種組合使用低畫質與自動縮放。
- 測試預設[右鍵切換開鏡](evidence/v08/play/ct-tdm-ads.jpg)，並重設為[按住 F 開鏡](evidence/v08/play/ct-demolition-ads.jpg)、K 跳躍、開鏡靈敏度 53%、反轉垂直及調低音量。再次啟動後[保留設定](evidence/v08/play/restored.jpg)。還原預設會恢復右鍵、Space、68% 及自動縮放，保留模式、陣營和難度。[設定紀錄](evidence/v08/play/settings.txt)
- 這裡的經過秒數為測試工具等待及操作視窗的實際時間，結算畫面則使用遊戲時鐘。這些功能測試容許其他模擬工作並行，未取作 FPS 樣本。另見[獨立效能報告](PERFORMANCE.md)。
- 在 ZIP 的中文路徑中以 Wine `cmd.exe` 直接呼叫 `Compatibility.cmd` 並傳入 `--quit-after 20`。啟動後的[引擎紀錄](evidence/v08/play/compatibility.txt)顯示 OpenGL Compatibility，退出後設定檔雜湊相同。可見兩則 Wine 診斷，分別為 `CreateDispatcherQueueController` 的 `0x80004001` 和 SDR 白階查詢失敗。未觀察到腳本錯誤、載入失敗或程序崩潰。Mac 版主程式及兩個 `.command` 解壓後均為 755，兩份啟動腳本語法檢查通過。

### 開鏡、進度重設和完成目標

以下四項以 Windows 版 Godot 4.8 Standard、Wine 和[外部測試腳本](evidence/v08/play/objective.gd)載入相同 PCK。腳本固定 10 人陣容和 seed，先放置玩家，CT 情境預設 B 區已經啟動。操作仍由視窗接收實際鍵鼠事件。此處只驗證目標互動。

1. 按右鍵進入 48° ADS，核對紅點。按 E 開始互動後退出 ADS，回到 75°。
2. 第一次按住時確認進度條，未完成前放開 E，讀回進度及進度條為 0。
3. 再次按住到完成。T 於 A 點啟動後剩餘完整 2,100 步，CT 於 B 點解除後顯示[回合勝因](evidence/v08/play/disarmed.jpg)。設定檔在每次執行前後都相同。

| 目標 | Compatibility 第一次放開 | Mobile 第一次放開 | 第二次按住至完成，兩種 renderer 相同 |
|---|---:|---:|---:|
| T 啟動 A | [88 步](evidence/v08/play/objective8-0-T.txt) | [72 步](evidence/v08/play/objective8-1-T.txt) | 180 步，3 秒 |
| CT 解除 B | [56 步](evidence/v08/play/objective8-0-CT.txt) | [64 步](evidence/v08/play/objective8-1-CT.txt) | 300 步，5 秒 |

| A 區啟動 | B 區解除 |
|---|---|
| ![T 隊在 A 點重新啟動裝置](evidence/v08/play/activate.jpg) | ![CT 在 B 點解除裝置](evidence/v08/play/disarm.jpg) |

### 獨立音訊輸出

另用同一份 Windows ZIP 在 1280 × 720、低畫質、自動縮放下執行兩次離線測試，各從全新設定開局，分別使用 Mobile 和 Compatibility。這兩次保留預設 WASAPI，輸出端為 PulseAudio 17.0 的獨立虛擬裝置。裝置只有 Saltwind 一條播放串流。讀取虛擬輸出本身，每次擷取 4 秒、192,000 幀的雙聲道數據，未使用麥克風。

- [14 段量測](evidence/v08/play/audio.txt)分別涵蓋首頁、68% 對局、暫停、0% 對局、100% 對局、恢復 68% 及返回首頁。各段都核對裝置和遊戲的實際設定。
- 靜音、首頁和暫停的取樣值均為零。有聲對局的兩聲道都有輸出，取樣片段沒有達到 16-bit 飽和值。各片段動作及環境聲不同，峰值不能直接用來比較音量比例。實體音訊裝置、方向感及端到端延遲仍待聽測。

### 升級、切換自動縮放與開鏡

用先前測試時由各版本遊戲實際儲存的兩份設定檔做副本，讓 0.8.0 Windows Release 各讀取一次、重啟一次。在設定畫面按「套用設定」，再從首頁直接開始。每次都檢查遊戲寫出的 JSON 與對戰畫面的準星。[四次操作紀錄](evidence/v08/play/settings-upgrade.txt)

| 來源與 renderer | 保留的設定 | 對局中核對 |
|---|---|---|
| 0.3.0，Compatibility | 90%、垂直反轉、音量 51%、K 跳躍、F 聚焦 | 預設為 CT、死鬥、中等。按 F 切換 ADS，升級時補入模式、難度和新欄位 |
| 0.7.1，Mobile | 50%、Space 跳躍、右鍵瞄準、音量 68%、T、爆破、簡單 | 按右鍵切換 ADS，保留原來的開局選擇 |

兩份舊設定都先維持手動比例。改成自動後重新啟動，核對自動已選取。暫時關閉時仍能取回原比例，再切回自動。四次均未產生損壞備份或暫存殘檔。

初次試跑用固定 6 秒等待，0.7.1 設定重啟後有一次沒看到紅點。控制器在準備階段會忽略開鏡輸入。正式重測改為偵測準備文字消失、一般準星仍在才送出輸入。這台機器從偵測到準星至偵測到倒數結束分別經過 8.5、8.0、7.6、6.4 秒，四次都能開鏡和退鏡。這些數字是軟體繪圖及多個測試並行下的實際等待時間。對局中的準備倒數固定為 180 個物理步。

### 長時間再戰

以 Windows 玩家包、CT 對簡單對手、低畫質和自動縮放，在 1280 × 720 同一視窗連續進行死鬥。每次自然結算都重新開局，逐次紀錄結果畫面、再戰的計分板和遊戲程序的常駐記憶體（RSS）。最後一場結算也要再開一場確認名單，然後回首頁、正常關閉遊戲。

| renderer 與紀錄 | 完整場數 | 累計對局時間 | 結算時 RSS 範圍 MiB | 最後一次 MiB |
|---|---:|---:|---:|---:|
| [Compatibility / OpenGL](evidence/v08/play/long8gl.txt) | 9 | 31 分 59.5 秒 | 510.64–523.52 | 522.97 |
| [Mobile / Vulkan](evidence/v08/play/long8vk.txt) | 10 | 30 分 45.8 秒 | 761.58–780.65 | 774.97 |

- 累計時間為各場操作期間到偵測到結算的實際經過時間，加總時扣除初次載入、失焦測試及場次之間的選單與重新載入。測試在超過 30 分鐘後繼續到該場結束。兩次都成功返回首頁，程序以 0 結束。
- 加上前表中另外三種組合，共 **22 場**正常結算與再戰。表列的 CT 死鬥首場已計入 GL 長測。所有再戰均檢出十列姓名與分數欄，沒有路徑重查、擴大出生範圍、過期任務或腳本錯誤。
- 結算時的 RSS 只代表抽樣時點，未連續量測尖峰，也無法單獨證明所有記憶體均能釋放。長測使用軟體繪圖，另以下方的快速再戰檢查節點及專屬資源的生命週期。

### 反覆切換畫質與資源

為了檢查載入和釋放，另用 Windows 版 Godot 4.8 編輯器搭配 Wine，從公開 ZIP 對應的 PCK 在 1280 × 720 啟動，[腳本](evidence/v08/replay/sessions.gd)將時鐘移到結算前一個物理步，觸發「再戰」的實際訊號。以弱參照確認上一場已釋放，每次重新計數角色、Bot、事件連線及節點。這 80 次快速再戰未列入完整對局。

- 每種 renderer 各再戰 40 次，低、中畫質交替。包含首次對局，每個 renderer 測了 41 次結算和 1 次返回選單。結算時 545 個節點，首頁 23 個，所有快照均無孤立節點。低畫質與首頁的所有快照均查不到 LightmapGI 與兩張法線貼圖，中畫質的每次快照都可找到這三項資源。
- 第 10 次再戰至第 40 次共有低畫質 16 筆、中畫質 15 筆。下表為結算時 Godot 監測值的中位數，單位 MiB。貼圖是圖形記憶體的一部分，兩欄不能相加。程序 RSS 包含引擎、Wine 及軟體繪圖配置，不能當成顯卡需求或實體 RAM 下限。

| renderer 與畫質 | 貼圖 | 圖形記憶體 | 程序 RSS |
|---|---:|---:|---:|
| Compatibility 低 | 49.84 | 65.16 | 588.49 |
| Compatibility 中 | 67.18 | 82.50 | 588.53 |
| Mobile 低 | 54.52 | 101.84 | 1,106.55 |
| Mobile 中 | 87.85 | 135.17 | 1,106.59 |

[Compatibility 原始資料](evidence/v08/replay/gl_compatibility.csv) · [Mobile 原始資料](evidence/v08/replay/mobile.csv) · [範圍與中位數](evidence/v08/replay/summary.txt)

## 可重跑的檢查

使用 Godot 4.8 Standard 以及相同版本的匯出範本。完整匯出和建置需求見 [README](../README.md)。下方最後兩行僅驗證紀錄，不需要重新跑 288 場。

```sh
bash tools/verify.sh all
python3 tools/matches.py --workers 3 --seed 42001
python3 tools/matches.py --check docs/evidence/v08/matches-42001.jsonl
python3 tools/matches.py --check docs/evidence/v08/windows-matches-42001.jsonl
```

可用 `--resume` 繼續同一組模擬，已完成的資料須有相同的測試簽章、場次、種子及成功狀態。Windows 原生重建可執行 `.\tools\verify.ps1 all`。驗收時保留輸出日誌，記下測試使用的 ZIP 雜湊與任何失敗情境。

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

[0.7.1 驗證紀錄](M71-QA.md) · [本版效能報告](PERFORMANCE.md) · [開發進度](PROGRESS.md) · [操作指南](../README.md)
