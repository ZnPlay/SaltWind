# 《鹽風》1.0.2　握姿與人物比例

[**左右同步對照影片**　31.7 秒](https://raw.githubusercontent.com/ZnPlay/SaltWind/v1.0.2/docs/evidence/v102/compare.mp4) · [**完整第一人稱畫面**　21.9 秒](https://raw.githubusercontent.com/ZnPlay/SaltWind/v1.0.2/docs/evidence/v102/handling.mp4) · [三檔畫質](#三檔畫質) · [新標誌](#鹽晶與風)

## 兩版動作對照

左邊為 1.0.1，右邊為 1.0.2。兩版使用相同的輸入順序和相機位置。若要看完整的 HUD 和左右邊緣，請選上方的第一人稱影片。

| 從這裡開始 | 可以留意的地方 |
|---|---|
| 0:00.0、0:04.3 | AR-30 托持與換彈。切到 P-12 後，拇指與食指夾住底板，接著左手移到套筒。 |
| 0:08.2、0:09.7 | 刀柄的握位、另一隻手的避讓。切換 SR-5，開鏡射擊後右手離開握把拉槍機。 |
| 0:15.1、0:20.3 | 在陶窯廣場蹲下操作裝置，手腕抬起，食指從按鍵上鬆開。起身後瞄準射擊。 |
| 0:21.9 | 從 T 方角色斜前方看換彈。注意右眼靠近瞄具、左手離開護木、彈匣離開機匣的順序。 |
| 0:25.9、0:28.5 | CT 的狙擊槍有獨立的槍托和鏡身。蹲下時看槍與眼睛的相對高度，最後看手槍換匣。 |

**7.90 秒　P-12**　左手移到槍身上方。觀察手指與套筒的接觸處，以及手腕如何銜接前臂。

![手槍換彈的兩版對照](evidence/v102/compare-pistol.jpg)

**28.07 秒　SR-5**　瞄準時視線沿著鏡身，槍托靠近肩膀，屈膝時腰部下沉，上身維持原本比例。

![同一角色持狙擊槍蹲下的兩版對照](evidence/v102/compare-operator.jpg)

影片由 Godot 4.8 讀取兩版正式玩家包的 PCK，在高檔、Compatibility 模式下擷取。前段使用[第一人稱腳本](evidence/v10/handling.gd)，關閉 Bot 決策並保留射擊、裝填與裝置狀態。後段為[旁觀鏡頭](evidence/v102/observer.gd)，讓一名角色在地圖中依序移動、瞄準、射擊和換姿，沒有額外 AI 或傷害結算。每段都按 60 Hz 物理步錄影，只使用新版聲音。固定速度播放無法反映即時效能。[第一人稱事件](evidence/v102/handling.txt) · [對照時間與來源](evidence/v102/compare.txt)

### 自行錄製旁觀畫面

在專案根目錄以 Godot 4.8 Standard 執行，將 `/path/to/Saltwind.pck` 換為解壓後的路徑。每版使用不同的 AVI 檔名。這支檢查腳本同時支援兩版，無須在遊戲中開啟任何隱藏選項。

```shell
godot --main-pack /path/to/Saltwind.pck --rendering-method gl_compatibility --resolution 1280x720 --write-movie observer.avi --fixed-fps 60 --disable-vsync --script "$PWD/docs/evidence/v102/observer.gd"
```

## 畫面參考

從官方 Steam 商店取得兩款遊戲的宣傳截圖和影片，分開檢視第一人稱視角、旁觀角度和角色動作。片段時間為影片起點起算的約略秒數。宣傳片也有特寫與運鏡，無法由此推定遊戲內的精確尺寸、FOV、IK 或動畫參數。參考圖、影片及其他遊戲的模型、貼圖和標誌均未打包。

| 畫面 | 看得到的動作與構圖 | 1.0.1 同類畫面需要處理的問題 |
|---|---|---|
| PUBG [水邊持槍][p7]、[街道射擊][p10] | 腰射時機匣從右下延伸，手掌多半被護木遮住。左腕和袖子跟著支撐手從畫面下緣進入。 | 袖筒斜越左下方，視覺重心落在前臂。拇指顯得又直又長。 |
| PUBG [掩體後的側面][p9]、[F2P Launch_Gameplay Trailer](https://store.steampowered.com/app/578080/) 約 37、65、73 秒 | 托持手指依次扣住前端，後手掌根包住握把。收槍與瞄準的眼線有明顯差異。 | 換彈時從側面能看出後手指腹沒有貼實。角色的下巴與瞄具高度差距大。 |
| Rainbow Six Siege [換彈][r3]、[雙手互動][r5]、[部署][r9] | 拇指與食指從不同方向夾住道具。手背到腕部有張力變化，指節、掌根與袖口的寬度不同。 | 持刀和操作裝置時，護腕像直筒。指節裝飾過於規則，手腕轉向和掌根的銜接明顯。 |
| Rainbow Six Siege [腰射][r6]、[瞄準][r7]、[Y11S4 Launch Trailer](https://store.steampowered.com/app/359550/) 約 35、37、45、61 秒 | 瞄具開口、導軌和機匣有不同厚度。從側後方看，肩膀轉向槍身，手肘下沉，裝備貼著軀幹。 | 槍械邊緣與金屬磨痕強度相近。人物站姿過直，背心與裝備輪廓像疊起的方塊。 |

[p7]: https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/578080/dfbecb503265d4ba705f7ffb60eff2460c936d70/ss_dfbecb503265d4ba705f7ffb60eff2460c936d70.1920x1080.jpg?t=1796284799
[p9]: https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/578080/9effed8d0922ade3f36b3c2a56f2947189109d4f/ss_9effed8d0922ade3f36b3c2a56f2947189109d4f.1920x1080.jpg?t=1796284799
[p10]: https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/578080/1ab55ce84484630645bdb49b383ebaee5412391b/ss_1ab55ce84484630645bdb49b383ebaee5412391b.1920x1080.jpg?t=1796284799
[r3]: https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/359550/707f4f200fe1b17ffc10dc16f9d5388ba5788645/ss_707f4f200fe1b17ffc10dc16f9d5388ba5788645.1920x1080.jpg?t=1797341176
[r5]: https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/359550/517198b7a8008635b6127d64e141b509719ff510/ss_517198b7a8008635b6127d64e141b509719ff510.1920x1080.jpg?t=1797341176
[r6]: https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/359550/b7b0b9c3c391234d1e5a0d63059ea65713d45265/ss_b7b0b9c3c391234d1e5a0d63059ea65713d45265.1920x1080.jpg?t=1797341176
[r7]: https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/359550/ed7031c3a2f3f58a8db6f3c79bead8de3f1cad2f/ss_ed7031c3a2f3f58a8db6f3c79bead8de3f1cad2f.1920x1080.jpg?t=1797341176
[r9]: https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/359550/bd6b6c1ae7a684774979a0a3ef972f89ef3279b6/ss_bd6b6c1ae7a684774979a0a3ef972f89ef3279b6.1920x1080.jpg?t=1797341176

## 第一人稱

右臂的肘點由肩膀、手腕與手掌方向求出，左臂跟著各武器的支撐點轉向。手腕到手肘長度維持 30 公分。上臂以 32.5 公分作軟限制，讓手掌先貼近道具，腕關節彎曲限制在 30 度以內。每隻手仍只有四個變形通道。換彈時，手槍底板和步槍拉柄分別混合出不同的指形。

手槍換彈先由拇指與食指夾住底板，插入新彈匣後將套筒轉向左手。右手食指在換彈期間離開扳機。步槍以兩指拉柄，狙擊槍則以拇指、食指、中指持住槍機。刀柄與手套外層使用不同材質，揮刀時另一隻手向外轉。

護木孔用外緣、斜面與凹槽表面組成，省去每個開孔內看不見的盒面。瞄具外框向上收窄，狙擊鏡有弧形鏡片。金屬磨耗集中在邊緣，沿用單一不透明材質與既有取樣。沒有新增第二台相機或即時反射。

### 握住彈匣時的距離

1.0.1 的手槍換彈用了較寬的握姿。從側面能看到彈匣底板和指尖間的空隙。改成兩指夾握後，以 Godot 4.8 分別載入兩版玩家包的 PCK，從手套的實際形變網格取樣。以下是高檔換彈進度約 22% 時，各指末節取樣頂點到彈匣表面的最短距離，單位為 mm。

| 武器 | 1.0.1 食指 | 1.0.2 食指 | 1.0.1 拇指 | 1.0.2 拇指 |
|---|---:|---:|---:|---:|
| AR-30 | 1.186 | 0.028 | 0.050 | 0.050 |
| SR-5 | 13.182 | 0.988 | 0.001 | 0.019 |
| P-12 | 16.436 | 0.050 | 11.630 | 0.015 |

[全部 36 筆資料](evidence/v102/magazine-fit.csv)也包含低、中檔及約 63% 時的插匣姿勢。時間點取最接近的物理步。新版在這兩個時間點，三種槍的食指和拇指都有頂點距彈匣表面不到 1 mm。這是最小距離，無法說明接觸面積、穿透深度或手掌受力。各檔網格密度不同，應在相同畫質下比較。

使用 Godot 4.8 Standard 編輯器執行[量測腳本](evidence/v102/magazine_fit.gd)，將參數換成解壓後的實際路徑。可用同一支腳本檢查兩個版本。

```shell
godot --headless --main-pack /path/to/Saltwind.pck --fixed-fps 60 --script "$PWD/docs/evidence/v102/magazine_fit.gd"
```

### 如何檢查

在已由 Godot 4.8 匯入的專案根目錄執行下列命令。前兩項會檢查表面接觸與動作，第三項會逐格比對兩手的三角形，耗時較久。

```shell
godot --headless --fixed-fps 60 --script res://tests/run.gd -- --suite=gloves --seed=42001
godot --headless --script res://docs/evidence/v10/glove_path.gd
godot --headless --script res://docs/evidence/v102/reload_contacts.gd
```

- `gloves` 按手套裁片找出各指末節，用每軸正負 2 mm 的短線段檢查是否觸及指定表面。套筒另設內縮 4 mm 的排除區，避免手指穿入套筒內部也被當成接觸。
- [`glove_path`](evidence/v102/glove-path.txt) 比對各姿勢的三角形方向、法線與鏡頭距離，涵蓋 16∶9 與 3440 × 1440 視野。
- [`reload_contacts`](evidence/v102/reload-contacts.txt) 涵蓋步槍、狙擊槍與手槍，手槍另測空匣時停在後方的套筒。按每秒 60 次的物理更新檢查兩手邊線是否與另一隻手的三角形相交。這項檢查無法排除所有布料、武器與動畫插值間的局部穿插。

## 第三人稱

從角色右眼沿著槍身看，瞄準時應該看得到目標。1.0.1 把槍掛在固定的肩高，瞄準時眼睛經常高於瞄具。新動作抬槍時轉肩、收下巴，以慣用眼在瞄具平面上的投影調整槍位。走動時放低槍口。蹲下時腰部下沉，保留頭、手和槍的尺寸。命中判定仍採用原本的頭部與身體膠囊。

兩隊各有一張使用 13 根骨骼的連續角色網格。支撐臂的袖子從肩頭延伸至手腕，沿著袖長逐段混合軀幹、雙臂和支撐手的旋轉。臂章沿布面分段，和袖子使用相同權重。胸甲收窄肩側，背包上緣收進肩帶下方。CT 的面罩接進領口，T 的頭巾和面罩分開包覆，眼皮在眼角相接。

四種武器各有第三人稱模型。擊發特效位置依照各自的槍管長度設定。AR-30、SR-5 與 P-12 的彈匣和槍身共用一張網格。離線生成器在 UV2 的 X 分量標記彈匣頂點，遊戲只在位移改變時更新該角色的 `magazine_shift`。抽出與插回的時機和第一人稱共用。第三人稱簡化了手指動作與舊彈匣的交替，手掌會在接觸期間帶著彈匣移動。

| 近景的三角形數 | 低 | 中 | 高 |
|---|---:|---:|---:|
| 單隻第一人稱手套 | 1,744 | 6,976 | 8,768 |
| CT 全身，不含武器 | 7,754 | 12,700 | 18,080 |
| T 全身，不含武器 | 7,674 | 13,164 | 17,968 |

表中是建置時的近景幾何量。四種第三人稱武器的三角形數分別是 AR-30 896、SR-5 1,248、P-12 252、K-1 96。兩隊角色各有 4 至 5 層較遠的 LOD，模型簡化程度隨畫面上的尺寸改變。幀時間和原生硬體的測試狀態另見[效能報告](PERFORMANCE.md)。

### 重跑姿勢檢查

```shell
godot --headless --fixed-fps 60 --script res://tests/run.gd -- --suite=presentation --seed=42001
```

檢查兩隊站姿、蹲姿與俯仰角 −0.26、0、0.26 弧度。三種槍的瞄準姿勢要求眼睛和瞄具軸線相距小於 5 mm，槍口特效和模型前端的縱向差距小於 3 mm。每個換彈更新步都檢查支撐臂旋轉。換彈進度 22% 至 64% 之間，支撐手定位點相對彈匣底板的漂移要小於 0.1 mm。此數值衡量骨架跟隨精度，手套表面的抓握外觀另以不同角度檢查。切槍和重生都須把彈匣復位。

## 三檔畫質

以下都是 1.0.2 的遊戲截圖，以相同的 Mobile renderer、1920 × 1080 視窗和鏡位擷取。點擊圖片放大，可比對拇指與腕口輪廓、制服、遮陽棚和陰影。畫質選項改變繪製細節，手部接觸、換彈節奏、Bot 人數和頭部判定相同。

| 畫質 | 腰射 | 步槍換彈 | 兩隊人物 |
|---|---|---|---|
| 低 | ![低檔托持](evidence/v102/mobile-low-hip.jpg) | ![低檔步槍換彈](evidence/v102/mobile-low-magazine.jpg) | ![低檔 CT 和 T](evidence/v102/mobile-low-operators.jpg) |
| 中 | ![中檔托持](evidence/v102/mobile-medium-hip.jpg) | ![中檔步槍換彈](evidence/v102/mobile-medium-magazine.jpg) | ![中檔 CT 和 T](evidence/v102/mobile-medium-operators.jpg) |
| 高 | ![高檔托持](evidence/v102/mobile-high-hip.jpg) | ![高檔步槍換彈](evidence/v102/mobile-high-magazine.jpg) | ![高檔 CT 和 T](evidence/v102/mobile-high-operators.jpg) |

| 動作 | 1.0.1 | 1.0.2 |
|---|---|---|
| 步槍 | ![1.0.1 步槍](evidence/v101/mobile-high-hip.jpg) | ![1.0.2 步槍](evidence/v102/mobile-high-hip.jpg) |
| 換彈 | ![1.0.1 換彈](evidence/v101/mobile-high-magazine.jpg) | ![1.0.2 換彈](evidence/v102/mobile-high-magazine.jpg) |
| 手槍 | ![1.0.1 手槍](evidence/v102/before/mobile-high-pistol.jpg) | ![1.0.2 手槍](evidence/v102/mobile-high-pistol.jpg) |
| 狙擊槍 | ![1.0.1 狙擊槍](evidence/v102/before/mobile-high-sniper.jpg) | ![1.0.2 狙擊槍](evidence/v102/mobile-high-sniper.jpg) |
| 小刀 | ![1.0.1 小刀](evidence/v101/mobile-high-blade.jpg) | ![1.0.2 小刀](evidence/v102/mobile-high-blade.jpg) |
| 裝置 | ![1.0.1 裝置](evidence/v101/mobile-high-keypad.jpg) | ![1.0.2 裝置](evidence/v102/mobile-high-keypad.jpg) |
| 人物 | ![1.0.1 兩隊角色](evidence/v102/before/mobile-high-operators.jpg) | ![1.0.2 兩隊角色](evidence/v102/mobile-high-operators.jpg) |

## 鹽晶與風

<img src="../assets/ui/icon.svg" alt="白色岩鹽晶體，兩粒鹽晶沿金色風線往上飛散" width="118" height="118" align="left">

岩鹽有立方體的結晶外形。大晶體保持方正，右上角兩粒鹽晶逐漸縮小。兩道金色風線沿晶體的稜角捲起，帶出從左下往右上的風向。白、青、金三色沿用主選單和市集的光線與色調。

[SVG 原檔](../assets/ui/icon.svg) · [兩平台的嵌入圖示](evidence/v102/packages/icons.txt)

<br clear="left">

![主選單的鹽晶與風標誌](evidence/v102/mobile-menu.jpg)
