<img src="assets/ui/icon.svg" width="84" height="84" align="right" alt="SaltWind 標誌">

# SaltWind

[English](README.md) · 繁體中文

《SaltWind》是 [ZnPlay](https://github.com/ZnPlay) 與 AI 共同開發的單機第一人稱射擊遊戲。你可以和四名電腦隊友並肩作戰，也可以在「對戰設定」關閉「AI 隊友」，獨自在白井市集挑戰五名對手。雙方的電腦角色都會採用你選的難度。

**Windows 與 macOS** · **繁體中文介面** · **鍵盤與滑鼠**

## 下載 v1.3.2

將 ZIP 完整解壓到新資料夾，就能離線遊玩。玩家包已包含遊戲引擎。

| 下載 | 系統 | 啟動方式 |
|---|---|---|
| [Windows x64 · 73.0 MB](https://github.com/ZnPlay/SaltWind/releases/download/v1.3.2/SaltWind-Windows-x64.zip) | Windows 10 或 11 | 雙擊 `SaltWind.exe`，讓 `SaltWind.pck` 留在同一個資料夾。 |
| [macOS Universal 2 · 94.3 MB](https://github.com/ZnPlay/SaltWind/releases/download/v1.3.2/SaltWind-macOS-Universal.zip) | macOS 13 以上，Apple Silicon 與 Intel | 開啟 `SaltWind.app`。 |

[SHA-256 校驗碼](https://github.com/ZnPlay/SaltWind/releases/download/v1.3.2/SHA256SUMS.txt) · [發行說明](https://github.com/ZnPlay/SaltWind/releases/tag/v1.3.2) · [原始碼](#從原始碼啟動)

Windows 執行檔尚未簽署。macOS 應用程式採用 ad hoc 簽章，尚未經 Apple 公證。若系統阻擋啟動，也可以[用 Godot 開啟專案](#從原始碼啟動)。

## 第一次遊玩

1. 點選「開始對戰」。在「對戰設定」選擇「團隊死鬥」、「爆破模式」或「人質救援」，再選擇陣營。初次遊玩建議先試「團隊死鬥」和「反恐方 CT」，按面板右下角的「開始」即可進場。
2. 在三秒倒數期間按 **1** 選 AR-30 步槍，或按 **2** 選配備 10× 瞄準鏡的 SR-5 狙擊槍。每回合開始或重生前都可以重新選槍。
3. 雷達上的金色箭頭代表你，圓點代表隊友。淺棕色區域是可進入的建築，邊緣的開口代表門，階梯標記代表有二樓。雷達下方會顯示所在區域。

### 白井市集怎麼走

三種模式共用 **24 棟可進入建築**，其中 **9 棟有二樓**，每棟至少有兩個臨街出入口。找找條紋遮陽棚或上色的門框。走進香料商行，繞過結帳櫃檯就能進入員工休息室。穿過民宅時，餐桌與廚房中間可以通往另一條街。沙灣診所則有掛號處、診療室和樓上病房。

- **團隊死鬥**　穿越室內可以避開長街上的火線，離開前記得留意另一側出入口。
- **爆破模式**　六個可能的炸彈點附近都有室內窗口，可以觀察區內部分位置。站起來觀察，蹲下就能利用窗台遮蔽。
- **人質救援**　人質會出現在 14 棟建築的 23 個室內位置之一。先看 HUD 的樓層提示，再選擇進入路線。

### 選擇難度

難度從左至右依序提升。地圖名稱旁的按鈕可以開關「AI 隊友」。雙方的生命值與武器規則相同。

| 難度 | 對局特性 |
|---|---|
| 簡單 | 反應較慢，瞄準誤差較大，較快忘記上次看見敵人的位置。 |
| 中等 | 射擊與壓槍更穩定。 |
| 困難 | 隊員會通報敵情、分路包抄，並預判移動目標。 |
| 專家 | 利用室內側翼與窗口監視目標，適時增援。 |
| 權威 | 反應最快，聽聲辨位和壓槍最準，會分守入口、相互掩護與預判撤離路線。 |

牆壁會降低 AI 聽聲辨位的能力。聲音或隊友通報能引導 AI 轉向搜索，開火仍需要目視接敵。

### 勝利條件

| 模式 | 勝利條件 |
|---|---|
| **團隊死鬥** | 先得 50 分或八分鐘結束時領先的隊伍獲勝，同分和局。每擊敗一人得 1 分，出局三秒後重生。 |
| **爆破模式** | 先贏五回合的隊伍獲勝，每回合一命。每回合從北面三個 A 點和南面三個 B 點各抽一處。倒數時先看雷達確認位置。 |
| **人質救援** | 先贏五回合，每回合一命。CT 要在三分鐘內救出人質，時間到由 T 獲勝。任一方殲滅對手也能獲勝。 |

人質每回合都在室內等候。**反恐方（CT）** 跟著 **H** 找到畫面上標示的建築和樓層，靠近至 1.65 公尺內，確認中間沒有障礙，停下並按住 **E** 兩秒。背起人質後，所有移動速度都會減半，包含衝刺與蹲走。回到東側 CT 起點的 **＋** 撤離圈（半徑 4 公尺）即可獲勝。救援者陣亡時，人質會回到原本的室內位置。

**雙方都要保護人質。** 人質每回合有 100 HP。等待救援及護送途中都可能中槍或被刀擊傷，救援者陣亡後人質的剩餘血量不變。造成致命一擊的陣營輸掉該回合，AI 誤擊也適用。若與撤離同時發生，優先判定人質死亡。

爆破開始後，**恐怖方（T）** 要在 **3 分鐘** 內進入任一目標圈，在想放置炸彈的位置站穩，按住 **E** 三秒安裝。裝設完成後，**反恐方（CT）** 有 **30 秒** 解除炸彈。跟著標記找到炸彈，走到距離炸彈 1.6 公尺內，按住 **E** 五秒。只有炸彈倒數歸零才會引爆。反恐方全員出局時，回合直接結束，不會爆炸。

腰射適合近距離交戰，開鏡射擊最準。單發上跳幅度由大到小是 SR-5、P-12、AR-30。步槍連射時可以改用短點射控制槍口。

每次開槍後都能聽見短促的破空聲。室內反射較快，戶外回音較長。別人的子彈從身旁掠過時，會從最靠近你的方向傳來一聲脆響。只有在爆破模式成功解除炸彈，才會播放拆彈完成音效。

### 預設操作

| 功能 | 按鍵 |
|---|---|
| 移動、轉向 | W A S D、滑鼠 |
| 衝刺、慢走、蹲下、跳躍 | W + Shift、按住 Ctrl、按住 C、Space |
| 射擊或揮刀、換彈 | 左鍵、R |
| 開鏡瞄準 | 按住滑鼠右鍵，可在設定裡改成按一下切換 |
| 交戰時切換主武器、手槍、小刀 | 1、2、3 或滑鼠滾輪 |
| 交換武器或補充備彈 | 靠近並面向裝備，停下來按住 F |
| 救援人質、安裝或解除炸彈 | 按住 E |
| 爆破或人質救援出局後切換觀戰隊友 | 左、右方向鍵 |
| 計分板、暫停 | 按住 Tab、Esc |

雙方掉落的武器都會保留 **60 秒**，新回合開始時全部清除。撿不同型號的主武器需要 **三秒**，新槍會保留原本的彈匣餘量和備彈。若地上的槍與自己同型號，按住 **F** 五秒可補充備彈。要補手槍子彈，先切到手槍。

### 畫質與啟動問題

文書機或內顯建議先用「低」畫質和「自動」解析度。低畫質會依流暢度調整 3D 解析度，文字和準星仍維持清晰。中畫質在畫面邊緣加入少量風沙，並啟用近景動態陰影。開鏡時，飄浮的沙塵會淡出。高畫質再增加裝備細節、陰影距離與 2× MSAA。三檔的遊戲規則和命中判定都相同。

- 若預設模式無法啟動，Windows 可以試 `Compatibility.cmd`，macOS 可以試 `Compatibility.command`。兩者都會改用 OpenGL。
- 主選單的「設定」分成「操作與畫面」、「按鍵配置」和「開鏡瞄準」。調整後按右下角的「套用設定」。
- `settings.json` 和 `logs/godot.log` 在 Windows 的 `%APPDATA%\Godot\app_userdata\SaltWind\` 或 macOS 的 `~/Library/Application Support/Godot/app_userdata/SaltWind/`。
- 初次遊玩預設為按住開鏡、開鏡靈敏度 70%、滑鼠靈敏度 0.120、主音量 50%。升級會保留已儲存的選項。若想重設全部操作與畫面設定，請按「恢復預設」再按「套用設定」。

## 從原始碼啟動

安裝 [Godot 4.8 stable Standard](https://godotengine.org/download/archive/4.8-stable/)。可以直接下載[最新原始碼 ZIP](https://github.com/ZnPlay/SaltWind/archive/refs/heads/main.zip)，或使用淺層複製，省去下載歷史玩家包的時間。

```sh
git clone --depth 1 https://github.com/ZnPlay/SaltWind.git
cd SaltWind
godot --headless --path . --import
godot --path .
```

也可以用編輯器匯入 [project.godot](project.godot)，等資源匯入完成後按 **F5**。地圖、烘焙光照、模型、字型和音效都已隨專案附上。

### 測試與建置

使用 Python 3.9 以上與官方 Godot 4.8 Standard 編輯器。建置玩家包另需安裝同版 Export Templates。以下指令都在專案根目錄執行。若終端機找不到 `godot`，請先將環境變數 `GODOT_BIN` 設為編輯器執行檔的完整路徑。

| 工作 | Windows PowerShell | macOS 或 Linux |
|---|---|---|
| 匯入並執行回歸測試 | `.\tools\verify.ps1 test` | `bash tools/verify.sh test` |
| 匯出與打包雙平台版本 | `.\tools\verify.ps1 build` | `bash tools/verify.sh build` |
| 建立原始碼 ZIP | `.\tools\verify.ps1 source` | `bash tools/verify.sh source` |

使用 `all` 可依序測試和建置。輸出位於 `build/`，測試紀錄位於 `build/reports/`。在 Windows 建置時，腳本會保留 `build/macos/SaltWind.zip`。請將兩個平台的原始匯出檔放到 macOS 或 Linux 的相同路徑，再執行 `package`，以保留 macOS 玩家包的 Unix 執行權限。

若要進一步檢查對戰平衡，可執行 `python3 tools/matches.py --workers 4 --resume`。[對戰測試程式](tools/matches.py)會跑完 570 場對局，每種模式各 190 場，包含 30 場同級對戰及 80 組固定亂數種子、相鄰難度互換陣營的對戰。結果存入 `build/reports/matches/`。

### GitHub Actions

在 `main` 手動執行 [Build and release SaltWind](https://github.com/ZnPlay/SaltWind/actions/workflows/release.yml) 可產生試玩包。`SaltWind-players` 會保留兩個平台的 ZIP 與 `SHA256SUMS.txt` 七天。手動執行不會變更 Release 或 Tag。

正式發布時，更新 `project.godot` 與兩個匯出設定的版本號、操作說明和報告連結，再推送同版號的 `vX.Y.Z` Tag。流程會執行回歸測試、比對遊戲資料，並在 Windows x64、Apple Silicon 與 Intel Mac 以無畫面模式啟動遊戲。發布後會匿名下載三個附件，與已測試的檔案比對。全部相符後才清理舊版，保留最新兩個正式版的 Release 與 Tag。

若要重新驗證已發布的版本，在 [Check SaltWind players](https://github.com/ZnPlay/SaltWind/actions/workflows/players.yml) 輸入 Tag，即可檢查下載、校驗碼、macOS 簽章與主場景載入。

### 效能測試

Windows 與 macOS 的低、中、高畫質仍待原生實機驗證。測試時請接上電源，讓遊戲保持在前景。完成建置後，在 Windows 執行 `.\tools\benchmark.ps1 -Matrix`，在 macOS 執行 `bash tools/benchmark.sh matrix`。三種模式、三檔畫質各跑三次，共 27 場，腳本會列出報表目錄。可用 [check_frames.py](tools/check_frames.py) 依效能報告中的硬體門檻核對結果。

### 最近兩版開發報告

下列連結會開啟對應版本的原始報告。

| 版本 | 開發與驗證 | 遊戲與畫面 |
|---|---|---|
| [v1.3.2](https://github.com/ZnPlay/SaltWind/releases/tag/v1.3.2) | [更新紀錄](https://github.com/ZnPlay/SaltWind/blob/f8fc174a29fe2aacde0ccd3b7017313ccc669362/players/v1.3.2/REPORT.md#更新紀錄) · [測試](https://github.com/ZnPlay/SaltWind/blob/f8fc174a29fe2aacde0ccd3b7017313ccc669362/players/v1.3.2/REPORT.md#回歸測試) · [效能](https://github.com/ZnPlay/SaltWind/blob/f8fc174a29fe2aacde0ccd3b7017313ccc669362/players/v1.3.2/REPORT.md#效能) | [對戰平衡](https://github.com/ZnPlay/SaltWind/blob/f8fc174a29fe2aacde0ccd3b7017313ccc669362/players/v1.3.2/REPORT.md#對戰平衡) · [畫面與音效](https://github.com/ZnPlay/SaltWind/blob/f8fc174a29fe2aacde0ccd3b7017313ccc669362/players/v1.3.2/REPORT.md#畫面與音效) |
| [v1.3.1](https://github.com/ZnPlay/SaltWind/releases/tag/v1.3.1) | [更新紀錄](https://github.com/ZnPlay/SaltWind/blob/fd8c55e130c42c5c3444c20b5cb066030cb72285/players/v1.3.1/REPORT.md#更新紀錄) · [測試](https://github.com/ZnPlay/SaltWind/blob/fd8c55e130c42c5c3444c20b5cb066030cb72285/players/v1.3.1/REPORT.md#回歸測試) · [效能](https://github.com/ZnPlay/SaltWind/blob/fd8c55e130c42c5c3444c20b5cb066030cb72285/players/v1.3.1/REPORT.md#效能) | [對戰平衡](https://github.com/ZnPlay/SaltWind/blob/fd8c55e130c42c5c3444c20b5cb066030cb72285/players/v1.3.1/REPORT.md#對戰平衡) · [畫面與音效](https://github.com/ZnPlay/SaltWind/blob/fd8c55e130c42c5c3444c20b5cb066030cb72285/players/v1.3.1/REPORT.md#畫面與音效) |

[素材重建說明](docs/ART.md) · [素材來源](assets/SOURCES.csv) · [第三方授權](assets/licenses/)
