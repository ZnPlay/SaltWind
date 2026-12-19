# 鹽風 0.9.0　驗證紀錄

**驗收範圍**　使用 Godot 4.8 stable Standard `6b1d9928d`、GDScript、白井市集 v2。測試主機為 Debian 13 x86_64，沒有可直通的實體 GPU。Windows 測試使用 Wine 10。Xvfb、Mesa llvmpipe 的 OpenGL 與 Vulkan 都是軟體繪圖，結果不能代表 Windows 顯示卡、Metal 或實體鍵鼠的延遲。

[操作與下載](../README.md) · [畫質及裝備](https://github.com/ZnPlay/saltwind/blob/58f08a0a321c31df0f6e18dfc663e1857a8e937f/docs/ART.md) · [效能](V09-PERFORMANCE.md) · [原生實機待驗表](#原生實機待驗表) · [0.8.0 測試紀錄](https://github.com/ZnPlay/saltwind/blob/ddd1a7a868912ef2f56262fc84b2c51f486d4f95/docs/QA.md)

**已通過**　Linux 與 Wine 上的 Windows 編輯器各 477 項，兩邊各 288 場對局紀錄完全吻合。另以同級隊伍觀察 80 場高台使用情況。Windows 匯出程式在 Wine 下透過鍵鼠測試完成 9 場連續對戰，並驗證了離線啟動、改鍵、設定升級和音訊。

**仍待實機確認**　Windows 與兩種 Mac 的首次開啟、原生幀率、輸入延遲、音效定位和真人平衡性尚未驗收。Windows 未簽署，macOS 僅有 ad hoc 簽章，沒有 Apple 公證。

## 建置與資源

- 用乾淨的原始碼副本在 Linux 執行 `bash tools/verify.sh all`。另一份放在含中文與空白的路徑，用 Windows x64 版 Godot 編輯器在 Wine 下執行 `test`。兩者都用官方 4.8 stable。兩個玩家包由 Linux 和同版官方 Export Templates 匯出。
- [解壓和簽章檢查](evidence/v09/packages/packages.txt)覆蓋 Windows 17 個和 macOS 21 個 ZIP 項目。兩包 PCK 的 SHA-256 都是 `ede1fcce76bea4b8d4f4dd8b58f4fed02483f7c01a8e3c3affc2aaf9252679fb`。檢查[全部 247 項](evidence/v09/packages/pck-files.txt)的檔名、邊界與 MD5，包含 27 個音訊、21 個裝備與人員資源及 6 份授權。另核對[程式相依項](evidence/v09/packages/deps.txt)。
- Windows 主程式是 x86_64，未簽署。macOS 的 Universal 2 版本最低為 macOS 13，核對主程式與兩份 `.command` 執行權限、CodeResources 和 arm64 的 17,049 頁、x86_64 的 18,917 頁 SHA-1／SHA-256 CodeDirectory。這是 ad hoc 簽章，尚無 Developer ID 簽署與 Apple 公證。這些檢查無法預測 Gatekeeper 結果。
- 從完整原始碼 ZIP 解壓後，以獨立的匯入設定和 PowerShell 7 在 Linux 重跑測試和雙平台匯出。第一次重建有 246／247 個 PCK 項目逐位元相同，唯一差異是 `game/main.tscn` 根節點自動產生的 4 位元組 ID。讀取 `PackedScene` 確認後，將發行包的 ID 明寫回[主場景](../game/main.tscn)。從原始碼 ZIP 在空白目錄重建 Windows 和 macOS，兩邊的 247 個項目及完整 PCK 的 SHA-256 均與交付包一致。ZIP 時間戳、簽章和不同工具環境仍可能造成整包雜湊不同。
- 已保留 [0.9.0 玩家包 SHA-256](evidence/v09/packages/SHA256SUMS.txt)。持有舊包可用 Windows PowerShell 的 `Get-FileHash -Algorithm SHA256 .\Saltwind-*.zip` 或 Mac 終端機的 `shasum -a 256 Saltwind-*.zip` 核對。

## 兩個編輯器的回歸測試

Linux 原生編輯器和透過 Wine 執行的 Windows 編輯器各跑 **17 組、477 項正向檢查**。兩邊各組案例名稱、順序與成功數一致。另各跑四個預期失敗的案例，失敗、空套件、參數錯誤和逾時分別得到 1、3、2、124。這四個退出碼未計入 477 項。[逐組統計與移動時間](evidence/v09/checks.txt) · [Linux 原始紀錄](evidence/v09/linux) · [Windows 編輯器紀錄](evidence/v09/win-wine)

| 測試 | 每邊通過數 | 重要情境 |
|---|---:|---|
| [smoke](evidence/v09/linux/smoke.txt) | 52 | 開局、存檔格式、設定升級、損毀備份、改鍵及畫質 |
| [controller](evidence/v09/linux/controller.txt) | 28 | 滑鼠、移動、蹲下、跳躍與暫停 |
| [weapons](evidence/v09/linux/weapons.txt) | 40 | 主武器選擇、彈匣與備彈、換槍冷卻、狙擊槍機、單發、傷害與近戰 |
| [movement 30](evidence/v09/linux/movement-30.txt)／[60](evidence/v09/linux/movement-60.txt)／[120](evidence/v09/linux/movement-120.txt) | 6 | 三種幀率上限。300 物理步都移動 27.500050 m |
| [navigation](evidence/v09/linux/navigation.txt) | 69 | 高度、導航、斜坡、站起和蹲下視線、出生點至目標 |
| [obstruction](evidence/v09/linux/obstruction.txt) | 13 | 12 個出口、1,824 次受阻實走，最慢 160 步，無卡住重試 |
| [bots](evidence/v09/linux/bots.txt) | 32 | R09 四級反應延遲、視線、聽覺、記憶與轉向 |
| [rules](evidence/v09/linux/rules.txt) | 37 | R01、R02、R08 同步達 50 分、重複事件、重生、暫停 |
| [demolition](evidence/v09/linux/demolition.txt) | 62 | R03–R08、R11 裝設與解除時限、同時全滅、目標交接、第九回合、優先順序 |
| [clock](evidence/v09/linux/clock.txt) | 4 | 180 步準備、28,800 步、無人得分的平局和結算凍結 |
| [rounds](evidence/v09/linux/rounds.txt) | 8 | 兩陣營共 15 回合，裝設 9 次，解除 4 次 |
| [transitions](evidence/v09/linux/transitions.txt) | 3 | R10 切換 20 次，回首頁均 23 個節點，暖機後靜態記憶體差小於 2 MiB |
| [ads](evidence/v09/linux/ads.txt) | 38 | 四種裝備各 25 個姿勢，第一人稱網格最遠頂點 0.369 m，小於角色半徑 0.4 m |
| [presentation](evidence/v09/linux/presentation.txt) | 72 | 蒙皮、坡道步態、衝擊效果池、光照、法線貼圖與畫質還原 |
| [benchmark](evidence/v09/linux/benchmark.txt) | 13 | 參數、計算方式、路線與爆破循環 |

### 武器手感的可量測部分

固定種子，每種槍各 256 對首發。下表是站定時子彈方向與視線的平均夾角，單位為度。每一發先判定命中，再加入後座力。步槍連射時的垂直抬升上限為腰射 2.8°、完全開鏡 1.8°。鬆開後回穩。這些數字描述射擊規則，武器重量感及聲音定位仍需玩家評估。

| 武器 | 腰射 | 完全開鏡 |
|---|---:|---:|
| AR-30 | 1.490° | 0.068° |
| SR-5 | 4.070° | 0.011° |
| P-12 | 1.185° | 0.156° |

- 剩餘備彈不足時只補實際數量，換彈最後一步之前中斷不扣備彈。測試也覆蓋空倉、換彈音效時點、暫停、切槍無法繞過槍機冷卻、手槍長按不連射、刀刃接觸時間和牆體阻隔。
- 20 條出生點到 A／B 的路線最慢 13.583 秒。4,576 格向下射線和 3,256 格保守導航範圍通過，兩座平台都能沿坡道通行。兩區半身掩體允許站著交火並遮住蹲姿。射線檢查使用實際碰撞體。
- 檢查左右斜坡各 120 個站立、轉身及蹲姿步驟，再檢查上坡行進。支撐腳的最大誤差約 1.91 mm。持續模擬 200 次表面命中，效果節點數沒有成長。

## 掩體後裝設與解除

用 [objective.gd](evidence/v09/play/objective.gd) 在 Windows 編輯器載入未修改的玩家 PCK。預置 T 在 A 區、CT 在 B 區，CT 的測試先把 B 設為已啟動。其餘九名 Bot 在場。以 XTest 將 C、右鍵和 E 送到私有視窗。先開鏡，按住 E 讓開鏡退出，再放開、重新按住，核對進度條與遊戲 tick。這項測試隔離目標操作，未算入完整對局。

| 陣營與位置 | 首次放開後 | 第二次連續操作 | 結果 |
|---|---|---:|---|
| [T 蹲在 A 區貨箱旁](evidence/v09/play/activate.jpg) | 第 56 步後歸零 | 180 步 | [啟動，完整 2,100 步倒數](evidence/v09/play/objective-t.txt) |
| [CT 蹲在 B 區窯牆旁](evidence/v09/play/disarm.jpg) | 第 48 步後歸零 | 300 步 | [解除紀錄](evidence/v09/play/objective-ct.txt)和[回合結果](evidence/v09/play/defused.jpg) |

## 解壓後的對戰與操作

使用 Windows 玩家包內的 `Saltwind.exe` 與 `Saltwind.pck`，未改程式、注入輸入腳本或跳過結算。環境為 Wine 10、私有 Xvfb 桌面與 XTest。限制遊戲程序建立 IPv4／IPv6 的 TCP、UDP 通訊，保留本機視窗與音訊需要的 Unix socket。以下鍵鼠測試使用 Dummy 音訊，WASAPI 另外實測。

- **武器狀態**　在[一般視窗](evidence/v09/play/gl-rifle.txt)實際送出右鍵、左鍵、R、1、2、3 與滾輪。用 HUD 讀回主武器射擊後的彈量和換彈進度。按住手槍扳機，只打出[一發](evidence/v09/play/pistol.jpg)，剩 11 發。開始換彈後換[小刀](evidence/v09/play/knife.jpg)，揮刀、滾輪切回，[仍有 11 發](evidence/v09/play/interrupt.jpg)。再按 1 取回已補滿的主武器。兩組連續對戰測試也驗證過這段操作。
- **改鍵與重開**　用[遊戲設定](evidence/v09/play/remap.txt)改成按住 F 開鏡、V 切主武器、K 跳躍、反轉垂直、手動 90%、音量 51%、開鏡靈敏度 53%。[實際執行](evidence/v09/play/remap9.txt)確認按 F 開鏡、放開回復。重開讀回自訂數值，再還原預設，保留模式、隊伍、難度及主武器。
- **16:10**　[OpenGL 相容模式](evidence/v09/play/window9.txt)在 1280 × 800 視窗與 1600 × 1000 全螢幕之間來回，切回視窗後以中檔、手動 90% 進入爆破，開啟狙擊鏡和計分板。
- **960 × 540**　[Vulkan 高畫質小視窗](evidence/v09/play/high9.txt)檢查[腰射](evidence/v09/play/compact.jpg)、[開鏡](evidence/v09/play/compact-ads.jpg)和[十人計分板](evidence/v09/play/compact-scores.jpg)。起初白線寬度只有 0.97 像素，在偶數視窗中心只畫出深色輪廓。修正後四方向均能讀到白線。測試器也改為依 HUD 時鐘確認倒數結束，再送出開鏡。
- **切出與回復**　以 Alt+Tab 切到另一個視窗，量到焦點 ID 變化，切回後保持暫停。間隔超過 10 秒的暫停畫面逐像素相同，按「繼續」恢復。測完返回首頁，再從遊戲正常退出。這些結果無法覆蓋原生桌面的滑鼠加速、Retina 和不同全螢幕驅動行為。

### 對局中縮放與開鏡

另以 Linux Godot 實際視窗執行。兩包資料的 SHA-256 相同，仍從各自的解壓目錄讀取。

- [腰射測試](evidence/v09/scaling/hip.gd)直接載入 Windows 包的 PCK，讀取四條白線的像素。960 × 540、1024 × 576、1025 × 641、1280 × 720、1366 × 768、1920 × 1080、2560 × 1600、3840 × 2160 都有檢查。與專案執行的輸出相同。[GL](evidence/v09/scaling/hip-gl_compatibility.txt) · [Mobile](evidence/v09/scaling/hip-mobile.txt)
- [對戰視窗測試](evidence/v09/scaling/in_match.gd)載入 Mac 包內的 PCK，在十人到齊後凍結模擬，透過設定面板套用低、中、高、切回低、手動 70% 及恢復預設。兩個 renderer 各 22 組。檢查輸出影像尺寸、3D 比例、LightmapGI 快取、MSAA 狀態、視線和畫面中心的紅點。在 4K 視窗，低、中、高內部解析度分別為 960 × 540、1600 × 900、2560 × 1440。[GL](evidence/v09/scaling/match-gl_compatibility.txt) · [Mobile](evidence/v09/scaling/match-mobile.txt)
- [選單測試](evidence/v09/scaling/window.gd)另驗證各 15 組自動比例、手動 70% 與回復。[GL](evidence/v09/scaling/window-gl_compatibility.txt) 與 [Mobile](evidence/v09/scaling/window-mobile.txt) 的尺寸結果均與專案執行相同。上述讀回畫面不計入效能採樣。

### 連續對戰與再戰

兩次測試各從獨立的新設定起跑。均為 1280 × 720 視窗、低畫質、自動比例、對手簡單，從選單進入第一場。操作完視角、裝備、暫停與繼續後，讓對戰進行至正常結算。各場結算後按「再玩一場」，用計分板上的十列文字與統計欄像素確認兩隊重新出現。達到 1,800 秒後，仍等到該場結束，再開下一場檢查計分板，最後回首頁並退出。

| 設定與紀錄 | 結算場數 | 場內牆鐘累計 | 各場 CT 比 T | 結算 RSS，MiB |
|---|---:|---:|---|---:|
| [死鬥、CT、AR-30、Mobile、Wine 125%](evidence/v09/play/tdm9vk.txt) | 5 | 2,077.4 秒 | 50 比 32、30、25、29、26 | 849.21–871.20 |
| [爆破、T、SR-5、GL](evidence/v09/play/demo9gl.txt) | 4 | 2,149.6 秒 | 4、0、2、2 比 5 | 551.41–555.42 |

這是從恢復遊戲或再戰後，到下一次偵測到結果為止的實際經過時間，扣除選單與場間操作，包含同場回合間隔。虛擬機有其他工作及軟體渲染開銷，遊戲時鐘可能比牆鐘慢。這些紀錄只驗證長時間執行與正常轉場，未測得 30 分鐘即時模擬速度。控制程式沒有全程參戰，隊友會自主戰鬥，比分不可用來評估玩家實力或勝率。

| 死鬥 | 爆破 |
|---|---|
| [首場結算](evidence/v09/play/tdm-result.jpg) · [再戰](evidence/v09/play/tdm-replay.jpg) | [首場結算](evidence/v09/play/demo-result.jpg) · [再戰](evidence/v09/play/demo-replay.jpg) · [狙擊鏡](evidence/v09/play/scope.jpg) |

在 Wine 下記錄到系統的 WinRT `CreateDispatcherQueueController` 與 SDR 白位讀取訊息。兩個玩家程序皆以 0 結束，未發現 GDScript 錯誤、物件洩漏警告或非預期退出。

## 反覆切換畫質與資源

使用 Windows Godot 編輯器、Wine 和正式 Windows 包的 PCK。由[測試腳本](evidence/v09/replay/sessions.gd)固定種子，進入十人死鬥，將對戰計時移到結算前最後一步，經正常的結算與再戰訊號載入下一局。主武器在步槍和狙擊槍之間交替，畫質依低、中、高順序切換。這些是 **80 次加速再戰**，沒有計入完整對局或 FPS 測量。

- GL、Mobile 各 40 次再戰，含首場、40 場重開各有 41 個結算點，另取一次回到首頁。每次核對玩家、九名 Bot、上一場的弱參照、訊號連接數、節點和孤兒節點。84 個快照中，結算固定 548 個節點，首頁 23 個，孤兒節點皆為 0。各次離場後上一場物件均已釋放。
- 在中、高檔會快取光照圖與兩張表面法線貼圖，低檔和首頁皆未快取。檢查取樣中的 Godot 記憶體、Linux 的程序常駐記憶體（RSS）及 swap。後 20 次結算的範圍如下。每列涵蓋三種畫質，數字單位為 MiB。

| renderer | Godot 靜態用量 | 引擎回報的圖形用量 | 程序 RSS | 回首頁 RSS | 快照的程序 swap |
|---|---:|---:|---:|---:|---:|
| [GL](evidence/v09/replay/gl_compatibility.csv) | 112.15–112.18 | 74.88–100.13 | 557.64–609.97 | 576.62 | 0 |
| [Mobile](evidence/v09/replay/mobile.csv) | 119.77–119.82 | 103.63–136.97 | 1,027.34–1,030.98 | 1,031.16 | 0 |

首次結算 RSS 分別為 473.51 和 786.49 MiB。載入不同設定後記憶體用量上升，返回首頁也未回到最初水位。未觀察到場景或訊號逐局累積。軟體繪圖、Wine、引擎配置器及快取都會影響 RSS，上述欄位有重疊，不能相加，也無法推論實體顯示卡的 VRAM 用量或長時間無洩漏。[按畫質統計](evidence/v09/replay/summary.txt)另以第 10 至第 40 次再戰為範圍。

## 操作示範與命中紀錄

[操作影片 MP4，28.6 MB](https://raw.githubusercontent.com/ZnPlay/saltwind/58f08a0a321c31df0f6e18dfc663e1857a8e937f/docs/evidence/v09/play/handling.mp4)由 Linux Godot 4.8 的 Movie Maker 載入 Windows 包中的 PCK 錄製。使用 Compatibility、高畫質、1280 × 720、固定 60 Hz。為了清楚觀察各段動作，[拍攝腳本](evidence/v09/play/handling.gd)預置角色、暫停 Bot 決策，改由輸入序列驅動。實際武器、動畫、音效、碰撞、傷害、目標和 UI 都由遊戲計算。三段測試全部通過，沒有位置重置。

| 開始秒數 | [引擎輸出](evidence/v09/play/handling.txt) |
|---:|---|
| 0.000 | AR-30 腰射 6 發再開鏡 4 發，垂直後座力峰值 2.255°。換彈後為 30＋80。P-12 開鏡射擊 3 發，換彈後為 12＋45。最後拔刀揮擊。 |
| 11.183 | 沿 A 區坡道上高台，腳下最高約 1.685 m。狙擊鏡內單發命中，操作槍機並換彈。 |
| 18.417 | 在 B 區半身牆後蹲下啟動，起身後用步槍開鏡射擊 4 發，命中 4 發。 |

剪去每段起迄的準備影格，音訊同步裁切和 15 ms 淡入淡出。輸出 1,537 幀、25.617 秒的 H.264 影片與 48 kHz 雙聲道 AAC。完整解碼無誤，音訊峰值 −2.1 dBFS。影片用於展示操作，無法代表硬體即時幀率或真人命中率。

## 完整 Bot 對局

[Linux 的 288 場](evidence/v09/matches-42001.jsonl)和 [Wine 中 Windows 編輯器的 288 場](evidence/v09/windows-matches-42001.jsonl)均在無視窗的 Godot 4.8 以 60 Hz 執行。兩組使用相同的種子和規則，逐場對照，**288 個配對的所有欄位一致**。兩個檔案 SHA-256 均為 `263d93135306c3efee6001f545824e60449e8aef638d4fd3221e7ae4bec47998`。這裡只列一組的統計，避免把同種子重跑當成更多獨立對局。

| 模式 | 完整場數 | CT 勝 | T 勝 | 和局 | 高一級隊伍得分，三組各 40 場 |
|---|---:|---:|---:|---:|---|
| 團隊死鬥 | 144 | 70 | 74 | 0 | 中等 40、困難 40、專家 40 |
| 爆破 | 144 | 73 | 71 | 0 | 中等 40、困難 40、專家 40 |

- 前 48 場涵蓋 2 模式、2 陣營、4 難度各 3 個種子。玩家欄以中等 AI 接手。之後 240 場讓相鄰等級用同一種子交換陣營，共 120 對。每組以勝 1 分、和 0.5 分計，目標至少 24 分。六組都達到 40 分，Bot 等級差異很明顯，仍需真人試玩判斷難度是否過陡。
- 每場有 10 人、只結算一次，沒有超出步數、卡住到需要重置、任務逾期或擴大重生搜尋。兩模式合計重新尋路 15 次、重新規劃 1 次。爆破 778 回合共 479 次啟動、219 次解除。A 點 182／78 次，B 點 297／141 次。啟動和解除數依各回合的事件紀錄計算。
- 兩個批次都從空白報表目錄開始。Linux 起跑後另修正足部顯示、封面、準星及相關工具，Windows 批次後僅有準星顯示修正。比對各批次的來源檔，對局規則、Bot、角色控制、地圖資料與測試驅動相同。最後用兩個最終原始碼副本各開 6 個全新程序，重跑編號 0、47、48、167、168、287，結果逐欄吻合。Windows 的批次由 Linux 上的 Python 呼叫 Windows 編輯器，轉換日誌與報表路徑。
- [Linux 重算](evidence/v09/matches.txt) · [Windows 重算](evidence/v09/windows-matches.txt) · [各平台和前版的差異](evidence/v09/cross-platform.txt) · [最終原始碼抽驗](evidence/v09/recheck.txt)

這些模擬不跳過移動、射擊、生命或裝設計時。它們驗證規則與 Bot 行為。效能結果另由匯出遊戲的[逐幀資料](V09-PERFORMANCE.md)計算。

### 同級隊伍是否真的在高台交火

相鄰等級比較刻意讓兩隊實力不同，另設一組兩邊都用中等、AR-30 的試驗。用最終原始碼在 Linux 各跑 20 個新種子（43001–43020），每個種子輪替玩家欄位的陣營。玩家欄也由一般 Bot 控制。兩種模式共 **80 場**，獨立於 288 場測試。

[觀察腳本](evidence/v09/terraces.gd)沿用對局套件，只讀每個物理步的腳底位置、接地狀態和攻擊計數。只計平坦平台以內、高度誤差小於 4 cm 且接地的角色，排除坡面和跳躍。任一方有在該平台發動攻擊，該場就記一次。這個數字不反映命中率。最後一擊和同時陣亡也會計入。

| 模式 | CT 勝 | T 勝 | 有人踏上 A／B 高台的場數 | 從 A／B 高台發動攻擊的場數 |
|---|---:|---:|---|---|
| 團隊死鬥 | 17 | 23 | 40／40 | 11／28 |
| 爆破 | 27 | 13 | 40／40 | 40／40 |

- 死鬥兩隊合計分數各 1,924。B 高台在這組戰鬥較常被用來攻擊。
- 爆破共 294 回合，CT 贏 170 回合。A 點啟動 117 次、解除 69 次，B 點啟動 146 次、解除 75 次。這組結果偏向守方，建議真人換邊試玩時留意 A 點守方高台視線、B 點掩體與回防時間。樣本只涵蓋一種難度與主武器，不能推估真人勝率或單獨歸因於地形。
- 80 場有 7 次重新尋路，沒有越界重置、擴大出生搜尋或任務逾期。[摘要](evidence/v09/terraces.txt) · [逐場資料](evidence/v09/terraces-43001.jsonl)

## 升級、聲音與啟動腳本

1. **設定升級**　一份 0.3.0、一份 0.7.1 和一份 0.8.0 的舊設定，皆由先前版本實際存下。將副本交給 0.9.0 Windows 玩家包，各執行初次升級及重開兩輪，共 [6 次啟動](evidence/v09/play/settings-upgrade.txt)。逐欄比對 JSON、進入比賽、瞄準、退出。原有 90% 與 50% 的手動比例未被強制開啟自動縮放，切換自動後重開仍有效。0.8.0 的自動縮放也能保留。舊的 F 瞄準、K 跳躍、反轉及音量保留。新玩家和升級時預選步槍，舊設定若占用數字鍵，會為新增的武器鍵找空位。
2. **音訊**　使用未指定 Dummy 音訊的 Windows 玩家包、Wine WASAPI、單一 PulseAudio 17.0 隔離輸出。兩個 renderer 各載入 27 個聲音資源，從監聽端各錄七段 48 kHz、雙聲道、每段 4 秒的樣本。兩邊的選單、暫停、靜音及返回首頁取樣皆為零。68%、100% 和還原預設的對戰樣本兩個聲道都有輸出。14 段樣本中的最大絕對值為 18,740，低於有號 16-bit 最大值 32,767。[原始音訊統計](evidence/v09/play/audio.txt)可用於確認播放、靜音和恢復，尚未測試實體喇叭、耳機或輸出延遲。
3. **相容模式**　從中文目錄以 Wine `cmd.exe` 呼叫玩家包的 `Compatibility.cmd`，傳入 `--quit-after 20`。[引擎記錄](evidence/v09/play/compatibility.txt)確認使用 OpenGL Compatibility，設定檔雜湊未變。Wine 有 `CreateDispatcherQueueController` 回傳 `0x80004001`、無法查詢 SDR 白階的訊息。兩種 renderer 都有遇到，列為相容層限制。
4. **腳本**　PowerShell 7 解析 `verify.ps1`、`benchmark.ps1`，使用 Bash 和 sh 檢查兩個 macOS 啟動器。在 Linux 暫存路徑用引數記錄器檢查 x86_64 和 arm64 分流、預設三輪、快速模式、高畫質、自動縮放、異常次數和含空白中文路徑。[檢查輸出](evidence/v09/play/launchers.txt)只代表語法與傳參通過，未包含實際 macOS 行為。

## 重現主要測試

建置方法、儲存位置與 Godot 版本見[根目錄說明](../README.md)。從專案根目錄執行下列指令，有需要時把 `GODOT_BIN` 設為 4.8 stable Standard 編輯器路徑。

```sh
bash tools/verify.sh all
bash tools/verify.sh source
python3 tools/matches.py --workers 3 --seed 42001 --resume
python3 tools/matches.py --check docs/evidence/v09/matches-42001.jsonl
python3 tools/matches.py --check docs/evidence/v09/windows-matches-42001.jsonl
python3 tools/check_frames.py docs/evidence/v09/frames
```

要單獨重測武器和坡道，可在匯入後執行下列指令。

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/run.gd -- --suite=weapons --seed=42001
godot --headless --path . --fixed-fps 60 --script res://tests/run.gd -- --suite=presentation --seed=42001
godot --headless --path . --fixed-fps 60 --script res://tests/run.gd -- --suite=navigation --seed=42001
```

要單獨觀察 80 場中等難度對局，請從原始碼根目錄執行以下指令。每一行 `MATCH` 包含該場兩座高台的使用資料。

```sh
godot --headless --path . --fixed-fps 60 --script "$PWD/docs/evidence/v09/terraces.gd"
```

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
| [參考機效能](V09-PERFORMANCE.md)，每模式至少 3 次 | GTX 1650、Iris Xe 待驗 | M1 待驗 | Iris Plus 待驗 |

macOS 原生 `verify.sh package` 有 `lipo` 和 `codesign` 檢查。也可在解壓後的目錄執行下列命令。

```sh
lipo -archs Saltwind.app/Contents/MacOS/Saltwind
codesign --verify --deep --strict --verbose=2 Saltwind.app
spctl --assess --type execute --verbose Saltwind.app
```

前兩項驗證架構和簽章完整性。第三項查詢系統的執行政策。正式分發前，還需要使用有效的 Developer ID 憑證簽署、向 Apple 公證、附加票證，再從乾淨的 Mac 重新下載啟動。
