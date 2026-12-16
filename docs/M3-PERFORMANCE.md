# 白井市集　M3 效能報告

**Saltwind 0.3.0　｜　Godot 4.8.stable.official.6b1d9928d　｜　2026-12-16**

實際執行 Windows Release，使用 Wine 與 Mesa 軟體渲染。低畫質 720p、3D 比例 100% 下，Compatibility / OpenGL 三輪平均 FPS 為 **12.64–14.15**，p95 為 93.10–132.37 ms。Mobile / Vulkan 三輪平均 FPS 為 **8.79–9.17**，p95 為 157.92–198.58 ms。此環境兩條路徑均低於最低參考門檻，幀時間波動大。目前沒有目標 GPU 的實機數據。

## 量測環境與範圍

- Debian 13 x86_64 Cloud 虛擬機，Intel Xeon Platinum 8573C，4 vCPU 配額，16 GiB 記憶體上限。Wine 視窗回報 Windows 10.0.19043，系統實體記憶體欄位 18,882,633,728 bytes。電源狀態與實體顯示卡驅動版本未取得。
- 最終 Windows x64 Release 解壓到中文與空白路徑。Wine 10、Xvfb、Mesa 25.0.7、LLVM 19.1.7，OpenGL 4.5 與 Vulkan 1.4.305 皆由 CPU 運算。Compatibility 使用 llvmpipe。Mobile 透過 lavapipe，回報的裝置名稱同為 llvmpipe。此 Linux 測試程序預載 libm.so.6 的原因見 [QA](M3-QA.md)。聲音輸出為 Dummy。
- 視窗固定 1280 × 720，低畫質。100% 對應 1280 × 720，50% 對應 640 × 360，依視窗像素和固定 3D 比例計算。HUD 維持原尺寸。引擎回報 VSync 模式 0、FPS 上限 0，沒有使用動態解析度或固定 FPS。虛擬顯示器無法驗證實體螢幕的同步狀態。
- 這些結果用於找出渲染成本和檢查採樣程式。所有參考硬體均**待驗**。規則、物理與導航使用的 headless 測試不列入幀率。

## Release 逐輪結果

表中八輪使用交付包，共採樣 960.565 秒、13,056 個幀間隔。PCK SHA-256 為 `1cefb5b77130b6168fd46f8b6b0e5f89dfad61855c526f545504ae071c25f73e`。每輪開啟新的遊戲程序。先顯示首頁、載入、完成 3 秒準備，再暖機至少 30 秒，採樣至少 120 秒。表中「間隔」為完整渲染幀之間的間隔數。點選輪次可讀 JSON，CSV 包含逐幀原始值。

| 輪次 | 3D 比例 | 秒數 | 間隔 | 平均 FPS | p95 ms | p99 ms | 最長 ms | > 50 ms | 明細 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| [GL 1](evidence/frames/compatibility-1.json) | 100% | 120.056 | 1,517 | 12.64 | 132.37 | 187.83 | 364.99 | 1,503 | [CSV](evidence/frames/compatibility-1.csv) |
| [GL 2](evidence/frames/compatibility-2.json) | 100% | 120.145 | 1,625 | 13.53 | 121.07 | 185.78 | 410.44 | 1,602 | [CSV](evidence/frames/compatibility-2.csv) |
| [GL 3](evidence/frames/compatibility-3.json) | 100% | 120.065 | 1,699 | 14.15 | 93.10 | 120.21 | 208.77 | 1,685 | [CSV](evidence/frames/compatibility-3.csv) |
| [Vulkan 1](evidence/frames/mobile-1.json) | 100% | 120.091 | 1,055 | 8.79 | 198.58 | 268.59 | 472.04 | 1,055 | [CSV](evidence/frames/mobile-1.csv) |
| [Vulkan 2](evidence/frames/mobile-2.json) | 100% | 120.078 | 1,101 | 9.17 | 157.92 | 214.19 | 339.44 | 1,101 | [CSV](evidence/frames/mobile-2.csv) |
| [Vulkan 3](evidence/frames/mobile-3.json) | 100% | 120.106 | 1,082 | 9.01 | 194.25 | 292.59 | 593.00 | 1,082 | [CSV](evidence/frames/mobile-3.csv) |
| [GL 對照](evidence/frames/compatibility-half.json) | 50% | 120.003 | 2,380 | 19.83 | 80.61 | 151.48 | 466.58 | 803 | [CSV](evidence/frames/compatibility-half.csv) |
| [Vulkan 對照](evidence/frames/mobile-half.json) | 50% | 120.021 | 2,597 | 21.64 | 64.07 | 102.62 | 290.06 | 497 | [CSV](evidence/frames/mobile-half.csv) |

### 首次顯示與載入

時間單位為 ms。「首頁」從引擎計時起點到首頁第一幀，「入場」從請求對局到載入完成後的第一幀。「進場最長」包括載入與準備倒數期間的單次最長幀，「暖機最長」另外計算，四者均排除於正式採樣。每輪都是程序中的首次載入，並未逐輪清除 OS 和驅動快取。首次安裝、著色器冷啟動與 Mac 首開仍待硬體量測。

| 輪次 | 首頁 | 入場 | 進場最長 | 暖機最長 | 暖機秒數 |
|---|---:|---:|---:|---:|---:|
| GL 1 | 2,868.5 | 1,098.3 | 1,063.6 | 268.7 | 30.031 |
| GL 2 | 2,150.1 | 596.7 | 558.9 | 224.9 | 30.090 |
| GL 3 | 2,826.4 | 1,003.5 | 961.8 | 153.9 | 30.035 |
| Vulkan 1 | 2,771.6 | 3,079.4 | 3,028.5 | 184.1 | 30.029 |
| Vulkan 2 | 2,621.3 | 3,215.1 | 3,180.4 | 247.9 | 30.087 |
| Vulkan 3 | 3,374.7 | 4,722.8 | 4,661.2 | 225.1 | 30.081 |
| GL 對照 | 5,362.6 | 1,384.3 | 1,327.4 | 185.2 | 30.088 |
| Vulkan 對照 | 2,198.3 | 3,186.7 | 3,139.5 | 121.9 | 30.040 |

## 調整與取捨

完成幾何和陰影調整後，曾在整合版執行[另八輪量測](evidence/checks/frame-integration.txt)。這是設定檔和地圖 ID 驗證修正前的版本，原始 CSV 和 JSON 在 `docs/evidence/frames/integration/`，未併入上表。

調整前的 M3 整合版本採用相同的 Windows Release 流程、種子和 Compatibility。兩個比例各只做一次診斷，畫面路徑與對局物理固定，實際每幀工作及 VM 排程會有差異。

| 輪次 | 3D 比例 | 秒數 | 間隔 | 平均 FPS | p95 ms | p99 ms | 最長 ms | > 50 ms | 明細 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| [GL 原始](evidence/frames/before-100.json) | 100% | 120.005 | 1,540 | 12.83 | 114.93 | 166.46 | 382.69 | 1,540 | [CSV](evidence/frames/before-100.csv) |
| [GL 原始](evidence/frames/before-50.json) | 50% | 120.015 | 2,054 | 17.11 | 96.09 | 152.74 | 229.10 | 1,392 | [CSV](evidence/frames/before-50.csv) |

在 100% 比例下，交付版三輪 Compatibility 的平均 FPS 中位數為 13.53，比調整前的單輪結果高 5.4%。p95 幀時間中位數為 121.07 ms，比原先慢 5.3%。同樣設定下，先前整合版的中位數為 17.43 FPS 和 76.62 ms。整合版和交付版的渲染、地圖和對局程式相同，差異列於 [QA](M3-QA.md)。兩批數據的差距和單輪基準的限制，使這裡無法確認穩定的效能增益。

在交付版保持視窗和 HUD 不變，把 3D 比例降至 50%，Compatibility 得到 19.83 FPS，Mobile 得到 21.64 FPS。兩者的平均 FPS 都比 100% 時高，但仍低於 30 FPS。每種 renderer 僅對照一次，且半解析度時的虛擬 CPU 等候占比也較低，不能把全部差異都歸因於解析度。下一步在實機上以相同路線逐項檢查陰影、材質、畫面疊加與 CPU 成本。

從第二輪 Compatibility 開始，用 Linux vmstat 每 10 秒記錄一次虛擬 CPU 的 steal time。有至少 10 筆完整區間的 6 輪中，各輪中位數為 10%–23%。這代表虛擬 CPU 等候實體 CPU 排程的時間占比。第一輪與先前版本沒有對應紀錄，無法量化它對版間差距的影響。[時間戳與選取方式](evidence/checks/vm-schedule.txt)。原始 FPS 和幀時間未做修正。

物理時鐘以每秒 60 步推進。渲染過慢時，單幀內可補算的步數有限，遊戲內倒數可能比真實經過時間慢。這也是本次視窗測試和原生實機手感須分開評估的原因。

以西廊固定視角拆開檢查各項成本。以下是 Linux 編輯器、Compatibility、低畫質的短測，角色位置固定，HUD 保留。每個視角先等 9 幀，採樣 37–47 個間隔，提交量取採樣末幀。驅動回報無法改變 VSync，僅作工程診斷。來源為[原場景](evidence/checks/prof1.txt)、[街屋分區](evidence/checks/prof2.txt)與[遮蔽剔除](evidence/checks/occlusion.txt)。

| 同一視角的變更 | 提交三角形 | Draw calls | 間隔中位數 ms |
|---|---:|---:|---:|
| 西廊，原本雙層日照陰影 | 213,472 | 98 | 74.67 |
| 西廊，街屋依 20 m 區域合批，略過飾條投影 | 119,326 | 115 | 60.80 |
| 西廊，再改低畫質為單層陰影 | 92,274 | 112 | 53.90 |
| 西廊，遮蔽剔除關 → 開，另一輪 | 92,274 → 91,362 | 112 → 103 | 58.40 → 56.29 |
| CT，遮蔽剔除關 → 開 | 101,844 → 95,226 | 107 → 103 | 67.54 → 57.86 |
| 北拱廊轉角，遮蔽剔除關 → 開 | 95,672 → 71,212 | 104 → 69 | 52.79 → 48.91 |

拆分合批會增加部分 Draw calls，但可以捨棄不在畫面內的街屋。低畫質保留建築、布棚、人物和近處的陰影。採用 1,024 陰影圖集與 29 m 範圍。中畫質使用 2,048 圖集、兩層投影與 48 m 範圍，開啟近景裝飾和 2× MSAA。遮蔽物從實心牆與井座內縮產生。沒有減少 Bot、移除 HUD 或改動任何碰撞。

西廊進中庭的固定視角，兩名角色移動至同一步。以下為 Linux 軟體渲染的場景檢查，未加入 HUD，不列入 Release 幀率。

| Renderer | 低 | 中 |
|---|---|---|
| Compatibility | [低畫質](evidence/screens/west-gl_compatibility-low.png) | [中畫質](evidence/screens/west-gl_compatibility-medium.png) |
| Mobile | [低畫質](evidence/screens/west-mobile-low.png) | [中畫質](evidence/screens/west-mobile-medium.png) |

## 採樣方法

1. 使用 whitewell_v1、tdm、seed 42001。腳本控制玩家沿導航網格經西廊 W、白井中庭 M 的西北側可走點、A、B，再返回 W。玩家有轉向、移動及脈衝動作。其餘 9 名中等 Bot 按一般規則運算。保留 HUD、動作與特效。採樣專用規則讓鏡頭角色保持存活，略過達標結算，避免中途跳至結果畫面。
2. 以 RenderingServer.frame_post_draw 和 Time.get_ticks_usec() 取得相鄰渲染時間差。採樣期間累積整數微秒，完成後才寫入磁碟。測到的是引擎提交畫面的間隔，包含 CPU、排程及渲染的影響。無法單獨據此推算輸入延遲、GPU 執行時間或實際螢幕顯示延遲。
3. 平均 FPS 為間隔數除以總秒數。p95 與 p99 將間隔由小到大排序，取向上取整的 95% 與 99% 名次。大於 50 ms 的次數以嚴格大於 50,000 微秒計。完整跑次要求 9 名 Bot、採樣期間至少 4 個連續路標、成功產生報表。
4. 另以 Python 逐列重算每份 CSV，核對序號、累積時間、樣本數、總秒數、平均、百分位、最長幀和慢幀數，並比對 JSON 的 renderer、解析度、訪問順序與測試選項。[重算結果](evidence/checks/frame-check.txt)。每輪結束後比對玩家設定的 SHA-256，另存[啟動參數、執行時間和設定比對紀錄](evidence/checks/benchmark-commands.txt)。

## 在目標硬體重跑

測試包解壓後在同一目錄執行。請接上電源，保留三輪原始輸出，填入實際 OS、CPU、RAM、GPU 型號、驅動、顯示比例、電源與首次載入觀察。確認報表的實際 backend、window_px 和 internal_px 符合下表。若 Retina 或顯示縮放改變像素數，依回報尺寸調整後重跑。**每一輪**均須同時滿足平均與 p95。近似硬體結果另列。

| 參考機 | 設定 | 平均 FPS | p95 | 目前驗收 |
|---|---|---:|---:|---|
| Windows 11，i5-9400，GTX 1650，16 GB | Mobile / Vulkan，中，1920 × 1080 | ≥ 60 | ≤ 20 ms | 待驗 |
| Windows 11，i5-1135G7，Iris Xe，16 GB 雙通道 | Mobile / Vulkan，低，1280 × 720 | ≥ 30 | ≤ 40 ms | 待驗 |
| macOS 13+，Apple M1，8 GB | Mobile / Metal，低，1600 × 900 | ≥ 60 | ≤ 20 ms | 待驗 |
| macOS 13+，Intel Mac，Iris Plus，16 GB | Compatibility，低，1280 × 720 | ≥ 30 | ≤ 40 ms | 待驗 |

**Windows PowerShell**　預設 Benchmark.cmd 跑低畫質 720p 三輪。有條件時用以下指令記錄電源狀態及自訂組別。原始碼樹可改呼叫 tools/benchmark.ps1。

~~~powershell
.\benchmark.ps1 -Renderer mobile -Quality medium -Resolution 1920x1080
.\benchmark.ps1 -Renderer mobile -Quality low -Resolution 1280x720
.\benchmark.ps1 -Renderer gl_compatibility -Quality low -Resolution 1280x720
~~~

**macOS Terminal**　也可直接開啟 Benchmark.command，以執行環境的架構決定預設值。原始碼樹可在匯出後改呼叫 tools/benchmark.sh。

~~~sh
RENDERER=mobile RESOLUTION=1600x900 QUALITY=low ./Benchmark.command
RENDERER=gl_compatibility RESOLUTION=1280x720 QUALITY=low ./Benchmark.command
~~~

- Windows 紀錄在 `%APPDATA%\Godot\app_userdata\Saltwind\reports\`。Mac 在 `~/Library/Application Support/Godot/app_userdata/Saltwind/reports/`。每輪產生一對同名 CSV 和 JSON。短測可加 `-Quick` 或 `--quick`，暖機 1 秒、計時 4 秒，排除於正式比較。
- 期間保持視窗在前景。Esc、失焦或改尺寸會中斷跑次。輸入無效參數、headless、固定 FPS 或在編輯器要求完整採樣會拒絕啟動。M3 僅有 tdm，demolition 參數會明確回報 M4 才支援。
- 若未達標，固定其他參數，先以 `-Scale 0.5` 或 `SCALE=0.5` 對照，多輪檢查陰影、透明材質與視野。幀時間仍無改善時再查物理、感知與尋路的 CPU 分布。先量測原生硬體，保留完整 5 對 5 負載。

### 重算逐幀紀錄

在原始碼根目錄執行下列命令，可重算最終版的 8 輪與優化前的 2 輪。也可傳入個別 JSON 檔，或一個含有遊戲原始 `tdm-*.json` 檔的 reports 目錄。每份 JSON 需要同名 CSV。PowerShell 可用 py -3 取代 python3。

~~~sh
python3 tools/check_frames.py docs/evidence/frames/*.json
~~~

~~~powershell
py -3 tools/check_frames.py "$env:APPDATA\Godot\app_userdata\Saltwind\reports"
~~~

工具的 OK 代表原始時間、路標和摘要一致。最後請對照實際硬體、尺寸、renderer、畫質和上表門檻逐輪判定。
