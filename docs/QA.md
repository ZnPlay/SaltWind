# 《鹽風》1.0.1　驗證紀錄

[啟動與操作](../README.md) · [新版手部](HANDS.md) · [效能數據與實機門檻](PERFORMANCE.md) · [版本進度](PROGRESS.md) · [1.0.0 完整紀錄](V100-QA.md)

這次著重於第一人稱換彈、握姿、開鏡與操作裝置，以及更新後的效能。測試主機為 Linux x86_64，沒有實體 GPU。Windows 編輯器與遊戲透過 Wine 10 執行。macOS 檢查匯出包，並用相同版本的 Linux Release 範本執行包內遊戲資料。**兩平台的低、中、高檔皆待原生實機驗收。**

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
| Linux 4.8 Standard，headless | 20 組、785 項全部通過 | [逐項日誌](evidence/v101/linux) |
| Windows 4.8 Standard，Wine 10、headless | 20 組、785 項全部通過 | [逐項日誌](evidence/v101/win-wine) |
| Python 標準函式庫 | 5 組通過。包含錯誤硬體、重複幀資料、錯誤時間步與超標案例 | [測試程式](../tests/test_frames.py) |

[逐組核對](evidence/v101/checks.txt)確認兩個編輯器每組的檢查名稱和順序一致。兩邊另有 4 組故意觸發失敗、空組、無效參數與逾時，分別回傳 1、3、2、124，均符合預期且未計入 785 項。

- 30／60／120 FPS 上限跑相同 300 個物理步，兩邊六次位移都是 27.500050 m。阻擋測試每邊 1,824 次，最慢 175 tick，停滯重試 0 次。連續 20 次離開對戰回主選單，節點數維持 23。
- 每邊包含 41 項爆頭、38 項 ADS、116 項手勢、136 項場景與動作、61 項戰術和 28 項效能設定測試。低檔涵蓋單一尖峰、穩定 30 Hz、不足時降檔、負載下降後分段復原與暫停重設。

## 匯出與啟動器檢查

**分發狀態**　v1.0.1 的兩個 ZIP 為公開測試包，Windows 未簽署，Mac 只有 ad hoc 簽章，尚未完成 Developer ID 簽署和 Apple 公證。亦可使用[原始專案及本機建置腳本](../README.md#從原始碼啟動與重建)。

使用相同的乾淨來源和 Godot 4.8.stable.official.6b1d9928d 官方 Standard Export Templates。Windows 包含 18 個檔案，macOS 包含 22 個。驗證 ZIP 的 CRC、路徑、執行權限、每個解壓檔的雜湊和 PCK 內 277 個項目的長度與摘要。

兩包的 PCK 完全一致。與 1.0.0 對照，268 項內容相同，異動僅有三檔的左右手網格、`field_view.gdc`、`field_hand.gdc` 和 `project.binary`。地圖、槍械數值、判定與 Bot 邏輯未變。

| 檔案 | SHA-256 |
|---|---|
| [Windows x64](https://raw.githubusercontent.com/ZnPlay/saltwind/v1.0.1/players/Saltwind-Windows-x64.zip) | `9589427d74552d4ac9d87ced29e047d729bbb324761bee60ac7e04717e2ce894` |
| [macOS Universal 2](https://raw.githubusercontent.com/ZnPlay/saltwind/v1.0.1/players/Saltwind-macOS-Universal.zip) | `b3adf085b55009b0aff5c8df1768092d75cb328ae0b2ad986443a1d615d656e0` |
| 兩平台的 `Saltwind.pck` | `25c5a2b0574e77c7e9b98418585a70349f752a397ead563c6cd517c7db99f599` |

- [封裝檢查](evidence/v101/packages/packages.txt) · [執行檔相依項](evidence/v101/packages/deps.txt) · [PCK 項目表](evidence/v101/packages/pck-files.txt)。Windows 檢查 x64 PE、直接匯入和獨立 PCK。macOS 檢查最低 OS 版本、雙架構 Mach-O、CodeResources 與 ad hoc CodeDirectory 的 SHA-1 及 SHA-256。arm64 包含 17,049 頁，x86_64 包含 18,917 頁。Linux 端逐頁驗證，不代表通過 Gatekeeper。

## 畫面、武器和角色動作

- [手部模型與姿勢](HANDS.md)分開記錄離線幾何取樣和實際載入網格後的引擎檢查。步槍及狙擊槍托持、手槍雙手握姿、槍栓捏握、揮刀及按鍵定位均納入。
- [狙擊槍裝彈與切槍](evidence/v100/switch_path.gd)透過 InputMap，在換彈完成前兩步、前一步、剛完成、後一步、後兩步按 `2`，抽出手槍後再按 `1`。每種時序改變 8 次起始步數。兩個編輯器各自載入 1.0.1 的 PCK，固定 15／30／60／120 FPS，共 [320 組通過](evidence/v101/switch-path.jsonl)。提前切槍會中斷補彈，完成後才轉移彈藥，狙擊槍的總彈數保持 19。

### 射擊、移動追蹤與手套

Linux 與 Windows（Wine）兩個編輯器各自載入相同的 Release PCK，重跑下表。前三組輸出逐位元比對 0.10.0 的 CSV，兩邊均一致。檢查分項與 SHA-256 可見[量測摘要](evidence/v101/probes.txt)。

| 檢查 | 每個編輯器的數量 | 內容與判定 |
|---|---:|---|
| [瞄準、停步與首發](evidence/v10/sight_window.gd) | 59,904 發 | 8、16、28 m，[舊版 CSV](evidence/v10/sight-window.csv) 全部相同 |
| [連發後補射](evidence/v10/follow_up.gd) | 40,960 組 | AR-30、SR-5、P-12 的時機與分布，[舊版 CSV](evidence/v10/follow-up.csv) 全部相同 |
| [橫移頭部追蹤](evidence/v10/tracking.gd) | 34,560 筆 | 三檔合計，使用動態關節和實際命中區，[舊版 CSV](evidence/v10/tracking.csv) 全部相同 |
| [雙手與動作](evidence/v10/glove_path.gd) | 5,127 個姿勢，5,771,040 個三角形 | 三檔、四種武器、一般與超寬視角，異常數為 0 |

逐個編輯器比對，兩邊量得的手部最小深度一致。最近的樣本是低檔步槍換彈時的左手，距鏡頭約 59.68 mm，超過 23 mm 近裁切面。原生顯示、輸入延遲與真人手感另驗。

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
