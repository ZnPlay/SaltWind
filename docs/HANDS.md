# 1.0.1　第一人稱手部

[下載與操作](../README.md) · [1.0.0 效能版](https://github.com/ZnPlay/SaltWind/tree/dcb571968edc333b2b5790210320114b5f6bc4cd) · [實測紀錄](V101-QA.md) · [進度](PROGRESS.md)

這版重新調整手掌、手指、手腕和袖口的相對位置。步槍和狙擊槍有各自的托持角度，手槍採雙手握姿。換彈時可以觀察支撐手何時離開護木、接住彈匣、拉柄及回到握點。操作裝置時則由右手食指按鍵。

## 發行版動作影片

[**下載 21.9 秒示範影片**](https://raw.githubusercontent.com/ZnPlay/SaltWind/v1.0.1/docs/evidence/v101/handling.mp4) · [專案內 MP4](evidence/v101/handling.mp4) · [錄製與事件紀錄](evidence/v101/handling.txt)

| 片段起點 | 畫面 |
|---|---|
| 0 秒 | AR-30 開鏡、射擊和換彈，切換 P-12 手槍後換彈、抽刀與揮刀 |
| 9.65 秒 | SR-5 開鏡、擊發、退鏡和拉栓 |
| 15.13 秒 | 接近目標，左手托住裝置、右手按鍵，收回裝置後恢復持槍 |

以 Godot 4.8 Movie Maker 載入兩個玩家包共用的 PCK，使用[固定輸入](evidence/v10/handling.gd)與高畫質 OpenGL，在 Linux 錄製遊戲、HUD 和音效。示範期間關閉 Bot 自主決策。1,314 幀、1280 × 720、60 fps，錄製按固定時間步推進，影片的播放速度不能代表即時效能。

## Godot 4.8 實測

- 先在隔離副本載入[手部開發版](https://github.com/ZnPlay/SaltWind/tree/3d5f2e9333b86b433b5a9b96415dccc8a8d89dd1)的六個網格，再用同一套 Godot 4.8 Standard 產生器重新烘焙，保留 1.0.0 的袖子、裝置和縫線貼圖。發行包使用重新烘焙的六個 Godot 資源。
- [逐手比對](evidence/v101/rebake.json)核對全部 30 個手型的索引、形狀、頂點、法線與 UV。最大頂點位移低於 0.000023 mm，索引順序和混合通道一致。兩批網格都通過 116 項手部測試和 38 項 ADS 測試。
- 實際執行[姿勢檢查](evidence/v10/glove_path.gd)，在三檔畫質、四件武器與裝置操作下重播拔槍、移動、瞄準、擊發、換彈與收起。兩批各 5,127 個可見姿勢，逐種混合狀態檢查 5,771,040 個三角形。兩次計數都沒有異常。[開發資源](evidence/v101/before-bake.txt)與[發行資源](evidence/v101/after-bake.txt)最靠近鏡頭的手部深度均為 59.68 mm，鏡頭近裁切面為 23 mm。
- 以上檢查能排除取樣時的翻面、異常權重或手指穿過近裁切面。不同玩家的視覺感受、實體滑鼠回應和未取樣時間點的碰撞仍需實玩確認。

## 遊戲內對照

在同一台 Linux 測試機以 Godot 4.8 載入各版本的發行 PCK。下方為固定視角的 1920 × 1080 高檔實際畫面，使用 Mobile renderer 和 Vulkan 軟體繪圖。點圖可放大。

| 動作 | 1.0.0 效能版 | 1.0.1 手部版 |
|---|---|---|
| 步槍托持 | [![1.0.0 步槍托持](evidence/v100/mobile-high-hip.jpg)](evidence/v100/mobile-high-hip.jpg) | [![1.0.1 步槍托持](evidence/v101/mobile-high-hip.jpg)](evidence/v101/mobile-high-hip.jpg) |
| 換彈 | [![1.0.0 換彈](evidence/v101/before/mobile-high-magazine.jpg)](evidence/v101/before/mobile-high-magazine.jpg) | [![1.0.1 換彈](evidence/v101/mobile-high-magazine.jpg)](evidence/v101/mobile-high-magazine.jpg) |
| 持刀 | [![1.0.0 持刀](evidence/v101/before/mobile-high-blade.jpg)](evidence/v101/before/mobile-high-blade.jpg) | [![1.0.1 持刀](evidence/v101/mobile-high-blade.jpg)](evidence/v101/mobile-high-blade.jpg) |
| 按鍵 | [![1.0.0 按鍵](evidence/v101/before/mobile-high-keypad.jpg)](evidence/v101/before/mobile-high-keypad.jpg) | [![1.0.1 按鍵](evidence/v101/mobile-high-keypad.jpg)](evidence/v101/mobile-high-keypad.jpg) |

## 手勢分解示範

以下使用專案內的中畫質 CT 裝備、手套、袖子和縫線，以獨立的 3D 軟體繪製器投影。動作依遊戲的時間和姿勢算式重建。使用簡化光照、純色背景及局部取景，省略場景、HUD、火光和音效。動畫只供檢視手勢，播放速度不代表遊戲 FPS。

| 步槍換彈 | 拉栓、手槍與小刀 | 裝置按鍵 |
|---|---|---|
| [![抽出彈匣、裝入及拉柄](evidence/v101/reload.gif)](evidence/v101/reload.gif) | [![狙擊槍拉栓、手槍瞄準與揮刀](evidence/v101/cycle.gif)](evidence/v101/cycle.gif) | [![依序操作九個按鍵](evidence/v101/terminal.gif)](evidence/v101/terminal.gif) |

### 同姿勢比較

左欄為 1.0.0，右欄為 1.0.1。每一列使用相同取景和光照。1.0.0 沿用 0.10.0 的手部動作。

![從上到下為步槍托持、手槍握姿和揮刀](evidence/v101/grips.png)

- 步槍和狙擊槍的支撐手依護木位置分別調整。手槍的兩根拇指沿槍身朝前，掌根繞過握把，食指能獨立扣下或離開扳機。
- 持刀的拇指貼近護手，改用手臂帶動揮刀。支撐手略收回，手指依長短自然彎曲。前臂不再靠縮放追隨手腕。

![從上到下為步槍拉柄、狙擊槍拉栓和操作裝置](evidence/v101/handling.png)

- 抽取、裝入和拉柄依彈匣或滑套的位置移動。狙擊槍使用獨立的捏握形狀，手掌的握點跟著槍栓旋轉和後移。
- 裝置由左手托住。按鍵時用右手食指指腹定位，換鍵時抬指、輕微轉腕，減少整隻手反覆升降。操作中止沿用原本射擊與 ADS 的優先權。

## 效能與範圍

- 僅調整第一人稱模型和動作。武器數值、射擊方向、碰撞、判定、Bot、地圖和 60 Hz 規則沿用效能版。角色的第三人稱網格維持原檔。
- 每手沿用一個封閉表面、四個混合通道和原本的材質。三檔都使用同一套握點與手臂邏輯。低檔不用高檔增加的指節摺線。場景沒有新增節點、貼圖或繪製通道。
- 手臂用肩膀的參考位置和肘部彎曲方向計算，前臂長固定。槍身位置與掌根優先，肩膀是軟性目標。握姿不變時略過重算。狙擊鏡遮住雙手時跳過一般持槍手勢，退鏡依當時的槍機進度恢復。實時測試的範圍和限制詳見[效能報告](PERFORMANCE.md)。
- 六個 `.res` 合計由 1,886,509 增加至 1,903,993 bytes，增加 17,484 bytes，頂點和三角形數量不變。玩家包只附 README 所需的四張遊戲截圖，其他比較圖與影片隨原始專案提供。

## 已執行的離線檢查

[離線資料](evidence/v101/geometry.json)保留重新烘焙前的六個網格與開發版 commit 識別碼。下列數字來自先前的獨立幾何檢查。用 JavaScript 在 V8 重建控制點與動作算式，對應拔槍、步行、ADS、射擊、換彈、揮刀和裝置操作。表格中的距離已標明參考空間，偏差數字代表模型幾何量，不能判斷玩家主觀手感。

| 結果 | 低 | 中 | 高 |
|---|---:|---:|---:|
| 每手頂點數 | 874 | 3,490 | 4,386 |
| 每手三角形數 | 1,744 | 6,976 | 8,768 |
| 可見姿勢取樣數 | 1,709 | 1,709 | 1,709 |
| 可見手部距鏡頭最近深度，mm | 59.68 | 60.10 | 60.10 |
| 手腕與袖口中心最大偏差，模型 mm | 0.439 | 0.415 | 0.415 |
| 九次按鍵指腹與鍵心最大偏差，模型 mm | 0.389 | 0.312 | 0.394 |
| 按下到抬指期間腕部最大位移，模型 mm | 4.88 | 4.88 | 4.88 |
| 換彈時雙手互穿樣本／總樣本 | 0／351 | 0／351 | 0／351 |
| 三種槍換彈加密取樣中的異常組合 | 0 | 0 | 0 |

- 按鍵行程以同一個指腹頂點量測，從每次按鍵進度 67% 到 99.9% 取差。抬起後，指腹在鍵面法線方向高於鍵心約 12 至 14 mm。手腕只移動約 5 mm，換鍵位移另計。
- 比較姿勢時，取掌心環到掌根環的方向，與由手腕指向肘部的軸線量夾角。舊版揮刀時最大約 137.6°，新版所有樣本最大約 34.7°。程式對參考方向限制 30°，實際網格中心與參考點有差距。這個值只用來找反折。
- 5,127 個可見姿勢在 16:9 與 3440 × 1440 投影下，沒有發現深度小於等於 23 mm 的手部頂點、超界權重或翻面。另以每個換彈 tick 五等分加密取樣，依混合權重去重後合計檢查 20,635,840 個三角形，面朝向均與混合法線一致。
- 30 個基準手型檢查邊線閉合、索引與非相鄰三角形自交。另以三檔共 975 組不同的混合手型檢查手指、虎口與掌面的相交，未發現自交。另檢查每檔 351 個換彈、33 個揮刀和 173 個可見裝置時間點，沒有測到左右手相交。檢查排除共面三角形，不能排除取樣之間短暫交疊。手對道具仍有接觸，沒有做完整布料碰撞模擬。
- 兩隊與三檔共 5,346 個額外視角樣本，裝備與手臂所測頂點離鏡頭最大 393.204 mm，低於角色半徑 400 mm。換彈期間也需在引擎貼牆、轉角和切換畫質實測。

## 重跑手勢檢查

使用 Godot 4.8 stable Standard 和專案內的網格。在專案根目錄執行下列指令。

```sh
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/run.gd -- --suite=gloves --seed=42001
godot --headless --path . --fixed-fps 60 --script res://tests/run.gd -- --suite=ads --seed=42001
godot --headless --path . --fixed-fps 60 --script res://docs/evidence/v10/glove_path.gd
python3 tools/verify.py test
```

`gloves` 會在記憶體裡用專案產生器重建手套，比對專案內網格的控制姿勢、索引、手腕環、指腹、槍栓握點和混合摺線。若要另存重建結果，使用獨立副本執行 `godot --headless --path . --script res://tools/build_kit.gd -- --hands`，會同時重寫裝置、縫線貼圖和袖子等資源。

完整回歸與打包請見[重跑檢查](V101-QA.md#重跑檢查)。兩版各有自己的 `check_frames.py`，同機比較時請分開儲存結果並使用對應版本的檢查器。
