# 《鹽風》開發紀錄

**1.0.2　持槍、人物與識別**　以 1.0.1 為比較基準，沿用 Godot 4.8 和既有遊戲規則。[開發紀錄](#版本-102) · [畫面參考](VISUALS.md) · [測試紀錄](QA.md) · [效能報告](PERFORMANCE.md)

**1.0.1　第一人稱手部**　接續 1.0.0，調整四種武器的握姿、操作裝置時的指腹位置和動態手腕。三檔使用相同動作與接觸點，各自沿用原有頂點預算。目前可下載 1.0.1 供新版對照。

[遊戲下載與操作](../README.md#下載與啟動) · [手部示範與檢查](HANDS.md) · [本版變更與驗證](#版本-101) · [效能報告](V101-PERFORMANCE.md) · [測試紀錄](V101-QA.md)

**1.0.0　效能優化與驗證**　優先處理文書機的持續掉幀，保留碰撞、爆頭、AI、裝備和地圖。Windows x64、macOS Universal 2 的低、中、高檔皆待原生實機驗收。

[遊戲下載與操作](../README.md#下載與啟動) · [本版變更與驗證](#版本-100) · [效能數據與檢查方式](V101-PERFORMANCE.md) · [測試結果](V100-QA.md) · [原生實機待驗表](V100-QA.md#原生實機待驗表)

**0.10.0　上一版**　承接 0.9.0 試玩回饋。手指隨握把、彈匣與裝置改變姿勢。Bot 依實際位移和地面法線落腳。三檔畫質調整角色與街景幾何。頭部獨立判定，改善移動目標的射擊同步。四級對手都提升槍法，困難與專家增加隊伍戰術。正式效能驗收待驗。

[0.10.0 修正紀錄](#基準與範圍) · [0.10.0 原始碼](https://github.com/ZnPlay/saltwind/tree/c2c7b94a512c999c7ba6180848e2e9c939045134) · [動作對照](ART.md#遊戲畫面) · [爆頭與難度](BALANCE.md) · [重跑測試](V10-QA.md#重跑診斷)

**0.9.0　歷史版本**　以 0.8.0 為基準，依這次試玩回饋擴充首版規格。保留 Godot 4.8 Standard、單機 5 對 5、雙平台、兩模式和四級對手。原生實機仍待驗。

[3 分鐘上手](../README.md) · [M4 起的紀錄](#m4m7-第二階段) · [測試報告](QA.md) · [效能量測](PERFORMANCE.md) · [原生實機待驗表](V10-QA.md#原生實機待驗表)

## 版本 1.0.2

- 比對 PUBG、Rainbow Six Siege 官方商店截圖和影片，保留[參考畫面與比對重點](VISUALS.md)。在 Godot 另設左右側檢視角度，確認握把與指腹、掌根和袖口、肩膀和槍托的相對位置。
- 以方形岩鹽晶體、兩粒飛散的鹽粒和兩道風線重畫 [SVG](../assets/ui/icon.svg)。主選單、README 與匯出圖示共用一份圖檔，另在專案說明和 README 標明 AI 協作。以 Godot 4.8 匯入成功，52 項 smoke 檢查與 3 項切換場景檢查通過。OpenGL 軟體繪圖擷取 51 張基準畫面，確認 1366 × 768 主選單顯示。
- 重算上臂長度、前臂方向與腕口，調整手槍雙手包覆、刀柄和彈匣握位。步槍拉柄改由食指和中指勾住，狙擊槍由三指持住槍機，手槍轉動後再從上方握住套筒。三檔共 167 項 gloves 檢查通過，包含 51 項新增的握持接觸和套筒內部排除檢查。以三軸短線段測量指腹和實際模型表面的距離，另排除手指伸進套筒內部的情況。
- 更新握把、護木開孔、拉柄、瞄具、套筒、槍托和刀柄。沿用四個變形通道與單次場景渲染。Godot 4.8 通過 38 項 ADS 檢查。三檔合計 5,127 個手勢取樣、6,155,776 個三角形方向檢查未見翻面或近裁切問題。逐格檢查三種槍的換彈動作，包含手槍空匣路徑，共 1,314 個取樣，兩手網格相交 0 次。[檢查方式與限制](VISUALS.md#如何檢查)
- 第三人稱改用四種武器各自的握位、外形與槍口位置，更新兩隊臉部、領口、織物與背心。肘部和臂章跟著袖子彎曲。保留每人 13 根骨骼與一張全身網格。低檔兩隊合計近景三角形數從 15,466 改為 15,428，未計獨立武器。
- 用同一份換彈進度驅動第一、第三人稱的彈匣。第三人稱武器在同一表面移動彈匣頂點。Godot 4.8 通過 196 項 presentation 檢查，新增 60 項涵蓋瞄準對位、前臂轉動、彈匣跟手、切槍與重生等條件。[姿勢檢查範圍](VISUALS.md#重跑姿勢檢查)
- 用兩隊新模型重新檢查 41 項爆頭判定、38 項 ADS、167 項手勢，全數通過。以 Forward+ 離線重拍 CT 主選單背景，對戰不會啟用選單的景深效果。
- 將專案與兩個匯出預設更新至 1.0.2。以 Godot 4.8 重新擷取 Mobile 1920 × 1080 和 Compatibility 1280 × 720 各 51 張，檔案與尺寸檢查通過。新版與 1.0.1 的原生效能報表分開判定。5 組 Python 驗收工具測試、52 項 smoke 和 196 項 presentation 通過。Windows 與 macOS 實機皆待驗。
- 從兩份獨立的原始碼副本逐一核對 406 個檔案。兩個玩家包的 PCK 均為 279 項，與 1.0.1 相比，231 項完全相同、46 項更新、2 項新增。[封裝檢查](evidence/v102/packages/packages.txt)通過。從 Windows 執行檔和 Mac App 取出[14 個 PNG 圖示項目](evidence/v102/packages/icons.txt)，檢查格式、尺寸與版本。另驗證 macOS 兩個架構的 ad hoc 簽章頁面摘要。
- Linux 和 Windows（Wine）編輯器各自通過[20 組共 896 項檢查](evidence/v102/checks.txt)和 4 個預期非零結束案例。兩邊各 1,824 次阻擋測試沒有停滯重試，30、60、120 FPS 上限下每 300 個物理步均移動 27.500050 m。
- [發行 PCK 射擊測試](evidence/v102/probes.txt)在兩個編輯器各跑 59,904 發瞄準射擊、40,960 組補射及 34,560 筆橫移。動態頭部關節的位置有變動。只有對準先前姿勢的 54 列分組結果不同。改用碰撞區中心的[控制組](evidence/v102/tracking-comparison.csv)，兩版各自用兩個編輯器檢查，四份 CSV 完全相同。
- 在換彈結束前後兩個物理步間切換武器。兩個編輯器、15／30／60／120 FPS 和八種起始步數合計[步槍 320 組](evidence/v102/switch-rifle.jsonl)、[狙擊槍 320 組](evidence/v102/switch-path.jsonl)通過。
- 以兩版發行 PCK 量測抽匣與插匣時的[食指和拇指距離](VISUALS.md#握住彈匣時的距離)。共 36 筆，涵蓋三檔與三種槍。新版兩個指定取樣點都在 1 mm 內，另保留各項的數據與檢查限制。
- 以同一個 Godot 編輯器對照兩版 PCK，在相同輸入與呈現步長下取得[60 個固定鏡位的繪製計數](evidence/v102/draws.csv)。低檔兩個 renderer 的平均圖元數各減少約 1.9%，中、高檔各增加約 1.9% 至 2.0%。紋理記憶體增加 1.33 至 1.34 MiB。未把這組的畫面更新率當作實機 FPS。
- 用發行包相同的 PCK 重錄三段[第一人稱動作](evidence/v102/handling.mp4)，長 21.9 秒，共 1,314 幀。H.264 與 48 kHz 雙聲道 AAC 解碼通過。22 行[動作與射擊事件](evidence/v102/handling.txt)跟 1.0.1 一致。
- 同步錄製兩版旁觀鏡頭，確認射擊、換匣和彈量事件一致，再和第一人稱回放組為 [31.7 秒、9 段對照影片](evidence/v102/compare.mp4)。檢查 1,902 幀和音軌，另取 42 個時間點逐側比對亮度。[擷取時間和校驗碼](evidence/v102/compare.txt)
- 用 Linux 與 Windows（Wine）編輯器各完成 288 場十人對戰，兩份 JSONL 完全相同。[比對 1.0.1](evidence/v102/match-comparison.txt)時只略去版本和來源識別碼，其他欄位全部一致。每個環境含 818 個爆破回合、565 次啟動和 206 次解除，兩組出界回復均為 0。
- 兩版合計量測 [2,375,424 次第一人稱動作](evidence/v102/view-cost.csv)和 [72 輪九人骨架更新](evidence/v102/rig-cost.csv)。低檔步槍換彈每次多用約 0.96 微秒。九人骨架每步多用約 0.023 至 0.050 ms，時間不含繪圖和 AI。
- 玩家包內兩支啟動器共完成 [18 輪快測](evidence/v102/launchers.csv)，核對 404 個幀間隔。另測四種 Release 執行組合，均正常退出。啟動器快測和[固定時間步](evidence/v102/clock.csv)均排除在正式效能數據之外。
- 重拍玩家包的 [102 張固定畫面](evidence/v102/views.csv)，Vulkan 和 OpenGL 各 51 張。每張 Vulkan 圖片均和匯出前相同。加入[三檔畫質與舊版圖像對照](VISUALS.md#三檔畫質)及[新標誌](VISUALS.md#鹽晶與風)。
- 在 [Vulkan](evidence/v102/office-mobile.txt) 與 [OpenGL](evidence/v102/office-gl_compatibility.txt) 各跑 45 秒低檔自動調整。兩次都從 75% 經過 67.5% 降至 60%，HUD 尺寸不變。畫質切換、放大與縮小視窗、改為手動 85% 皆通過。
- 封鎖對外連線，從桌面把鍵鼠事件送入正式遊戲。Windows／Wine 與載入 Mac PCK 的 Linux Release 範本各完成死鬥及爆破，四場均結算、再戰十人、回首頁與正常退出。另測狙擊槍射擊、裝填和切槍。五次皆確認失焦暫停與繼續。[離線操作記錄](evidence/v102/input/players.csv)
- Windows／Wine 在低檔自動、Vulkan、死鬥的連續離線測試中累計場內 1,969.1 秒。11 場都看到結算和下一場十人計分板，最後正常退出。
- Linux Release 範本載入 Mac 包的 PCK，低檔自動、OpenGL、爆破累計場內 1,969.9 秒。6 場均結算並完成再戰檢查。兩組連續測試皆無崩潰或停滯，保留[Windows／Wine 的 11 場](evidence/v102/input/soak-wv.json)及 [Linux 的 6 場](evidence/v102/input/soak-lg.json)時間與 RSS。
- 兩個編輯器、兩種 renderer 和兩版 PCK，交替執行 [24 輪低檔自動死鬥](evidence/v102/live-auto.csv)。[20,973 個幀間隔](evidence/v102/live-auto.jsonl)和 48 次解析度切換都已核對。三輪中位數在兩組 Vulkan 路徑下降，OpenGL 則略有上升。為釐清波動，保留全數原始紀錄，另以固定比例比較。
- 低檔固定比例首批 156 輪均通過路線檢查，獨立核對 235,351 個幀間隔。兩版各 78 輪中，1.0.1 有 34 輪、1.0.2 有 31 輪接近 60 Hz 模擬目標。Windows／Wine 在 Vulkan 60% 比例的死鬥、爆破 FPS 中位數均下降，另列複測。
- 中檔 1080p 的 48 輪均跑完路線，這台主機以 CPU 繪圖時沒有一輪能維持接近 60 Hz 的模擬速度。低、中檔目前共核對 204 份報告、258,120 個幀間隔。
- 高檔 1080p 的 Vulkan 24 輪跑完路線，OpenGL 24 輪都只經過 2 到 3 個檢查點，未達最低 4 個。1.0.1 與 1.0.2 各有 12 輪退出碼 5。未完成輪次保留幀間隔及執行紀錄，和 720p 補測分列。
- 兩版低檔手動 50% 的 48 輪和高檔 OpenGL 720p 的 24 輪都走完路線，分別有 44 輪和 0 輪達到每秒 59.5 至 60.5 個物理步。全部共產出 324 份報表，300 輪完成、24 輪未完成，兩版的完成數相同。
- 低檔自動 Vulkan 另跑 [16 對共 32 輪](evidence/v102/vulkan-pairs.csv)，每個環境各 4 對由舊版先跑、4 對由新版先跑。29,962 筆幀間隔、64 次降檔通過核對。Linux、Windows／Wine 都有 4 對新版 FPS 較高、4 對較低，兩組新版的 p95 中位數仍較高。
- 從 [324 輪固定比例測量](evidence/v102/FRAMES.md)重算 393,119 個幀間隔。50 組完整對照的平均 FPS 變化中位數為 +1.07%，p95 幀間隔為 +0.65%。新版低檔 102 輪中，52 輪接近 60 Hz 模擬速度。Windows、macOS 的原生效能與操作仍待實機驗收。
- 針對低檔首批 FPS 降幅超過 10% 的四組做 [32 輪固定比例複測](PERFORMANCE.md#低檔-vulkan-固定比例複測)。56,623 個幀間隔重新計算通過。16 對中，新版有 9 對平均 FPS 較高、7 對較低。把 Linux／Vulkan 固定 75% 死鬥的較長 p95 列為原生實機優先複查項目。

## 版本 1.0.1

- 以 1.0.0 效能版為基礎，合併手部開發分支。保留開鏡時略過遮蔽動作、退鏡還原，以及換彈中斷時復位的邏輯。射擊、難度與傷害規則保持原樣。
- 改以彎肘方向和固定前臂長度求袖子位置，限制手腕反折。調整護木托持、雙手握槍、換彈取放、捏握槍栓、揮刀與抬指換鍵。模型使用一體式手套和四個混合通道。
- Godot 4.8 重新烘焙六個手部網格。烘焙前後各通過手部 116 項、ADS 38 項以及 5,127 個姿勢取樣。檢查三檔畫質與武器、換彈和按鍵的 1920 × 1080 畫面。詳細數值與限制見[手部紀錄](HANDS.md)。
- 從乾淨 Git 來源匯出兩平台玩家包。驗證 ZIP 內檔案、PCK、PE、macOS 雙架構執行檔與 ad hoc 簽章中的頁面摘要。277 項遊戲資料裡，268 項與 1.0.0 相同。變更限於六個手部模型、兩個視覺腳本及專案設定。
- Linux 和 Windows（Wine）編輯器各自通過 785 項回歸檢查和 4 組預期失敗，兩邊的名稱與順序相同。另用兩版 PCK 量測八種[第一人稱動作成本](V101-PERFORMANCE.md#101-手部更新成本)，保留三檔各六次結果。
- 以發行 PCK 在 Vulkan 與 OpenGL 各擷取 51 張畫面，加入[四組遊戲畫面對照](HANDS.md#遊戲內對照)。確認兩種 renderer 能在低檔自動模式調低 3D 比例，並在換檔和改變視窗尺寸後正確還原。
- 跑過 18 輪[玩家包啟動器快測](V101-QA.md#啟動器與實時檢查)。報表完整，效能檢查工具能拒收快測與固定步長結果。Windows 使用 Wine，macOS 啟動參數在 Linux 測試，原生待驗。
- 記錄[兩次切槍流程中斷](V101-QA.md#對戰中兩次未完成的切槍檢查)。第二次拍到出局與重生。改成先移到中路側面後，完整切槍動作成功。另在兩個編輯器重播步槍和狙擊槍切換時序，各 320 組通過。
- [四場斷網對戰](V101-QA.md#離線玩家操作)跑完死鬥與爆破，測試組合包含 Windows／Wine 和載入 macOS 遊戲資料的 Linux 範本。四場均確認暫停、恢復、再戰與十人計分板。狙擊槍與其他武器切換另以 Windows 玩家包確認。
- 以實際發行 PCK 錄製[手部操作影片](HANDS.md#發行版動作影片)，三段共 1,314 幀。核對錄影期間的彈量、命中和回放結果，22 行事件與同腳本的 0.10.0 紀錄相符。影片不計入效能驗收。
- [每個編輯器完成 288 場](V101-QA.md#十人完整對局)，兩份逐場資料的 SHA-256 相同。扣除版本識別欄，所有欄位均與 1.0.0 相符。每邊共 2,333,597 個物理步，無出界回復。
- [低檔自動連續遊玩](V101-QA.md#連續-30-分鐘離線遊玩)兩組皆超過 32 分鐘，分別完成 11 場死鬥與 6 場爆破，可正常回首頁與退出。Wine 結算 RSS 在第 4 到 11 場介於 937.7 至 946.8 MiB，仍需原生長測。
- [兩版低檔自動模式](V101-PERFORMANCE.md#低檔自動實玩對照)共 24 輪，每輪至少 60 秒，重算 23,661 個幀間隔。兩版都完成兩次降檔，實際物理步接近 60 Hz。軟體繪圖沒有達到 30 FPS。這組結果不計入原生驗收。
- 低檔第一批 156 輪全數完成路線，核對 233,518 個幀間隔。兩版共 26 組配置與模式，1.0.1 相對 1.0.0 的平均 FPS 變化中位數為 +0.29%，p95 幀間隔變化中位數為 +2.86%。1.0.1 的 78 輪中有 32 輪實際達 59.5 至 60.5 個物理步／秒。全程用軟體繪圖，仍無法確認原生文書機表現。
- 1080p 中檔 48 輪完成指定路線，23,807 個幀間隔。八組平均 FPS 變化中位數為 −0.48%，p95 幀間隔變化中位數為 +0.26%。兩版都未在軟體繪圖環境達到原生目標的幀率。
- 1080p 高檔 48 輪共核對 15,797 個幀間隔。Vulkan 24 輪均完成指定路線。OpenGL 共 24 輪，其中 1.0.0 有 8 輪、1.0.1 有 10 輪只經過 2 至 3 個檢查點，未達 4 個，測試回傳 5。這 18 輪保留原始資料，不計入版本變化百分比。兩版 OpenGL 的實際物理步中位數皆低於每秒 14 步。
- 低檔手動 50% 補測 48 輪，1280 × 720 視窗的 3D 為 640 × 360，核對 112,358 個幀間隔。一輪因主機連線中斷未輸出報表，保留中斷記錄，重跑該輪並補完最後一輪。兩版各 24 輪皆走完路線，軟體繪圖仍低於 30 FPS。合計低檔 204 輪、34 組，比較 1.0.1 對 1.0.0，平均 FPS 變化中位數為 +1.11%，p95 幀間隔變化中位數為 +0.81%。
- 高檔 OpenGL 額外以 1280 × 720 測死鬥和爆破，兩版各 12 輪都走完路線，合計 7,335 個幀間隔。1.0.1 的物理步中位數為每秒 19.87，仍低於目標。
- [本版與 1.0.0 的實測報告](V101-PERFORMANCE.md#101-與-100-實際開窗比較)收錄 324 輪，逐一重算 392,815 個幀間隔與 54 組摘要。306 輪走完路線，18 輪未完成。遊戲速度、實際 FPS 與原生平台待驗項目分開記錄。兩版 Windows、macOS 玩家包各有獨立下載連結和 SHA-256。

## 首版 M0 到 M3

規格為根目錄的 [Saltwind-Plan.md](../Saltwind-Plan.md) v1.0。這次目標為 M0–M3。工作區起初沒有專案、版本歷史或既有程式。完整閱讀 01–10 節後，將附件原文保留在根目錄，並原樣取出第 06 節的 JSON 作為唯一地圖座標來源。平面圖供對照。

**首版狀態**　M0–M3 的遊戲功能已實作。Windows x64、macOS Universal 2 測試包皆已匯出，目標硬體實機驗收待驗。操作請見 [README](../README.md)，可重跑測試與證據請見 [QA](M3-QA.md)，逐幀數據請見 [PERFORMANCE](M3-PERFORMANCE.md)。

## 環境與驗收界線

- 2026-12-16 開始。Cloud 為 Debian 13 x86_64，4 vCPU 配額、16 GiB RAM，沒有實體 GPU。圖形驗證使用 Xvfb 與 Mesa 軟體渲染。
- 預裝 Godot 4.7.2。個別下載 Godot Standard 4.8.stable.official.6b1d9928d 與 4.8.stable Export Templates，透過官方 godot-builds 4.8-stable release 的 SHA-256 驗證。分別為 df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893 和 b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78。以下 godot 均指這個 4.8 Standard。
- Windows、Apple Silicon、Intel Mac 及各參考 GPU 的實機驗收均待驗。匯出成功、檢查架構、模擬執行和實機遊玩分開記錄。
- 路線為 M0 骨架、M1 操作原型、M2 地圖與單一 Bot 導航、M3 5v5 團隊死鬥。爆破玩法留 M4，難度調校留 M5，美術精修與正式發行留 M6–M7。

## M0　雙平台骨架

起始紀錄。已建立專案目錄與授權清單，取得離線繁中字型。預計測試乾淨匯入、正負測試退出碼、設定保存及兩平台匯出。

### M0 驗收

- 已實作主選單、陣營選擇、設定與改鍵、繁中 UI、版本及雙平台 preset。檔案為 project.godot、export_presets.cfg、game/main.*、settings/、ui/、assets/、tests/{run,suite,smoke}.gd。啟動 godot --path .。此階段啟動對戰只顯示骨架提示。
- 乾淨副本執行 godot --headless --path . --import 後，以 godot --headless --path . --script res://tests/run.gd -- --suite=smoke 通過 29 項。故意失敗 self_fail 退出 1、無案例 self_empty 退出 3、未知套件 invalid 退出 2、self_timeout --timeout=1 退出 124。摘要有版本、seed、案例數、失敗及最後事件。
- 修正首次匯入時預讀字型、按鍵遮罩常數及 JSON 數值經解析為 float 導致合法設定被重設。設定覆寫、損壞備份、還原與按鍵重複已覆蓋。將資產 CSV 改以 keep 匯入，避免 Godot 將其視為翻譯表。
- 已執行 Godot --headless --path . --export-release "Windows Desktop" build/windows/Saltwind.exe 及同指令搭配 "macOS" build/macos/Saltwind.zip。兩者匯出成功。Windows 為外置 PCK，Mac 檢得 arm64 與 x86_64 主程式及內建 ad-hoc 簽章。未作 Developer ID 簽署、公證或實機驗收。
- 用 Linux Vulkan Mobile 軟體渲染 1280×720 檢視首頁、開局、設定及按鍵頁。Windows 匯出程式在 Wine 10 可用 headless 啟動與結束。三種目標實機的繁中顯示與操作待驗。
- 下一步為 M1，小型測試場、共用角色及第一人稱操作。
- 補驗 M0。Windows x64 Release 在 Wine 10 + Xvfb + Mesa OpenGL Compatibility 已實際渲染繁中主選單。Wine 回報 WinRT CreateDispatcherQueueController 未實作與 SDR white level 讀取警告，視窗仍可正常顯示。此結果不能替代 Windows 實機。

## M1　第一人稱原型

起始紀錄。將動作、生命、能量與時間留在 60 Hz 模擬層，鍵鼠和後續 Bot 都輸出同一種指令。先在獨立小場景驗證，再接白井市集。

### M1 驗收

- 已實作 game/actors/、game/match/match_controller.gd、game/maps/practice_yard.gd、game/visual/、ui/hud.gd、data/tuning.gd、game/main.gd。可在小場地操作，使用 Esc 或切換視窗暫停，點擊繼續、設定、重置或返回首頁。測試場保留為 M1 回歸用例。
- godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=controller 通過 28/28。包含斜移、慢走、跳躍、低處蹲行與起身、視角、牆面、隊友、4 次命中、11 tick 間隔、90 tick 補充、出局立即停用碰撞、準備期暫停 600 步、失焦與重置。第一次隊友測試沿用了上一項已減少的 HP，改以遮擋前後的實際血量比較後通過。
- godot --headless --disable-vsync --max-fps N --path . --script res://tests/run.gd -- --suite=movement 依序以 30、60、120 執行。300 個物理步，記錄到 150、300、598 個 process frame，三者皆 27.500008 m，差異 0%。這是輸入和物理測試。smoke 回歸亦通過。
- 已以 Xvfb 實際渲染 Mobile 及 Compatibility 的準備、遊玩和暫停畫面，修正天空過曝、亮背景上提示的對比度。軟體 OpenGL 無法控制 VSync。目標硬體操作手感與長時間穩定性待驗。
- 下一步為 M2，依原始 JSON 烘焙街區碰撞與導覽資料，實際走完 20 組路線。

## M2　白井市集與單一 Bot

起始紀錄。地圖產生器將同一份 1 m 格資料用在碰撞、合併地表、導航、出生與除錯圖。

### M2 驗收

- 已實作 game/maps/market*.gd、whitewell.tscn、baked/、limestone.gdshader、tools/{build_map,map_navigation,market_art}.gd、game/bots/、tests/{navigation,bots}.gd。從首頁進入白井市集。開發時可開啟場景的 Inspection 圖層看可走區、牆界及候選點，碰撞可由 Godot 的 Visible Collision Shapes 檢查。Zones 在死鬥隱藏。
- 執行 godot --headless --path . --script res://tools/build_map.gd。JSON 與計畫原文一致。11 間、18 路、4,576 格，內縮後 3,444 格，合併 61 個地面、230 個碰撞形狀和 884 個導航多邊形。正式執行載入產生好的場景。
- 以 godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=navigation 執行真實物理步，36/36 通過。10 起點分別到 A/B，20/20 在 9.067–13.583 模擬秒內到距中心 0.57 m 內，逐步檢查無穿牆或出界。1.6 m 眼高的對向射線 25/25 被地形遮擋。40/40 候選點淨空，4,576/4,576 格命中 Y=0 地面。井座碰撞頂高 2.5 m。
- 同一入口 --suite=bots --seed=42001 通過 8/8。100 次中等反應在 21–30 tick，樣本中位數 25 tick。遮牆、視野外、記憶過期、聲音事件和靜音移動通過。已用單一 Bot 開局，觀察查路、移動、對戰。完整四級難度留 M5。
- Jolt 在加速導航出現 job system 佇列警告。比較內建 GodotPhysics3D，保持所有路線通過且無該警告，採用後者。重新跑 smoke 29/29、controller 28/28、navigation 36/36、bots 8/8。重跑 30、60、120 FPS 限制為 27.500050 m、27.500050 m、27.500050 m，差 0%。
- 在 Linux 軟體渲染檢查西廊、中庭、東廊、出生區、A/B，修改陰影深度精度與交疊屋頂。實體 GPU 仍待驗。下一階段串接完整團隊死鬥。

## M3　完整團隊死鬥

起始紀錄。將以整批 tick 的比分決定結果，重用同一組 10 個角色，驗證暫停、重生、達標、逾時、重開及雙平台匯出。

### M3 初次整合

- 加入 game/match/deathmatch_rules.gd、game/maps/spawn_selector.gd、角色生命序號、同一步接觸彙整與 9 名中等 Bot。對戰中一個 MatchController 管理唯一時鐘，結算後清空佇列。
- 首次自動整場觀察到每次重生都擴展候選區。查得地圖 iteration 非零時仍可能是空白版，修正為檢查目前區域是否擁有 A 的導航點。固定小型地圖只在載入時同步建立導覽，導航就緒後候選由 0 恢復到 40。重跑正常對局無擴展紀錄。
- 兩名相向移動 Bot 曾重複卡在相同角落。加入碰撞後的短暫側移和已有人佔用終點的抵達判定。相同 seed 的下一場正常對局到 49–50，未觸發卡住重查、出界或備援重生。此單場僅作除錯紀錄。

### M3 對局驗收

- 完成 ui/hud.gd、ui/results.gd、game/main.gd。加入雷達、隊友標記、命中、右上事件、Tab 記分、倒數與再戰。已檢視 Compatibility 1280×720 的實際 UI 排版。版面測試使用注入的比分，對局結果另由下列測試取得。
- tests/rules.gd 初測中，回復點已遭其他角色占用，替換成確實空置的合法點，再另測無法回復且不計分的路徑。重跑 34/34 通過。R01 同 tick 和局、R02 重複事件、R08 準備與重生等候、保護期與時間到皆已覆蓋。
- godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=matches --seed=42001 通過 27/27。CT、T 各 3 場正常結算，玩家欄位由測試控制器操作，各場有 9 名一般 Bot。再戰各 10 名角色，切換陣營與退出重開 20 次，返回主選單節點數固定 24，暖機後靜態記憶體差異小於 2 MiB。未測跨模式切換。
- 下一步為離線聲音與脈衝回饋、Release 效能採樣、乾淨打包和平台檢查。

### M3 音效、效能與補測

- 以 godot --headless --path . --script res://tools/build_audio.gd 產生 13 個自製 PCM 資源，包含風聲循環、腳步、脈衝、補能、命中、出局、重生及結算。game/visual/feedback.gd 限制音源與短暫光跡數量。Xvfb 搭配 Dummy 音訊驅動檢查播放、暫停、繼續和結束，沒有實際聆聽。關閉時曾因 AudioStreamPlaybackWAV 尚在混音而出現未釋放警告，改為卸載對局後讓混音緩衝完成，重測無警告。
- game/benchmark.gd 與 tools/benchmark.{sh,ps1} 已實作。只允許有畫面、實時的測試，完整測試限 Release。短測使用 --quick，與標準結果分開。量測不讀寫玩家設定。修正 ViewportTexture.get_size() 在 Canvas 縮放下會和擷取像素尺寸不符，改記錄視窗像素。無畫面呼叫正常拒絕並退出 2。
- Windows x64 Release 在 Wine 10、Mesa llvmpipe、OpenGL Compatibility、1280×720、低畫質各完成一輪調整前的 30 秒暖機與 120 秒採樣。100% 為平均 12.83 FPS、p95 114.93 ms，50% 為 17.11 FPS、96.09 ms。只代表虛擬機軟體渲染。效能報告見 PERFORMANCE.md。
- 固定西廊視角嘗試降低投影成本，分開比較無投影、移除裝飾、單層及雙層投影。更新 tools/{market_art,build_map}.gd、game/visual/world_light.gd、game/maps/market.gd 與烘焙檔。將街屋以 20 m 區域合批，低畫質保留建築、布棚與角色投影，略過細部飾條投影，採單層日照陰影。該視角三角形提交量由 213,472 降至 92,274。比較三個角落的遮蔽剔除後，用內縮的建築和井座產生 OccluderInstance3D。未修改碰撞與走廊。
- 測試補入雙方實際脈衝同一步命中、被遮住的近點優先、無進度重查、改換目標、效能百分位。初次將測試角色瞬移後立刻判定而雙方未命中，改在準備期先讓物理世界同步。實測同一步兩名角色都出局、50–50，只結算一次，過 181 步仍無重生。重建後重跑 smoke 33/33、rules 37/37、navigation 42/42、bots 8/8 和 controller 28/28。
- Windows 匯出程式於 Wine Compatibility 的鍵鼠視窗測試已通過首頁、選邊、3 秒倒數、移動、脈衝、補能、Tab、Esc、繼續、回首頁與離開。暫停 10 秒前後圖片逐像素一致，程式退出 0。下一步為全程 Release 對局、重開和乾淨重建驗證。

### M3 乾淨建置與平台驗證

- 入口為 tools/verify.sh 與 tools/verify.ps1，共用只需標準函式庫的 tools/verify.py，避免兩份建置邏輯漂移。建置端需 Python 3.9 以上，遊戲端只使用官方 Godot 4.8 Standard 範本與 GDScript。新增 tools/launch/、兩套 benchmark 腳本、README、QA 和效能文件。
- 首次從 Wine 執行 Windows Vulkan Release，在進 3D 時發生 segmentation fault。舊版、關閉剔除、改用英文字路徑、Mesa 26.1.6 仍能重現。相同 PCK 使用 Linux Release Vulkan 和 Windows Wine OpenGL 均成功。Wine 10 搭配 Mesa 25.0.7 lavapipe 時，在測試程序預載 Linux 系統的 libm.so.6，英文路徑及中文加空白路徑均順利進場。這項調整僅用於此測試電腦。Windows 與 macOS 測試包均不包含 Wine 或 Linux 驅動程式。
- 使用 Xvfb 私有視窗實際送出鍵鼠事件。Windows Release 在 Wine Compatibility 1280×720 以 CT 打到 CT 39–T 50，在 Wine Vulkan 1280×800 以 T 打到 CT 50–T 49，均能再戰、確認 5+5 名角色與歸零，返回首頁後退出 0。這兩場使用正式規則，腳本只在開場操作角色並檢查暫停，後段讓 Bot 繼續行動。不是原生 Windows 裝置或真人手感驗收。
- Vulkan 的首次 3D 載入有機會讓「開始」按鈕留在畫面，改先繪出白井市集載入畫面，再建立場景。已用 1280×800 確認。經 Windows 執行檔更改跳躍鍵 K、音量 51%、反轉垂直視角、3D 比例 90% 和陣營後，短測前後設定 SHA-256 一致，重開仍保存。恢復預設保留已選陣營。
- 額外讓 10 位角色整場無法發出脈衝以避免提早到 50 分，使用 --headless --fixed-fps 60 依序模擬準備 180 步與正式 28,800 步，無跳時，0–0 於 00:00 結算，結果訊號 1 次，後續 200 步仍凍結。
- Linux PowerShell 7.6.11 跑 tools/verify.ps1 test 成功。另將原始碼 ZIP 解到含空白與中文的新目錄，使用空的 Godot 設定與快取，執行 bash tools/verify.sh all 成功。182 項正向檢查，另有 4 項故意失敗的退出碼檢查。完整對局及導航數據見 QA.md。未使用已存在的 .godot 目錄。
- 解開最終雙平台 ZIP。兩份 PCK 逐項比對共 126 個檔案，內容一致。Windows 為 x86_64 PE32+。Mac 兩架構的 Mach-O 內含 ad-hoc CodeDirectory，逐頁雜湊與 CodeResources 三個資源皆吻合，主程式和兩個 .command 可執行。原生 lipo、codesign、開啟遊玩、Gatekeeper 及目標機效能都另列待驗。

### M3 整合版的基準與補驗

- 以整合版 Windows x64 ZIP 解壓的 Release 執行檔量測。參數為 `--disable-vsync --resolution 1280x720 --rendering-method gl_compatibility --audio-driver Dummy -- --benchmark --mode=tdm --seed=42001 --quality=low --scale=1`，另換為 `--rendering-method mobile`。兩組各三輪，皆完成 30 秒暖機與 120 秒採樣。Compatibility 每輪平均 16.81–17.44 FPS，Mobile 每輪平均 10.14–11.61 FPS。這是虛擬機 CPU 渲染的瓶頸，仍低於最低參考門檻。
- 逐輪以獨立腳本從 CSV 的整數微秒重算統計，核對實際路徑、9 名 Bot、畫質與 settings.json 未變動。原生參考硬體留待實測。接續以 50% 固定 3D 比例對照、執行更多種子交換陣營及離線長時間連續再戰。

### M3 設定檔邊界、音訊與焦點

- 以 183 組異常欄位補測設定。原先截斷檔和重複鍵能順利還原，但 JSON 合法、version / team / quality 是字串、字典或陣列時會產生 12 次 GDScript 比較錯誤。改由 settings/preferences.gd 先驗證數值型別與有限性，再比對數值。tests/smoke.gd 增加 3 組原檔逐位元組保留及預設值測試。重跑 smoke 36/36、異常值 183/183，沒有 SCRIPT ERROR。這項修正之後另行乾淨建置玩家包。
- 補測 benchmark 未開放模式、headless、非法縮放，測試入口負 seed、重複選項，5 次皆退出 2。tools/check_frames.py 可從原始 CSV 獨立重算正式跑次，拒絕不連續的列、短測、錯誤數值、間隔數、Bot 數及缺少路標的報表。初次完整量測的 8 份 CSV 加上優化前 2 份都通過重算。50% 對照時 Compatibility 21.39 FPS，Mobile 18.63 FPS。
- 在 Linux Compatibility 視窗，以 AudioEffectCapture 從混音端讀取 6 段資料。環境音、左右兩側音源、本機動作皆非靜音。左右聲道能量隨位置變化，暫停歸零，恢復有聲，沒有丟棄取樣。硬體聽感待驗。在 Mobile、Compatibility 的低及中畫質各保留一張西廊進中庭的固定視角圖，兩個角色在相同時間步抵達相同位置。
- 直接要求無視窗管理器的 Xvfb 切換 X11 焦點未看到暫停。改在私有 Xvfb 加入 xfwm4，實際送出 Alt+Tab，確認焦點由遊戲移到測試視窗再切回。Wine 10 的 Windows Release 成功進入暫停，10 秒前後像素一致，繼續、首頁與正常結束通過。未改動遊戲的失焦處理。
- 另保留 Saltwind-M0-M2.zip 開發快照。僅清除 M0 素材清單的自動翻譯產物並設為 keep。重新解壓，三版都用 Godot 4.8 --headless --import 與 --quit-after 5 測試開啟。M0 smoke 29/29，M1 加 controller 28/28，M2 再加 navigation 36/36 和 bots 8/8，全數通過。[分階段測試](evidence/checks/milestones.txt)

### M3 地圖輸入與可重跑的時限測試

- 設定檔修正後在新的中文路徑執行 bash tools/verify.sh all，185 項正向檢查與 4 個預期非零退出全部正確。雙平台包解壓後 PCK 相同，SHA-256 為 a8859da51b5a2f044419f264c6b1e40ecf53e98bc8e47e631cfe85fbf14217e9。用這個版本進行 Wine 長測。限制測試程序使用非 Unix 網路 socket，先驗證建立 IPv4 與 IPv6 的 TCP / UDP socket 均返回 ENETUNREACH。設定檔 team 欄位改成陣列後，實際看到繁中備份提示，備份內容完全一致，進場後預設設定重新寫回。
- 補測白井市集資料欄位，發現 4 種非字串 id 會觸發 GDScript 比較錯誤。game/maps/market_layout.gd 先檢查型別，tests/navigation.gd 加上非字串 ID 的錯誤訊息檢查。重跑 60 個無效值均回報錯誤，沒有腳本例外，navigation 43/43 通過，20 條實走路線最慢 13.583 秒。沒有修改 JSON、場景幾何或導航資料。
- 把先前的全程超時測試整合為 tests/clock.gd，加入 tests/run.gd 及 tools/verify.py。可以用 `godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=clock` 單獨重跑。

### M3 最終建置

- 從更新後的原始碼 ZIP 另解壓到空白的中文目錄，使用獨立的 XDG_DATA_HOME、XDG_CONFIG_HOME 與 XDG_CACHE_HOME。Linux PowerShell 7.6.11 執行 `pwsh -NoProfile -File tools/verify.ps1 all` 成功。Godot 4.8 Standard 的 smoke 36、controller 28、三種 FPS 上限各 2、navigation 43、bots 9、rules 37、clock 4、matches 27，共 190/190。另有 4 個故意失敗的退出碼符合預期。5 模擬秒平移三次都是 27.500050 m。完整超時測試全程未跳時。詳見 [QA](M3-QA.md)。
- Release 輸出為 Saltwind-Windows-x64.zip 及 Saltwind-macOS-Universal.zip。兩平台共用 PCK 屬於同一個建置，共 126 項，SHA-256 為 1cefb5b77130b6168fd46f8b6b0e5f89dfad61855c526f545504ae071c25f73e。個別檔案校驗、兩種架構 CodeDirectory 與資源簽章檢查通過。[與長測版的差異](evidence/checks/rc-revision.txt)為地圖輸入型別驗證及重新匯出的主場景二進位檔。Windows 主程式、主場景來源碼、物理、渲染、規則及 Bot 程式未變。
- 以起始 seed 42001、42004、42007、42010、42013、42016、42019 跑 matches，每批三個連續 seed，玩家欄位各選一次 CT、T，共 42 場。最終建置重跑前六場的逐場結果和前版一致，同樣的 seed 未重複計數。42 場都達到 50 分上限，CT 勝 22 場、T 勝 20 場。seed 42013 玩家方 T 時有 1 次停滯重查，之後順利完成。沒有出界回復、持續受阻改道或擴展重生。
- 補查三個字型。隨附 Noto Sans TC 包含遊戲、UI、數據和設定程式內使用的 271 個不同非 ASCII 字元，另驗標題與數字字型。保留[實際場景俯視圖](evidence/screens/whitewell-layout.png)與水塔、中庭、陶窯檢查圖。使用 Wine cmd.exe 啟動 Compatibility.cmd，實際回報 OpenGL。Shell 與 PowerShell 啟動參數另用記錄器做 9 項分支檢查。目標平台原生啟動待驗。

### M3 離線視窗複驗

- 以最終 Windows x64 測試包解壓後的執行檔，在私人 Xvfb 和 Wine 執行。限制測試程序只能建立本機 Unix socket，先驗證 IPv4、IPv6 的 TCP 和 UDP 都無法建立。測試操作透過鍵盤與滑鼠事件傳入遊戲，沒有修改進行中的對局資料。
- Mobile / Vulkan、T 方。1280 × 800 切換至 1600 × 1000 全螢幕，套用中畫質和 90% 3D 比例，返回原視窗。失焦暫停超過 10 秒後，從暫停頁恢復低畫質與 100% 3D 比例，保留 T 陣營。[CT 50–T 43 結算](evidence/screens/vulkan-match.png)，[再戰倒數](evidence/screens/vulkan-countdown.png)顯示 0–0、08:00。固定延遲的 Tab 截圖取到準備畫面，這次只確認再戰與比分歸零，另以 HUD 出現為準重驗記分板。

### M3 測試失敗時的診斷

- 在隔離副本把白井市集的 ID 從字串改成數字。MarketLayout 正確拒絕，但原先的 navigation 測試繼續嘗試讀取無效房間，且 tests/run.gd 在寫摘要時將數字賦給 String，造成測試無法結束。另一例讓同名目錄占用報告檔，當時程序退出 4，摘要仍顯示舊的 3。
- 修改 tests/navigation.gd 在無效地圖時停止幾何檢查，tests/run.gd 安全讀取 ID，將無法辨識的 ID 顯示為 unknown，檢查報告寫入後才列印最終退出碼。變更只在測試目錄，未包含在匯出包。
- 以獨立副本跑 `godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=navigation --timeout=10`。五種錯誤 ID、JSON 截斷、空物件、場景雜湊不合都退出 1 且報告完整。另用 self_empty 測試報告無法寫入，退出及摘要同為 4。[9 項結果](evidence/checks/failure-paths.txt)皆符合預期，無 SCRIPT ERROR。
- 以另一份乾淨解壓的原始專案，執行 `bash tools/verify.sh test`，[Linux 複驗](evidence/checks/retest-linux.txt) 190/190，4 種預期非零退出碼正確。六場記錄逐項相同。另比對兩份交付 ZIP 主程式與解壓後的內容。Windows PE 匯入表與 Mac 兩個 Mach-O 的直接相依清單沒有外部遊戲函式庫，Mac 簽章中的 Info.plist 和 CodeResources 欄位驗證通過。[靜態結果](evidence/checks/dependencies.txt)

### M3 離線連續再戰

- 設定修正版的 Wine 10 長測完成。1280 × 720、低畫質、Compatibility，同一程序從恢復對局到第九次結算共 2,030.6 秒，九次再戰的記分板名單、得分和時鐘都正確。正常回首頁並退出 0。結算時 RSS 範圍 497.30–506.27 MiB，無強制改道或擴展重生點。[驗證值](evidence/checks/soak.txt)及[視窗事件](evidence/checks/soak-events.txt)。

### M3 Windows 版 Godot 複驗

- 核對 Godot_v4.8-stable_win64.exe.zip 的官方 SHA-256 為 a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001。測試專用 Wine 10 前綴初次缺少 Wine 自身依賴的 zlib1.dll，補入對應 Debian 套件後啟動。Windows 的 console wrapper 顯示版本後未於 60 秒內退出，改用 Godot_v4.8-stable_win64.exe。遊戲本身的兩份測試包不需要這些開發工具。
- 另一份乾淨的中文與空白路徑執行 `bash tools/verify.sh test`，Linux Shell 和 Python 透過 Wine 呼叫 Windows 版 Godot。匯入和 190/190 通過，4 個預期退出碼正確，3 個上限位移一致，6 場結果與 Linux 逐項相同。[複驗記錄](evidence/checks/retest-wine.txt)。
- 使用相同的 Windows 版 Godot 透過 Wine 執行 `bash tools/verify.sh build`。Windows 與 Mac 原始輸出成功，Linux 端封裝，解壓兩份驗證包。126 項的內建雜湊、主程式和架構、Mac ad-hoc 資源與頁面檢查均通過。[與交付包差異](evidence/checks/win-build.txt)只在快取順序及 Godot 自動產生的主場景 node_ids，兩個編輯器輸出的 Windows EXE 完全相同。未以此驗證包覆寫交付包。

### M3 最終包的視窗結果

- Mobile / Vulkan 第二次重跑時，以 HUD 出現為準按 Tab，得到 10 人、0–0、08:00。結算後剛進暫停選單就由腳本點擊回首頁，未離開暫停頁。改成等待 Tab 頁收起和暫停頁顯示，確認「回首頁」按鈕反白再點擊。第三輪從 1280 × 800 到全螢幕再切回，選 T、Alt+Tab、暫停設定恢復預設、繼續、CT 43–T 50 結算、再戰 10 人、回首頁、結束都順利，退出 0。記分板與時鐘區域的亮色字形相較基準的差異分別為 0/2900 與 0/1426。詳細[事件](evidence/checks/final-t.txt)和[再戰](evidence/screens/final-t-replay.png)。
- 最終 Windows Release 執行檔使用 Compatibility 1280 × 720、CT 方。在失焦暫停測試後，連續 1,910.4 秒完成 8 場，8 次再戰皆核對 5+5 名單、0–0 和 08:00，最後回首頁退出 0。沒有強制改道或重生候選區擴展，結算時 RSS 範圍 474.89–487.25 MiB。[執行事件](evidence/checks/final-ct.txt)、[記分板與記憶體](evidence/checks/ct-end.txt)。上述長測使用真實時間與鍵鼠事件，未修改規則或注入比分，原生平台仍待驗。
- 關閉其他測試程序後，以同一個交付版 PCK 重新進行兩組各 3 輪全解析度和各 1 輪半解析度對照。測試方法與逐幀資料整理於 [PERFORMANCE](M3-PERFORMANCE.md)。

### M3 交付包效能與結案

- 使用 Windows x64 Release，低畫質視窗 1280 × 720，9 名中等 Bot，seed 42001，西廊、中庭、A、B 循環。每輪至少暖機 30 秒、採樣 120 秒。Compatibility / OpenGL 三輪平均 12.64–14.15 FPS、p95 93.10–132.37 ms，Mobile / Vulkan 三輪平均 8.79–9.17 FPS、p95 157.92–198.58 ms。另固定 3D 比例 50% 各一輪，分別 19.83 與 21.64 FPS。均為 Wine 10 的 CPU 軟體渲染數據。
- 8 輪共 13,056 個間隔、960.565 秒。以 `python3 tools/check_frames.py docs/evidence/frames/*.json` 核對逐幀資料，交付版 8 輪、調整前 2 輪皆通過。另重算 integration/ 下的 8 輪。所有交付版跑次後設定檔 SHA-256 都未變。[數據](M3-PERFORMANCE.md)附逐幀 CSV、JSON、首次進場時間、慢幀和 VM 排程紀錄。整合版與最終版的效能差距無法單獨歸因於程式或平台。這部虛擬機未達參考幀率門檻，不推算實機 FPS。
- M0–M3 的功能、專案原始碼、階段快照、測試工具、素材授權、Windows x64 和 macOS Universal 2 測試包已備妥。原生 Windows 10/11、Apple Silicon 和 Intel Mac 的首次啟動、離線完整對局、30 分鐘遊玩、鍵鼠與聲音、系統縮放和參考機數據待驗。macOS 使用 ad-hoc，尚未完成正式簽署與公證。
- 接續建議先依 [實機驗收表](M3-QA.md)測試，再進 M4 爆破流程與目標互動、M5 四級難度。M6 待補正式雙陣營造型、移動及出局動畫、第一人稱手部和動作、PBR 材質與貼圖、UV2、LightmapGI、LOD、環境音效和混音。M7 再做正式簽署、公證和完整發行驗收。

### M3　GitHub 交付驗證

2026-12-16　[公開版本 v0.3.0](https://github.com/ZnPlay/saltwind/tree/52138ee05e70ae0b1636cd2db2a50aae8dcf5f47) 標記為 Pre-release。原始碼、素材、規格、文件及測試放在 `main`，標籤指向 [52138ee](https://github.com/ZnPlay/saltwind/commit/52138ee05e70ae0b1636cd2db2a50aae8dcf5f47)。後續的首頁下載說明和這份紀錄保留在 `main`。

- Windows x64、macOS Universal 2、專案原始碼、M0–M2 快照和 SHA-256 清單當時放在 `downloads` 分支的 `4dc97b7`。對應專案見 [v0.3.0 原始碼](https://github.com/ZnPlay/saltwind/tree/52138ee05e70ae0b1636cd2db2a50aae8dcf5f47)。GitHub 在 Assets 下自動產生的 Source code 僅包含專案原始碼。
- 已從 GitHub 逐一下載四份 ZIP 與清單，逐位元組比對、SHA-256 及 ZIP CRC 均通過。另下載整個 `downloads` 分支的 GitHub ZIP，解開後五份檔案均與交付版相同。
- 以 `git clone --single-branch --branch main` 取得 `52138ee`，核對全部 291 個檔案與原始碼 ZIP 一致。在 Linux 上使用 Godot 4.8.stable.official.6b1d9928d，執行 `bash tools/verify.sh test`。乾淨匯入及 190 項檢查通過，四組負向測試分別回傳預期的 1、3、2、124。涵蓋 6 場模擬對局、20 次重開及完整 28,800 個對戰 tick。原生 Windows 與兩種 Mac 的驗收狀態維持待驗。

## M4–M7 第二階段

2026-12-16 從 GitHub main 的 878a042 接續。依擁有者要求更新計畫文件的專案名稱、帳號和進度連結，規則與第 06 節地圖資料未更動。使用者已實際遊玩 M3 並回報操作正常，未指定該次硬體。保留原始 map JSON、輸入名稱和舊存檔。新增 ADS，先依原來右鍵切換，另提供按住模式。

### M4 開始

重讀規格 01–10。確認本地與遠端一致。Godot 4.8.stable.official.6b1d9928d 乾淨匯入，M3 smoke 36/36。依序實作爆破純規則、跨回合場景、觀戰、Bot 指派、HUD，再測截止邊界與完整對局。

### M4　爆破模式與觀戰

- 0.4.0。從「開始對戰」選爆破、陣營後進場。T 在 A 或 B 圈內停下並按住互動鍵 3 秒，CT 在啟動區按住 5 秒。對戰 105 秒，啟動後另計 35 秒，先贏 5 回合。出局用左右方向鍵切換現存隊友。沒有隊友時改看已啟動區域。
- `game/match/` 共用統計帳本、獨立回合與死鬥規則，先收齊同 tick 的命中，再結算存活角色的個人進度、全滅及期限。`game/bots/objective_director.gd` 為兩隊分別指派可達目標，執行者出局或停滯就重選。`game/visual/zone_beacon.gd` 與 `ui/` 顯示晶體、互動、回合及比分。`settings/preferences.gd` 升級舊設定時保留改鍵，修正 JSON 數值型別驗證。
- `godot --headless --path . --import` 後使用 `godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=demolition --seed=42001` 通過 [55 項檢查](evidence/m4/demolition.txt)。包括 R03–R08、R11、無對手干擾的雙階段互動。換成 `--suite=rounds` 通過 [8 項檢查](evidence/m4/rounds.txt)，兩側玩家欄位由相同 Bot 操作，分別 6、8 回合正常結算與再戰。另跑 smoke 37、controller 28、rules 37、navigation 43、bots 9，全通過。
- Linux Compatibility 軟體渲染檢視 1280 × 720 的選邊、圈內提示、玩家出局、隊友觀戰、固定鏡頭、下一回合。觀戰雷達地名已跟隨鏡頭，測試程式改經正常退出讓音效結束，重跑無資源洩漏訊息。尚待原生 Windows / macOS 驗證。下一步為四級難度與對照測試。

### M5 開始

加入四級對手與量化的反應、視覺記憶、聲音及方向誤差，支援連續 seed、同場景交換兩隊難度、分段紀錄與續跑。共用玩家與 Bot 的移動、能量、生命、互動時間和碰撞。

### M5　選單與反應測試

- 0.5.0。開局可選簡單、中等、困難及專家。只影響 5 個對手，4 名隊友固定中等。模式、陣營與難度可保存，舊存檔預設死鬥、中等。`data/tuning.gd`、`game/bots/`、`game/match/match_controller.gd`、`ui/` 與 `tests/` 已更新。
- Godot 4.8 Standard headless 的 [bots](evidence/m5/bots.txt) 32、[smoke](evidence/m5/smoke.txt) 39、[navigation](evidence/m5/navigation.txt) 43 及 [transitions](evidence/m5/transitions.txt) 3 項通過。四級各 100 次首次事件，反應中位數為 38、25、17、11 tick。聲音、遮擋、記憶失效、目的地更換與兩段卡住重試已查。20 次交錯模式重開與退出後回首頁的節點數皆為 24。
- `tests/run.gd -- --suite=matches` 專門跑 288 場，支援從 0 起算的 `--offset`、`--count` 與 `--resume=1`。已核對最後一場正常寫檔與再次取用，同時確認 5 組無效批次參數都退出 2。另可用 `python3 tools/matches.py --workers 4 --resume` 分組跑，保留每場的 JSONL。完整資料在獨立的 0.5.0 副本執行，結果見下方。

### M5　完整對局驗收

- 執行 `python3 tools/matches.py --workers 4 --resume`，用時 31 分 51 秒。[288 場逐場紀錄](evidence/m5/matches-42001.jsonl) 已以 `python3 tools/matches.py --check docs/evidence/m5/matches-42001.jsonl` 重讀核對，[摘要](evidence/m5/matches.txt) 全部通過。每場 10 人，正常規則結算一次。16 組模式、陣營與難度各用 42001–42003 三個 seed，共 48 場，操作玩家欄位的測試 Bot 為中等。
- 其餘 240 場為 6 組相鄰難度對照。每組對 42001–42020 同一批 seed 互換陣營，較高級隊伍各為 CT 20 勝、T 20 勝，40/40 分，達到 24 分目標。難度差異明顯，需要真人試玩判斷各級之間的跨度。
- 144 場爆破共 785 回合，698 次啟動、261 次解除。全批 14 次重新尋路，0 次放棄路徑、任務逾期、越界復原或擴大重生搜尋。單機邏輯已驗，跨系統操作體感與效能另驗。

### ADS　開鏡瞄準

- 右鍵切換，設定中也可選按住、改綁鍵盤或側鍵，靈敏度調整範圍 20–100%，預設 68%。保留 M3 聚焦鍵。相機垂直視野從 75° 在 160 ms 內移到 48°，退出 130 ms，中途可反轉。使用單一相機，手套的星盤、準星和輸入倍率共用過渡曲線。補充能量、目標互動、暫停及出局皆會退出。
- 新增 `game/visual/sun_dial.gd`、`tests/ads.gd`，更新控制器、HUD 與設定。相同命令換成 `--suite=ads` [30 項通過](evidence/m5/ads.txt)。包含 30、60、120 Hz 輸入時間步、中心投影、實際碰撞、消耗與傷害。smoke 42、controller 28 亦通過。Compatibility 1280 × 720 實際畫面確認星盤及設定頁，原生鍵鼠手感待驗。

### M6 開始

先建立西廊至中庭的兩級畫質樣板，確認視認、光照及成本，再套用至全圖。保留 M3 的地圖輸入和捷徑，進一步完成跑者、手部、動畫、音效和對照量測。

### M6　西廊樣板與全圖

- 新增 `tools/build_surfaces.gd`，產生 1024 × 1024 灰泥、石灰岩地磚。每張使用 RGBA 四通道存色調、粗糙度及切線法線 XY，配合頂點色和商區水痕。固定西廊視角放入兩名移動角色，比較 Compatibility [低](evidence/m6/study-low.png) 與 [中](evidence/m6/study-medium.png)。樣板用於決定材質密度，截圖仍為舊角色。
- 決定保留 1K 材質，增加天際線層次與門窗花磚，用 20 m 分區和可見距離收掉小飾件。加入立面、汲水井、遮陽棚、棕櫚、旗線及地標。地圖生成時已修正兩個型別推斷和 LightmapGI 最小圖集尺寸問題。重建成功，可通行格 4,576、安全格 3,444、導航多邊形 884、碰撞 230。
- Godot 4.8 編輯器以 Vulkan llvmpipe 對簡化實驗場景成功烘焙、儲存並匯入 LightmapGI。實際地圖烘焙及相容模式待比對。下一步製作正式角色，並驗證兩級畫質下的輪廓和互動。

### M6　角色、光照與初次匯出

- `game/visual/` 的兩隊機巧跑者有不同頭飾、胸章、肩甲、輪廓和織紋，跑步、慢走、蹲姿、跳躍與出局分別處理。完成第一人稱手套、指節、鹽晶、星盤和互動動作。新增 6 種提示音，合計 19 個本機音效。來源和授權列在[資產清單](../assets/SOURCES.csv)。
- `tools/build_map.gd` 對主石牆、地面、井座與布棚建立 UV2。Godot 4.8 編輯器使用 Vulkan 軟體渲染於完整場景烘焙 1 次反射的 LightmapGI，耗時 376.42 秒。比對來源網格後保存 `.exr`、匯入參數、`.lmbake` 與 `whitewell.tscn`。重新匯入後通過 [presentation 27 項](evidence/m6/presentation.txt)、[navigation 43 項](evidence/m6/navigation.txt)，20 條路線最久 13.583 秒。
- 兩模式的基準視角均走西廊、中庭、A、B，加入開鏡。爆破專用量測場景保持 9 位 Bot 活動與目標循環。[benchmark 8 項](evidence/m6/benchmark.txt) 只驗邏輯，正式報表另用帶畫面的 Release。執行 `bash tools/verify.sh build` 從無快取的副本成功匯出 0.6.0 兩包。PCK 各 179 項均驗證通過且跨平台一致。Mac 兩架構的程式頁及資源簽章雜湊一致，未使用 Developer ID。下一步比對不同畫質與渲染路徑，量測與調整。

### M6　找出渲染瓶頸

- 在西廊相同鏡位，Godot 4.8 編輯器、OpenGL Compatibility、llvmpipe、1280 × 720、低畫質，每項等待 7 幀後取 13 幀。使用[原始 BC6H 光照貼圖](evidence/m6/lighting-bc6h.csv)時，平均 541.607 ms。只關掉陰影為 488.315 ms，只改三線性取樣為 539.762 ms，3D 比例改 50% 為 186.452 ms。關閉光照貼圖為 107.032 ms，指向光照取樣。
- 保持烘焙的 EXR、光線、鏡位、貼圖內容、127 次 draw call 和 212,015 個圖元一致，只將 EXR 的匯入設為 VRAM Uncompressed。[改後 RGBH](evidence/m6/lighting-rgbh.csv) 平均 106.618 ms，第二次同鏡位 109.206 ms。保留間接光，PCK 由 23,133,384 bytes 增加約 10 MiB，減少依賴 BC6H 解碼。這是靜態診斷，未換算成正式 FPS。相關命令為 `godot --disable-vsync --resolution 1280x720 --rendering-method gl_compatibility --script res://tools/profile_market.gd -- --materials`。
- 低畫質改用角色接地陰影，中畫質保留各關節完整投影。設定套用時一起更新目前在場的所有模型。[presentation 複測](evidence/m6/shadows.txt) 31 項通過。接著以匯出的 Windows 版量測動態路徑，並比較遮蔽剔除和建築裝飾批次。

### M6　同一條對戰路徑與繪製數量

- Windows x64 Release 0.6.0 透過 Wine 10、Xvfb、Mesa llvmpipe 在 Linux 以軟體渲染。Compatibility，團隊死鬥，低畫質，1280 × 720，每組暖機 30 秒後量 120 秒。此對照固定同一版角色投影及程式，只換光照貼圖的匯入方式。BC6H 平均 1.769 FPS、p95 758.289 ms。把內部解析度降至 640 × 360，平均 5.172 FPS、p95 252.037 ms。換成 RGBH 並維持全解析度，平均 8.300 FPS、p95 197.391 ms。PCK 由 23,133,384 增至 33,619,088 bytes。`python3 tools/check_frames.py docs/evidence/m6/frames` 核對 [3 組共 1,830 個幀間隔](evidence/m6/frames) 通過。這些是調整過程的對照，硬體表現待驗。
- 固定鏡位比較時發現轉角的小飾件會沿用上一鏡位的可見狀態。`tools/profile_market.gd` 現在僅在靜態比較時將可見距離的緩衝設為 0，並要求分開或合併繪製時圖元數完全相同。遊戲中保留 3 m 緩衝，避免在距離邊界反覆切換。
- 1280 × 720、低畫質，各變形等待 7 幀後取 36 幀。[Compatibility](evidence/m6/scene-gl_compatibility.csv) 與 [Mobile](evidence/m6/scene-mobile.csv) 皆通過。西廊、東側、轉角的建築飾件採分區批次時，draw call 相對同圖元的拆分版本分別由 139、188、82 降為 127、182、67。開啟遮蔽剔除時，轉角由 148 次及 239,853 個圖元降為 67 次及 193,721 個圖元。短樣本的幀時間受軟體渲染影響，兩項處理各有較快與較慢的鏡位。保留分區批次及剔除。重跑時使用上一節的命令，移除 `-- --materials` 並指定 renderer。
- [19 種音效檢查](evidence/m6/audio.txt) 驗證單聲道 PCM、Godot 內部立體聲混音均非靜音、沒有單檔截波。第一次用固定首尾樣本差測風聲未通過。重建長於 12 秒的原始風聲，包含 1 秒淡接，對齊循環處前後共 512 個樣本與包內 PCM，最大差 0。首尾差 1,218 落在鄰近樣本變化範圍內。從循環點前 150 ms 實際播放跨越接點。確認誤報源於原測試門檻，保留原音檔。此檢查使用 Dummy 音訊驅動，實際揚聲器及聽感待驗。

### M6　正式畫面與操作複測

- Mobile 中畫質的屋頂及水塔失去亮部。固定鏡位分別測試光照、MSAA、陰影層數、距離及交界混合。保留兩層陰影及 2× MSAA，只在 Mobile 關閉陰影層混合，調整光強和邊緣濾波。[同亮度混合開啟](evidence/m6/skyline-blend.png)及[關閉](evidence/m6/skyline-separate.png)。調整後重新通過 presentation 31 與 ADS 30 項。
- 使用 `godot --path . --fixed-fps 60 --resolution 1280x720 --rendering-method mobile --script res://tools/capture.gd`，另換 `gl_compatibility`。擷取兩種 renderer 各 14 張畫面，含選單、開局、正常視角、開鏡、雙方角色及地標。截圖測試將角色移到固定位置，使用相同的移動姿勢。下列為 Linux 軟體渲染實際輸出，原生畫面待驗。

| renderer／畫質 | 西廊與雙方跑者 | A | B |
|---|---|---|---|
| Mobile 低 | [西廊](evidence/m6/mobile-low-west.png) | [水塔](evidence/m6/mobile-low-A.png) | [陶窯](evidence/m6/mobile-low-B.png) |
| Mobile 中 | [西廊](evidence/m6/mobile-medium-west.png) | [水塔](evidence/m6/mobile-medium-A.png) | [陶窯](evidence/m6/mobile-medium-B.png) |
| Compatibility 低 | [西廊](evidence/m6/gl_compatibility-low-west.png) | [水塔](evidence/m6/gl_compatibility-low-A.png) | [陶窯](evidence/m6/gl_compatibility-low-B.png) |
| Compatibility 中 | [西廊](evidence/m6/gl_compatibility-medium-west.png) | [水塔](evidence/m6/gl_compatibility-medium-A.png) | [陶窯](evidence/m6/gl_compatibility-medium-B.png) |

- 0.6.0 Windows x64 測試匯出於 Wine 輸入實驗。斷網、1280 × 720 視窗切換至 1600 × 1000 全螢幕、恢復視窗、K 跳躍、F 按住開鏡、靈敏度 53%、90% 渲染比例。切換視窗後暫停，10 秒兩張圖相同。按繼續後測試以單一顏色判斷失敗，檢視發現已返回遊戲，誤把沙牆當按鈕。改以 6 個位置識別。重新啟動確認設定保留、恢復預設與退出碼 0。下一步在 M7 候選包重跑整段。

### M7　候選版驗收啟動

- 檢查前期記錄時發現，同為中等 Bot 的六場爆破全由 T 勝。以 `godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=matches --offset=27 --count=3 --seed=42001` 分別使用 offset 27 和 39（兩個玩家陣營）。seed 依序 42001、42004、42007、42010、42013、42016、42019，最後一批 count 2。[初始 40 場](evidence/m7/balance-before.jsonl) T 40 勝、回合 200 比 26。確認 T 全員每回合前往同一個區域，CT 要分開。兩側 Bot 的反應與視野條件相同。正在試驗雙區任務，保留所有組別。
- `tools/verify.py` 現在讀取 Godot 4.8 的 PCK 索引，比對每項內容長度與內部 MD5、版本、必要資源、地圖及授權原文，攔截異常路徑、重複項目及開發檔案。以兩種光照設定的 Windows 包測試，均能讀出 179 個項目。故意改壞標頭或第一項資料的 4 份副本均被拒絕。外部下載另用 SHA-256。
- 更新 `tools/check_frames.py` 和效能啟動腳本，支援兩個模式及四種參考機的數字檢查。Linux Bash、PowerShell 使用測試替身驗證 4 組傳參。4 組合成數據符合目標，32 組不合情境或低於標準的數據被拒絕。這是工具測試，實測報表另外列出。

- 固定派一名協助者分走另一區，首六個 seed（交換玩家位置）[12 場](evidence/m7/balance-one.jsonl) CT 2 勝、T 10 勝。固定兩名協助者的 [40 場](evidence/m7/balance-two.jsonl) 為 CT 35 勝、T 5 勝，回合 193 比 99。兩種固定分配都偏向一方。改用獨立的 seeded RNG 在每對回合先選區域、次回合換另一區，非任務執行者的分工也隨回合變化。兩地圖點及 9 名 Bot 仍遵守共同規則。未以比分、玩家輸入或未公開的對方動態修正勝負。
- 0.6.0 修改後 [58 個爆破檢查](evidence/m7/assignments.txt)、8 個完整對局流程、32 個 Bot 檢查、8 個量測路徑檢查均通過。重新匯出 0.7.0 預檢包，Windows 與 macOS 同一 PCK，各 179 項。Universal 2 兩架構的 ad hoc 簽章、圖示與資源雜湊檢查通過。接著從版本庫乾淨重建並重跑完整驗收。

### M7　0.7.0 乾淨重建與靜態檢查

- 用更新後的相同 20 個 seed，雙方皆中等，交換兩個玩家欄位位置。[40 場原始結果](evidence/m7/balance-after.jsonl) CT 26 勝、T 14 勝，294 回合為 168 比 126。194 次啟動中 A 58 次、B 136 次，解除 97 次。共 569 次任務交接，無超時改派、重新尋路或出界回復。這組是更新版分工的額外診斷，仍使用 0.6.0 版本號，與跨級 240 場分開。CT 在此樣本勝場較多，B 的啟動次數也較高，保留作為後續實玩觀察項目。
- 在乾淨目錄解開 `git archive d55ed68` 後執行 `bash tools/verify.sh all`。Godot 4.8 Standard 在 Linux 取得 [15 組 330 項成功結果](evidence/m7/tests)，另 4 組驗證錯誤處理的程式皆傳回預期的 1、3、2、124。R01–R11 通過。30、60、120 FPS 上限各走 300 個物理步，皆為 27.500050 m。相對 5 秒 27.5 m 差異小於 0.001%。導航 20 次最慢 13.583 秒，開場 25 組視線均阻隔。20 次切換後每次回首頁皆 24 個節點，第 20 次靜態記憶體比第 3 次多 5,628 bytes。
- Windows x64、macOS 13+ Universal 2 的 [Release 解壓檢查](evidence/m7/tests/packages.txt) 與[相依檔清單](evidence/m7/tests/deps.txt)皆完成。兩份 [PCK](evidence/m7/tests/pck-files.txt) 檔案完全相同，共 179 項。分別驗證 arm64、x86_64 主程式的 ad hoc 簽章頁面與 CodeResources。預檢版與乾淨重建版的匯出主場景有識別資料差異，因此針對乾淨包重跑操作、完整離線遊玩和效能測試。
- 下一步在 Windows 版編輯器的 Wine 測試環境重驗專案，執行 `python3 tools/matches.py --workers 4 --resume`，在玩家包檢查離線連玩、重啟及兩個 renderer。原生 Windows、Apple Silicon、Intel Mac 及參考機效能皆待驗。

### M7　帳號、下載與 Windows 操作

- 取得擁有者同意並保留 Git 備份後，統一 `main` 和 `downloads` 原本共 5 個 commit 的作者及提交者為 ZnPlay，訊息為英文。[GitHub API 核對](evidence/m7/m3-owners.txt)。歷史的 `Saltwind-Plan.md` 也統一改為 ZnPlay，包含 M0、M1、M2 和 M3 下載檔內的版本。對照初次封存，4 份規格各修訂 5 行，所有遊戲內容與地圖不變。兩個原始碼 ZIP 的 SHA-256 已更新，兩個舊遊戲 ZIP 保留原雜湊。[逐一從 GitHub 重抓](evidence/m7/m3-final-downloads.txt)並核對 `v0.3.0`、合併下載及版本頁的連結。舊 clone 請先備份本機修改，再依 README 下載到新目錄。
- 在 Wine 10 的獨立 120 dpi 測試環境，對從 0.7.0 最終匯出解開的程式禁止 IPv4 與 IPv6 網路。使用 [Compatibility.cmd](evidence/m7/input/compatibility.txt) 實際啟動 OpenGL，另以外部鍵鼠事件檢查[首頁](evidence/m7/input/01_menu.png)、[開局](evidence/m7/input/02_team.png)、125% 顯示、切到全螢幕再切回、改鍵、按住 ADS、開鏡靈敏度、Alt+Tab、10 秒暫停、繼續、回首頁、重啟及還原。兩次皆退出 0。遊戲未見腳本錯誤，Wine 出現 WinRT 與 SDR 訊息。原生 Windows 待驗。
- 第一次外部檢查在高負載下依固定秒數截取記分板，沒有得到分數欄，故不列為成功。改成檢查畫面狀態，並等到準星四臂完全變成隊色。再跑後，確認[記分板 10 列](evidence/m7/input/focus.txt)，[全開時星盤四方向半徑中位數](evidence/m7/input/ads.txt)相差 0.5 px。以 120 dpi、1280 × 720、90% 3D 渲染檢查。[詞彙與字型核對](evidence/m7/input/fonts.txt)讀取遊戲程式的非 ASCII 字元及標題字、數字，未見缺字。

### M7　Windows 編輯器交叉重建

- 以 Windows x64 Godot 4.8.stable.official.6b1d9928d 搭配同版官方範本，在 Wine 10 的 `Windows 實驗 7` 目錄執行 `bash tools/verify.sh all`。Bash、Python 及最後的打包工作在 Linux 上，Godot 的匯入、測試、匯出由 Windows 程式執行。相同 [15 組 330 項及 4 種負向退出碼](evidence/m7/windows-editor)均通過。20 條導航路徑、四級反應、中等雙方的兩場爆破及節點計數與 Linux 相符。
- [Windows 編輯器各匯出包](evidence/m7/windows-editor/packages.txt)的 Windows 和 Mac PCK 都有 179 個項目，雜湊相同。[跨編輯器核對](evidence/m7/windows-editor/comparison.txt)發現主場景節點資料 4 bytes、31 個類別及 46 個 UID 的快取順序有差異，其餘 176 個項目相同。已比對兩份快取解析後的字典一致。另核對 Mac 的兩種架構與 ad hoc 簽章內容。玩家包採用上節 Linux 編輯器的同一次匯出。

### M7　實際升級與批次對局

- 2026-12-17（UTC+8）另從 `v0.3.0` 公開下載的 Windows 版，以舊介面實際儲存 K 跳躍、F 聚焦、反轉 Y 軸、音量 51% 與 90% 3D。舊版正常結束後，由 0.7.0 在同一個 Wine 個人資料夾中讀入，設定格式從 1 變成 2。逐項比對舊有偏好值相同，新增死鬥、中等、切換開鏡及 68% 開鏡靈敏度。使用原 F 鍵在 CT 死鬥完成開鏡、退鏡、10 人記分板、Alt+Tab 暫停、繼續、回首頁與退出。兩個 Windows 程序退出 0。[遷移測試結果](evidence/m7/input/migration.txt) · [實際畫面](evidence/m7/input/migrated-ads.png)。

- 0.7.0 `python3 tools/matches.py --workers 4 --resume` 完成 [288 場模擬](evidence/m7/matches-42001.jsonl)，耗時 21 分 03 秒。使用新的測試資料夾。再跑 `python3 tools/matches.py --check docs/evidence/m7/matches-42001.jsonl`，[六組換邊測試](evidence/m7/matches.txt)全部達標。以另一份程式[逐場核對](evidence/m7/full-coverage.txt)，檢查 seed、角色陣營、不同目標狀態、各回合發生順序及最後勝方。16 組選項各 3 場，120 組難度配對各換邊一次，皆為 10 人、結算 1 次。
- 144 場死鬥全部達 50 分結算。144 場爆破共 739 回合，314 次啟動、126 次解除、1,095 次交接。全程 16 次重新尋路，0 次出界回復，0 次擴展出生點搜尋，0 次超時改派。較高一級各取得 40 / 40，超過 24 分門檻。134 場爆破打 5 回合便結束。建議後續邀請真人測試不同難度的勝率與局長，特別留意連續跨級的落差。

### M7　各階段重建與公開測試包

下表連到保留當時遊戲、地圖和測試的原始碼。以 `git archive --format=zip` 分別匯出，再從各自的空白使用者目錄執行 `godot --headless --path . --import`、`godot --headless --fixed-fps 60 --path . --quit-after 30`，以及下表所列的 `--suite`。三個版本均能載入主場景並完成 30 幀，地圖原始資料相同。[獨立檢查紀錄](evidence/m7/milestones.txt)只驗證匯入、啟動和指定套件，原生硬體另驗。

| 階段 | 原始碼快照 | 通過的檢查 |
|---|---|---|
| M4 爆破 | [0.4.0 · ec68a70](https://github.com/ZnPlay/saltwind/archive/ec68a7029c2b234952968357795566fbc99aadaf.zip) | smoke 37、demolition 55 |
| M5 四級 Bot 及 ADS | [0.5.0 · f7f21ab](https://github.com/ZnPlay/saltwind/archive/f7f21abcc75ccbef91c8b08832a4580b7c6a39bb.zip) | smoke 42、bots 32、ads 30 |
| M6 畫面、音效與光照 | [0.6.0 · 57af36f](https://github.com/ZnPlay/saltwind/archive/57af36f34931ef12705bfda8686e6dab080e362e.zip) | smoke 42、presentation 31、benchmark 8 |

- 0.7.0 的兩個玩家 ZIP 當時由 ZnPlay 上傳至 `downloads-v0.7.0` 的 `c623042`。對應專案見 [v0.7.0 原始碼](https://github.com/ZnPlay/saltwind/tree/5066a29ec94180411405bc06869220e27779e1e6)。從公開網址無登入下載，皆為 HTTP 200、`application/zip`。Windows 62,743,232 bytes、Mac 84,006,323 bytes，與上傳前逐位元組及 SHA-256 一致，`unzip -tq` 檢查通過。GitHub API 回傳兩筆作者、提交者皆為 ZnPlay。
- 斷網的 Windows x64 Release 由外部鍵鼠事件操作，Wine 10、Xvfb、低畫質、100% 3D。以預設 Mobile / Vulkan、1280 × 800、T、中等完成[爆破對局](evidence/m7/play/demo7.txt)。檢查[開鏡](evidence/m7/play/demo7-ads.png)、[第 4 回合 A 點倒數](evidence/m7/play/demo7-countdown.png)、[CT 5 比 0 解除獲勝](evidence/m7/play/demo7-result.png)，按再戰後[10 名角色全數到齊](evidence/m7/play/demo7-replay.png)。改用 Compatibility、1280 × 720、CT、中等打團隊死鬥，首場[45 比 50 結算](evidence/m7/play/soak7-result.png)及[再戰](evidence/m7/play/soak7-replay.png)。[CT 右鍵開鏡](evidence/m7/play/soak7-ads.png)與 T 的星盤四方向半徑中位數各相差最多 1 px。
- [公開的 ZIP](evidence/m7/tests/public-packages.txt)和實際離線測試包的逐檔雜湊與 Unix 模式一致。用 Wine `cmd.exe` 和下載版的 `Benchmark.cmd` 做[傳參及失敗處理測試](evidence/m7/input/windows-batch.txt)。首次測試以 `OS.get_cmdline_args()` 檢查解析度與 VSync，這兩項參數已由 Godot 解析，清單為空。修正測試替身，讀取啟動後的視窗尺寸與 VSync 模式。死鬥與爆破各 3 次傳參正確，錯誤模式及中途出錯也能正常停止。效能數據另以完整玩家程式取得。

### M7　下載版最小視窗驗證

- 重新解壓 GitHub 的 Windows 包到含中文和空白的路徑。不改動包內檔案，Wine 10、120 dpi、斷網、960 × 540、Compatibility。於同一程序逐一選擇所有模式、陣營與難度。[16 / 16 開局](evidence/m7/input/minimum.txt)均確認選擇已寫入，進場後依序開鏡、退鏡、Tab、暫停、回首頁。第 16 次返回後正常結束。這項檢查未跑到結算。
- 初次在準備期以固定秒數嘗試開鏡，視窗仍顯示準備倒數，按鍵未生效。改用計時欄顯示變動辨識比賽開始，再測通過。960 × 540 時角色名稱的亮點少於 1280 × 720，沿用大視窗的單一門檻會漏掉玩家。改為分開檢查玩家金色字、Bot 字樣、各列姓名與數字的字形重疊度。以第 1 及第 16 張檢視過的記分板為參考，最小交並比 0.980，對調 CT 與 T 參考時會判定失敗。

### M7　0.7.0 試玩包的長測與問題定位

- Windows x64 Release 在 Wine 10 與軟體渲染環境斷網完成 [12 場對局](M71-QA.md#解壓離線對局與穩定性)。兩種模式都測過 CT 與 T、Mobile 與 Compatibility。4 次啟動檢查 ADS、失焦暫停和繼續。12 次再戰都在記分板上核對到 10 人。沒有崩潰或失去輸入，未使用原生 Windows 或 Mac。
- Compatibility 的[連續 9 場死鬥](evidence/m7/play/soak7-clocks.txt)實際在場約 32 分 02 秒，遊戲時鐘相加 27 分 50 秒。第 4 場有一名 Bot [原地重選目的地](evidence/m7/play/corner-events.txt)。相同地點不放隊友，9 / 9 離開。放置一名靜止隊友，152 組當中有 59 組在 6 秒內無法通過。
- 保留 0.7.0 作為首批試玩包及重現基準。下一版將調整接觸後的繞行，補上實體碰撞測試，重新執行兩平台建置、對局批次、長測與逐幀量測。

### M7　0.7.1 轉角通行修正

- 已用 ZnPlay 以英文提交所有階段並發布 [0.7.0](https://github.com/ZnPlay/saltwind/tree/5066a29ec94180411405bc06869220e27779e1e6) 試玩包。透過不含登入資訊的請求重新取得[固定版本與分支下載](evidence/m71/preview-downloads.txt)，另解開合併包。M4、M5、M6 和 0.7.0 的 GitHub 封存分別有 305、319、405、520 份檔案。另做全新 clone，逐檔與 Git 物件和權限核對，`git fsck --full` 無錯誤。新目錄的 umask 0077 令 shell 腳本落地為 0700，Git 索引和 ZIP 保留 0755。
- `game/bots/navigator.gd` 只在角色正面接觸另一個角色時，沿碰撞切線檢查兩側通行空間。優先通往後續路徑的方向，卡在牆角時沿牆側移。繞過後重新取得一次路徑。途中仍使用相同碰撞、速度與 2 秒停滯檢查，沒有取得對手的隱藏位置。保留舊路徑的對照組會折返，第一個轉角 152 組有 22 組未通過。另測純側移及貼牆情境，找出一組無法繞過的狹窄位置，再調整檢查順序。
- 新增 `tests/obstruction.gd`，納入 `tests/run.gd`、`tools/verify.py`。以 `godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=obstruction` 在隔離目錄檢查[兩名角色迎面通過、兩方出生區共 12 個轉角](evidence/m71/corner-lab.txt)，每處 152 種合法站位。1,824 / 1,824 在 6 秒內通過，最慢 161 tick，停滯重查 0 次。另跑[修改角度和距離的 594 組](evidence/m71/corner-angles.txt)及[隨機偏移 1,627 組](evidence/m71/corner-jitter.txt)，皆通過。原有 `navigation` 43 項全通過，20 條路線最慢 13.583 秒。

### M7　0.7.1 乾淨匯出

- 本次遊戲、測試與匯出設定採 [6dd433e](https://github.com/ZnPlay/saltwind/commit/6dd433ee1fa8fa35aa97ee5ab2bc46fb58f9ca34)。在 Debian 13 用 `git archive` 取出新目錄，執行 `bash tools/verify.sh all`。[Linux 編輯器](evidence/m71/tests)的 16 組、343 項全部通過。另有故意失敗、無案例、無效參數及逾時，分別回傳 1、3、2、124。
- [R09 轉角測試](evidence/m71/tests/obstruction.txt)最慢仍為 161 tick，無停滯重查。[雙陣營爆破](evidence/m71/tests/rounds.txt)從選隊到結算再戰，CT 欄位的場次打滿 9 回合。連續 20 次切換和回首頁均為 24 個節點。第 3 至 20 次記憶體淨增 5,628 bytes。
- Windows x64 和 macOS Universal 2 的[封包內容](evidence/m71/tests/packages.txt)均有 179 項，兩份 PCK 的 SHA-256 同為 `28a89593e9ce69627867212f63ebdaa101dd34b199306fcb2d28386d20d22672`。Info.plist、兩架構及 ad hoc 簽章的每頁雜湊都核對過。未使用 Developer ID 或 Apple 公證服務。
- 啟動腳本檢查初次執行時 PowerShell 嘗試在唯讀的預設家目錄建立快取。改用測試環境的獨立資料與快取路徑後，[Bash、PowerShell 傳參及效能門檻檢查](evidence/m71/input/launcher-check.txt)通過。

### M7　Windows 常用 Git 設定的換行驗證

- 在 Linux 以 `git clone -c core.autocrlf=true` 模擬 Windows 常用換行設定。匯入後，`navigation` 於地圖雜湊驗證回傳 1。原因是 `data/maps/whitewell.json` 從 1,075 bytes 變成 1,098 bytes。原有玩家包及 ZIP 原始碼不受這項 Git 設定影響。
- 加入 `.gitattributes`，以 LF 取出文字，保留 `.cmd` 和 `.ps1` 已有的 CRLF。`tools/verify.py` 的 `source` 同步收錄這份設定。遊戲代碼與地圖都未變更。
- 重新由 [f945b58](https://github.com/ZnPlay/saltwind/commit/f945b58fa17ff782e6c677a323e330dd56bd82a1) 取出後，556 份原始專案檔與 ZIP 內容一致。地圖回到 1,075 bytes，乾淨匯入後 43 項導航與 8 項爆破對局均通過。[前後紀錄](evidence/m71/checkout.txt)包括先前的失敗。此處只模擬 Git 的換行設定。

### M7　0.7.1 獨立匯出與同級對戰

- 另在 Wine 10 用 [Godot 4.8 Windows x64 編輯器](evidence/m71/windows-editor)重做 16 組、343 項測試與 4 組預期非零退出碼，全數符合。分別匯出 Windows、macOS，兩個 PCK 相同。[與 Linux 編輯器匯出比較](evidence/m71/windows-editor/comparison.txt)，179 個項目中有 176 個逐位元組一致。其餘差別限於兩個快取的排列和主場景中 4 bytes。兩份原始 PCK 通過檢查，另[故意破壞的 4 份副本](evidence/m71/tests/damaged.txt)均遭拒絕。
- 用 seed 42001–42020 各交換陣營，跑[額外 40 場中等對中等爆破](evidence/m71/equal-42001.jsonl)。CT 贏 23 場、T 贏 17 場，10 場打滿 9 回合。297 回合內 CT 贏 164 次、T 贏 133 次。A 成功啟動 87 次、B 128 次，CT 解除 103 次。路徑失效、停滯重查、任務逾時及出界回復皆為 0。此組用來檢查陣營與場地差異，與規定的 288 場分開統計。

### M7　0.7.1 公開下載與輸入

- 以 ZnPlay 建立 `downloads-v0.7.1` 分支，先上傳 Windows x64 和 macOS Universal 2 兩個玩家 ZIP。以未登入的 HTTP 請求按 `f326c71` 下載，各回傳 200。[重驗兩包](evidence/m71/tests/public-packages.txt)的 ZIP 雜湊與乾淨建置相符，32 項內容、時間戳記及權限也相同。
- [Windows Compatibility 啟動](evidence/m71/input/compatibility.txt)在 Wine 10、120 dpi、Xvfb 上斷網執行。切換 1280 × 720 視窗和 [1600 × 1000 全螢幕](evidence/m71/input/fullscreen_panel.png)，改為 K 跳躍、F 按住開鏡、開鏡靈敏度 53%、音量 51%、反轉垂直。進入爆破 T 困難，核對[按住與放開](evidence/m71/input/ads.txt)、[失焦暫停](evidence/m71/input/focus.txt)、恢復、回首頁、重新啟動及恢復預設。失焦後間隔超過 10 秒的兩次畫面完全相同。字型表[覆蓋 308 個所需非 ASCII 字元](evidence/m71/input/fonts.txt)。
- 使用另一批 seed 57203–57205，3 組相鄰難度各跑兩模式並交換陣營，對照[原版](evidence/m71/pace-reference.jsonl)及[實驗版](evidence/m71/pace-pause.jsonl)各 36 場。實驗版讓 Bot 每次發出遊戲脈衝後有 33% 機率額外等 12 至 30 tick。兩版的較高難度都贏 36 場，爆破以 5 比 0 結束的次數從 16 / 18 變成 17 / 18。[對照紀錄](evidence/m71/pace.txt)不足以支持調整。交付版保留既有節奏，後續優先收集真人的失敗原因與兩隊勝差。

### M7　0.7.1 舊設定、觀戰與啟動腳本

- 以公開 M3 的[舊設定](evidence/m71/input/legacy_keys.png)啟動 0.7.1。Windows Release 在 Wine 10 保留原有偏好，版本欄位升級並補足 4 個預設值。[F 鍵開鏡](evidence/m71/input/migrated-ads.png)與再次按 F 退鏡，都在 CT 死鬥的遊戲視窗核對。[比對紀錄](evidence/m71/input/migration.txt)。
- 以 Xvfb 對未修改的 Windows 版送出鍵鼠事件，T 側從中庭抵達 B。[ADS 和區內互動提示](evidence/m71/input/arrival.png)同時可見。另一次在第一回合出局後，隊友啟動 B。按 ← 觀戰[風鈴，75 HP](evidence/m71/input/view-left.png)，按 → 切換到[琥珀，100 HP](evidence/m71/input/view-right.png)，倒數繼續，之後正常暫停回首頁。
- [Windows 啟動參數](evidence/m71/input/windows-batch.txt)在 Wine 的 `cmd.exe` 驗證。下載版 `Benchmark.cmd` 配合獨立的 Godot 參數記錄程式，兩模式各跑 3 次。低畫質、VSync、解析度、seed 與參數相符。無效模式回傳 2，失敗時中止並回傳 1。這項檢查不計入幀率數據。

### M7　0.7.1 回合結束提示

- 用 Windows 編輯器在 Wine 10 載入第一批候選包 PCK，將玩家預先置於目標區，配合外部鍵鼠事件測試 E。CT 成功解除時，[舊畫面](evidence/m71/hud/before.png)中央顯示正確勝因，但頂端與小地圖仍顯示啟動中的狀態。
- 在 `tests/demolition.gd` 加入 4 個 HUD 檢查。`godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=demolition --seed=42001` [確認兩項失敗](evidence/m71/hud/before.txt)。`ui/hud.gd` 於回合休息時顯示「回合結束」及實際勝因，同時取消金色區域標記。下一回合恢復提示。相同指令[重跑 62 項全數通過](evidence/m71/hud/after.txt)。
- 規則、Bot、場景及輸入均未修改。先前的 `f326c71` 下載保留為比對用的早期候選包。下一步會另行匯出，更新下載分支並在新的版本上完成長測和效能量測。

### M7　0.7.1 對照組與修正後檢查

- 早期候選包在 960 × 540、120 dpi 的 [16 組開局](evidence/m71/input/first-launches.txt)都能進場、開鏡、退鏡、看 10 人記分板、暫停與回首頁。首次擷取視窗清單時，暫時的視窗已消失。外部測試程式改為只在 X11 回傳視窗消失時重讀清單，仍要求逐頁畫面及結束碼符合。
- 在 Godot Windows 編輯器開啟相同 PCK，分別用相容模式與 Vulkan 做[四次受控 E 鍵測試](evidence/m71/hud/first-interactions.txt)。使用真實視窗輸入。場內有 9 名 Bot，預先將玩家放在 A 或 B 圈內，CT 場預設 B 已啟動。T 與 CT 皆能開鏡、按住自動退鏡、放開歸零、重新按住 180 或 300 tick 完成目標。第一批 Vulkan 的 CT 最後一幀仍是 0.1 秒，只有引擎記錄到勝因。修正後將等到結果真的呈現在視窗，另存畫面驗證。
- 由 [0ea5a0d](https://github.com/ZnPlay/saltwind/commit/0ea5a0da111778d1f6a893b46e54b991aa76b76e) 重新匯入，Linux 編輯器 16 組共 347 項通過。失敗、參數、無案例及逾時分別回傳 1、2、3、124。20 次交錯開局後每次回到 24 個節點。第 3–20 次記憶體淨增加 5,628 bytes。

### M7　0.7.1 更新公開玩家包

- [Linux 編輯器的完整 347 項檢查](evidence/m71/linux-final)與 Windows / macOS Release 匯出均已完成。PCK 各 179 個檔案，SHA-256 同為 `a729371d1d63b3cf5dfe6dbdf4996723586950a2c6d0112e1e13034923af967a`。[與第一批比較](evidence/m71/hud/delta.txt)共有 177 項逐位元組相同，只有 `ui/hud.gdc` 和序列化的主場景 4 bytes 有變。
- [Windows PE 與 macOS Mach-O 相依項目](evidence/m71/linux-final/deps.txt)、[兩架構的逐頁簽章檢查](evidence/m71/linux-final/packages.txt)及 ZIP 解壓驗證通過。以 ZnPlay 循序提交 Windows（`14a143b`）與 macOS（`016eded`），專案見 [v0.7.1 原始碼](https://github.com/ZnPlay/saltwind/tree/39c9ebfefbf890133b96bcfc74915f3c7cf4f8c8)。兩個公開 ZIP [重新下載與核對](evidence/m71/linux-final/public-packages.txt)皆與本次乾淨匯出一致。

### M7　0.7.1 玩家設定複驗

- 由修正版 Windows 包[執行 Compatibility.cmd](evidence/m71/input/compatibility-final.txt)。相同 Wine 10、Xvfb 與 120 dpi，切換中畫質、90% 3D、全螢幕，再回到視窗改為低畫質。以 F [按住開鏡](evidence/m71/input/ads-final.png)與[放開](evidence/m71/input/return-final.png)。開鏡時準星四臂在螢幕中心外 24 px 取樣，皆為 T 隊色。退鏡後在 8 px 處皆為白色。[開鏡與讀檔](evidence/m71/input/ads-final.txt)及[暫停與恢復](evidence/m71/input/focus-final.txt)符合預期。
- 用相同 M3 設定在修正版[重做升級、改鍵及 CT 對戰操作](evidence/m71/input/migration-final.txt)。所有既有偏好均保留，新欄位套用預設。此處核對遊戲資料與畫面，原生 DPI、鍵鼠硬體與實際聲音仍待驗。

### M7　0.7.1 目標互動複驗

- Windows 編輯器經 Wine 10 載入 `016eded` 的 `Saltwind.pck`，以相同預設鍵和受控開場，重跑 [4 次視窗互動](evidence/m71/hud/interaction.txt)。兩個 renderer 上，T 在 [A 區開鏡](evidence/m71/hud/t-lens.png)後按 E 都回到一般視角，[顯示進度](evidence/m71/hud/t-first.png)，[放開清空](evidence/m71/hud/t-released.png)。再次按住滿 180 個物理步[成功啟動](evidence/m71/hud/t-complete.png)，倒數有完整的 2,100 個物理步。
- CT 在 [B 區重新按住 E](evidence/m71/hud/ct-progress.png)滿 300 個物理步即解除成功。等到勝方橫條實際出現在畫面後，核對 [Compatibility](evidence/m71/hud/after.png) 與 [Mobile](evidence/m71/hud/after-vulkan.png) 畫面。頂端顯示「回合結束」和「第 1 回合 ／ 目標已解除」，小地圖不再顯示已啟動提示。

### M7　0.7.1 最小視窗與 Linux 全場模擬

- GitHub 下載的修正版 Windows x64 在 Wine 10、120 dpi、960 × 540 視窗[重跑 16 種開局](evidence/m71/input/minimum.txt)。[選擇爆破 CT 簡單](evidence/m71/input/min-02-selection.png)及[開鏡](evidence/m71/input/min-02-dial.png)、[CT 記分板](evidence/m71/input/min-01-roster.png)與 [T 記分板](evidence/m71/input/min-16-roster.png)皆保留原始畫面。16 次都核對到隊伍、準星、10 名角色、20 個統計欄、暫停和回首頁。一般視角的準星與白色差距最多為每色階 1 / 255。
- 在 `6dd433e` 執行 `python3 tools/matches.py --workers 4 --resume`。Linux [288 場](evidence/m71/matches-42001.jsonl)跑了 29 分 15 秒，[逐組](evidence/m71/matches.txt)與[逐回合](evidence/m71/full-coverage.txt)檢查通過。144 場死鬥都達到分數上限。144 場爆破共 740 回合，CT 贏 377 回合，T 贏 363 回合。A 啟動 100 次、B 啟動 195 次、CT 解除 130 次。1,038 次任務交接，沒有因停滯重查、路徑失效改道、任務逾時、出界回復或搜尋擴展出生點。
- 同 seed 換邊的 6 組相鄰難度都取得 40 / 40。明顯的難度差距仍需真人試玩檢查。40 場同級對照中包含 6 組與本輪相同的 seed 及陣營組合，結果相同，未併入這 288 場。
- 改完回合提示後，以 `0ea5a0d` 重跑 `--resume`，先比對遊戲邏輯、地圖、專案設定和對局程式相同，再由引擎對相同的模擬簽章[重驗 36 批的 288 筆紀錄](evidence/m71/resume.txt)。整併前後的 JSONL 逐位元組一致。此步驟未增加對局場數。

### M7　0.7.1 Windows 編輯器與音訊輸出

- 由 `0ea5a0d` 乾淨取出。用 Wine 10 與 Godot Windows x64 4.8 stable Standard 重新匯入、執行 `bash tools/verify.sh all`。[16 組共 347 項](evidence/m71/windows-final)通過，4 組負向測試退出碼都正確。20 次回首頁各 24 個節點，第 3 次至第 20 次靜態記憶體從 140,834,961 增至 140,840,589 bytes。[1,824 次轉角通行](evidence/m71/windows-final/obstruction.txt)無停滯重查，最慢 161 個物理步。
- [Windows 編輯器的兩份匯出](evidence/m71/windows-final/packages.txt)共用相同的 PCK。[與 Linux 編輯器封裝內容相比](evidence/m71/windows-final/comparison.txt)有 176 / 179 項位元組完全相同。其餘為 31 個腳本類別及 46 個 UID 的快取排列，及主場景的 4 bytes。[4 份刻意破壞的資料包](evidence/m71/linux-final/damaged.txt)都在檢查階段被拒絕。
- 以 GitHub 重新下載的 Windows Release 執行兩次斷網測試，分別是預設 Mobile 與 Compatibility。同一執行檔使用 WASAPI，音訊輸出到 Wine 連接的獨立 PulseAudio 17.0 虛擬裝置，只有 Saltwind 一條播放串流。從首頁進入 CT 死鬥簡單，於對局中切換 68%、0%、100% 和恢復預設 68%。兩次各在七個狀態[擷取 4 秒的數值](evidence/m71/input/audio.txt)，每次 192,000 個雙聲道取樣。暫停、靜音、回首頁都沒有輸出訊號。恢復音量後左右聲道皆有訊號。未測喇叭、耳機、裝置切換及端到端延遲。

### M7　0.7.1 高 DPI 與 3D 縮放

- 以 Wine 的獨立測試設定和 Xvfb 進行 [200% 顯示縮放](evidence/m71/input/scale200.txt)。Godot Windows 版回報 192 dpi、比例 2.0。用公開版 Windows 玩家包在設定頁將 3D 比例調至 50%。測試兩組視窗，分別為 [2560 × 1600 的 Mobile 爆破 T](evidence/m71/input/scale200.png) 及 1920 × 1080 的 Compatibility 死鬥 CT。兩組均可開局、開鏡、退鏡、顯示十人記分板、暫停、繼續和回首頁。
- 首次設定頁探測落在按鈕文字，改為對照五個底色位置。星盤深藍邊帶在受光處的紅色分量達 20，將外部判色條件從只接受紅色分量小於 20 改為辨識深藍色範圍。開鏡時每個方向都測得邊帶，相對兩側的半徑中位數相差最多 1.5 px。[反例測試](evidence/m71/input/centering.txt)故意將取樣中心偏移 6 px，以及使用一般和退鏡畫面，全部正確排除。Compatibility 退鏡剛達一般視角判定時，準星四臂均為 RGB (252, 254, 255)，未通過初版的純白判定。核對原先允許 6 / 255 的畫面觸發條件，繼續對戰後四臂均為純白。這些是視窗定位與輸出檢查，未當成 Mac Retina 或效能成績。

### M7　0.7.1 跨編輯器對局結果

- 在 Wine 10 以 Godot 4.8 Windows x64 編輯器和 `0ea5a0d` 重做 288 場實際物理對局。`python3 tools/matches.py --workers 4 --resume` 從空白的對局報表開始，Linux 端的啟動程式僅為 Wine 轉換日誌與輸出路徑。第一次排程在匯出檢查尚未寫完時提前結束，未開始對局。待兩包核驗通過後重新執行，耗時 26 分 22 秒。
- [Windows 逐場 JSONL](evidence/m71/windows-matches-42001.jsonl)以 `python3 tools/matches.py --check docs/evidence/m71/windows-matches-42001.jsonl` [核對成功](evidence/m71/windows-matches.txt)。另驗證[角色和事件](evidence/m71/windows-full-coverage.txt)與[原始批次紀錄](evidence/m71/cross-platform.txt)。兩邊各 36 批 × 8 場都有引擎新產生的 `MATCH` 記錄，無續跑資料。對應的 288 場結果每欄都相符，兩檔 SHA-256 均為 `c12da77fb6d054b4e19cd3f88cbb57ef22a044876c0d85794719d0a7c177ef30`。
- [勝差分析](evidence/m71/margins.txt)。三組相鄰難度的死鬥勝差中位數分別為 23、23、20 分。爆破 120 場中有 112 場以 5 比 0 結束。相鄰等級的 6 組各達到 40 / 40 分，超過規格希望的 24 分。兩次執行是同一組 seed，未當作 576 組獨立條件。

### M7　0.7.1 離線爆破與再戰

- 使用 `launch71` 乾淨匯出並解壓的 Windows Release。Wine 10、Xvfb、Mobile / Vulkan、低畫質 1280 × 800、100% 3D、Dummy 音訊。外部測試程序限制遊戲使用 IPv4 / IPv6 TCP 及 UDP，並用 XTest 操作正式選單。以 T 對中等 Bot 進入爆破。核對右鍵開鏡與退鏡、移動、補充、Tab 和 Alt+Tab。切回暫停後相隔 10.7 秒的兩張畫面完全相同，恢復後繼續對戰。
- [第一次離線檢查](evidence/m71/play/demo71.txt)在繼續後觀察 532.1 秒。[第 6 回合結算](evidence/m71/play/demo71-result.png)顯示雙方比數 CT 5 比 T 1，勝因為目標已解除，遊戲時間 5 分 25 秒。[再戰的記分板](evidence/m71/play/demo71-replay.png)顯示 1 位玩家及 9 名 Bot，比分歸零，所有擊敗數與出局數歸零。可回首頁並正常結束。未記錄停滯重查、額外搜尋重生點、任務逾時或腳本錯誤。

### M7　0.7.1 Mac 玩家包獨立檢查

- 核對來自 GitHub 公開連結的 `Saltwind-macOS-Universal.zip`，SHA-256 為 `2f650c7d7ce987b7d28183e2ae8a43217fcaaa775d7ded1ae1a0e8189386c8e4`。另解壓至中文和空白路徑，在 Linux [用 LLVM 19.1.7 分別讀取兩種架構](evidence/m71/input/mac-launchers.txt)。arm64 有 33 個 section，x86_64 有 34 個，均為 64 位元可執行檔。應用程式版本、識別碼、最低系統版本 13.0 和高解析度宣告均相符。
- 在另一目錄使用包內相同的兩個 `.command`。用 Linux sh 和 Bash 自外部目錄啟動，另用替身回傳系統架構和電源狀態，記錄本應傳入主程式的參數。兩種架構 × 兩模式 × 三種電源狀態 × 三輪，36 次皆符合。預設 arm64 使用 Mobile 1600 × 900、x86_64 使用 Compatibility 1280 × 720。另驗證快速模式、覆寫預設、失敗時停止、錯誤退出碼、相容模式及任意參數中的空格。未在 Mac 上執行遊戲。

### M7　0.7.1 Compatibility 死鬥長測

- [10 場連續斷網死鬥](evidence/m71/play/soak71.txt)。同一 Windows Release 程序在 Wine 10 和 Compatibility 執行，CT 對中等、1280 × 720。開局確認 ADS、退鏡、移動、補充、Tab、Alt+Tab 暫停 10.5 秒與繼續。以外部輸入操作玩家，約每 32 秒再次移動、開鏡、蹲下或跳躍、發射和補充。從[第一場結算](evidence/m71/play/soak71-result.png)到[第十次再戰](evidence/m71/play/soak71-replay.png)，每次都核對有 10 位角色和 20 個統計欄，確認最後可回首頁和結束。
- [各場時鐘與程序 RSS](evidence/m71/play/soak71-clocks.txt)。自首次繼續後至最後結算為 2,043.7 秒，扣除各場之間操作再戰及確認新開局的時間後為 1,969.0 秒。以外部 OCR 另外讀取每張結算畫面，程式顯示的遊戲時間合計 1,831 秒，即 30 分 31 秒。每場結算 RSS 介於 574.35–606.43 MiB，中位數 592.52 MiB，首尾分別為 589.86 和 591.46 MiB。
- 全程沒有崩潰、腳本錯誤、節點洩漏訊息、停滯重查、重生搜尋擴大或任務逾時紀錄。這組結果只適用於 Wine 軟體渲染環境。

### M7　0.7.1 Compatibility 爆破

- 同一版本重開後，以 CT 對困難 Bot [斷網執行完整一場爆破](evidence/m71/play/demo71gl.txt)。用外部鍵鼠確認右鍵開合、Tab 及切換視窗暫停 10.6 秒。[最後一回合因 CT 全員出局，由 T 以 5 比 0 勝出](evidence/m71/play/demo71gl-result.png)。結算顯示 3 分 17 秒。[再戰後十人都在場](evidence/m71/play/demo71gl-replay.png)，恢復第 1 回合與 105 秒倒數。可回首頁正常結束，未出現腳本錯誤、停滯重查或任務逾時。

### M7　0.7.1 Mobile 死鬥

- [T 對專家 Bot](evidence/m71/play/tdm71vk.txt)，Wine 10、Vulkan、1280 × 800。與前幾場相同的外部輸入測試，切回後暫停 10.7 秒。恢復後 142.4 秒觀察到結算，遊戲時間 2 分鐘。[CT 以 50 比 15 達到上限](evidence/m71/play/tdm71vk-result.png)。[再戰確認十人及歸零的記分板](evidence/m71/play/tdm71vk-replay.png)，可返回首頁、正常退出。
- 至此，兩個 renderer 都從標準選單進入兩種模式、不同陣營。共完成 13 場、再戰 13 次，未記錄停滯重查、額外搜尋重生點、任務逾時或腳本錯誤。接著依第 07 節實跑兩種畫質及 50% 解析度對照。

### M7　0.7.1 Windows Release 效能量測

- 由 0.7.1 Windows 包執行帶畫面的測試。Debian 13.7、Wine 10、Xvfb、4 vCPU、16 GiB、Mesa 軟體渲染，Godot 4.8 Release。使用 `--disable-vsync --resolution 1280x720 --rendering-method mobile --audio-driver Dummy -- --benchmark --mode=tdm --seed=42001 --quality=low --scale=1`，另切換 `gl_compatibility`、`demolition` 和 `medium`。兩模式 × 兩個 renderer × 兩級畫質各 3 輪。再以低畫質和 `--scale=0.5` 做 4 輪對照。
- [28 輪的 FPS、p95、p99、最長幀、啟動與進場時間](M71-PERFORMANCE.md)均已記錄。每輪暖機 30 秒以上，取 120 秒以上，保留 9 名 Bot。共 22,097 個間隔，採樣時間 3,363.54 秒。全程 311 次抵達路線節點。沒有半途失焦、解析度變化或玩家設定被改寫。控制連線重接後核對原有程序持續執行，無重複輪次。`python3 tools/check_frames.py docs/evidence/m71/frames` [28 輪重算一致](evidence/m71/frame-check.txt)。額外指定 `--target iris-xe` [正確拒絕軟體渲染結果](evidence/m71/renderer-check.txt)。
- 全解析度、低畫質的平均 FPS 範圍為 Compatibility 6.16–9.88、Mobile 3.95–6.10。低畫質、50% 解析度的 4 輪為 12.28–15.16 FPS。這台虛擬機未達 30 FPS。實體 GPU 的幀率仍待驗。Mobile 中畫質的平均 FPS 中位數高於低畫質，但兩組[主機排程紀錄](evidence/m71/scheduler.csv)有差異，需排除時間順序影響。

### M7　0.7.1 畫質順序與渲染成本

- 在同一個 Windows Release 和環境追加 [8 輪 1280 × 720 的 Vulkan 比較](M71-PERFORMANCE.md#追加檢查)。兩個模式分別依低至中、中至低的順序配對。每輪仍暖機 30 秒後採樣 120 秒。`python3 tools/check_frames.py docs/evidence/m71/quality/paired` [重算 6,230 個幀間隔](evidence/m71/quality/paired.txt)，所有結果一致。4 對都是低畫質平均 FPS 較高，兩級中位數為 6.73 與 6.15，未重現原先中畫質平均 FPS 較高的排序。保留預設低畫質。[前後兩組](M71-PERFORMANCE.md)皆受 CPU 可用時間影響。
- 為了區分個別渲染成本，以 [固定鏡位診斷](evidence/m71/quality/compare.gd)在 Linux Godot 編輯器各測正序與反序。每項先等 7 幀，再測 36 幀。[Compatibility](evidence/m71/quality/quality-gl_compatibility.csv) 中畫質只關閉 2× MSAA，平均每幀從 425.92 降至 140.47 ms，draw call 和圖元都相同。[Mobile](evidence/m71/quality/quality-mobile.csv) 同樣調整從 175.42 降至 169.07 ms。低畫質已關閉 MSAA。這是靜態 CPU 軟體渲染比較，保留兩個畫質選項供實體 GPU 實測。

### M7　0.7.1 公開版 Vulkan 死鬥長測

- [GitHub 下載的 Windows 版，T 對中等 Bot](evidence/m71/play/soak71vk.txt)。用空白設定從 1280 × 720、Mobile 進場。確認 ADS、移動、Tab、Alt+Tab 暫停 10.6 秒與恢復。連續完成 10 場死鬥，[第一場 50 比 43](evidence/m71/play/soak71vk-result.png)，[第十次再戰](evidence/m71/play/soak71vk-replay.png)仍見 10 個角色及歸零的統計。可回首頁和正常結束。沒有腳本錯誤、停滯重查、任務逾時或重生點擴大搜尋。
- [各場的時鐘與程序 RSS](evidence/m71/play/soak71vk-clocks.txt)。第一場繼續至第十場結束為 2,297.6 秒，場內觀察 2,216 秒，畫面時鐘共 1,895 秒，即 31 分 35 秒。程序常駐記憶體從第 1 場的 1,118.30 MiB 上升至第 8 場的 1,289.49 MiB，第 9、10 場分別降至 1,279.83、1,275.89 MiB。另用有畫面的受控再戰檢查節點與資源計數。
- 5 次啟動共 [23 場離線結算](evidence/m71/play/scores.txt)，分別讀出 CT 與 T 的分數及時鐘，並核對勝負顏色。每次結算後都成功再戰。最後一次執行的[退鏡顏色檢查](evidence/m71/play/ads.txt)因第一幀為 RGB (255, 253, 252)，外部校驗程式要求純白而失敗。重新套用與 200% 顯示縮放相同的測法，退鏡四臂均在 6 / 255 容許範圍內，暫停後繼續時四臂均為純白。5 組[星盤居中及反例](evidence/m71/play/centering.txt)皆符合。

### M7　0.7.1 有畫面的再戰記憶體檢查

- 因 Vulkan 連玩前幾場的 RSS 持續上升，另在 Wine 10 使用 Godot Windows 編輯器，以 `--main-pack` 指定公開包 PCK，載入 [sessions.gd](evidence/m71/replay/sessions.gd) 模擬再戰。這次啟用實際視窗與 renderer，以死鬥最後一步觸發結算，從結算訊號直達新對局。每次等 12 個渲染幀後讀取資源和記憶體，與完整對局分開統計。
- [Mobile](evidence/m71/replay/mobile.csv) 和 [Compatibility](evidence/m71/replay/gl_compatibility.csv) 各有 41 個結算取樣。每次都有 10 個角色、9 名 Bot、592 個節點、413 份資源及 0 個孤立節點。全部 80 次再戰都釋放了上一場，兩次返回首頁皆為 24 個節點。沒有重複的結算與再戰訊號，設定檔未變。[第 10 到 40 次再戰](evidence/m71/replay/summary.txt)的 Godot 靜態記憶體分別改變 +6,384 及 −20,824 bytes，顯示記憶體、貼圖與 buffer 計數皆未改變。Mobile 的程序 RSS 同期間仍增加 35.08 MiB，需再拉長觀察。

### M7　0.7.1 延長觀察及交付狀態

- 在空白程序用相同的 Windows 編輯器、PCK、Vulkan、1280 × 720 及上述腳本，只將 `REPLAYS` 從 40 改為 200。[200 次再戰](evidence/m71/replay/mobile-200.csv)每次都釋放舊場景，201 次結算各 592 個節點、413 份資源及 0 個孤立節點，最後回到首頁 24 個節點。第 40 至 200 次的 [RSS 從 1,272.74 降至 1,254.69 MiB](evidence/m71/replay/extended.txt)，相同期間 Godot 顯示記憶體、貼圖和 buffer 計數維持相同，靜態記憶體增加 38,072 bytes。這次延長測試中程序 RSS 沒有持續上升。原生系統仍應追蹤。
- [遊戲及下載說明](../README.md)包含 3 分鐘入門、設定、按鍵與 ADS、兩平台相容模式及重建指令。Windows x64 啟動 `Saltwind.exe`，macOS 13 以上啟動 `Saltwind.app`。標準來源為 [ZnPlay/saltwind](https://github.com/ZnPlay/saltwind)，[0.7.1 原始碼](https://github.com/ZnPlay/saltwind/tree/39c9ebfefbf890133b96bcfc74915f3c7cf4f8c8)當時對應 `downloads-v0.7.1` 的兩份玩家包、原始碼及 SHA-256。M4–M6 的可啟動原始碼快照連結保留在各階段紀錄。
- M4 至 M6 功能已實作及自動測試。M7 已完成可用環境的乾淨重建、雙平台匯出、離線對戰、再戰、操作及效能記錄。[第 10 節原生實機清單](M71-QA.md#原生實機待驗表)尚未通過。下一步優先在 Windows、Apple Silicon 與 Intel Mac 各自實測兩種模式，查核四組硬體的逐輪 FPS、p95、首次載入、輸入和音效。接著以真人試玩調整相鄰難度的落差，確認 A 與 B 的使用頻率。正式發行前需處理簽署及 macOS 公證。

## 0.8.0　寫實美術改版與效能優先

- 依使用者回饋，白井市集改為現代沙漠城鎮，角色改為正常人體比例，移除漂浮結晶與裝飾星盤。保留兩隊輪廓、虛構裝備、既有操作、玩法、碰撞及導航。一般電腦的順暢度優先於增加視覺特效。
- 先以原版 0.7.1 Windows ZIP 的 PCK，在 Godot 4.8 Standard Linux、Mesa 軟體渲染、1280 × 720、100% 3D、低畫質量測五個相同固定機位，實際啟動 5 對 5，保留 HUD 和 9 名 Bot 後凍結物理。西廊的 Compatibility 及 Mobile 分別為 103.319 和 145.022 ms，每幀 174 次繪製、216,267 個圖元。此測試只比較繪製成本。另以正常遊戲時鐘量測移動路線，原生硬體仍待驗。
- 調整順序為地面與立面材質、靜態陰影及遠近分層、角色與第一人稱、HUD 與選單，最後做回歸、打包及前後對照。保留目前已公開的 0.7.1 版本。

### 0.8.0　白井市集

- 將來源可追蹤的 CC0 灰泥、石料、木門及沙地照片烘入遊戲，使用自製店面招牌、街道構件、水塔及陶窯。遊戲不下載材質。重建時按 `tools/art/scans.json` 的 SHA-256 核對原檔。
- 使用 `tools/build_map.gd` 離線製作牆面、地面及日光遮蔽資料。固定太陽的高度圖為 4096 × 3072 R8，地面明暗預先以每格 16 個子樣本寫入材質遮罩。低畫質不重繪陰影，中畫質使用重新烘焙的 LightmapGI、地面和牆面法線及近景陰影。Mobile 中畫質以 FXAA 取代 MSAA，Compatibility 不啟用額外全螢幕抗鋸齒。
- Godot 4.8 Standard 編輯器完成 UV2 及 LightmapGI 烘焙，核對三份靜態 mesh 與烘焙時相同。全圖含偵錯 mesh 由 215,842 降至 127,544 個三角形，保留 4,576 格地面、230 個碰撞形狀及 884 個導航多邊形。與幀間隔、畫面內實際提交的圖元分開統計。
- Linux headless 新地圖階段的 `presentation` 39、`navigation` 43 及 `obstruction` 13 項全部通過，包含兩人交會與 12 個起點出口。Compatibility 1280 × 720 已以實際渲染比對兩級畫質下的西廊、A、B 與井座。

### 0.8.0　角色、裝備與畫面負載

- 兩隊共用同一膠囊尺寸。重做頭部、配件、背包、手套、護膝和靴子，兩節腿部動畫跟隨實際行進方向。藍灰頭盔與沙色頭巾配合臂章和隊友標記區分敵我。`tools/build_kit.gd` 在建置時烘焙頂點遮蔽並產生多級網格，所有同隊角色共用資源。
- 第一人稱使用三個不透明網格和同一台相機，SW-20 視窗及紅點對準原本射線。移動只帶動雙手，鏡頭、命中數值、有效互動範圍不變。重生保護沿用地面標記，目標區改為低矮的金屬面板與狀態燈。
- 低畫質按需釋放中畫質間接光，HUD 進場後釋放主選單背景。小地圖靜態部分只在開局繪製一次。以 Compatibility 720p 西廊初測，裝備替換後貼圖監測值一度達 62.60 MiB，延後載入後為 40.60 MiB。此讀值不含所有 GPU 配置。
- 全新設定採低畫質與自動 3D 縮放。以視窗像素數計算，低畫質上限約為 1280 × 720，中畫質約 1920 × 1080，不放大較小的視窗。只在改變視窗或套用設定時重算，保留介面及滑鼠座標精度。舊版儲存的手動比例會沿用。效能報告一律使用指定的固定百分比。
- 在 Linux Mesa 的 Compatibility 和 Mobile 各驗證 960 × 540、1280 × 720、1920 × 1080、2560 × 1600、3840 × 2160 下兩級畫質的縮放、70% 手動值和還原設定。`smoke` 48、`ads` 32、`presentation` 44、`benchmark` 10 項通過，新增左右移動、手部模型邊界、開鏡中心與設定遷移檢查。

### 0.8.0　街景、選單與聲音

- 冷氣機格柵、玻璃和窗框併入現有的店面圖集。遠處棕櫚葉改用一個 alpha scissor 批次，陰影在重建地圖時運算。全地圖原始網格含偵錯層由 127,544 降到 102,404 個三角形，三份 LightmapGI 網格均與烘焙用檔案逐位元一致。
- 主選單使用 `tools/build_cover.gd` 以自製場景與裝備離線算出的 JPEG。執行時沒有額外場景或景深，進入遊戲後釋放背景。選單、暫停和結算在無變動時可跳過重繪，遊戲進行中與測試工具維持完整更新。
- 重新合成發射、補充能量及 ADS 音效，沿用 22,050 Hz 單聲道播放器。19 段 PCM 皆成功建置，三段新音效峰值為 0.823、0.680、0.818。音量平衡及裝置延遲仍須實機聽測。
- 更新街景及選單後重跑 `smoke` 48、`presentation` 44、`ads` 32、`benchmark` 10、`navigation` 43 和 `obstruction` 13，共 190 項全部通過。另使用 Compatibility 及 Mobile 從上方比對腳下接觸陰影的開關。

### 0.8.0　遠景、讀圖與輸入檢查

- 比較同一個拱廊鏡位，開啟建物遮蔽剔除使繪製呼叫從 122 降至 63，Compatibility 的單輪平均從 56.913 降至 50.162 ms，Mobile 從 90.220 降至 81.881 ms。開放道路差異較小。此為開發版固定鏡位，另有 Release 移動測試。
- 建築上層深度改由地圖格子限制，移除重疊的側窗。從目標區入口能看見水塔與三座陶窯。把過細的電線合成線束，減少低畫質的遠方斷線。立面使用共用頂點的兩層 LOD，最終原始地圖網格含偵錯層為 95,132 個三角形。`Masonry`、`Well`、`Awnings` 與烘焙版本仍一致。
- 新的 `tools/compare_views.gd` 在五個鏡位各等待物理更新後核對相機座標，修正先前切換到東側、北街和南街時可能沿用上一幀座標的問題。以新工具重測，保留完整開局後凍結的 HUD 和 9 名 Bot。這個工具只量繪製，正式 benchmark 仍在正常物理時鐘下執行。
- 切回低畫質會釋放中畫質的法線材質，慢幀仍可看到第一次發射動作。`presentation` 47 及 `ads` 33 項已通過。實際渲染的選單、A、B、西廊與開鏡截圖收錄在[當時的美術說明](https://github.com/ZnPlay/saltwind/blob/ddd1a7a868912ef2f56262fc84b2c51f486d4f95/docs/ART.md)。
- 兩平台試匯出各核對 228 個 PCK 項目。使用 Wine、Xvfb 和 Dummy 音訊，限制測試程式只能使用本機 Unix socket。Compatibility 以新設定測試 CT 死鬥和右鍵切換。Mobile 以 T 爆破測試 1280 × 800、1600 × 1000 全螢幕、手動 90%、按住 F 開鏡、改鍵保存與還原。兩次失焦暫停前後相隔 10 秒的截圖均逐像素一致，可繼續、回首頁與正常結束。以上均非原生 Windows 或 Mac 實測。

### 0.8.0　乾淨重建與資源檢查

- 從沒有 `.godot` 快取的副本以 Godot 4.8 stable Standard 重新匯入，執行 `bash tools/verify.sh all`。Linux 有 16 次正向執行共 374 項通過，四種錯誤情境按預期回傳 1、3、2、124。連續 20 次返回選單均為 23 個節點，死鬥計時測完 28,800 個物理步。測試不使用實體 GPU。
- 已匯出 Windows x64、macOS Universal 2 的 Release ZIP。兩包共用的 PCK 有 228 個檔案，SHA-256 完全一致。另核對 Windows PE 相依項、Mac 的兩個 Mach-O 架構、最低系統版本、CodeResources 與 ad hoc 簽章各頁雜湊。[封裝檢查](evidence/v08/packages/packages.txt)不包含 Gatekeeper 或原生啟動測試。
- 在 Wine 10 以 Windows 版 Godot 4.8 載入該 PCK。Compatibility 和 Mobile 各交替低、中畫質再戰 40 次。每次把遊戲時鐘推進到結算前一個物理步，再經正式按鈕訊號重啟。全部 82 次結算均為 545 個節點，孤立節點數始終為 0。每次回到低畫質或首頁，兩份法線貼圖及 LightmapGI 均已離開資源快取。這項檢查不計入完整比賽。[重測腳本與量測值](evidence/v08/replay)
- 在全新的中文及空白路徑另用 Windows Godot 4.8 Standard 搭配 Wine 重跑。兩套檢查逐項同名、同順序、同退出碼。30、60、120 FPS 上限各以固定輸入走 300 個物理步，兩套均為 27.500050 m，最長與最短差 0%。[雙版本測試摘要](evidence/v08/checks.txt)中的幀數僅用來核對物理步和移動。

### 0.8.0　對局中的縮放與準星

- 以 Linux 版 Godot 4.8 直接載入匯出後的 PCK，在同一場 5 對 5 保留完整 HUD 和開鏡畫面，依序調整視窗，並在設定中切換低 → 中 → 低、手動 70% 與還原預設。[Compatibility](evidence/v08/scaling/match-gl_compatibility.txt) 及 [Mobile](evidence/v08/scaling/match-mobile.txt) 各 17 次讀回皆通過。
- 4K 視窗的低畫質比例為 1/3，中畫質為 1/2。輸出影像皆為 3840 × 2160，中心紅點像素及相機射線仍對準 HUD 中心。各次套用後仍有 10 名角色及 9 名 Bot，LightmapGI 快取只出現在中畫質。此測試凍結物理推進，用於檢查畫面和資源狀態。

### 0.8.0　規則回歸和第二份匯出

- Linux 從 seed 42001 執行 `python3 tools/matches.py --workers 3 --seed 42001`。16 組模式、陣營和難度各 3 場，另 120 組相鄰難度配對各交換陣營，共 [288 場](evidence/v08/matches-42001.jsonl)。每場 10 人、只結算一次、無越界復位及異常重查路徑。除測試輸入的程式簽章外，所有 [0.7.1 同條件紀錄](evidence/m71/matches-42001.jsonl)均與本版逐欄一致。
- 爆破 144 場共 740 回合。A、B 各啟動 100、195 次，成功解除 35、95 次。兩模式三組相鄰難度的較高一級各得 40/40，計畫門檻為 24/40。保留原數值，難度間距與 B 區偏好仍需真人試玩觀察。
- Windows 版 Godot 4.8 透過 Wine 也匯出 Windows 及 Mac 玩家包。以 [PCK 項目及執行檔比對](evidence/v08/packages/rebuilt.txt)確認遊戲內容。與 Linux 匯出相比，兩份 Godot 快取的排列及 `main.scn` 根節點自動識別碼不同。Windows 執行檔相同，Mac 執行檔差異限於兩架構各 52 bytes 的簽章資料。正式供測試下載的兩包均採 Linux 匯出。

### 0.8.0　解壓後的操作與下載

- 在 Wine 10 的獨立離線視窗執行 Windows x64 Release。CT 死鬥（簡單）、T 爆破（中等）、T 死鬥（困難）及 CT 爆破（專家）均已自然結算並再戰。兩模式都測過 Mobile 和 Compatibility。另測試 `Compatibility.cmd` 能從中文含空白的路徑啟動 OpenGL，不改動原設定。
- [設定切換與重啟](evidence/v08/play/settings.txt)包含 120 DPI、1280 × 800 視窗、1600 × 1000 全螢幕、手動 90%、F 按住開鏡、K 跳躍、靈敏度、反轉、音量和還原預設。另以 XTest 輸入 Alt+Tab，確認實際焦點移出遊戲、10 秒前後的暫停畫面逐像素一致、可繼續和退出。
- 用 Windows 編輯器載入原 PCK，預先把玩家置於目標區。實際輸入右鍵後再按 E，兩個 renderer 都從 48° ADS 退出到 75°，放開時進度歸零，[A 點重新啟動](evidence/v08/play/activate.jpg)及 [B 點解除](evidence/v08/play/disarm.jpg)分別耗時 180、300 個物理步。測試結束後設定檔相同。
- 將 Windows 和 macOS 兩包置於公開的 `downloads-v0.8.0` 分支。GitHub 回報兩筆提交的 author 與 committer 均為 ZnPlay。重新從未登入的 HTTPS 連結下載，ZIP 結構及各自 SHA-256 都與供測試的封存檔相同。

### 0.8.0　聲音與靜音切換

- 在兩種 renderer 中，以相同的 Windows x64 Release 另做兩次[離線 WASAPI 檢查](evidence/v08/play/audio.txt)。各在七個狀態讀取獨立虛擬裝置的 48 kHz 雙聲道輸出，每段 4 秒。遊戲中切到 0% 後無訊號，100% 和還原預設 68% 後左右聲道都有輸出。暫停、開場首頁與結束回首頁均無訊號。關閉後測試用原設定雜湊不變。實體裝置與輸入至發聲的延遲仍待驗。

### 0.8.0　跨環境模擬與舊設定升級

- Windows x64 Godot 4.8 搭配 Wine 10，使用獨立的空白測試結果目錄完成 [288 場](evidence/v08/windows-matches-42001.jsonl)。和 Linux 的整份 JSONL 的 SHA-256 相同，與先前 0.7.1 的紀錄相比只有測試簽章不同。[跨環境結果](evidence/v08/cross-platform.txt)含各組勝方、場次、任務交接、啟動和解除次數。
- [升級測試](evidence/v08/play/settings-upgrade.txt)讀取舊版遊戲實際存出的兩份測試設定，各經初次載入和重啟。保留 0.3.0 的 K、F、自訂音量和手動 90%，以及 0.7.1 的 T 爆破、手動 50% 和右鍵。開啟自動後可取回原比例。首次試跑以固定等待時間送出按鍵，有一次未見紅點。改為等準備倒數消失再操作，四次皆能開鏡、退鏡、回首頁和正常退出。

### 0.8.0　兩種渲染方式持續操作

- 從 Windows ZIP 解壓並限制遊戲程序的網路，兩種 renderer 在 1280 × 720、低畫質及自動縮放下各連續再戰超過 30 分鐘。Compatibility 和 Mobile 各累計對局 1,919.5 秒、1,845.8 秒。計入三個單場測試共 22 場，每次正常結算後都能再戰並顯示十人的記分板。[詳細紀錄與原生待驗表](https://github.com/ZnPlay/saltwind/blob/ddd1a7a868912ef2f56262fc84b2c51f486d4f95/docs/QA.md)已更新。

### 0.8.0　低畫質相同鏡位比較

- 將 0.7.1 和 0.8.0 Windows 玩家包的 PCK 分別載入同一套 Linux Godot 4.8 Standard。固定 1280 × 720、3D 100%、低畫質、10 名角色與 HUD，在西廊、開鏡、CT 起點、A 與 B 點測兩種 renderer。兩版交錯執行，各重複 3 輪，每個位置每輪取 60 個間隔。[鏡位與讀值](evidence/v08/views/summary.csv) · [3,600 個間隔](evidence/v08/views/timing.csv) · [CPU 排程](evidence/v08/views/scheduler.csv)
- 五個視角、兩種 renderer 的三輪中位數均顯示改版後繪製呼叫下降 4.8–16.1%，圖元減少 62.7–74.2%。Compatibility 的貼圖監測值由 46.85 降到 40.95 MiB，Mobile 由 58.26 降到 44.45 MiB。平均幀時間縮短 35.2–45.4%。這組測試凍結物理，主要用來核對畫面負載，對戰幀時間另用 Release 玩家包量測。

### 0.8.0　移動中低畫質的對照

- 使用原版 0.7.1 和 0.8.0 Windows x64 Release，固定 1280 × 720、3D 100%、低畫質，每場為腳本移動的玩家及 9 名更新中的 Bot。兩模式、兩種 renderer 各三輪，新舊版交替，每輪暖機 30 秒後取樣至少 120 秒。24 輪都通過路線和逐幀檢查。每輪至少經過 14 個路線節點。
- 12 對測試的平均 FPS 都上升，增幅中位數 75.9%。p95 幀時間均下降，降幅中位數 43.8%。新版 12 輪共 22,141 個間隔，平均 FPS 在 12.15–18.90，p95 在 63.48–103.84 ms。這台 Wine 10 測試機使用 CPU 軟體繪圖，未達 30 FPS。兩種原生平台的顯示卡效能仍待實測。
- 另以單一變因測試低畫質的遮蔽剔除和裝飾批次。兩個 renderer 的拱廊皆從 122 次繪製降到 63 次。中畫質在同一鏡位分別測過隱藏光照、簡化材質、即時陰影及縮放。各項控制實驗的數據存於[鏡位資料夾](evidence/v08/views)。

### 0.8.0　實際玩家包逐幀檢查

- 完成 Windows x64 Release 的 40 輪量測。0.8.0 共 28 輪，低、中畫質各 12 輪，另 4 輪以低畫質、50% 比例對照。0.7.1 低畫質另有 12 輪。每輪核對設定檔雜湊、路線、9 名 Bot、視窗與內部尺寸、暖機和採樣時間、各間隔及累加時間。以 Python 重新計算[新版](evidence/v08/frames/check.txt)及[舊版](evidence/v08/baseline/check.txt)的統計量，結果吻合。
- 新版總計採樣 3,361.10 秒、47,701 個間隔。兩模式及兩個 renderer 都是低畫質較快。同一 720p 尺寸下，中畫質的平均 FPS 中位數比低畫質低 38.7–49.2%。3D 降為 640 × 360 的 4 輪為 23.34–29.54 FPS。針對 Iris Xe 門檻測試時，檢查工具如預期拒絕將軟體繪圖算入硬體驗收。

### 0.8.0　靜止畫面與交付狀態

- 現行版及上一版各使用兩種 renderer，每種啟動兩次。首頁、暫停、返回首頁各靜置約 12 秒，24 組截圖的首尾像素完全一致。新版暫停時程序使用的 CPU 時間約等於 0.019–0.028 個邏輯核心，恢復後可移動與發射。[原始紀錄](evidence/v08/views/idle.csv)包含兩版數據及抽樣時的記憶體。
- [效能報告](https://github.com/ZnPlay/saltwind/blob/ddd1a7a868912ef2f56262fc84b2c51f486d4f95/docs/PERFORMANCE.md)列出逐輪結果和原生參考機的重測方式。[驗收表](https://github.com/ZnPlay/saltwind/blob/ddd1a7a868912ef2f56262fc84b2c51f486d4f95/docs/QA.md#原生實機待驗表)保留原生 Windows 及兩種 Mac 的待驗項目。下載及啟動方式見 [README](../README.md)。Windows 未簽署，Mac 採 ad hoc 簽章，尚未公證。0.8.0 維持 M7 交付候選版。

## 0.9.0　武器、角色、地形與畫質

### 操作與對戰狀態

- 2026-12-17。以 `v0.8.0` 的乾淨工作樹先驗證 `smoke` 48、`controller` 28、`ads` 33 項。改版優先維持幀率與操作反應。以使用者最新要求更新首版單一武器和純平面地形的限制。
- `data/weapons.gd`、`game/actors/loadout.gd` 和 `MatchController` 共用 60 Hz 規則。主武器選一把，手槍、小刀隨身攜帶。每把槍分開記錄彈匣、備彈與冷卻，切換中斷換彈。開鏡、姿勢、移動和連發會改變散布。每次攻擊先依當下視線計算命中，再加入會逐漸恢復的後座力。傷害仍在同一 tick 一起結算。
- `ui/`、`settings/preferences.gd` 提供開局選擇、按鍵、滾輪、備彈、換彈提示和狙擊鏡。V3 設定升級保留原有改鍵，解決舊鍵碼解析為浮點值時與數字鍵重複的問題。Bot 預設用步槍，彈藥耗盡可切換副武器。
- Godot 4.8 Linux `--headless --fixed-fps 60 --script res://tests/run.gd -- --suite=名稱` 通過 `smoke` 52、`controller` 28、`weapons` 40、`ads` 33、`rules` 37、`bots` 32、`demolition` 62、`clock` 4。每把槍分別統計 256 對靜止首發，腰射與 ADS 平均偏角為步槍 1.490°／0.068°、狙擊槍 4.070°／0.011°、手槍 1.185°／0.156°。確認重生重置、短按與持續射擊、近戰距離、牆面阻隔、暫停換彈、切槍冷卻。加速測試退出時一度有音訊資源仍在混音，離場停播並讓測試等候混音結束後重跑通過。
- 此階段尚待對應模型、換彈動作和音效、場景改版、畫質實測、雙平台重建與原生驗收。

### 第一人稱裝備與命中回饋

- `tools/build_kit.gd` 產生四種自製裝備。`FieldView` 在開局預載，動作使用同一台相機、同一組節點，狙擊倍率由 FOV 和 2D 分劃線呈現。彈匣退出、插入、拉動槍機、空倉和揮刀分別有同步聲音。`tools/build_audio.gd` 生成 22,050 Hz PCM。新增受擊方向、命中反應、槍口火光、24 個輪替的表面痕跡和 10 組短時碎屑。
- 實看 Linux Xvfb、Mesa Compatibility 1280 × 720 的開局、各武器腰射、ADS 和動作，修正握刀指位與換彈提示遮擋。新 `ads` 37 項含四種武器各 25 個姿勢，最遠頂點 0.369 m，小於 0.4 m 半徑。重跑 `weapons` 40、`presentation` 59，連續 200 次表面接觸未增加物件總數，碎屑結束後停止更新。`controller` 28 和 `rules` 37 亦通過。這階段是 Linux 畫面與邏輯檢查，Windows 和 macOS 實機手感待驗。

### 兩隊角色

- `tools/skin_uniform.gd` 和 `game/visual/operator_rig.gd` 改用 13 根骨骼與連續蒙皮。衣袖、腰線、褲管、靴口在動作中一起變形，頭部加入護目鏡、眉眼、面罩和布巾。每人共用一個身體表面和一個可替換的武器表面，近距離 CT 12,664、T 12,138 三角形，兩者各有五段簡化網格。
- `presentation` 增至 63 項。第一輪發現跑步時支撐腳一度離地 3.8 cm，修正步幅與髖部下沉後，90 格支撐腳踝距地保持在 9.8 cm，骨骼權重和蹲姿通過。查看 Xvfb 下兩種渲染器的正面、側面、跑步、蹲下、換彈、背面及面部。畫面與頂點檢查無法代替實機效能量測。

### 白井市集 v2

- 同一個 `data/maps/whitewell.json` 保留 112 × 80 m、11 個區域、18 條路、40 個重生候選點和半徑 4 m 的 A、B 區。新增藍色貨箱、陶窯、高低牆共八處掩體，兩座裝卸平台各有左右坡道，平台高 1.68 m。從同一組座標生成畫面、實體碰撞、雷達、日照、地面遮蔽和 3D 導航。重做平台後方店面，避免門窗被截斷。Godot 4.8 編輯器重新烘焙 LightmapGI，儲存一張光照圖。
- 角色回復位置保留高度，Bot 會走上平台、蹲下操作目標，胸前被遮擋時另測一次眼睛的可見性。每次視野檢查仍使用物理射線，沒有穿牆資訊。
- Linux `navigation` 69 項通過。4,576 格向下射線核對高度，3,256 格保守導航範圍，20 條出生點至爆破區實走路線最慢 13.583 秒。兩隊都能上、下兩座平台，兩區矮掩體均可讓站立者交火並保護蹲下者。`obstruction` 1,824 次出口阻擋最慢 160 ticks，卡住重試 0。`demolition` 62、`rounds` 8（兩場共 15 回合，9 次裝設，4 次解除）、`bots` 32、`rules` 37、`clock` 4 皆通過。以上均為邏輯測試，無 FPS 推論。

### 三段畫質

- 首次啟動使用低畫質及自動 3D 解析度。三段像素預算在 16:9 分別相當於 960 × 540、1600 × 900、2560 × 1440。HUD 不縮小，手動 50–100% 及既有自訂設定繼續有效。低檔採固定日照及短距離細節。中檔加入烘焙 GI、法線貼圖、28 m 即時陰影，Mobile 另開 FXAA。高檔採 52 m 雙級陰影、細緻 LOD 和 2× MSAA。三檔共用碰撞與 60 Hz 對戰。
- `smoke` 52、`presentation` 68、`benchmark` 13 通過，包含切回低畫質時釋放 GI 和法線材質、還原陰影與多重取樣。`--quality=high` 和 `--scale=auto` 可重現新設定，舊基準仍預設固定比例。兩模式都在前 3,650 步完成兩圈 W／M／A／B 路線。
- 以遊戲中的場景和新版 CT 重新算圖製作選單背景。`tools/capture.gd` 在 Linux Mesa Compatibility 和 Mobile 各輸出 36 張 1280 × 720 畫面，包含三段設定、裝備和站位。這項畫面檢查未量測幀率。

### 坡道步態與切槍

- 新增站立、轉身、蹲下、向上跑的支撐腳檢查。初次量測在斜坡沿用平地步態時，腳踝偏差最大 0.145 m。`RunnerModel` 現在利用 `move_and_slide` 取得的地面法線，把兩腳分別投影到坡面，依較低的一側調整髖高和接觸陰影，不需要為每名角色新增地面射線。
- `presentation` 72 項通過。左右坡各 120 個姿勢步驟和 16 個上坡跑步步驟，量到的最大支撐腳誤差 1.91 mm。`ads` 38 項通過，含揮刀後換回槍枝不會殘留槍口火光。

### 0.9.0　乾淨建置與硬體驗收範圍

- Godot 4.8 stable Standard `6b1d9928d`。從兩份無快取的原始碼副本分別在 Linux 與 Windows x64 編輯器（Wine 10、含中文及空白的路徑）執行。兩者的[同名正向測試](evidence/v09/checks.txt)皆為 17 組 477 項，負向測試依序回傳 1、3、2、124。30、60、120 FPS 上限下，角色在 300 個物理步均移動 27.500050 m。
- Linux 執行 `bash tools/verify.sh all` 匯出 [Windows x64 和 macOS Universal 2](evidence/v09/packages/packages.txt)。重新解壓兩包，17／21 個 ZIP 項目、247 個 PCK 資源逐項檢查，PCK 完全相同。另核對 Mac 兩架構啟動程式、每頁 CodeDirectory 雜湊與執行權限。此為靜態檢查。Windows 無發行簽章，Mac 僅有 ad hoc 簽章，原生安裝與效能待驗。
- [畫面對照](https://github.com/ZnPlay/saltwind/blob/58f08a0a321c31df0f6e18dfc663e1857a8e937f/docs/ART.md)新增高畫質、狙擊鏡、手槍、小刀、換彈、人物與掩體。凍結物理拍攝手槍時，準星會暫留步槍的寬度。修正截圖工具，切換後先更新武器狀態，重新輸出手槍截圖。正式對戰每個物理步都會更新。
- 從 Windows ZIP 直接執行，在拒絕 IPv4／IPv6 TCP 及 UDP 連線下，以 XTest 操作 Wine 私有視窗。確認步槍開鏡、射擊與換彈，長按手槍射一發剩 11 發，中途切小刀、揮刀、滾輪換回仍有 11 發，按 1 取回已補充的步槍。Tab 顯示兩隊各五人。Alt+Tab 自動暫停逾 10 秒，畫面像素一致，繼續、回首頁與退出通過。
- 另以 [Godot 測試腳本](evidence/v09/play/objective.gd)載入同一個 PCK，只預置站位和 CT 的啟動狀態。送入 C、右鍵、E 的視窗事件。T 與 CT 蹲在兩區半身掩體後，開始操作退出開鏡，放開 E 分別歸零，第二次按住後[裝設 180 步](evidence/v09/play/objective-t.txt)及[解除 300 步](evidence/v09/play/objective-ct.txt)通過。

### 0.9.0　舊設定、啟動腳本與音訊輸出

- Windows 玩家包用 0.3.0、0.7.1、0.8.0 的舊設定副本各啟動、升級、重新進入遊戲，合計[六次啟動](evidence/v09/play/settings-upgrade.txt)。V3 保留改鍵、垂直反轉、音量、陣營、模式、難度和原有縮放模式。舊玩家的主武器預設為 AR-30。測試後比對原始設定檔 SHA-256，未修改。
- Wine 10 下斷網執行[解壓後的 Compatibility.cmd](evidence/v09/play/compatibility.txt)，使用 OpenGL，設定檔雜湊相同。Wine 的 WinRT 及 SDR 查詢有相容性訊息，未發生遊戲腳本錯誤。[啟動腳本檢查](evidence/v09/play/launchers.txt)也包含 PowerShell 語法、Mac 檔案權限和兩種架構的參數選擇。Mac 參數測試使用 Linux 上的引數記錄器，未執行 Mac 主程式。
- 從 Windows ZIP 原檔在兩種 renderer 執行，WASAPI 各載入 27 個音效，透過隔離音訊裝置[各錄七段、每段 4 秒](evidence/v09/play/audio.txt)。選單、暫停、音量為零與回首頁均完全靜音，68%、100%、還原預設皆有左右聲道輸出。第一輪測試過的片段最大 19,456／32,767。下節記錄重新封裝後的重測。實機延遲和定位感待驗。

### 0.9.0　小視窗的腰射準星

- 在 Windows 封裝版用 960 × 540 視窗時，腰射準星的白線有時只剩深色外框。另用 Linux Compatibility 載入同一 PCK，對四個方向讀值，白色線段長度均為零。原先的 1.45 單位線寬經畫布縮放後不足 1 個像素，線又恰好落在像素交界。
- 保留散布、射線和準星間距，根據 HUD 的最終縮放設定最小線寬與外框。在 [OpenGL](evidence/v09/scaling/hip-gl_compatibility.txt) 及 [Vulkan](evidence/v09/scaling/hip-mobile.txt) 的 8 種視窗尺寸[讀回畫面](evidence/v09/scaling/hip.gd)驗證。960 × 540 時四段各長 5 個像素，半徑仍為 13.52 像素。另包含奇數尺寸視窗及 4K。

### 0.9.0　重新封裝與視窗回歸

- 修正腰射準星後，在乾淨副本執行 Linux `verify.sh all`，17 組共 477 項正向檢查及四個預期退出碼皆通過。重新匯出及解壓，Windows 與 macOS 皆為 [247 個 PCK 項目](evidence/v09/packages/pck-files.txt)，相同的 SHA-256 為 `ede1fcce76bea4b8d4f4dd8b58f4fed02483f7c01a8e3c3affc2aaf9252679fb`。兩個 renderer 各 8 種尺寸的讀回結果與工作專案一致。
- 實際操作 Windows 玩家包（Wine 10）。[高畫質 960 × 540](evidence/v09/play/high9.txt)的[腰射白線](evidence/v09/play/compact.jpg)、[開鏡紅點](evidence/v09/play/compact-ads.jpg)與[十人計分板](evidence/v09/play/compact-scores.jpg)可見。高負載下曾在開局倒數時送出右鍵，測試器已改為核對時鐘開始減少再操作。另測[中畫質 16:10](evidence/v09/play/window9.txt)在 1280 × 800 視窗及 1600 × 1000 全螢幕間切換，以及[低畫質步槍、手槍與小刀](evidence/v09/play/gl-rifle.txt)。失焦、暫停、恢復及退出均通過。
- 新包在兩區重新驗證蹲姿操作。第一次按住時，T 於第 56 步放開、CT 於第 48 步放開，進度均歸零。重新按住後，T 完成 180 步裝設、CT 完成 300 步解除。這次由模擬鍵鼠的視窗事件計時，首次放開的步數可因繪製速度而異。

- 重建後的 Windows ZIP 通過[改鍵與重開](evidence/v09/play/remap.txt)、[按住 F 開鏡](evidence/v09/play/remap9.txt)、[三個舊版逐一升級與重開](evidence/v09/play/settings-upgrade.txt)。還原預設保留模式、對手、陣營與狙擊槍選擇。重新檢查相容啟動器、PowerShell 解析和兩種 Mac 架構的參數傳遞，未執行 Mac 主程式。
- [WASAPI 的 14 段重測](evidence/v09/play/audio.txt)通過，峰值 18,740／32,767。選單、按下暫停、音量調到零與返回首頁的片段靜音，調高音量及還原預設後雙聲道有輸出。

### 0.9.0　每輪切換裝備、畫質與再戰

- 用 Windows 編輯器載入封裝後的 PCK，輪流切換三種畫質和兩種主武器。透過[正常結算與再戰訊號](evidence/v09/replay/sessions.gd)各測 [GL 40 次](evidence/v09/replay/gl_compatibility.csv)和 [Mobile 40 次](evidence/v09/replay/mobile.csv)，計時直接前進至最後一步，與完整比賽分開計算。
- 兩邊每次結算都是 548 個節點、首頁 23 個，沒有孤兒節點、舊場景殘留或重複連接。低檔與退出後未快取光照和法線貼圖。後 20 次結算 RSS 在 GL 為 557.64–609.97 MiB，Mobile 為 1,027.34–1,030.98 MiB。回到首頁高於首次結算，仍須在原生系統觀察長時間用量。

### 0.9.0　載入 Mac 包內的遊戲資料

- 將 macOS Universal ZIP 解到有中文與空白的目錄，Linux 版 Godot 4.8 用 `--main-pack` 載入 `Saltwind.app/Contents/Resources/Saltwind.pck`。這一步只證明共用遊戲資料能載入，沒有執行 Mach-O 或使用 Metal。
- [選單](evidence/v09/scaling/window.gd)在兩種 renderer 各測 15 組自動比例、手動 70% 和恢復預設，結果與直接執行專案一致。[對戰](evidence/v09/scaling/in_match.gd)則用十名角色各測 [GL 22 組](evidence/v09/scaling/match-gl_compatibility.txt)和 [Mobile 22 組](evidence/v09/scaling/match-mobile.txt)。4K 視窗自動切到低、中、高時 3D 解析度分別為 960 × 540、1600 × 900、2560 × 1440。紅點對準相機視線，還原預設可回到低檔，MSAA 和光照圖都能切換。

### 0.9.0　解壓後連續對戰

- 最後一次修正準星後，以乾淨目錄的 Windows 編輯器在 Wine 10 重跑 [17 組、477 項檢查](evidence/v09/checks.txt)，另確認四個預期非零退出碼。兩個編輯器在 30、60、120 FPS 上限各走 300 個物理步，位移均為 27.500050 m。
- 解壓 Windows x64 最終版，在兩個獨立的 Wine 桌面限制外部網路。從選單使用鍵鼠送入操作、換彈、切武器、切出視窗、暫停、恢復、再戰。九場都使用正常勝負流程。[Mobile 死鬥](evidence/v09/play/tdm9vk.txt)以 CT、步槍結算 5 場，場內牆鐘 2,077.4 秒。[GL 爆破](evidence/v09/play/demo9gl.txt)以 T、狙擊槍結算 4 場，場內牆鐘 2,149.6 秒。每次結算再戰均確認十人，兩個程序皆正常退出。已核對原有設定的 SHA-256。
- 操作腳本只控制部分步驟。場內秒數按主機實際時間計算，模擬時鐘可能較慢。此測試未量測原生系統幀率、長時間操控手感或真人勝率。

### 0.9.0　Linux 完整模擬

- 以 Godot 4.8 Linux、60 Hz 執行[完整的 288 場](evidence/v09/matches.txt)。含 16 種組合各 3 場，另有 120 對同種子難度交換。每場 10 人、只結算一次，無越界重置、無任務逾期。兩模式各 144 場。爆破 778 回合中，A 區啟動 182 次、解除 78 次，B 區啟動 297 次、解除 141 次。六組相鄰難度比較各是高一級 40 分，目標至少 24 分。此結果顯示 Bot 的難度落差明顯，仍要再用真人試玩校準。
- 批次開始後調整了足部貼坡顯示、封面、準星及其建置／驗證工具。逐檔比對對局實作，地圖、角色規則、Bot、測試驅動及引擎版本的測試簽章未變。最後重新匯入遊戲，分別在全新程序獨立跑第 0、47、48、167、168、287 場，所有欄位均與封存的 [JSONL](evidence/v09/matches-42001.jsonl) 相同。

### 0.9.0　實際引擎畫面與聲音

- 用 [Godot Movie Maker 操作腳本](evidence/v09/play/handling.gd)載入最終 Windows PCK。核對三段的初始狀態、切槍和每次彈量變化、命中數、後座力、最高位置、裝設完成及退出碼。[逐步紀錄](evidence/v09/play/handling.txt)與準星修正前相同。
- [26 秒影片](https://raw.githubusercontent.com/ZnPlay/saltwind/58f08a0a321c31df0f6e18dfc663e1857a8e937f/docs/evidence/v09/play/handling.mp4)採固定輸入與預置站位。剪接時首次編碼的最後一幀未正確標註顯示時間。改成固定 60 FPS 的時間基準，逐幀數量 1,537，影像與音訊時長差小於 1 ms。完整解碼通過，另抽看各秒畫面。

### 0.9.0　同位置低畫質比對

- 用 0.8.0、0.9.0 兩個玩家包的 PCK，固定 GL、1280 × 720、低畫質、100% 比例。檢查相機位置、FOV 和角色人數一致。保留[四組原始 PNG](evidence/v09/compare/README.md)，可比較腰射、開鏡與兩區掩體。只取圖，沒有計入效能量測。

### 0.9.0　高台使用與同級對戰

- 以最終遊戲邏輯另外跑兩模式、20 個新種子、雙方中等、玩家欄位輪流在 CT 和 T，共 [80 場](evidence/v09/terraces.txt)。[觀察器](evidence/v09/terraces.gd)只讀現有狀態。腳下接地且落在平坦平台，才計入使用。兩座高台每場都有人登上。死鬥中 A 高台有 11 場記錄到攻擊，B 有 28 場。40 場爆破都從兩座高台發動過攻擊。
- [逐場紀錄](evidence/v09/terraces-43001.jsonl)顯示 CT 和 T 在死鬥各得 1,924 分，分別贏 17 場與 23 場。爆破 CT 贏 27 場、T 贏 13 場。此樣本有利守方，列入真人換邊測試的觀察項，保留目前的裝設、解除與回合時間。

### 0.9.0　Windows 版 Godot 的 288 場交叉檢查

- Windows 版 Godot 4.8 在 Wine 10 由空白目錄開始，36 批各 8 場正常結束。逐批核對退出碼、引擎原始日誌、測試摘要和 JSONL。[逐場資料](evidence/v09/windows-matches-42001.jsonl)與 Linux 的 288 筆[所有欄位相同](evidence/v09/cross-platform.txt)，包括計時、比分、目標、擊破和路徑。報表均重新通過 `tools/matches.py --check`。
- 兩邊再用最終程式各開 6 個獨立程序[抽查相同種子](evidence/v09/recheck.txt)，資料吻合。測試完成後恢復隔離 Wine 環境既有資料。此處未使用原生 Windows。

### 0.9.0　五個固定鏡位與長幀複查

- 低畫質、固定 1280 × 720，在 0.8.0 和 0.9.0 Windows 玩家包的遊戲資料上各跑 GL、Mobile 三輪，用 Linux Godot 繪製。五個視角共 [3,600 個間隔](evidence/v09/views/timing.csv)。相機位置和 FOV 相同，五個視角的 draw calls 都比前版少。A、B 的幾何量分別增 12.3%、14.1%，開鏡增 15.5%。
- [短測](evidence/v09/views/summary.csv)的 GL／CT 起點與 Mobile／開鏡 p95 偏高。兩個視角再各跑四對、每輪 300 個間隔，重算[另 4,800 筆](evidence/v09/views/steady-frames.csv)。[長測](evidence/v09/views/steady-summary.csv)的 p95 中位數分別增加 1.9% 與 4.0%，平均幀時間下降約 3.4% 與 0.7%。兩版波動範圍有重疊。正式驗收待實體 GPU。

### 0.9.0　匯出遊戲的效能對照

- 兩版 Windows 玩家包在 Wine、Xvfb、Mesa 軟體渲染上輪流測試。每次從頭啟動、暖機至少 30 秒、量測至少 120 秒。低檔 100% 新舊對照 24 輪，另測三檔自動比例 36 輪，合計 [60 輪](evidence/v09/matrix.csv)。兩模式、九名 Bot、射擊和指定路線全部通過。重新核算 [0.8.0](evidence/v09/baseline/check.txt) 和 [0.9.0](evidence/v09/frames/check.txt) 的 84,008 個間隔。相同 720p 時，新版低檔的平均 FPS [配對變化](evidence/v09/paired.csv)中位數為 −8.58%。改用新版預設低檔自動比例時，對照 0.8.0 中位數為 +13.42%，p95 幀時間變化中位數為 −0.34%。
- 固定西廊鏡位，獨立改變抗鋸齒狀態，記錄 [3,360 個間隔](evidence/v09/views/aa-frames.csv)。軟體 GL 的高檔 2× MSAA 特別耗時，軟體 Mobile 的中高檔表現次序不同。保留兩者的[原始資料](evidence/v09/views/aa-samples.csv)，不可外推實體 GPU。
- 另外重跑低檔自動 960 × 540 與手動 640 × 360 的 [12 對、24 輪](evidence/v09/half/matrix.csv)，重算 [53,871 個間隔](evidence/v09/half/check.txt)。手動 50% 平均 FPS 提升幅度中位數為 34.52%，但有 3 對 p95 變慢。所有軟體渲染輪次都沒有達到 30 FPS。驗證器會拒絕將這些資料登記為參考機通過。

### 0.9.0　對局邏輯的時間成本

- 排除 3D 繪製，讀取兩版的遊戲 PCK。中等 AI 填滿十個位置，各模式使用 20 個種子，兩版交替。每段暖機 300 個有效物理步，保留下一段 2,400 個間隔。最初五個種子的死鬥耗時波動大，因此兩個版本和模式都擴大樣本，保留全部結果。合計 [80 段](evidence/v09/headless/timing.csv)、[192,000 個間隔](evidence/v09/headless/ticks.jsonl)。
- 新舊版分組配對的平均耗時變化中位數為 +13.57%，新版每段 p95 的中位數是死鬥 2.312 ms、爆破 2.153 ms。最高個別間隔達 99.62 ms。[測試](evidence/v09/headless/tick-cost.gd)只覆蓋對局的前段，未把此時間換算成遊戲 FPS。

### 0.9.0　靜止畫面與交付範圍

- 0.8.0、0.9.0 各兩種 renderer 各跑兩次，一次只啟動一個遊戲。在首頁、暫停與返回首頁，各等待 2.25 秒後採 12 秒。所有 [24 組](evidence/v09/views/idle.csv)前後畫面相同，均可恢復操作和正常退出。新版靜置 CPU 相當於 0.018–0.032 個邏輯核心。Wine 隔離設定已復原。
- [效能報告](V09-PERFORMANCE.md)保留 60 輪動態對照、低檔 24 輪縮放測試、無繪圖的模擬耗時、渲染及待機檢查。沒有實體 GPU，未將任何結果列為 Windows、Apple Silicon 或 Intel Mac 的原生驗收。
- 版本以 0.9.0 公開測試版交付，Windows x64 未簽章、macOS Universal 2 僅具 ad hoc 簽章。見[原生實機待驗表](V09-QA.md#原生實機待驗表)。下一輪優先在內顯驗證交火和狙擊開鏡的 p95、實測音訊與滑鼠延遲、兩隊換邊試玩爆破，再決定是否調整掩體、對手難度或畫質。

### 0.9.0　乾淨原始碼重建與主場景識別碼

- 原始碼 ZIP 的 1,463 個檔案逐一比對 Git 內容與執行權限。全新設定下執行 PowerShell 建置入口與 477 個正向案例，雙平台匯出和封包檢查通過。解開首次重建的 PCK 比較，主場景的根節點識別碼是唯一變化的資料。
- 以 Godot 讀取兩份 PackedScene。場景同為單一 Saltwind 節點，腳本、屬性、連接與所有其他資料相同。在 `game/main.tscn` 寫入實際交付的節點 ID，再從空白目錄匯入、以 Windows Desktop 匯出 PCK。247 個項目與整份 PCK 都和已測的玩家包相同，遊戲邏輯與下載包沒有變動。

### 0.9.0　交付檔案與下載驗證

- 主場景固定節點識別碼後，另從原始碼 ZIP 以空白設定、含空白與中文的路徑，用 PowerShell 7 執行完整建置。Windows 和 macOS 包的 247 份遊戲資料與 PCK 均逐位元相符。ZIP 內的時間戳記等封裝資訊可能不同，整包驗證請使用當時下載分支的 [SHA-256 清單存檔](evidence/v09/packages/SHA256SUMS.txt)。
- 以 ZnPlay 帳號上傳兩個玩家包。由未登入連線分別從固定提交、下載分支及雙平台整包取得檔案並核對 ZIP 與 SHA-256。Windows 為 61,236,612 bytes，macOS 為 82,459,217 bytes。當時的發行包只保留 0.9.0 與 [0.8.0](https://github.com/ZnPlay/saltwind/tree/ddd1a7a868912ef2f56262fc84b2c51f486d4f95)，較早版本仍保留原始碼標籤。早期的驗證紀錄改以專案內的報表或對應標籤為索引。

## 0.10.0　第二輪試玩修正

### 基準與範圍

- 以 `58f08a0` 為起點，將 0.9.0 標籤解到獨立目錄，由 Godot 4.8 Standard 乾淨匯入，smoke 通過 52 項。在 8、16、28 公尺記錄四級 Bot 對靜止和橫移目標的表現，保留相同種子供修改後對照。
- 舊版第一人稱手套由互相重疊的球和管段組成，手指不會鬆開。換彈和互動只移動整件手臂。第三人稱的腳步依照正弦函數前後擺動，落地期間仍會在地面滑動。三個畫質檔都載入同一份人物網格。
- 規劃先固定共用頭部與身體的判定、Bot 觀測與武器反應，再分別驗證第一人稱抓握、第三人稱踏地及三檔實際幾何。後續使用正常規則換邊對戰和雙平台匯出。這一輪不進行實體 GPU 效能驗收。

### 0.10.0　獨立命中區與爆頭

- 移動沿用原有膠囊。新增只供射線查詢的身體與頭部，頭部隨朝向、蹲姿和高度改變，視覺模型不參與判定。視線與子彈共用同樣的遮擋。步槍、狙擊槍及手槍頭部傷害為 100、200、68，小刀固定 55。
- 頭部命中有橘色環形標記與較高音調，最後一擊爆頭才會計入擊敗通知、記分板與結算欄。效能路線使用的獨立攝影機測試會擋下致命傷，實際對局沒有這項保護。
- Godot 4.8 Linux headless 通過 headshots 22 項，包含三檔一致、掩體、隊友、重生保護、非致命頭部命中、高低角度和同一步多次命中。另通過 controller、weapons、ads、navigation、bots、rules、demolition、rounds、clock、benchmark。舊版四次身體命中案例改瞄軀幹，原本瞄準眼睛的 ADS 案例改驗證爆頭。

### 0.10.0　射擊與戰術初調

- 跑動後準度用六個物理步收斂，槍口上揚後逐漸回復。短點射的水平偏移較小，持續連射再增加上揚。保留腰射 2.8°、步槍開鏡 1.8° 的上限。武器 45 項、控制 28 項與 ADS 38 項通過。
- 四級延遲與記憶時間保持原值，縮小槍法誤差並調整後座力補償。中等維持原移動和分工。困難和專家以連續可見的兩筆快照估計移動、四發短連射、側移、近距離空匣改用手槍。每隊獨立的延遲通報只提供位置，開火仍須自己的觀測。爆破加入掩體操作點、中庭側翼與確認敵情後的增援。
- 靶測各版 768 段，每段 180 個物理步。以子彈穿越目標平面上的 0.44 × 1.78 公尺區域計，簡單 11.3% → 22.5%，中等 20.9% → 41.1%，困難 32.4% → 64.0%，專家 44.0% → 76.2%。此處固定射手位置，只量槍法，不能視為對戰命中率。第一輪困難打完三發就停頓，累積 100 傷害的成功樣本中位數為 63 步，改四發後為 56 步。原始資料見 [0.9.0](evidence/v10/aim-090.csv)、[初調](evidence/v10/aim-initial.csv) 與[靶測腳本](evidence/v10/aim_trials.gd)。
- Godot 4.8 Linux headless 的 bots 32 項、tactics 57 項通過，含感知延遲、遮頭只見軀幹、遺忘、派遣、空匣應急、通報不授權開火、無法消滅對手時獨立裝設及解除。已啟動首批兩模式換邊對局，另追蹤每隊出手、命中、頭部命中與爆頭擊敗。

### 0.10.0　第一人稱手套與互動

- 重新建立單一閉合四邊形網格。手腕、手掌、虎口和五指共享頂點，每手使用一個基礎姿勢與四個形狀鍵。縫線、護指和止滑片沿著同一張裁片變形。低、中、高每手分別為 1,744、6,976、8,768 個三角形。袖口根據手腕及肘部更新，視角模型固定為九個繪製節點，不在戰鬥中建模。
- 支撐手由護木移向彈匣，先抽出再移走，插入後拉動槍機或滑套。狙擊槍由慣用手拉栓，手槍雙手支撐，持刀另有防禦手勢。操作任務時改用手持控制器，手指在離開按鍵後再平移，放開可立即射擊。
- 比對 Godot Compatibility 實際輸出的腰射、ADS、換彈、揮刀、拉栓和任務畫面，修正手指碰不到握把、拇指擋畫面、虎口三角形反向。Linux Godot 4.8 headless 的 `gloves` 60、`ads` 38、`weapons` 45、`presentation` 72 項全通過。檢查包括閉合性、表面方向、三檔按鍵接觸點及逐步換彈。這些樣本尚不能排除所有姿勢互相穿插，也未驗收實機效能。

### 0.10.0　戰術守位修正

- 首批同級爆破中，A 區北側曾反覆重新規劃路線。以 Godot NavigationServer3D 量得指定點在可走範圍外 0.60 m，超過抵達容差 0.52 m。修正兩區站位，未放寬導航或互動判定。每區 4 個守位、1 個裝設點及 1 個解除點都新增誤差低於 0.01 m 的檢查。
- Linux headless 通過 tactics 61、bots 32、navigation 69 項。初跑用的舊座標結果與最終對戰分開統計。

### 0.10.0　支撐腳、步態與持槍

- 步頻改用物理移動量推進。跑步、慢走與蹲走分開設定步長，腳跟著地、重心前移、腳尖推離後才換腳。支撐腳抵消實際位移與轉向。加入轉向補步、急停、骨盆和肩膀反向擺動及移動低持槍。上身瞄準仍獨立於移動方向。
- 以鞋跟、鞋尖、膝關節、頭部和射擊方向驗證姿勢。修正蹲走後膝穿地、慢走雙腳短暫離地。低姿勢讓骨盆往後坐，護膝空間不足時調整屈膝方向。兩段測試坡面原地旋轉時的支撐點最大誤差為 1.07 mm。跑步允許受限的騰空期，慢走與蹲行必須一直有支撐腳。
- Linux Godot 4.8 headless 的 presentation 114 項、ADS 38 項、gloves 60 項通過。量測穩定直線段，平放鞋底每物理步的最大滑動低於 1.3 mm，顯示骨架頭心與判定中心差距低於 2.9 cm。兩秒跑步產生八次對應落腳的聲音，慢走和蹲走不發腳步聲。以 Compatibility 擷取兩隊站姿、側面步態及橫移影格，尚待真人連續操作體感回報。

### 0.10.0　角色三檔結構

- 低／中／高近距離三角形分別為 CT 7,746／12,280／17,230，T 7,720／14,418／18,668。各自另有 4–5 層距離 LOD。差異包括腿部與衣袖輪廓、手套細分、面部、鞋帶、耳機、背包和無線電。遠景切換不改動畫和命中區。
- 腰帶與腰包改綁骨盆，褲管隨腳踝活動。封住肩袖口並將束帶併入袖管。兩隊第三人稱手套與主視角共用同一個連續裁型。設定切換會更換共享的 Mesh，保留骨架及姿勢並釋放未使用的高階資源。
- 以 Godot Compatibility 檢查兩隊正面、背部與側面，三檔均有實際影格。Linux headless 通過 presentation 124 項、headshots 22 項、controller 28 項及 ADS 38 項。三角形數只反映結構複雜度，尚未量測實機效能。

### 0.10.0　市集分級與設定

- 中配置載入二樓陽台，15 群共 20,736 個三角形。高配置再加百葉窗、遮陽木架、欄杆細節、掛毯及盆栽，16 群共 44,596 個三角形。依 24 m 街區合併與裁切，低配置不載入兩層資源。兩者皆不投射即時陰影，不改視線判定、導航或掩體。
- 在同一地圖切換低→中→高→低，檢查十組視角、物理物件、導航、額外幾何與參考釋放。修正陽台斜撐最低處過低，從 2.858 m 提升到 3.031 m，並避開 A/B 的高台。以 `godot --headless --path . --script res://tools/build_map.gd -- --balconies` 可單獨重建這兩層。
- Linux Godot 4.8 headless 通過 presentation 130 項、navigation 69 項、transitions 3 項與 smoke 52 項。設定文字列出不同配置的模型差異，開局顯示對手特徵與步槍爆頭提示。

### 0.10.0　難度間距與射擊對照

- 固定 42001 至 42004 四組 seed，交換陣營，兩模式各比較三組相鄰等級。兩套角度各 48 場，總計 [96 場](evidence/v10/accuracy-ab.jsonl)。以選定的 B 取代 A，將誤差角上限從 3.85／2.22／1.35／0.88° 改為 3.42／1.95／1.46／0.96°。中等對困難的死鬥平均得分從 26.625 到 30，爆破從 0.5 到 1.375。困難對專家的爆破得分從 1 降到 0.625。樣本小，先用來選參數，另外跑完整批次。
- [定案靶測](evidence/v10/aim-0100.csv) 與舊版用相同 32 個種子、三種距離和兩種目標移動條件。命中固定靶面依序為 25.7%、45.4%、61.0%、73.8%。各 192 段中，3 秒內累積 100 傷害的段數為 111、175、183、191，成功段中位數為 89、76、56、47 個物理步。靶測用的站立目標不會死亡。簡單及中等仍依舊有反應時間、記憶及行為判斷，戰術和提前量只在困難與專家啟用。
- Linux headless 通過 tactics 61、bots 32、headshots 22、navigation 69、presentation 130 項。新增[同級交手腳本](evidence/v10/peers.gd)，另外使用 44001 起的種子檢查兩隊同難度的結果。

### 0.10.0　換彈近裁切與射擊手感

- 使用實際頂點、權重及 16∶9 視角計算左手拉槍機時的投影。步槍高配置左手最近點從約 22.8 mm 移到 39.0 mm，避開相機 23 mm 近裁切。最大水平占比由 51.7% 降為 41.1%。三檔加上逐步投影檢查。另擷取換彈、瞄準、開火及裝置操作的形狀權重，每檔左右手共 180 種，三檔所有樣本的三角面方向一致。這些量測無法排除每一種穿插。
- Linux Godot 4.8 通過 gloves 63 項、ADS 38 項、weapons 45 項。以 Compatibility 擷取換彈前後影格，確認彈匣和拉柄跟隨手部動作，換彈時間和補彈規則不變。
- [固定輸入測試](evidence/v10/groups.gd)使用 20 m 處 44 × 80 cm 的平面靶，各配置 256 個種子。每版 38,912 發。步槍站立開鏡瞄中心不壓槍，前三發皆在靶內。連續 12 發的整體命中率 [0.9.0](evidence/v10/groups-090.csv) 為 80.4%，[0.10.0](evidence/v10/groups-0100.csv) 為 65.2%。新版蹲姿連射 89.3%，三發一組每組多停 16 步為 100%。這裡的靶面是固定矩形，不代表對戰命中率或真人操作手感。

### 0.10.0　轉角避讓

- 首輪完整回歸在 Linux 與 Windows 版編輯器（Wine）都重現同一個問題。出生出口一種站位會讓隊友把跑者擠到牆角，移動結果只回報地板，跑者無法開始側移。六秒內通過 1,823／1,824 種站位。
- `SaltNavigator` 保留原本的接觸判斷。若角色在地面、單步水平位移不足 1 mm，至多每六個物理步多檢查一次前方 15 cm，探測起點提高 2 cm 以避開地板。確認隊友或對手擋路時沿用原有的側移流程，不改變碰撞、移速或抵達容差。
- 修正後 Linux 重現場景約 1.25 秒通過。原 `obstruction` 全部 1,824 種組合最慢 160 個物理步，沒有觸發停滯重試。另通過 `navigation` 69 項、`bots` 32 項、`tactics` 61 項。兩平台完整對局都從頭重測，舊紀錄不納入本版結論。

### 0.10.0　動作對照與介面檢查

- 將封面換成 A 區的新角色，以 `tools/build_cover.gd` 產生。`tools/capture.gd` 每種 renderer 共擷取 51 個鏡位與狀態。Linux Mobile 1920 × 1080 及 Compatibility 1280 × 720 都完成，三檔近照、街景、握持與換彈對照見[遊戲畫面](ART.md#遊戲畫面)。另做固定站位射擊，檢查 960 × 540 及 1920 × 1080 的命中橘環、計分板和結算，均有對應的爆頭紀錄。
- [腳部取樣](evidence/v10/stance.gd)量測兩版各 2,400 筆。慢走時，鞋底連續平貼地面的兩步間平均水平位移從 36.08 mm 降至 0.06 mm，蹲行從 30.00 mm 降至 0.07 mm。詳見[取樣條件](V10-QA.md#落腳與頭部位置)。本次測試不涵蓋所有轉角及階段轉換。
- Linux 重新執行 `bash tools/verify.sh all`，20 組測試共 686 項正向檢查全過，四種負向退出碼均符合。Windows x64 的標準編輯器在 Wine 下複驗 `obstruction` 通過 1,824／1,824，最慢 160 個物理步，停滯重試 0 次。

### 0.10.0　讓操作裝置時的手勢清楚可見

- 檢視影片發現底部的裝置進度條蓋住食指和下排按鍵。將 `ui/hud.gd` 的提示移到回合計時下方，依鍵名寬度調整。進度大於零時收起準星，進度取消時立即恢復。未改動造成傷害、中斷操作和完成任務的物理步。
- Linux Compatibility 960 × 540 低檔和 1280 × 800 中檔，A、B 各測 T 啟動與 CT 解除。按住 65 步後開火，進度回到零且彈藥從 30 降到 29。再按住至完成，T 須 180 步，CT 須 300 步。兩種解析度各檢查四種操作，擷取提示及 24%、68%、94% 的動作。首次擷取工具太早停用繪製，未產生影格。改為載入完成後再選擇需要的影格，重新執行通過。
- 更新後從原始碼分別執行 Linux `bash tools/verify.sh all`、Windows x64 標準編輯器在 Wine 10 下 `bash tools/verify.sh test`。兩邊各 686 項正向檢查通過，另有四種故意失敗的退出碼符合預期。相同的 300 個物理步，在 30、60、120 三種幀率上限的量測距離均為 27.500050 m。這是移動一致性測試。
- Windows 和 macOS 重新打包，兩邊的 PCK 共 273 個檔案，逐檔及整包 SHA-256 均相同。對照調整進度條之前的測試包，只有 `ui/hud.gdc` 改變。Windows 版 ZIP 在 Wine 下已複驗開鏡、換彈、切槍、計分板、失焦暫停、恢復與返回首頁。

### 0.10.0　戰術與交火紀錄

- 用 [`squad_trace.gd`](evidence/v10/squad_trace.gd) 重跑 Linux 主測試中的第 30、33、42、45 號對局，每 12 個物理步取樣十人位置，另記錄射擊、高台、點射間隔和轉防時間。當時四場共 22 回合，[該次對局欄位](https://github.com/ZnPlay/saltwind/blob/7a9d40157e0f97b7513bb3c98638dc5d4a3ae520/docs/evidence/v10/squad-trace.jsonl)逐一與當時的主測試相同，不重複計入難度統計。
- [實際移動路線](evidence/v10/routes.svg)呈現困難 T 進攻 A 及困難 CT 守點。第 42 號第二回合的中庭支援者在第 658 步開始轉向 B。進攻方在援軍到場前即全員出局，這場只能驗證決策與走位。
- Windows 玩家包另用獨立的 48 kHz 雙聲道輸出測試。OpenGL 與 Vulkan 兩次都載入 27 個音效資源。各狀態擷取四秒，對戰中兩聲道有輸出，調為零、暫停及回首頁時皆靜音。測試資料見[數位輸出](evidence/v10/play/audio.txt)。

### 0.10.0　操作和聲音複驗

- 未改動 Windows 包。另用 [0.9.0 改鍵設定](evidence/v10/play/saved-keys.txt)及[高配置設定](evidence/v10/play/high-checked.txt)的副本啟動，兩份 JSON 語意相同，版本欄由 `3` 寫成 `3.0`。[重新讀取](evidence/v10/play/reopen-keys.txt)改鍵存檔仍可按住 F 開鏡，二次存檔與首次相同。測試在 Wine 的獨立視窗環境進行，無法確認原生 Windows DPI 行為。
- 高檔初次切出後，測試程式過早讀取視窗焦點。第二次已確認切回，卻把滑鼠懸停時的按鈕變色當成已恢復。改用視窗 ID、暫停選單、對戰計分條和首頁逐項等待，重跑成功。先前完成的 OpenGL、Vulkan 和兩次改鍵測試也重新檢查計分條。沒有更改遊戲或降低暫停判定標準。
- [定位測試](evidence/v10/play/spatial.txt)使用遊戲實際音源。左右兩邊的步槍聲及腳步都在對應側較強，本人步槍左右相同。獨立腳本初次退出時沒等播放節點釋放，補上釋放流程後，重測未回報殘留。仍需在實體耳機上確認辨位能力。
- 用匯出時的完整專案重新執行 `stance.gd`、`groups.gd`、`aim_trials.gd`。三份 CSV 分別有 2,400、152、768 筆，與封存的 0.10.0 取樣逐位元相同。

### 0.10.0　彈著與難度抽查

- [彈著圖](evidence/v10/groups.svg)在同一比例下繪製 9,216 個實測落點。`groups.gd` 可額外輸出座標。逐格核對三種打法的 12 次發射順序，36 組的筆數、命中數、平均垂直誤差和平均水平絕對誤差均吻合。對照 0.9.0、0.10.0 的彙整檔，新增輸出選項不改變原始結果。
- Windows 包於 Wine 10 的 [Vulkan 中檔](evidence/v10/play/medium-window.txt)從 1280 × 720 視窗切換到 1600 × 1000 全螢幕，再恢復原視窗。3D 手動比例維持 90%。進入死鬥、開鏡、切出、恢復和返回首頁通過。
- Linux 的 120 場相鄰難度死鬥已全部完成。三組都是高一級的一方 40 勝。低一級隊伍的平均得分依序為 25.4、29.9、32.95。雖然通過原計畫每組至少 24 分的目標，整隊交換難度時差距仍大。另用不同種子的同級隊伍檢查地圖偏向和交火表現。

### 0.10.0　手部動作和裝置實測

- 四段[操作影片](https://raw.githubusercontent.com/ZnPlay/saltwind/c2c7b94a512c999c7ba6180848e2e9c939045134/docs/evidence/v10/handling.mp4)使用實際匯出的遊戲 PCK、Linux 版 Godot 4.8 與 OpenGL，保留 HUD、槍聲、腳步與提示音。固定輸入安排步槍換彈與切槍、側面步態、B 區蹲姿啟動和 A 區上坡開鏡。所有段落通過[事件檢查](evidence/v10/handling.txt)。1,599 幀共 26.65 秒，逐幀錄製不能代表即時 FPS。
- [影片音軌](evidence/v10/play/feedback.txt)中有三次爆頭擊敗、一次一般擊敗、三次非致命命中，各次都能以對應音高的原音辨識。換彈與揮刀音和遊戲事件均相差不到一幀。系統和實體音訊裝置的延遲仍待驗。
- [手形投影檢查](evidence/v10/play/gloves.txt)使用三個畫質和四種武器。從拔槍到收回裝置取 5,127 個雙手姿勢，計算形變後的三角形與投影。16:9 及 3440 × 1440 視角範圍內的頂點都在近裁切面之外，最小餘裕 15.87 mm。不能排除未取樣的手指或裝備穿插。
- [裝置效果檢查](evidence/v10/play/terminal.txt)在 OpenGL 三檔和 Vulkan 高檔進行。A、B 各測 T、CT 兩種操作，中斷當步可開火並歸零，重新按住後啟動 180 步、解除 300 步，16 組均通過。48 個進度取樣最大誤差 1.99 像素。

### 0.10.0　開鏡與停步時機

- [首發測試](evidence/v10/sight_window.gd)用同一份 PCK 的三把槍、場內角色與實際射線。固定瞄準頭部中央，在 8、16、28 m 比較舉槍、保持瞄準後停步。每組 256 發，共 234 組。Linux 和 Wine 的 Windows 版 Godot 各發射 59,904 發，[逐組紀錄](evidence/v10/sight-window.csv)一致。
- [首發命中圖](evidence/v10/sight-window.svg)裡，28 m 的 AR-30 從腰射 9／256 提高到開鏡第 8 步的 256／256。已開鏡者停步 0.1 秒時，三把槍在三個測試距離都能打中頭部。測試不含人體瞄準誤差、追蹤移動、遮蔽或第二發的後座力。

### 0.10.0　再戰與模型釋放

- 用 Wine 10、Windows 編輯器和正式匯出的 PCK 分別執行 OpenGL、Vulkan [再戰檢查](evidence/v10/replay/summary.txt)。每個渲染器 40 次再戰，輪換兩把主武器和三個畫質。舊場景與非當前檔次的角色及手套資源均已釋放，回首頁均為 23 個節點。這 82 次結算使用快轉時鐘，不算完整對局。
- 每檔的結算節點數固定為 584、600、617，對應額外街景 0、1、2 層。第 10–40 次再戰按檔次分組後，Godot 靜態配置量波動不到 0.016 MiB。這些數值用於追查資源殘留，不代表真機效能或記憶體需求。

### 0.10.0　修正蹲起時的爆頭判定

- 首輪 288 場 Linux 對局通過難度門檻。另在第 9 與 30 場加入九名 Bot 的實際骨架，檢查跑動、斜坡及蹲起。發現舊判定瞬間切換站姿與蹲姿，爆破中 39 筆過渡有 26 筆頭部關節中心在命中區外，最大偏差 423.44 mm。停止其餘使用舊判定的模擬，保留首輪紀錄供對照。
- 修正 `Stride`、`HitZones`、`SaltActor`、角色動畫及 Bot 的軀幹觀察點。命中區隨四步姿勢過渡，不延遲移動碰撞。兩個編輯器的 `headshots` 測試由 22 增至 31 項，新增三檔蹲起、途中反向、逐步射線與重生，均通過。
- [相同站位與種子的實際重播](evidence/v10/poses-stance.jsonl)中，過渡最大偏差降至 21.36 mm。兩場 114,554 個存活姿勢均未出現頭部關節中心超出命中區，結算欄位與[修正前](evidence/v10/poses-before.jsonl)相同。舊版的套件和舊批次結果不混入本次發布。

### 0.10.0　姿勢修正後的雙平台重建

- 以隔離資料目錄重新匯入。首次匯出找不到範本，補上原先已驗證的 Godot 4.8 stable 範本路徑後重新建置。Linux 與 Wine 10 下的 Windows 編輯器各通過 [695 項檢查](evidence/v10/checks.txt)與四個預期非零退出碼，20 組正向測試逐項名稱與順序相同。
- 從兩個 ZIP 解出 273 個 PCK 項目，兩包雜湊相同。和修正前的候選版相比，只變更角色、步態、命中區、模型及 Bot 感知相關的六個編譯腳本。[架構和資源檢查](evidence/v10/packages/packages.txt)確認 Windows x64、macOS arm64 與 x86_64，原生啟動仍待驗。
- 重跑 5,127 個手部姿勢、2,400 筆腳步和 38,912 發彈著。前後數據一致。以兩個編輯器各自載入新版 PCK，再測 59,904 發開鏡與停步射擊，兩份 CSV 逐位元組相同。四場[戰術重播](evidence/v10/squad-trace.jsonl)的 22 回合取樣和勝負也相同。
- 在 Wine 10 的離線桌面上從新 Windows ZIP 直接執行。[步槍](evidence/v10/play/win-rifle.txt)及[狙擊槍](evidence/v10/play/win-scope.txt)均通過開鏡、射擊、裝填、切換武器、計分板、失焦暫停及恢復。

### 0.10.0　握住裝置時的左手虎口

- 封閉網格和法線正確，仍可能有兩片表面穿過彼此。加驗手掌邊線與拇指三角面是否相交，排除兩者刻意共享的虎口接合處。找到左手 `Device` 姿勢的指根穿插。把原三檔模型交給新增測試，均能[重現問題](evidence/v10/thumb-before.txt)，其餘 63 項通過。
- 調整 `tools/field_glove.gd` 的拇指曲線，先抬高指根再繞上裝置邊角。指尖和指腹末端的控制點保持原位。用 `--hands` 烘焙後，逐項比對六個網格的索引、頂點及法線，只有三個 `left_*.res` 的 `Device` 形狀改變。最大頂點位移約 6.16 mm，頂點數、三角形數、材質和執行時運算不變。
- Linux 重跑同一腳本，[66 項全過](evidence/v10/thumb-after.txt)。另以離線幾何檢查取樣每檔左手 133 種、右手 47 種不同握姿，未再發現非相鄰面的內部交叉。檢查不涵蓋雙手之間、袖口與裝備之間的所有接觸。重建玩家包以納入這三份資源。

### 0.10.0　雙手交接與換彈

- 將兩隻手變形後的網格放回同一座標系，雙向檢查邊線和三角面。三檔分別重現步槍左手向後拉槍機、狙擊槍取彈匣、手槍雙手握持的穿插。[修正前](evidence/v10/grip-before.txt)新增的 9 項皆失敗，原有 66 項通過。
- P-12 的左拇指沿著槍身朝前，手掌包覆右手的指節。調整手腕後，逐幀檢查又在第 7 步發現兩手拇指接觸，於是放寬左手抽離的弧線，並加入該步的回歸檢查。AR-30 上膛時抬高手掌並先繞開右手，SR-5 抓彈匣的位置向前移 11 mm。握把、彈匣、準星和開火時間均未改動。
- [修正後](evidence/v10/grip-after.txt)每檔取 8 個關鍵時刻，手套測試 75 項全過。離線另取每檔 1,748 組雙手姿勢，含空匣與提前換彈、射擊、瞄準與裝置操作。共 5,244 組未偵測到雙手表面穿插。這些取樣包含重複姿勢，不判斷共面接觸，也無法保證手套與裝備在任何視角都貼合。三角形相交測試只在驗證時執行。

### 0.10.0　再扣扳機的時機

- 新增[射擊間隔測試](evidence/v10/follow_up.gd)。第一批 100 格通過後，AR-30 連打六發再等 20 步仍只命中頭部 191／256，延長觀察到第 40 步。完整 160 格、40,960 段均通過開火步、彈量與單擊不重複射擊的檢查。前 100 格與第一批逐項相同。
- [固定靶結果](BALANCE.md#放開再按哪一槍會打準)顯示，28 m 預瞄頭部時，步槍連打三發與六發後，下一槍分別要到第 11 步和第 25 步才首次 256 發都打頭。手槍、狙擊槍和步槍都能保留冷卻結束前 5 步的短按，不會提早出膛。本輪沒有更改射速與輸入保留時間。

### 0.10.0　握姿更新後重建

- Linux 版重新匯入。Windows 版在 Wine 下重用上一輪匯入的貼圖與字型，重新執行匯入和載入檢查。兩份來源中的程式、測試、工具、設定與資源共 389 個檔案，逐項比對相同。[兩邊各 707 項通過](evidence/v10/checks.txt)，四組預期失敗均回傳正確的非零退出碼。包含 75 項手套檢查，另有各 1,824 次出口避讓，最慢 160 個物理步。
- [Windows x64 與 macOS Universal 2](evidence/v10/packages/packages.txt) 分別解壓至含空白及中文的測試目錄。Windows 主程式和遊戲包與輸出相同。Mac 兩個架構皆比對了 ad hoc 簽章的各頁雜湊。共用 PCK 的 SHA-256 為 `ba1afc115d6f33e1a662d63e7be45e746c40ee51ec825f1beb082aa50392ebd8`。
- 上次重建後的 273 個 PCK 項目中，只有三份左手模型及 `game/visual/field_view.gdc` 變動，其餘 269 項相同。獨立載入新版 PCK [檢查 5,127 組雙手姿勢](evidence/v10/play/gloves.txt)，可見的手套頂點距相機最少 39.65 mm，未發現反向三角面。此計數涵蓋空匣換彈、拔槍、走跑及收納裝置，和上節的雙手表面相交檢查取樣不同。
- 新版 PCK 由 Linux 和 Wine 下的 Windows 版 Godot 各自載入。[舉槍與停步](evidence/v10/sight-window.csv)各 59,904 發，[連射後再次點擊](evidence/v10/follow-up.csv)各 40,960 段。兩個平台的 CSV 逐位元組相同。
- 以 Linux Vulkan Mobile 重新截取 51 張 1920 × 1080 畫面，其中 33 張用於[畫面對照](ART.md)。27 張與修正握姿前完全相同。三檔操作裝置、高檔狙擊槍換彈與手槍腰射、開鏡共六張更新為新版。
- Wine 10 實際執行 Windows 版。重新測試 0.9.0 自訂按鍵、重新開啟、舊版高檔設定，以及中檔手動 90% 比例的全螢幕切換。兩種渲染器的[聲音輸出](evidence/v10/play/audio.txt)通過。有一次自動點擊時選單還沒完成轉換，改用畫面確認後重跑。只錄製遊戲的隔離輸出，未測實體耳機與硬體延遲。

### 0.10.0　移動中的頭部和射擊時機

- 新增[橫移靶測試](evidence/v10/tracking.gd)，使用遊戲中的步態、物理移動、槍械和射線，瞄準骨架頭部中心。分開測量當步瞄準、追蹤落後一至三步及依舊位置推算的結果。Linux 與 Wine 下 Windows Godot 載入新版 PCK，各 34,560 發。兩份[原始結果](evidence/v10/tracking.csv)相同。三種畫質、兩個方向、三種速度與三個距離共 1,728 個取樣時刻，對準當步頭心的無散布檢查都命中頭部。
- 全速橫移 5.5 m/s 時，兩步可跨過頭部碰撞半徑。28 m 縱深下，步槍完全開鏡的首發瞄準兩步前的頭心時，256 發只命中頭部 4 發。這段測試沒有加入自動瞄準或改變命中區大小，沒有量測裝置延遲。詳見[跟槍數據](BALANCE.md#準星跟不上橫移時)。
- 載入新版 PCK 重跑[聲音定位](evidence/v10/play/spatial.txt)。左右槍聲、腳步、玩家自己的槍聲、遠距音源和背景對照等七組結果與前次相同。

### 0.10.0　讓點擊位置與上一幀對齊

- 追蹤誤差測試使用同一個物理步內的座標。進一步檢查實際畫面後發現，Godot 的顯示插值與下一步射擊前的移動會疊加。全速橫移時，兩者合計可差 18 cm 以上。固定 60 FPS 從畫面讀回頭心後，原先在移動完成才判定的 32 條中心射線均未命中。
- `game/match/shot_frame.gd` 只保留剛顯示的視點及角色姿勢。緊接該幀的物理步若有玩家槍擊，對目前仍存活的同一條生命暫用畫面中的位置檢查射線。命中區在 Bot 行動前還原，地圖、移動碰撞、武器散布和後座均不變。小刀仍在揮擊接觸當步判定。兩邊同時開火仍一起結算。
- [新增 10 個案例](evidence/v10/respawn-before.txt)後，發現剛重生的隊友會在移動前一度留下舊的射擊碰撞。重生時立即同步位置。[同一套測試重跑](evidence/v10/respawn-after.txt) 41 項通過，涵蓋水井、隊友擋槍、期限、重生、還原與互相擊敗。Wine 下 Windows 編輯器重跑亦通過。
- 這次改動觸及對戰程式，停止舊的未完成對局。用修正版建立新的完整測試資料，舊的部分場次不併入樣本。
- [渲染取樣](evidence/v10/displayed_hits.gd)在頭部骨骼掛上綠色標記，從 640 × 360 畫面讀回像素，依相機方向測量中心與兩側。固定畫面更新率 30、60、90、120、144，五組共 144 個時刻。[720 條射線](evidence/v10/displayed-hits.csv)的中心及左右 7 cm 命中頭部 208 → 432，左右 19 cm 誤中 144 → 0。數字比較相同時刻、相同方向在移動結束和畫面取樣兩種時機的結果。

### 0.10.0　修正橫移命中時機後的回歸

- 對修正版使用 Godot 4.8 stable Standard 重新跑完 20 組正向測試。Linux x86_64 與 Wine 10 下的 Windows x64 各 [717 項通過](evidence/v10/checks.txt)。逐組比對，每項名稱和順序相同。額外的刻意失敗、空集合、錯誤參數和逾時分別回傳 1、3、2、124。這些測試沒有在原生 Windows 或 macOS 上執行。
- 靶場、固定步態與彈著分布重新取樣，三份 CSV 與前一輪相同。回歸保留原本的後座、散布和 Bot 出手時機。
- 第一次執行匯出時，隔離的資料目錄缺少模板。讓該目錄指向已安裝的官方 4.8 stable 模板後，重新執行 `tools/verify.sh build`。

- Windows、Linux 與獨立對局目錄內的程式、測試、資源和設定共 391 個檔案，逐一比對內容相同。兩個 ZIP 解壓後，PCK 的 275 個項目和整包雜湊都相同。相對上一輪 PCK，270 項不變，差異限於角色、對局、取樣程式和引擎的匯入索引。
- 匯出後再跑五組取樣，720 條判定與原始專案完全一致。Mobile 與 Compatibility 各在 60 這組跑出相同的 32 個畫面標記座標和 160 條判定。方向音效重新錄製，玩家開槍左右聲道相同，左、右側槍聲各自偏向對應聲道。

### 0.10.0　匯出後的手部與射擊取樣

- 從最後的 ZIP 取出 PCK，使用 Linux 和 Wine 下的 Windows 版 Godot 重跑開鏡及停步 59,904 發、再扣扳機 40,960 段和移動靶 34,560 發。每份 CSV 和調校時的原始資料逐位元組相同。[數值和限制](BALANCE.md)列出目標距離、動作及計次方式。
- 匯出包的 [5,127 個雙手姿勢](evidence/v10/play/gloves.txt)重跑結果相同。3,235,280 個取樣三角面均通過法線方向檢查。另把 [macOS ZIP 內的 PCK](evidence/v10/packages/mac-data.txt)交給同版本 Linux release template 載入首頁，無畫面執行 360 幀，退出碼 0。macOS 原生啟動仍待驗。
- Wine 下第一次步槍操作回到首頁，離開時子行程收到訊號 9，該輪列失敗，未查明原因。錯開兩個視窗測試後，以原 ZIP 和相同檢查重跑，能正常結束。[完整紀錄](evidence/v10/play/win-rifle.txt)包含主副武器切換、換彈中斷及離開視窗十秒的暫停比對。

### 0.10.0　為何固定種子的比分改變

- 對照先前匯出的四份戰術軌跡，第一個不一致的是第 30 號對局。這個測試由 Bot 操作玩家位置，沒有啟用玩家畫面取樣。以新版建立獨立的[對照測試](evidence/v10/spawn-control.txt)，僅移除出生時立即同步射擊碰撞的呼叫。除了測試簽章，該局從角色分工、取樣位置、射擊次數到六個回合結算，全數重現舊紀錄。
- 發布版本保留立即同步，避免重生前的位置擋下原應穿過的射線。用這一版重錄第 30、33、42、45 號對局，[四份紀錄](evidence/v10/squad-trace.jsonl)都與新版主測試的結算資料相同。合計 21 回合，更新[進攻與轉防圖](evidence/v10/routes.svg)。這四場及額外的對照場不計入勝率。
- Windows 包在 Wine 下用 Vulkan 跑 [SR-5、T、專家、爆破](evidence/v10/play/win-scope.txt)，開鏡、換彈、手槍單發、揮刀、滾輪和焦點切換均通過，退出碼 0。

### 0.10.0　重播四場對局，核對骨架與命中區

- 在第 9、27、30、42 號對戰中掛載九套遊戲骨架，低、中、高各三名。對照[每場紀錄](evidence/v10/poses-final.jsonl)和主測試，四場結算欄位一致。214,301 個存活姿勢包含 186,476 個移動樣本和 1,733 個斜坡樣本。
- [同一姿勢回算](evidence/v10/live_pose.gd)顯示，81 個蹲起過渡樣本若沿用立即切換，54 個頭部關節中心會超出命中區。現在過渡時最大偏差 22.14 mm，所有取樣的頭部關節中心都落在命中區內。這項檢查不涵蓋整個頭盔和服裝輪廓。

### 0.10.0　Windows 玩家包的結束與按鍵佇列

- 追查[四次結束異常](evidence/v10/play/wine-shutdown.txt)。首次步槍、兩次舊改鍵及一次高畫質測試都在回到首頁點選離開後收到 Linux 訊號 9。當中一輪追蹤到 `wineserver` 發出訊號，與遊戲行程正常退出呼叫相差不到 1 ms。此輪還有 Wine 輔助程式錯誤。四次均保留為失敗。錯開負載後，步槍、改鍵和高畫質使用原玩家包重跑都回傳 0。
- 另由 Windows 端等待子程式結束。先核對控制程式回報 23，再以遊戲驗證。一次測試辨認 Tab 畫面費時 40.9 秒，出現 902 筆鍵盤佇列錯誤，雖退出碼 0 仍列為失敗。重跑耗時 2.4 秒且沒有錯誤。
- 保留自動重複輸入，每秒 25 次，按住 Tab 45.39 秒，九次檢查均顯示計分板。放開後正常收起，沒有佇列錯誤，內外行程的退出碼都是 0。以上均使用 Wine 10，Windows 實機在高負載下的行為尚未驗證。

### 0.10.0　偏好設定、視窗與音效複驗

- 將 0.9.0 [改鍵設定](evidence/v10/play/saved-keys.txt)及[高畫質設定](evidence/v10/play/high-checked.txt)的副本交給 Wine 下的 Windows 玩家包。全部 JSON 值相同，只將數字 3 儲存為 3.0。[再次啟動](evidence/v10/play/reopen-keys.txt)後的檔案逐位元組相同。SR-5 按住 F 開鏡，AR-30 用右鍵切換開鏡，均可正常退出瞄準。
- 中畫質用 Vulkan、90% 手動 3D 解析度，[視窗與全螢幕往返](evidence/v10/play/medium-window.txt)為 1280 × 720 → 1600 × 1000 → 1280 × 720。再次進場、切出視窗、恢復及正常結束通過。
- [音訊輸出](evidence/v10/play/audio.txt)用隔離的 48 kHz 虛擬音效裝置。OpenGL 和 Vulkan 各載入 27 個音效，各收集 7 段 4 秒的雙聲道 PCM。首頁、暫停、靜音和回首頁共 8 段全為零，其餘 6 段兩聲道都有訊號。未測原生硬體延遲或主觀聽感。

### 0.10.0　匯出包的爆頭回饋和三檔畫面

- 以相同的玩家包資料在 Linux 重拍 108 張圖。Compatibility 與 Mobile 各 51 張場景，另各有 3 張爆頭介面。[畫面核對清單](evidence/v10/play/frames.txt)記錄 PCK 及每張 JPEG 的 SHA-256。文件選用的 39 張截圖與重拍結果逐位元組相同。
- [固定站位](evidence/v10/hudshots.gd)用 AR-30 打中一名對手頭部。在 960 × 540 和 1920 × 1080 均能看到橘色命中環與爆頭擊敗提示。計分板十列和結算都正確計入一次爆頭擊敗。

### 0.10.0　裝置互動與進度條對照

- 在低、中、高畫質和兩個渲染器的四組設定中，分別跑完 A、B 點啟動和解除，合計 16 組。每次都在第 65 步中斷後重試。啟動需 180 步，解除需 300 步。
- [48 個進度取樣](evidence/v10/play/terminal.txt)逐一核對遊戲步數與畫面寬度，最大差距 1.99 px，低於 3 px 容許值。另留 16 張初始提示作測試對照。[低檔](evidence/v10/play/device-low-T-A-key-24.jpg)、[中檔](evidence/v10/play/device-medium-CT-B-key-68.jpg)與[高檔](evidence/v10/play/mobile-full-CT-A-key-94.jpg)都能同時看見互動進度與按鍵的手。

### 0.10.0　新版角色與街景的再戰檢查

- [Windows 版 Godot 讀取匯出 PCK](evidence/v10/replay/summary.txt)，OpenGL 和 Vulkan 各快轉再戰 40 次，輪替步槍與狙擊槍、低中高三檔。82 次結算和兩次回首頁都沒有孤立節點，上一場對局皆已釋放。回到首頁為 23 個節點。
- 每檔結算的節點數固定為 584、600、617。再戰第 10–40 次的資源數分別為 498、518、535。按畫質分組，靜態記憶體配置量最大差距為 OpenGL 1,656 bytes、Vulkan 15,944 bytes。兩次 Wine 標準輸出均出現執行緒偏好設定警告，未列為實機效能數據。

### 0.10.0　死鬥結算與爆頭紀錄

- 相鄰難度交手時，有一場以 25 比 51 結束。額外檢查一開始錯把 50 當成終場比分上限。依[規格第 04 節](../Saltwind-Plan.md)，達到 50 就在該物理步結算，該步的擊敗全部計分。
- [重播腳本](evidence/v10/last_tick.gd)記錄 Linux 批次第 57 號對局的最後兩個物理步。[重播結果](evidence/v10/last-tick.json)與整場資料逐欄相同。第 8,566 步由 25 比 49 變成 25 比 51，兩名不同對手出局，其中一次是爆頭，結算訊號一次。

### 0.10.0　同一組輸入的新舊動作比較

- [14.8 秒對照](https://raw.githubusercontent.com/ZnPlay/saltwind/c2c7b94a512c999c7ba6180848e2e9c939045134/docs/evidence/v10/compare.mp4)左側為 0.9.0，右側為 0.10.0。走跑、步槍、手槍和裝置操作皆由[同一腳本](evidence/v10/handling.gd)各自驅動。每版重播 1,282 步。比較[動作時序](evidence/v10/gait-alignment.csv)，起跑、橫移、停步及蹲下的步數相同。兩個角色的位置差異小於 5 mm，沒有調整動作速度。
- [完整操作](https://raw.githubusercontent.com/ZnPlay/saltwind/c2c7b94a512c999c7ba6180848e2e9c939045134/docs/evidence/v10/handling.mp4)由與玩家包相同的 PCK 輸出。兩片經完整解碼，分別為 888、1,599 幀。逐幀錄製未量測 FPS。[檢查錄音](evidence/v10/play/feedback.txt)找到 7 次命中或擊敗提示，以及步槍、手槍和揮刀的 7 處操作音。普通擊敗第二音為 1,842 Hz，爆頭擊敗為 2,468–2,469 Hz。

### 0.10.0　玩家包連續操作

- 在 Wine 10 重跑修正箱角前的 Windows x64 玩家包。Vulkan [死鬥 9 場](https://github.com/ZnPlay/saltwind/blob/bbf171a001e52467a76296178caeb50723f28a47/docs/evidence/v10/play/round-tdm.txt)，OpenGL [爆破 7 場](https://github.com/ZnPlay/saltwind/blob/bbf171a001e52467a76296178caeb50723f28a47/docs/evidence/v10/play/round-demo.txt)，各按再戰 9 次和 7 次。能回首頁、退出，兩次退出碼 0。[16 場結算](https://github.com/ZnPlay/saltwind/blob/bbf171a001e52467a76296178caeb50723f28a47/docs/evidence/v10/play/scorecards.jpg)顯示遊戲內分別累計 26 分 33 秒及 23 分 55 秒。測試程序在對局中累計 1,820.4 秒和 1,815.5 秒，含畫面擷取和等待。
- [第一次死鬥與重跑](evidence/v10/play/held-scoreboard.txt)保留兩輪。高負載時曾出現 2,090 筆按鍵佇列訊息，該輪失敗。限制背景模擬的 CPU 分配後，同一玩家包重跑沒有佇列訊息，長按 Tab 另外 75.76 秒的 15 次取樣均成功。模擬程序已恢復原分配。另有 [Wine 退出異常](evidence/v10/play/wine-shutdown.txt)。正式的 Windows 與 macOS 原生驗收維持待驗。

### 0.10.0　Linux 標準對局

- [288 場逐場紀錄](evidence/v10/matches-linux.jsonl)包括 16 種對戰設定各 3 場與 120 對交換陣營測試。每場十人，只結算一次。死鬥 144 場、爆破 144 場（818 回合）。A 點啟動 271 次、解除 100 次，B 點啟動 294 次、解除 106 次。
- [相鄰難度](BALANCE.md#相鄰難度交手)與上一版都由高一級全勝。中等對困難的爆破 0 比 5 從 29 降到 19 場，簡單對中等則從 25 增至 29 場。這批全 Bot 測試通過原先每組 24 分門檻，仍須收集真人體感。

### 0.10.0　導航重查與爆破平手判定

- [重播四場](evidence/v10/paths.jsonl)覆蓋本次標準批次所有五次導航停滯重查。重查後 8–12 步內，五名角色均移出重查位置 0.7 m 以上。這批測試沒有因再次失敗而改選目標，仍可能看到短暫卡位。
- 另有一回合在 B 點啟動後雙方只剩各一人，同一步互相擊敗。核對兩次擊敗與出局前後的名單，依 R05 判 T 勝。[觀察腳本](evidence/v10/follow_paths.gd)未改動對局，資料逐欄對齊原始結算。

### 0.10.0　Windows Godot 重跑

- [Windows x64 版 Godot](evidence/v10/matches-windows-wine.jsonl)在 Wine 10 下另跑同樣 288 場。使用 36 批，未跳過任何舊場次。[所有結算欄位相同](evidence/v10/cross-platform.txt)，兩份 JSONL 的 SHA-256 都是 `1459c0890c400e53dd22fb11a151d64fb20f811c6856ef93aecd8a42db81719c`。
- 這項檢查不包含原生硬體輸入、音訊、渲染或幀時間，也不保證不同平台的物理步完全可重現。

### 0.10.0　分開檢查隊伍配合與槍法

- 困難及專家各以 20 個種子比較四種配置。先跑[只有一方使用進階配置](evidence/v10/squad-pairs.jsonl)的 80 場，再用相同位置和種子補上[雙方基本及雙方進階](evidence/v10/squad-controls.jsonl)共 80 場。擴充腳本後，每級重跑第一個種子的兩場交叉測試，欄位完全相同，不重複計數。
- [160 場結果](BALANCE.md#槍法相同時戰術帶來多少差異)共有 1,198 回合。對手固定進階配置時，開啟進階配置使困難 CT 由 4 勝增至 7 勝，專家 CT 由 4 勝增至 10 勝。T 在兩級都多贏一場。對手為基本配置時，專家 T 少贏兩場。這項測試控制槍法，無法隔離個別分路或通報的效果。

### 0.10.0　修正角色在掩體轉角原地踏步

- 在全簡單死鬥種子 44004、玩家欄位為 T 的測試，CT 5 號在 A 點箱角連續三次改選目標，仍無法走出。重播時發現平地碰撞可能用完六次滑動計算，角色往外走也沒有移動。單純縮小容差可能讓人擠進箱子，因此捨棄這個作法。
- 現在只在平地完全沒有走出第一步、滑動次數耗盡且落點可容納角色時，額外嘗試一次帶碰撞檢查的移動。剛起步若進入牆或隊友的空間，也會拒絕這次移動。玩家和 Bot 共用這段處理。步態、腳步聲與射擊散布採用最後的實際位移。
- [相同測試比較](evidence/v10/corner.txt)覆蓋 A、B 點六組地面掩體、24 個轉角，包含三種速度、停步後起步、貼邊、往箱內走與有隊友擋住出口。Linux 單項結果由 5,347／8,064 提升為 8,064／8,064，同場重播路線重試由 8 次降到 0，重新選點由 3 次降到 0。1,824 組出生區離開測試也通過，最慢 175 步，低於六秒限制。
- 以上先前候選包的場次、雜湊及測試紀錄保留作開發歷程。碰撞改變會影響隨後的走位與勝負，因此使用更新後的遊戲重新取樣，發行數字以 [QA](QA.md) 和 [平衡報告](BALANCE.md) 為準。

### 0.10.0　掩體修正後的發行包

- 同步核對三份專案的 391 個檔案。Linux 與 Wine 10 下的 Windows x64 版 Godot 4.8 各通過 20 組 [723 項檢查](evidence/v10/checks.txt)，另外四組刻意失敗測試的結束碼都符合預期。兩邊 30、60、120 三種幀率上限的直線移動，每 300 步皆為 27.500050 m，六組掩體檢查均全數通過。
- 第一次匯出使用的隔離資料夾缺少 Godot 匯出範本。改用已安裝同版範本的環境重新匯出。Windows 17 個 ZIP 項目、macOS 21 個皆已解壓逐檔比對。兩份 [PCK](evidence/v10/packages/packages.txt) 完全相同，SHA-256 為 `ddea7d7ea0b4561cf290dee479ce1c1e1aab434203e3a932b6c2e06c616c1b94`。與修正前比較，275 個項目中只有 `game/actors/actor.gdc` 改變。
- [macOS App 的資料](evidence/v10/packages/mac-data.txt)由 Linux x86_64 release template 載入主場景，跑 360 幀正常退出。兩個架構的 Mach-O、簽章及 [相依檔](evidence/v10/packages/deps.txt)已做靜態檢查，原生開啟和效能仍待驗。

### 0.10.0　空彈匣後的操作

- 新增[切槍與換彈測試](evidence/v10/sidearm.gd)。兩把主武器、三個距離、瞄頭與瞄胸、四種後續操作各 256 次。除了命中位置，也核對冷卻、首次可開火時間、換彈中斷後的彈匣與備彈。專案和兩種編輯器載入玩家包的三份 [CSV](evidence/v10/sidearm.csv) 相同，SHA-256 為 `7d1069411de8c8cf6b340ee399c7757dcb39f890e54ea612f190f546f7782756`。
- [固定靶結果](BALANCE.md#主武器打空後要換彈還是拔手槍)顯示 8 m 瞄胸，手槍拔出就射可早八步打出 100 傷害。28 m 則以瞄具到位再射的中位時間快六步。這項測試沒有改動槍枝參數。

### 0.10.0　匯出後再次核對動作與射線

- [雙平台的輸出對照](evidence/v10/packages/handling-checks.txt)中，舉槍與停步 59,904 發、追蹤移動目標 34,560 發、第二次扣扳機 40,960 段與切槍換彈 12,288 段全部逐檔一致。Linux 讀取匯出資料另測 5,127 個手部姿勢，檢查 3,235,280 個三角形，沒有翻面與近裁切異常。
- 讀回五種固定更新率的 144 個畫面、720 條射線，內側及中心 432／432 命中頭部、外側 0／288 誤中。Mobile 60 Hz 的 160 條與 Compatibility 對應資料相同。[空間聲音](evidence/v10/play/spatial.txt)也已重錄，左右槍聲、步伐與自身射擊的聲道測試通過。

### 0.10.0　掩體轉角修正後的對照

- 以修正後的版本重跑[四場小隊路線](evidence/v10/squad-trace.jsonl)和[四場角色動作](evidence/v10/poses-final.jsonl)。每場均與新版 Linux 的同編號結算逐欄比對。排除程式版本簽章，與轉角修正前這些場次的結果、路線及姿勢統計相同。
- 三檔角色各有 69,650、75,569、69,082 個姿勢。在 81 個蹲起過渡中，頭部骨架中心相對命中區中心最大差距 22.14 mm，全部仍在命中區內。

### 0.10.0　畫面與封存連結

- 以目前匯出的遊戲資料重新檢查 [108 張畫面](evidence/v10/play/frames.txt)。低、中、高三檔涉及的角色、手套、槍枝和街景取景均可重現，39 張留用的圖片與上次輸出相同。兩種渲染器下爆頭擊敗的計分板和結算均記為一次。
- 0.8.0 的下載紀錄改為連結[原始碼標籤](https://github.com/ZnPlay/saltwind/tree/ddd1a7a868912ef2f56262fc84b2c51f486d4f95)。歷次的美術、測試與效能報告改指向當時的檔案，便於保留兩版下載包後查閱。

### 0.10.0　玩家包的裝置進度與再戰

- 從雙平台共用 PCK（`ddea7d7e`）重新執行 [16 組按住互動、中斷及重試](evidence/v10/play/terminal.txt)。A、B 兩處各跑 T 啟動與 CT 解除，四種畫面設定共 48 個進度條取樣。各組最大差距為 1.99、1.85、0.63、0.63 px，與轉角修正前一致。
- Windows 版 Godot 在 Wine 10 重跑 OpenGL 和 Vulkan [各 40 次再戰](evidence/v10/replay/summary.txt)。82 次結算加兩次回首頁的取樣都沒有孤立節點。每檔模型與街景都能正常釋放。第 10–40 次按畫質分組，靜態配置量最大差距分別為 1,656 與 16,056 bytes。兩邊仍有執行緒偏好警告。這是資源釋放檢查，原生 GPU 驗收待驗。

### 0.10.0　Windows ZIP 與設定相容性

- Wine 10 斷網啟動 Windows x64 玩家包（PCK `ddea7d7e`）。[步槍](evidence/v10/play/win-rifle.txt)和[狙擊槍](evidence/v10/play/win-scope.txt)兩輪都有用鍵鼠實際開鏡、射擊、換彈及切換手槍和小刀。換彈中斷後切回手槍，仍保有 11 發。兩次切出焦點自動暫停後，間隔十秒以上擷取的兩張畫面皆逐位元組一致，恢復後畫面有變化。
- 重測[改鍵、重開、舊版高檔及中檔全螢幕](V10-QA.md#設定升級與畫質切換)。兩組舊設定的值未變，重開後再次存檔的 SHA-256 也相符。含上述主武器共六輪，遊戲退出碼均為 0，沒有按鍵佇列異常。背景模擬限制在三個邏輯 CPU。未測 Windows 原生顯示縮放。
- [Windows 音訊](evidence/v10/play/audio.txt)在兩個渲染器均完成七段四秒取樣。六段有聲檢查都在左右聲道測得訊號，八段靜音檢查的樣本全為零。WASAPI 經 Wine 送至獨立的虛擬音效裝置，未測實機聽感或延遲。

### 0.10.0　確認兩支示範影片

- 使用玩家包遊戲資料[重錄四段](evidence/v10/film-check.txt)。第一次狙擊槍重錄在第 337 幀正常結束遊戲步驟，AVI 共有 339 幀，較初次剪輯來源多一幀。該次未通過長度檢查。用同一腳本重跑後有 338 幀，整檔 SHA-256 相符。音訊關閉時的 120 ms 等候按實際經過時間計算，不能以最後的遊戲步數預測原始錄影長度。
- 四段重錄通過的 AVI 均與剪輯來源逐位元組相符。兩支 MP4 共 2,487 幀，完整解碼通過。比對影片中的命中、擊敗、換彈及揮刀提示音，重算結果與[原紀錄](evidence/v10/play/feedback.txt)一致。

### 0.10.0　最終 Windows 玩家包連續再戰

- Wine 10 下各跑一輪連續死鬥與爆破。[8 場死鬥](evidence/v10/play/round-tdm.txt)和[7 場爆破](evidence/v10/play/round-demo.txt)每場都能結算和再戰。Tab 長按測試再維持 75.22 秒，15 次讀到計分板。兩輪沒有按鍵佇列訊息，回到首頁退出碼均為 0。背景模擬在操作檢查後已恢復原 CPU 分配。
- [結算時鐘](evidence/v10/play/scorecards.jpg)合計為 23 分 53 秒和 26 分 39 秒。外部測試程序記錄對局內分別經過 1,863.1 秒和 2,015.5 秒，含擷取畫面和等待。兩者分列，均未計為原生實機通過。

### 0.10.0　掩體轉角修正後的標準對局

- 最終遊戲邏輯的對局簽章為 `3def2882a12d8db88c90aca830b2725f3ca07b948bcbb2cc791ea3f091a55fd0`。[Linux 重新模擬 288 場](evidence/v10/matches-linux.jsonl)，沒有沿用上一批的結算。與修正前逐欄比較，只有簽章改變。死鬥 CT／T 各贏 71／73 場，爆破各贏 70／74 場，六組相鄰難度隊伍都通過原規格。
- 再次核對[最後一步兩次擊敗](evidence/v10/last-tick.json)、[五次路徑重查和裝置啟動後同歸於盡](evidence/v10/paths.jsonl)。每場均符合新批次結算。21、159、180 號三場重查後的位移均超過 0.7 m，花費 8 至 12 步，沒有更換目標。
- [Wine 10 中的 Windows x64 版 Godot](evidence/v10/matches-windows-wine.jsonl)獨立重跑 36 批、每批八場。兩個環境的 [288 場逐欄比較](evidence/v10/cross-platform.txt)全部相同。兩份 JSONL 的 SHA-256 均為 `67457cb02f33e0d59767e17a24ce6bc2e7f2e0c333a5d571fe25e56161482b4f`。這是 288 組情境的重複驗證，沒有加總場數。
- [單方進階](evidence/v10/squad-pairs.jsonl)和[雙方同配置](evidence/v10/squad-controls.jsonl)各重跑 80 場。各場全部欄位與轉角修正前相同。當 T 使用進階配置時，加入協作後困難 CT 從 4 勝增至 7 勝，專家 CT 從 4 勝增至 10 勝，各組皆 20 場。詳見[戰術比較](BALANCE.md#槍法相同時戰術帶來多少差異)。

### 0.10.0　裝置啟動後的交火

- [重播 40 場、305 回合](evidence/v10/retakes.jsonl)。首輪記錄裝置啟動、首次有 CT 在圈內和開始解除的時間，第二輪增加三個時點的存活人數。每場結算都與戰術對照相同，兩輪時間和解除進度完全一致。這批重播未另計勝率。
- [274 次啟動](BALANCE.md#啟動後的防守)中，131 次有 CT 進圈，121 次開始解除，120 次成功。第一次進圈時仍有 T 存活的比例，A 點為 28／51，B 點為 1／80。考量 154 次失敗都是 CT 全員出局，暫時保留 5 秒解除時間。下一輪應優先比較回防途中的掩體和交火位置。

### 0.10.0　同級對戰與平衡摘要

- [同級對戰](evidence/v10/peers.jsonl)每種模式四級各 40 場，共 320 場。修正掩體碰撞前後只有種子 44004、玩家欄位在 T、全簡單死鬥的結算改變。原本八次重查、三次改選目標，修正後均為零。另九場爆破共十次重查，九次在八步後位移超過 0.7 m，另一次六步後回合結束。第一次重播把跨回合重生記成出局，已修正觀測腳本並[重播核對](evidence/v10/peer-paths.jsonl)。
- [同級爆破](BALANCE.md#同級對戰)中，簡單 CT 取得 35／40 勝，中等 22／40，困難 15／40，專家 19／40。簡單組攻方較弱，困難與專家組在 A 點的解除率低於 B 點。這些都是十名 Bot 的對戰，未測真人輸入或勝率。
- [統計程式](evidence/v10/summarize.py)直接核對封存資料，涵蓋兩平台對局、手槍切換、姿勢與彈著、四級槍法、相鄰難度、同級交手、戰術與重播。[逐項結果](evidence/v10/summary.txt)可在專案根目錄用 `python3 docs/evidence/v10/summarize.py` 重建。

## 版本 1.0.0

### 基準版本與驗收範圍

- 以公開的 [0.10.0](https://github.com/ZnPlay/saltwind/tree/c2c7b94a512c999c7ba6180848e2e9c939045134) 玩家包為基準。比對 Windows 與 macOS 的 PCK，再跑白井市集西廊、中庭、A 點、B 點循環。兩模式皆保持九名 Bot、HUD、武器與互動。
- 原生驗收依[開發規格第 07 節](../Saltwind-Plan.md)逐輪判定。低檔內顯優先。中、高畫質在相同視窗下也要比較，和各檔目標解析度分列。驗收時固定 100% 比例，另測自動與降解析度，兩者不抵換。
- 本次開發機為 Linux x86_64，無實體顯示卡。Wine 與 Linux 匯出範本的軟體渲染只用於找出瓶頸與追蹤回歸。0.10.0 的 Wine Vulkan 半解析度摸底曾遇到程序中止，後續沿用 M3 時確認的測試環境設定，僅在 Wine Vulkan 預載主機的 libm。雙平台玩家包不含這項設定。

### 1.0.0　第一批檢查

- 在 Godot 4.8 Standard 更新版本號和兩套匯出設定。固定路線增加採樣起點的 tick、射擊次數、模擬進度與視窗繪製統計。每輪只讀取一次每秒的場景計數，無資料時保留缺值。四組合成測試已覆蓋重複原始間隔、錯誤硬體、單輪不合格與受損報表。
- Windows PowerShell 和 Mac shell 腳本可按三檔、兩種模式、各三輪收集。Linux 下以 PowerShell 7.4.13、Bash 與替身執行檔核對各 18 次呼叫、快測、單一畫質與第一輪失敗時停止。尚未在 Windows PowerShell 或 macOS 上執行。
- 低檔自動採 960 × 540、864 × 486、768 × 432 三級像素預算。固定測試、手動設定及中高檔不啟用動態調整。角色維持每個物理步驟的腳步、槍口與判定，補算多步時只在畫面呈現前更新一次蒙皮。低檔延後更新完全在鏡頭後方的角色，保留中高檔的投影。
- 首輪 smoke 52、benchmark 28、presentation 136、headshots 41，共 257 項通過。比對全部 13 根骨骼在重新入鏡第一幀的姿勢，以及每個物理步驟的槍口。另已驗證單幀卡頓、暫停、鎖定操作、縮小視窗與幀時間恢復時的低檔自動邏輯。

### 1.0.0　實際遊玩與繪製成本

- 以 [office_play.gd](evidence/v100/office_play.gd) 跑非 benchmark 對戰。第一次以 1280 × 720 視窗、OpenGL 及 Vulkan 各跑 45 秒。九名 Bot、玩家各 81 次射擊。兩次都從 75% 經 67.5% 到 60%，UI 尺寸維持不變。在同一局切換中、高、低，再改手動 85%，全部通過。這是 Linux 編輯器的軟體渲染測試。
- 分離 HUD、手套、角色、街景及材質做定位。以固定鏡位檢查相同幾何的不同繪製順序。把遠景和街道物件再切成 16 m 小塊，四個相機位置平均減少約 6,500 個三角形，但多出約 59 次提交。相容模式未穩定加快，沿用既有批次。
- 狙擊開鏡時，隱藏的槍栓與手部等退出鏡頭時再使用當前動作狀態。保留槍口、後座力、換彈與操作判定。三把槍都增加中斷換彈時的姿勢測試。 `godot --headless --fixed-fps 60 --script res://tests/run.gd -- --suite=gloves --seed=42001` 共 80 項通過。

### 1.0.0　繪製順序與量測保護

- 先在 0.10.0 的資料包做隔離測試。Vulkan 先畫第一人稱不透明物件與牆面深度，最後著色牆面。1280 × 720 的低中檔各五個位置、高檔四個位置，另加 960 × 540 低檔四個位置，共 18 組對照 PNG 均相同。這輪只用來選方案。OpenGL 已有自己的深度預繪，額外繪製在多數視角反而較慢。Metal 保留原有繪製順序。沒有調低貼圖、陰影距離、抗鋸齒或裝備幾何。
- 先快取小地圖的隊友點、畫面上的隊友箭頭和狙擊鏡刻度。隔離 3D 的 OpenGL 測試中，西廊的 HUD 由 91 次繪製降為 53 次。切換、維持和重新開鏡，含改變視窗尺寸的 16 張畫面，差異都在小地圖的隊友標記。
- 固定 15、30、60 次呈現頻率，各跑九名角色朝向鏡頭或四名在鏡頭後的測試。每次 2,400 個物理步。第一版測量腳本誤把最初的部分幀當作完整批次，30 Hz 時多算一次呈現。改從暖機後的第一個完整畫面開始，六組都完成，最終姿勢與 0.10.0 相同。
- 檢查 Godot 4.8 的命令列後發現，引擎在 GDScript 啟動前已處理 `--fixed-fps`。以 15、30、60、90 和 144 各跑 2,400 幀，傳入的時間步在每段均固定。正式量測新增引擎時間步變化檢查，同時保留真實時間的逐幀間隔。五組 Python 合成測試通過。

### 1.0.0　打包前的回放與切換

- 以相同的 1280 × 720 西廊鏡位隔離 HUD，連 A、B 目標圈一併快取後，OpenGL 的繪製呼叫從 0.10.0 的 91 次降到 37 次。另以 1920 × 1080 擷取 51 張畫面。隨玩家包提供腰射、狙擊與兩個目標區的四張圖。
- 再跑一次 45 秒低檔自動比例。OpenGL 與 Vulkan 各完成 81 次射擊、兩次降低比例。遊戲內切換三檔與手動 85% 正確。調整視窗至 1920 × 1080 再回到 1280 × 720，自動上限分別為 50% 與 75%。另在同一編輯器驗證一般時間步正常完成、強制 30 FPS 固定時間步會回傳 5。
- 首次比對 30 FPS、2,400 個物理步的低檔死鬥時，骨骼完全一樣，綜合狀態雜湊有差異。將 1,200 幀逐項拆開，鏡頭、槍鏡、滑套、發射點與雙手完全相同。386 幀的彈匣位置只有正零、負零的位元差異，最大數值差為 0。在[比對腳本](evidence/v100/pose_path.gd)中，只有彈匣位置精確等於零向量才統一零的符號。重跑時兩個雜湊都一致，涵蓋 4,798 個可見方向的角色樣本與 41 次重新進入視角。

### 1.0.0　乾淨建置與封裝

- 從 Git 已追蹤的程式碼、測試、資源與四張說明圖片整理 403 個建置輸入。用 Godot 4.8.stable.official.6b1d9928d 重新匯入，跑完 `bash tools/verify.sh all`。5 組 Python 測試通過。Linux 20 組共 749 項通過，4 項負向測試分別回傳 1、3、2、124。限幀 30／60／120 時各走 300 tick，皆為 27.500050 m。阻擋測試 1,824 次，最慢 175 tick，無停滯重試。
- 以空資料夾解壓兩個 ZIP。逐檔核對、檢查 Windows x64 PE 匯入及 macOS arm64／x86_64 Mach-O 結構、CodeDirectory 頁面和 CodeResources 摘要。共用 PCK 的 277 個項目都通過校驗，兩包 SHA-256 相同。對照 0.10.0 有 264 個項目位元相同，沒有任何 `assets/` 內容改變或舊資源遺失。
- 留存兩個玩家 ZIP、獨立解壓的 Windows 程式與 macOS 資料檔雜湊。接下來的診斷使用這組建置。涉及 Gatekeeper、SmartScreen、Metal、原生 GPU 與輸入延遲的檢查保留待驗。

### 1.0.0　玩家包快速整合

- 四輪 Release 快測驗證 Wine 與 Linux Release 的 OpenGL、Vulkan 皆能進場和寫檔。正式測試前另用玩家包內的腳本跑三種平台選項、三檔、兩模式的 [18 輪快測](evidence/v100/launchers.csv)。423 個幀間隔通過獨立重算。快測、Linux 系統與 Wine 皆不得認列為實機數據。
- [固定時間步負測試](evidence/v100/clock.csv)再以 Release 執行。0.10.0 兩種都接受，1.0.0 只接受一般實時步長。發現 Linux 範本的標準輸出在管線下會延後到退出時送出。量測程序改用 `stdbuf -oL`，以新舊版和兩種 API 各校對一次，外部時間標記與引擎實測的差距小於 0.021 秒。外部 CPU 資料只做診斷。

### 1.0.0　Windows 版本邏輯回歸

- 在另一個乾淨目錄執行相同測試，使用 Windows 版 Godot 4.8 Standard、Wine 10、headless。與 Linux 相同的 [20 組 749 項](evidence/v100/checks.txt)通過，4 組負向測試符合預期。每組檢查名稱與順序逐一相符。另確認換局 20 次回選單節點數皆為 23。
- 已在[測試紀錄](V100-QA.md)列出驗證環境、包檔雜湊、原生實機待驗表及 Wine 訊息。發行設定仍需透過原生系統確認。

### 1.0.0　離線遊玩與切槍邊界

- Windows 玩家包用 Wine 跑低檔自動的死鬥、爆破各一場。Linux 範本載入 macOS 包的資料檔，也各完成一場。四場都確認失焦暫停、繼續、結算、再戰十人和返回首頁。另有獨立的狙擊槍、手槍與小刀測試。保留[畫面與記錄](V100-QA.md#離線玩家操作)。
- 首次狙擊槍換彈後未能在戰場確認手槍準星，逾時時出生點和備彈已改變。原玩家包重跑通過。再用兩個編輯器載入同一個 Release PCK，在不受敵人干擾的練習場逐步檢驗換彈前後的切換，320 組全部符合預期。首次逾時沒有直接證據可判定成因，未更改遊戲輸入行為。
- 以相同舞台、硬體、種子及執行環境逐輪交錯跑 0.10.0 與 1.0.0。先測 1280 × 720、低檔 100% 的兩模式，每個版本每組三輪，搭配兩個執行檔與兩種 renderer 共 48 輪。這些實際渲染的測試仍屬軟體診斷。

### 1.0.0　低檔 100% 對照

- 首批 48 輪全部完成路線，採樣 61,183 個幀間隔。用 Python 逐筆重算，確認 48 輪都有獨立的外部 CPU 計時，1.0.0 的出界回復總數為 0。Wine／Vulkan 爆破的平均 FPS 三輪中位數由 8.41 增為 10.32。死鬥由 8.79 增為 9.29，但 p95 由 145.8 ms 增為 169.9 ms。相容模式也有項目變慢。保留每次測試的主機排程時間與原始資料，原生門檻仍待驗。

### 1.0.0　畫面與動作確認

- 分別載入新舊 Release PCK，三檔、兩 API、五個鏡位的 30 組無 HUD 畫面 SHA-256 全部相同。開啟 HUD 的每張遊戲畫面差異不超過 0.19% 像素。低檔繪製呼叫平均減少 34–35%，中高檔約 24–29%。其他環境仍需確認，數據見[固定場景](V101-PERFORMANCE.md#畫面和繪製成本)。
- 以相同視角拍攝低檔 100%、75%、67.5%、60% 腰射和開鏡畫面。修正獨立擷取腳本兩個無法推斷的型別，重跑 16 組全部確認尺寸。實時對戰兩 API 各 45 秒的配置切換與視窗縮放通過。
- 18 對逐幀姿勢回放、30 對九人骨架負載與 4 場 214,301 個 Bot 姿勢對照一致。60 Hz 九人都在前方時，每個物理步多約 15 µs，其他組的動作更新負載降低。見[動作成本](V101-PERFORMANCE.md#動作和模擬成本)。
- Linux 與 Windows 編輯器（Wine）各自載入相同 PCK。各 59,904 發瞄準射擊、40,960 組補射和 34,560 筆追蹤的 CSV 均與 0.10.0 相同。各 5,127 個手套姿勢沒有異常。中高檔手槍換彈的最近距離在兩個編輯器間有約 0.0000031 mm 差異。Windows 編輯器回測舊包後，確認同一平台前後一致。

### 1.0.0　十人模擬間隔

- 新舊版交替執行 80 輪，核對 [192,000 個物理步間隔](V101-PERFORMANCE.md#十人對局的物理步間隔)。40 對相同種子的射擊次數、比分與回合數一致。死鬥 p95 中位數從 2.347 降到 2.216 ms，爆破從 2.268 降到 2.178 ms。兩模式最長單步仍有超過 100 ms 的尖峰。這批 headless 測試不含渲染。

### 1.0.0　完整對局回歸

- Linux 編輯器無畫面執行 288 場，包含兩種模式共 16 種開局搭配和 120 對同種子交換陣營的難度對照。共 2,333,597 步、162,025 發、6,075 次爆頭擊敗。爆破 818 回合，啟動 565 次，解除 206 次。每場 10 人，結算訊號各 1 次，沒有出界回復。去除版本識別欄位後，全部紀錄與 0.10.0 相同。
- Windows 編輯器（Wine）也完成 288 場。兩份 JSONL 的位元、SHA-256 及全部欄位逐場相符。對照兩版時，除了測試識別欄位，其餘欄位都與原版一致。[兩個編輯器的統計](V100-QA.md#十人完整對局)已附原始紀錄。

### 1.0.0　固定比例低檔長測

- 完成 960 × 540 與 768 × 432 的 96 輪測量。加上首批 1280 × 720，共 144 輪、240,750 個採樣間隔，所有遊戲程序均完成路線。每輪實際暖機 30 秒後量測 120 秒。這裡測的是不同的固定比例，單一輪次內不會變更解析度。
- 960 × 540 的 Wine／Vulkan 對照，三輪平均 FPS 中位數從死鬥 12.03、爆破 11.27 提升至 14.39 和 13.93，p95 從 114.3、133.9 ms 降至 93.1、97.7 ms。相同設定的 Wine／OpenGL 平均 FPS 各下降 0.70% 和 0.07%。在 768 × 432 的 Linux／OpenGL 死鬥中，p95 由 69.6 增為 86.0 ms。軟體環境的絕對數字未達文書機目標，兩平台皆尚無原生數字。

### 1.0.0　完整負載與實玩

- 接續中斷前已完成的 180 輪，保留中斷紀錄、重跑未完成的測試，再補齊其餘設定。共收齊 [252 輪和 290,856 個幀間隔](evidence/v100/FRAMES.md)，逐輪核對版本、場景、參數、間隔、回傳碼和兩份 PCK。236 輪完成路線，另 16 輪高檔 OpenGL 回傳 5。所有結果皆保留。沒有使用軟體算圖結果核准硬體門檻。
- 另以一般死鬥比較[低檔自動](V101-PERFORMANCE.md#低檔自動實玩)。24 輪的 22,162 個間隔都能重算。新版 12 輪在持續掉幀時降兩級，沒有在瞄準、開火、換彈或按裝置時變更比例。Windows、Apple Silicon 和 Intel Mac 的原生表現待驗。

### 1.0.0　長時間穩定性與發布

- [兩組離線長測](V100-QA.md#連續-30-分鐘離線遊玩)各超過 30 分鐘。Windows 程式在 Wine／Vulkan 跑完 11 場死鬥，Linux 範本載入 Mac 的 PCK，在 OpenGL 跑完 7 場爆破。兩邊都能暫停、恢復、再戰、回首頁與正常退出。原生實機、Metal、系統簽章提示和長時間耗電待驗。
- 舊版原始碼和測試影片改用固定 commit 連結。每個版本的 Windows 與 Mac 玩家包及校驗碼放在該版本的 `players/`，由 Release 說明提供直連。Godot 忽略該目錄，來源 ZIP 也排除玩家包。修改連結後重包並核對兩個 ZIP 共 40 個項目，只有說明文件變更。
