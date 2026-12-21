# 《鹽風》1.0.2　驗證紀錄

[啟動與操作](../README.md) · [手、武器與人物](VISUALS.md) · [效能數據與實機門檻](PERFORMANCE.md) · [版本進度](PROGRESS.md) · [1.0.1 完整紀錄](V101-QA.md)

這次檢查手指與道具的接觸、兩隊角色的持槍和換彈、動作與命中範圍的關係，並對照 1.0.1 的對局和效能。測試主機是 Linux x86_64，沒有實體 GPU。Windows 編輯器與遊戲透過 Wine 10 執行。macOS 檢查匯出包，並用同一版 Linux Release 範本載入包內遊戲資料。**兩平台的低、中、高檔皆待原生實機驗收。**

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
| Linux 4.8 Standard，headless | 20 組、896 項全部通過 | [逐項日誌](evidence/v102/linux) |
| Windows 4.8 Standard，Wine 10、headless | 20 組、896 項全部通過 | [逐項日誌](evidence/v102/win-wine) |
| Python 標準函式庫 | 5 組通過。包含錯誤硬體、重複幀資料、錯誤時間步與超標案例 | [測試程式](../tests/test_frames.py) |

[逐組核對](evidence/v102/checks.txt)確認兩個編輯器每組的檢查名稱和順序一致。兩邊另有 4 組故意觸發失敗、空組、無效參數與逾時，分別回傳 1、3、2、124，均符合預期且未計入 896 項。

- 30／60／120 FPS 上限跑相同 300 個物理步，兩邊六次位移都是 27.500050 m。阻擋測試每邊 1,824 次，最慢 175 tick，停滯重試 0 次。連續 20 次離開對戰回主選單，節點數維持 23。
- 每邊包含 41 項爆頭、38 項 ADS、167 項手勢、196 項場景與動作、61 項戰術和 28 項效能設定測試。低檔涵蓋單一尖峰、穩定 30 Hz、不足時降檔、負載下降後分段復原與暫停重設。

## 匯出與啟動器檢查

**分發狀態**　v1.0.2 的兩個 ZIP 為公開測試包，Windows 未簽署，Mac 只有 ad hoc 簽章，尚未完成 Developer ID 簽署和 Apple 公證。亦可使用[原始專案及本機建置腳本](../README.md#從原始碼啟動與重建)。

使用相同的乾淨來源和 Godot 4.8.stable.official.6b1d9928d 官方 Standard Export Templates。Windows 包含 19 個檔案，macOS 包含 23 個。驗證 ZIP 的 CRC、路徑、執行權限、每個解壓檔的雜湊和 PCK 內 279 個項目的長度與摘要。

兩包的 PCK 完全一致。相較 1.0.1，231 項相同、46 項更新，新增第三人稱狙擊槍模型和彈匣動畫 shader。[差異清單](evidence/v102/packages/diff-files.txt)包含武器與人物網格、辨識圖樣、主選單、視覺腳本和專案資料。地圖、槍械數值、音效、碰撞判定與 Bot 邏輯未變。

| 檔案 | SHA-256 |
|---|---|
| [Windows x64](https://raw.githubusercontent.com/ZnPlay/saltwind/v1.0.2/players/Saltwind-Windows-x64.zip) | `f7654ae1965dbca534509d5916b9f8bc4b68ce3a5da471db1f5af0040b25be7d` |
| [macOS Universal 2](https://raw.githubusercontent.com/ZnPlay/saltwind/v1.0.2/players/Saltwind-macOS-Universal.zip) | `d9893acd2b52ae2d4d9b5ca70be4d02ad8ba1c10668f83d452ec6531f897d98e` |
| 兩平台的 `Saltwind.pck` | `2f505451288fab46cbbe02a4c83882b4c47b1031fef4966c105e8234409fc965` |

- [封裝檢查](evidence/v102/packages/packages.txt) · [執行檔相依項](evidence/v102/packages/deps.txt) · [PCK 項目表](evidence/v102/packages/pck-files.txt)。Windows 檢查 x64 PE、直接匯入和獨立 PCK。macOS 檢查最低 OS 版本、雙架構 Mach-O、CodeResources 與 ad hoc CodeDirectory 的 SHA-1 及 SHA-256。arm64 包含 17,049 頁，x86_64 包含 18,917 頁。Linux 端逐頁驗證，不代表通過 Gatekeeper。
- [Windows 和 macOS 圖示](evidence/v102/packages/icons.txt)從 EXE 的資源區與 App 的 icon.icns 讀取，確認 6 個 Windows 和 8 個 macOS PNG 項目均已更新。檢查尺寸、檔案完整性和版本號，另看過縮圖。原生工作列、Finder 和 Dock 顯示待驗。

### 啟動器與實時檢查

- 從兩個玩家包讀取原始效能測試腳本，執行 [18 輪快測](evidence/v102/launchers.csv)。Linux PowerShell 7 轉交 Wine 執行 Windows 遊戲。Bash 分別測試 Intel 與 Apple Silicon 的參數選擇，以 Linux Release 範本載入 macOS 包的 PCK，使用 OpenGL 和 Vulkan。Apple Silicon 分支只替換處理器識別結果。沒有執行 macOS 二進位檔或 Metal。
- 三條路徑各測三檔、兩模式，核對內部及視窗解析度、批次目錄、偏好設定與 CSV／JSON 配對。404 筆幀間隔均可重算，18 輪皆排除在正式驗收之外。
- 另在兩種執行環境各跑一次 OpenGL 和 Vulkan 快測，四次都正常結束。Linux 範本的[時間步檢查](evidence/v102/clock.csv)在實際時間模式完成。指定 `--fixed-fps 30` 時正確判為無效，退出碼 5。
- Wine 回報 `CreateDispatcherQueueController` 錯誤 `0x80004001`，另有無法取得 SDR 白階的警告。Linux 無法取得 Windows 電源狀態，記為 unknown。原生環境需另驗。

## 畫面、武器和角色動作

- 用 Linux 的 Godot 4.8 編輯器載入兩版玩家包的 PCK，比對 [102 個畫面](evidence/v102/views.csv)。Vulkan 1920 × 1080 與 OpenGL 1280 × 720 各 51 個。1.0.2 的 51 張 Vulkan JPEG 與匯出前的截圖逐位元一致。跨版本逐張比對，Vulkan 有 4 張、OpenGL 有 4 張完全相同。雜湊不同只代表檔案有改變。[實際畫面](VISUALS.md#三檔畫質)另列出角色、武器和手部對照。
- [兩版同步影片](VISUALS.md#兩版動作對照)全長 31.7 秒，第一人稱 1,314 幀，旁觀畫面 588 幀。兩版的 [22 行第一人稱事件](evidence/v102/handling.txt)一致，包含後座力高峰、命中和彈量。旁觀鏡頭的三次射擊、兩次裝匣、每次結束的彈量與位置也一致。[影片檢查](evidence/v102/compare.txt)包含 H.264 和雙聲道 AAC 完整解碼、章節時間、音軌長度和兩側各 42 個時間點的亮度。
- 在兩版 PCK 上各取三種槍、三檔畫質、兩個換彈時刻，比對[拇指和食指](VISUALS.md#握住彈匣時的距離)。另有 [196 項場景檢查](evidence/v102/linux/presentation.txt)包含角色眼線、前臂動作、彈匣移動和槍口位置。取樣結果無法排除所有視角的局部穿插。

- [狙擊槍裝彈與切槍](evidence/v100/switch_path.gd)透過 InputMap，在換彈完成前兩步、前一步、剛完成、後一步、後兩步按 `2`，抽出手槍後再按 `1`。每種時序改變 8 次起始步數。兩個編輯器各自載入 1.0.2 的 PCK，固定 15／30／60／120 FPS，共 [320 組通過](evidence/v102/switch-path.jsonl)。提前切槍會中斷補彈，完成後才轉移彈藥，狙擊槍的總彈數保持 19。
- 另以[練習場腳本](evidence/v101/switch_rifle.gd)隔離敵方射擊，依照同樣的數字鍵與滾輪流程，在步槍換彈完成前後 5 個時間點操作。檢查手槍換彈中斷、彈藥總數及重生時取回步槍與初始彈量。Linux 和 Windows（Wine）編輯器載入相同發行 PCK，在固定 15／30／60／120 FPS 下，各跑 8 種起始步數，[320 組皆通過](evidence/v102/switch-rifle.jsonl)。這些測試不能排除未取樣時刻的問題。

### 射擊、移動追蹤與手套

Linux 與 Windows（Wine）編輯器各自載入同一份 Release PCK，重跑以下檢查。兩邊輸出的射擊與橫移 CSV 逐位元一致。[分項與 SHA-256](evidence/v102/probes.txt)

| 檢查 | 每個編輯器的數量 | 內容與判定 |
|---|---:|---|
| [瞄準、停步與首發](evidence/v10/sight_window.gd) | 59,904 發 | 8、16、28 m，和[舊版 CSV](evidence/v10/sight-window.csv)完全相同 |
| [連發後補射](evidence/v10/follow_up.gd) | 40,960 組 | AR-30、SR-5、P-12 的時機與分布，和[舊版 CSV](evidence/v10/follow-up.csv)完全相同 |
| [橫移頭部追蹤](evidence/v10/tracking.gd) | 34,560 筆 | [本版](evidence/v102/tracking.csv)與[前版](evidence/v10/tracking.csv)只有對準過去姿勢的紀錄不同，詳見下表 |
| [碰撞區控制組](evidence/v102/zone_tracking.py) | 每版 34,560 筆 | 兩版各跑三檔，兩平台的四份[結果](evidence/v102/tracking-zone.csv)完全相同 |
| [雙手與動作](evidence/v10/glove_path.gd) | 5,127 個姿勢 | 四種武器、一般與超寬視角。6,155,776 次三角形方向檢查，異常 0 次 |

兩個編輯器量得的手部最小深度相同。最近的樣本是中、高檔步槍換彈時的左手，距鏡頭約 65.26 mm，超過 23 mm 近裁切面。另以 Linux 專案逐格檢查[兩手換彈接觸](evidence/v102/reload-contacts.txt)。三種槍、三檔畫質，含手槍空匣的路徑，合計 1,314 個取樣，未檢出兩手三角形交叉。[檢查範圍與限制](VISUALS.md#如何檢查)

### 抵肩動作是否影響爆頭

測試讓 T 方目標向左或右橫移，使用三種速度、三種距離與三檔畫質。每種瞄準方式有 6,912 發步槍首發。原測試瞄準角色的頭部關節。1.0.2 的角色會把頭靠向槍托，關節在頭部膠囊內的位置也跟著改變。270 列分組資料中有 54 列不同，全部是對準過去一至三個物理步的位置。下表列出[各組爆頭次數](evidence/v102/tracking-comparison.csv)，其餘均為未命中。

| 瞄準的位置 | 1.0.1 頭部關節 | 1.0.2 頭部關節 | 兩版碰撞區中心 |
|---|---:|---:|---:|
| 當前位置 | 6,912 | 6,912 | 6,912 |
| 1 步前 | 6,879 | 6,891 | 6,900 |
| 2 步前 | 4,524 | 4,533 | 4,545 |
| 3 步前 | 2,613 | 2,595 | 2,556 |
| 從 2 步前位置與速度外推到現在 | 6,912 | 6,912 | 6,912 |

控制組只把瞄準點改為頭部碰撞區中心。兩版的結果相同，對準當前關節和外推位置也都命中，可排除這組測試中碰撞區或射擊規則不同。每個物理步為 1／60 秒，刻意採用舊位置只模擬跟槍落後，無法量出實際輸入延遲。

在專案根目錄執行下列命令可重跑一個版本的控制組。替換 Godot 4.8 編輯器和解壓後的 PCK 路徑。第二次換版時使用新的輸出檔名。

```shell
python3 docs/evidence/v102/zone_tracking.py godot /path/to/Saltwind.pck zone.csv
```

## 離線玩家操作

直接解壓正式玩家包。Windows 程式透過 Wine 執行，macOS 的 PCK 用 Linux Release 範本執行。每次使用獨立的使用者設定和 1280 × 720 視窗，初始畫質為低檔自動。從虛擬顯示器送入鍵盤與滑鼠事件，封鎖遊戲連外，音訊使用 Dummy。四場完整對戰加上一次狙擊槍操作都正常退出。[五次執行的檢查範圍](evidence/v102/input/players.csv)

| 執行環境與操作紀錄 | 陣營及對手 | 結算畫面，CT 比 T | 再戰計分板 |
|---|---|---|---|
| [Windows／Wine，OpenGL](evidence/v102/input/play-wgl.txt) | 死鬥 CT、中等 | [40 比 50](evidence/v102/input/play-wgl-result-01.png) | [十人](evidence/v102/input/play-wgl-ten-01.png) |
| [Windows／Wine，Vulkan](evidence/v102/input/play-wvk.txt) | 爆破 T、困難 | [5 比 0](evidence/v102/input/play-wvk-result-01.png) | [十人](evidence/v102/input/play-wvk-ten-01.png) |
| [Linux，OpenGL](evidence/v102/input/play-lgl.txt) | 爆破 CT、中等 | [0 比 5](evidence/v102/input/play-lgl-result-01.png) | [十人](evidence/v102/input/play-lgl-ten-01.png) |
| [Linux，Vulkan](evidence/v102/input/play-lvk.txt) | 死鬥 T、中等 | [50 比 34](evidence/v102/input/play-lvk-result-01.png) | [十人](evidence/v102/input/play-lvk-ten-01.png) |

- 五次都確認開鏡與退鏡、Tab 計分板、[切到其他視窗](evidence/v102/input/play-wgl-focusout.jpg)、[暫停十秒](evidence/v102/input/play-wvk-09_pause_10.png)、[繼續](evidence/v102/input/play-wgl-10_resume.png)和返回主選單。四場完整對戰都經過結算與再戰。操作腳本不會追蹤敵人瞄準，比分只用來確認結算狀態。
- Windows／Wine 的兩次切槍測試都先移到側邊掩體。步槍[瞄準](evidence/v102/input/play-wgl-04_ads.jpg)、短射後剩 26 發，換彈後回到 30 發。[另一輪](evidence/v102/input/snipe-wgl.txt)用 T 方 SR-5，確認[開鏡](evidence/v102/input/snipe-wgl-04_ads.jpg)、射後 4 發、[換彈](evidence/v102/input/snipe-wgl-reload.jpg)回到 5 發。這輪測到退出，沒有等到結算。
- 兩輪都在[手槍](evidence/v102/input/play-wgl-pistol.jpg)開一槍後按 R，換彈途中切換成[小刀](evidence/v102/input/play-wgl-swing.jpg)。用滾輪切回手槍仍有 11 發，再按 1 回到原本的主武器。

## 十人完整對局

使用 Godot 4.8 的 headless 模式，每秒固定 60 個物理步。兩模式、兩陣營和四級對手共 16 種組合，各跑 3 場。另跑 120 對交換陣營的難度測試，共 288 場。每場檢查角色人數、結算次數、回合數、比分、命中和爆頭。

| 執行環境 | 完成場數 | 物理步 | 射擊 | 命中 | 爆頭擊敗 | 出界回復 |
|---|---:|---:|---:|---:|---:|---:|
| [Linux](evidence/v102/matches-linux.jsonl) | [288](evidence/v102/matches-linux.txt) | 2,333,597 | 162,025 | 60,392 | 6,075 | 0 |
| [Windows／Wine](evidence/v102/matches-windows-wine.jsonl) | [288](evidence/v102/matches-windows-wine.txt) | 2,333,597 | 162,025 | 60,392 | 6,075 | 0 |

- [逐場比對](evidence/v102/match-comparison.txt)確認兩個編輯器的輸出檔案完全相同。略去隨版本和檔案內容而變的 `signature`，其餘欄位逐場都和 1.0.1 相同。
- 每個環境共 818 個爆破回合。A 點啟動 271 次、解除 100 次，B 點啟動 294 次、解除 106 次。合計啟動 565 次、解除 206 次。
- 每種模式各有三組相鄰難度對打。在這批種子中，難度較高的隊伍六組都取得 40／40 分。對戰結果顯示分級差距明顯，是否適合真人玩家仍需實玩。

### 連續 30 分鐘離線遊玩

使用低檔自動、1280 × 720、反恐方 CT、中等對手與步槍。封鎖遊戲對外連線，從桌面測試移動、開鏡、射擊、換彈與失焦暫停。繼續後才開始計算場內時間。跨過 30 分鐘後仍等到該場結算，再次確認再戰的計分板顯示十人。場內時間不含再戰操作。

下表記錄開局後約每分鐘一次的遊戲程序 RSS，包含軟體繪圖，單位為 MiB。場內最高值只反映取樣點。另用每次結算的 RSS 比較前後變化。

| 執行環境 | 場內時間 | 結算場數 | 場內首次／最高／最後 | 結算首次／最高／最後 | 紀錄 |
|---|---:|---:|---|---|---|
| Windows／Wine，Vulkan 死鬥 | 1,969.1 秒 | 11 | 897.6／967.2／952.8 | 903.2／963.3／950.9 | [操作](evidence/v102/input/soak-wv.txt) · [各場](evidence/v102/input/soak-wv.json) · [末場](evidence/v102/input/soak-wv-result-last.png) · [再戰](evidence/v102/input/soak-wv-ten-last.png) |
| Linux 載入 Mac PCK，OpenGL 爆破 | 1,969.9 秒 | 6 | 454.8／457.2／441.6 | 454.7／455.5／442.1 | [操作](evidence/v102/input/soak-lg.txt) · [各場](evidence/v102/input/soak-lg.json) · [末場](evidence/v102/input/soak-lg-result-last.png) · [再戰](evidence/v102/input/soak-lg-ten-last.png) |

兩組都能回到主選單並正常退出，退出碼 0。這些取樣不足以推斷長時間記憶體趨勢，原生驅動快取、顯示記憶體與熱降頻仍待實機驗證。

## 發行包實時效能

- 使用固定比例和實際時間，在同一台無實體 GPU 的 Linux 主機上交替執行兩個版本。Vulkan 與 OpenGL 都由 Mesa llvmpipe 軟體繪圖。兩版共 [324 輪、393,119 個採樣間隔](evidence/v102/FRAMES.md)。各版 150／162 輪達成場景、路線和負載條件，另 12 輪都是 1080p 高檔 OpenGL 未走到第 4 個路點，依規則回傳 5。這 24 輪仍然列入原始報表。
- 新版低檔 102 輪都走完路線，其中 52 輪的模擬速度接近 60 Hz。中、高檔沒有任何一輪接近 60 Hz。每秒物理步和畫面 FPS 分開計算。兩個平台都還沒有原生實機合格的結果。
- 低檔自動比例另外跑 24 輪一般死鬥和 [32 輪 Vulkan 對照](PERFORMANCE.md#vulkan-低檔自動複測)。各輪都依序從 75% 降到 67.5% 和 60%。Windows／Wine 與 Linux 各有 4／8 對是新版 FPS 較高。這些數字與正式固定比例的路線分開統計。
- 另針對首批低檔平均 FPS 中位數下降超過 10% 的四種組合，做 [16 對 Vulkan 固定比例複測](PERFORMANCE.md#低檔-vulkan-固定比例複測)。32 輪都完成。新版在 9 對的平均 FPS 較高，在 7 對較低。原生實機優先檢查低檔起始比例 75% 的死鬥。
- 在原始專案根目錄執行 `python3 docs/evidence/v102/summarize.py` 可分別核對主測與固定比例複測的原始間隔、設定和衍生 CSV。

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
2. **抵肩、落腳與爆頭**　從隊友側面觀察步槍和狙擊槍的眼線、握把和換匣時機，再看跑動、急停和斜坡轉身。再以步槍開鏡跟隨橫移的對手單點。留意橘色命中環、擊敗訊息和 Tab 的爆頭欄，分開記錄打到頭部和以爆頭擊敗。
3. **反應和戰術**　先在中等難度確認壓槍和點射節奏，再切困難或專家打爆破。分開記錄進攻和防守回合、哪段接敵最難還擊，以及難度是否來自射擊太準或隊伍被交叉火力夾擊。

### macOS 套件檢查

macOS 原生 `verify.sh package` 有 `lipo` 和 `codesign` 檢查。也可在解壓後的目錄執行下列命令。

```sh
lipo -archs Saltwind.app/Contents/MacOS/Saltwind
codesign --verify --deep --strict --verbose=2 Saltwind.app
spctl --assess --type execute --verbose Saltwind.app
```

前兩項驗證架構和簽章完整性。第三項查詢系統的執行政策。正式分發前，還需要使用有效的 Developer ID 憑證簽署、向 Apple 公證、附加票證，再從乾淨的 Mac 重新下載啟動。
