# 《鹽風》0.10.0 測試紀錄

**這版先驗證操作與平衡。** 自動測試可以檢查手與裝備的接觸、落腳位置、命中規則、準度和勝負。實際按滑鼠的回饋、聽感、人物是否自然，以及文書機能否穩定遊玩，都要由真人在目標硬體上確認。[原生實機待驗表](#原生實機待驗表)列出尚未完成的項目。

[下載與操作](../README.md) · [動作和模型對照](ART.md) · [射擊與難度](BALANCE.md) · [效能驗收計畫](PERFORMANCE.md) · [上一版測試](V09-QA.md)

## 手部與互動

[觀看固定輸入示範](https://raw.githubusercontent.com/ZnPlay/saltwind/v0.10.0/docs/evidence/v10/handling.mp4) · [錄製腳本](evidence/v10/handling.gd) · [逐段事件](evidence/v10/handling.txt)

| 影片起點 | 場景 |
|---:|---|
| 0.00 s | AR-30 爆頭，步槍換彈，切 P-12 連續扣三次扳機，換彈及揮刀 |
| 9.65 s | 從側面看移動、側身接敵和蹲姿 |
| 14.40 s | 在 B 點掩體後使用裝置，起身用步槍反擊 |
| 21.17 s | 上 A 點平台，SR-5 開鏡射擊和操作槍機 |

- **手套**　在每檔逐一檢查左右手網格閉合、手指朝向、形狀權重、扳機、握把、彈匣和按鍵接觸點。三檔換彈時的支撐手都要通過相機前方的距離和投影範圍限制。以步槍高檔為例，修正拉柄動作後，支撐手最近點從 22.8 mm 移到 39.0 mm。相機近裁切為 23 mm。
- **動作**　換彈包含移出、插入和上膛。裝置使用九次按鍵動作。測試每次按壓與離開的位置，隨時取消後必須能射擊。這些檢查覆蓋指定動作和過渡，仍可能有未測到的指節或衣袖穿插。
- **動作中間的手形**　[額外測試](evidence/v10/glove_path.gd)直接載入匯出的 PCK，取出拔槍、跑動、開鏡、開火、空彈匣換彈、揮刀及收放裝置等 [5,127 個雙手姿勢](evidence/v10/play/gloves.txt)。每檔得到左手 138 種、右手 47 種不同的形狀權重，檢查 3,235,280 個三角形的朝向與法線一致。16:9 和 3440 × 1440 視角內，兩手最靠近相機的頂點深度均為 38.87 mm。這是投影計算，未測超寬螢幕上完整介面的排版。
- **顯示差異**　[低、中、高同鏡位](ART.md#遊戲畫面)對照兩隊外觀、握持、按鍵和二樓街景。角色近距離模型的面數、手套細分、裝備和地圖幾何都會改變。切回低檔時檢查選用的資源已釋放，並比對地圖碰撞、可視路徑與導航。

## 落腳與頭部位置

[取樣程式](evidence/v10/stance.gd)在同一平面用固定速度驅動 CT 骨架。每版五種動作各 240 步、每步取兩腳，共 2,400 筆。排除前 46 步，取同一隻腳連續兩步的腳踝低於 99.5 mm 且鞋底傾角正弦絕對值小於 0.01 的樣本。把模型局部位移加上角色位移，量測鞋底平貼時在地面上的水平滑動。每物理步為 1/60 秒。

| 動作 | 合格取樣對，舊 → 新 | [0.9.0 平均滑動](evidence/v10/stance-090.csv) | [0.10.0 平均滑動](evidence/v10/stance-0100.csv) | 新版最大滑動 |
|---|---:|---:|---:|---:|
| 慢走 3 m/s | 186 → 97 | 36.08 mm | 0.06 mm | 0.90 mm |
| 前跑 5.5 m/s | 178 → 38 | 46.85 mm | < 0.01 mm | < 0.01 mm |
| 後退 5.5 m/s | 178 → 38 | 46.85 mm | < 0.01 mm | < 0.01 mm |
| 橫移 5.5 m/s | 178 → 38 | 56.71 mm | < 0.01 mm | < 0.01 mm |
| 蹲行 2 m/s | 189 → 104 | 30.00 mm | 0.07 mm | 0.76 mm |

新版有腳跟著地和腳尖離地的階段，平貼時間較短。表格無法推論所有時刻的滑動。另以 `presentation` 檢查腳尖、腳跟、膝關節、轉向、斜坡及騰空時間。穩定平移段中，骨架頭心與命中區中心距離最大為 28.48 mm。甩動視角、起跳和姿勢轉換仍需要實機目視。

## 爆頭判定與介面

| 命中 | 按住 Tab | 結算 |
|---|---|---|
| ![步槍頭部命中和橘環](evidence/v10/headshot.jpg) | ![Tab 新增爆頭欄](evidence/v10/tab.jpg) | ![爆頭擊敗一次](evidence/v10/results.jpg) |

使用固定站位讓 AR-30 打中一名對手的頭部，將死鬥計時移至結束前，依序擷取命中環、擊敗訊息、計分板與結算。短場檢查不計入勝率。亦在 960 × 540 視窗確認小尺寸文字和欄位。三檔共用頭部和身體命中區。自動測試涵蓋轉身、蹲姿、高低差、牆壁、隊友、重生保護、小刀、非致命頭部命中及同一步的重複傷害。傷害和擊敗計數方式見[武器表](BALANCE.md#什麼算爆頭)。

[開鏡與停步的首發測試](BALANCE.md#開鏡與停步的第一發)另以實際命中區驗證 234 組固定輸入。Linux 與 Wine 下的 Windows 版 Godot 各執行 59,904 發，[CSV](evidence/v10/sight-window.csv) 的 SHA-256 同為 `f8af5932fb97f2aef00e2bad0f4c44079179e2680d8c3fcc030722781ec63dbd`。

## Godot 4.8 回歸測試

使用 4.8.stable.official.6b1d9928d Standard、GodotPhysics3D、白井市集 v2。Linux x86_64 編輯器與 Windows x64 編輯器各執行 20 組正向測試，各 **686 項通過**。同一組在兩邊的檢查名稱、順序、數量均一致。測試機為 Debian 13 x86_64、4 vCPU、16 GiB，Windows 程式以 Wine 10 執行，專案路徑包含中文及空白。所有 Linux 和 Wine 渲染皆為 CPU 軟體渲染。

| 涵蓋範圍 | 每個編輯器的檢查數 | Linux 紀錄 | Windows 編輯器，Wine |
|---|---:|---|---|
| 設定及基礎操作 | 52 ＋ 28 | [smoke](evidence/v10/linux/smoke.txt)、[controller](evidence/v10/linux/controller.txt) | [smoke](evidence/v10/win-wine/smoke.txt)、[controller](evidence/v10/win-wine/controller.txt) |
| 移動一致性 | 2 × 3 | [30](evidence/v10/linux/movement-30.txt)、[60](evidence/v10/linux/movement-60.txt)、[120](evidence/v10/linux/movement-120.txt) | [30](evidence/v10/win-wine/movement-30.txt)、[60](evidence/v10/win-wine/movement-60.txt)、[120](evidence/v10/win-wine/movement-120.txt) |
| 射擊、瞄準及爆頭 | 45 ＋ 38 ＋ 22 | [weapons](evidence/v10/linux/weapons.txt)、[ads](evidence/v10/linux/ads.txt)、[headshots](evidence/v10/linux/headshots.txt) | [weapons](evidence/v10/win-wine/weapons.txt)、[ads](evidence/v10/win-wine/ads.txt)、[headshots](evidence/v10/win-wine/headshots.txt) |
| 手套、骨架、畫質與街景 | 63 ＋ 130 | [gloves](evidence/v10/linux/gloves.txt)、[presentation](evidence/v10/linux/presentation.txt) | [gloves](evidence/v10/win-wine/gloves.txt)、[presentation](evidence/v10/win-wine/presentation.txt) |
| 地形、動線與避讓 | 69 ＋ 13 | [navigation](evidence/v10/linux/navigation.txt)、[obstruction](evidence/v10/linux/obstruction.txt) | [navigation](evidence/v10/win-wine/navigation.txt)、[obstruction](evidence/v10/win-wine/obstruction.txt) |
| 感知、反應與協作 | 32 ＋ 61 | [bots](evidence/v10/linux/bots.txt)、[tactics](evidence/v10/linux/tactics.txt) | [bots](evidence/v10/win-wine/bots.txt)、[tactics](evidence/v10/win-wine/tactics.txt) |
| 勝負、目標及時間 | 37 ＋ 62 ＋ 4 ＋ 8 | [rules](evidence/v10/linux/rules.txt)、[demolition](evidence/v10/linux/demolition.txt)、[clock](evidence/v10/linux/clock.txt)、[rounds](evidence/v10/linux/rounds.txt) | [rules](evidence/v10/win-wine/rules.txt)、[demolition](evidence/v10/win-wine/demolition.txt)、[clock](evidence/v10/win-wine/clock.txt)、[rounds](evidence/v10/win-wine/rounds.txt) |
| 場景切換與量測工具 | 3 ＋ 13 | [transitions](evidence/v10/linux/transitions.txt)、[benchmark](evidence/v10/linux/benchmark.txt) | [transitions](evidence/v10/win-wine/transitions.txt)、[benchmark](evidence/v10/win-wine/benchmark.txt) |

- [測試總表](evidence/v10/checks.txt)另列刻意失敗的退出碼。`self_fail` 為 1、`self_empty` 為 3、`invalid` 為 2、`self_timeout` 為 124，全部符合預期。這四組不列入 686 項。
- **移動和避讓**　30、60、120 三種幀率上限的 300 個物理步位移均為 27.500050 m。出生出口逐一排列阻擋者，初測有一例擠在角落，碰撞只回報地面。增加停滯時的短距離探測，沿用原本的側移流程。相同六秒期限下，兩邊各 1,824／1,824 通過，最慢 160 步（2.67 秒），沒有停滯重試。
- **難度**　各 100 次首次可見事件，簡單、中等、困難、專家反應延遲中位數分別為 38、25、17、11 個物理步。另檢查無法透牆追蹤、通報延遲與失效、換彈與副武器、遠距離點射間隔、CT 無法提前得知選點。見[實際走位](BALANCE.md#戰術在對局中如何運作)。
- **生命週期**　20 次場景切換後各回到 23 個節點。暖機後靜態記憶體差值小於 2 MiB。`benchmark` 檢驗量測路線、計時和統計功能，沒有執行參考機 FPS 驗收。

## 匯出與版本核對

| 0.10.0 檔案 | SHA-256 |
|---|---|
| Saltwind-Windows-x64.zip | `eec7df4a3627febd5010368f10dff96a4c7ca84d70f41701beb930e95beae94a` |
| Saltwind-macOS-Universal.zip | `a1585e8a8b3a8c0a994a323aed2d9ff3c3c10d28375a09e5f5e00b6adc746c18` |
| 兩包的 Saltwind.pck | `9cfa9a62b7c36eeae4f95feae9e741e81525c5e121008737be0400c4ca0cd356` |

解壓後比對 PCK 的 [273 個檔案](evidence/v10/packages/pck-files.txt)，逐項雜湊和完整 PCK 相同。[封包檢查](evidence/v10/packages/packages.txt)包含 ZIP 路徑、長度、Windows x64、macOS 13+ 的 arm64 和 x86_64。逐頁比對兩個架構的 ad hoc 簽章與三個 CodeResources 資源。[靜態相依項](evidence/v10/packages/deps.txt)只涵蓋直接載入項，沒有驗證作業系統安全政策或真機驅動。

## Windows 玩家包的實際操作

從 ZIP 解到中文與空白路徑。用 Wine 10、Xvfb、xfwm4、Mesa llvmpipe 和 Dummy 音訊驅動啟動 `Saltwind.exe`，拒絕 IPv4／IPv6 的 TCP 和 UDP socket。以鍵盤滑鼠事件操作，讀取畫面、視窗焦點和結束碼。未改動玩家包。

- [AR-30、CT、中等、團隊死鬥](evidence/v10/play/win-rifle.txt)用 Compatibility／OpenGL，[SR-5、T、專家、爆破](evidence/v10/play/win-scope.txt)用 Mobile／Vulkan。兩者以低檔自動比例，1280 × 720 視窗進入對戰。已驗證開鏡、退出開鏡、射擊扣彈、換滿主武器、手槍長按只扣一發、換彈中切刀、滾輪換回手槍仍只有 11 發、切回主武器。
- 兩邊開啟 Tab 均辨識到 10 列名稱和統計欄。用 Alt+Tab 切出再回來，暫停畫面隔十秒的像素一致，繼續後畫面恢復變化。可返回首頁，正常結束碼為 0。
- Wine 回報 WinRT `CreateDispatcherQueueController` 未實作及無法取得 SDR 白階。使用上述路徑可繼續對戰，遊戲沒有回報腳本錯誤或未釋放物件。Dummy 不輸出實際揚聲器聲音。

### 安裝與拆除

使用 Linux 版 Godot 執行實際匯出的 PCK。[測試腳本](evidence/v10/terminal.gd)讓玩家到達指定位置，CT 測試先將目標設為已啟動，停用場上 Bot 的決策。兩個站點各以 T 和 CT 蹲下操作。前 65 步按住互動，第 66 步同時開火，要求進度歸零、步槍餘彈 30 → 29 並能收回裝置。重新按住後，T 需 180 步，CT 需 300 步。確認由玩家本人啟動或解除。

提示區放在計時器下方，操作時隱藏一般準星。每次收錄空閒提示及進度約 24%、68%、94% 的畫面。從 JPEG 讀取進度條中線的金色像素數，檢查是否隨操作步數改變。寬度預測值為 `262 × min(視窗寬 ÷ 1440, 視窗高 ÷ 810) × 操作步數 ÷ 所需步數`。像素取整和 JPEG 顏色邊緣允許相差 3 像素。

| 畫質 | 視窗 | 渲染器 | 完成中斷後重試 | 12 個取樣最大差距 |
|---|---|---|---:|---:|
| 低 | 960 × 540 | Compatibility | 4／4 | 1.99 px |
| 中 | 1280 × 800 | Compatibility | 4／4 | 1.85 px |
| 高 | 1920 × 1080 | Compatibility | 4／4 | 0.63 px |
| 高 | 1920 × 1080 | Mobile | 4／4 | 0.63 px |

[16 組啟動、解除與 48 個進度取樣](evidence/v10/play/terminal.txt)均在容許範圍內。Mobile 的 1080p 測試首次執行超過軟體渲染環境的時間限制，延長上限後重跑完成。

| A 區啟動 24%　低 | B 區解除 68%　中 | A 區解除 94%　高 |
|---|---|---|
| ![蹲姿啟動，低畫質](evidence/v10/play/device-low-T-A-key-24.jpg) | ![中畫質，指尖操作按鍵](evidence/v10/play/device-medium-CT-B-key-68.jpg) | ![高畫質，接近解除](evidence/v10/play/mobile-full-CT-A-key-94.jpg) |

### 設定升級與畫質切換

另以 Wine 10 在 Xvfb 120 dpi 下執行，每次使用獨立設定副本。比較存檔與畫面，保留原本的測試設定。這些結果無法確認 Windows 原生 125% 或 macOS Retina 行為。

| 來源與項目 | 實測結果 |
|---|---|
| [0.9.0 自訂設定](evidence/v10/play/saved-keys.txt) | 用 OpenGL 和 SR-5 進場，按住 F 開鏡，放開退出。跳躍 K、主武器 V、反轉 Y、0.53 瞄準靈敏度倍率及 90% 手動比例在存檔中保留。 |
| [第二次開啟](evidence/v10/play/reopen-keys.txt) | 初次存檔僅將數字版本號 3 寫成 3.0，所有 JSON 值相同。重開後再測按住 F，二次存檔與第一次逐位元相同。 |
| [0.9.0 高檔設定](evidence/v10/play/high-checked.txt) | OpenGL、AR-30、右鍵切換、3D 自動比例。核對視窗焦點、暫停、恢復、回首頁和結束。 |
| [中檔與全螢幕](evidence/v10/play/medium-window.txt) | 用 Vulkan 從 1280 × 720 視窗切成 1600 × 1000 全螢幕，再回原視窗。維持中檔 90% 手動比例，進場開鏡、暫停、恢復、回首頁和結束。 |

高檔首次測試在切回後太早讀取焦點，第二次把滑鼠停在「繼續」時的變色當作遊戲恢復，過早發送下一次操作。改成等待切出及切回的視窗 ID、暫停選單和未遮蔽的計分條，逐步重跑通過。舊截圖也重新核對了計分條。只有自動輸入程式需要更改。

### 切換角色模型後能否釋放

用 Wine 10 下的 Windows 版 Godot 和同一份遊戲 PCK，1280 × 720 視窗。[再戰腳本](evidence/v10/replay/sessions.gd)讓每場死鬥正常載入十人，將對局時鐘推到最後一步，再由結算畫面送出「再戰」訊號。每場輪換畫質，交替使用 AR-30 和 SR-5。兩個渲染器各 40 次再戰、41 次結算，最後回首頁。這些快轉短場不計入難度或長時間對戰測試。

| 結算畫質 | 節點 | 資源 | 選用街景層 | OpenGL 繪圖資源 | Vulkan 繪圖資源 |
|---|---:|---:|---:|---:|---:|
| 低 | 584 | 497 | 0 | 71.93 MiB | 99.48 MiB |
| 中 | 600 | 517 | 1 | 93.21 MiB | 126.16 MiB |
| 高 | 617 | 534 | 2 | 106.87 MiB | 141.36 MiB |

- 上表為第 10–40 次再戰結算的中位數。繪圖資源取自 Godot 的 `RENDER_VIDEO_MEM_USED`，測試環境使用 CPU 軟體渲染。無法據此估算實體顯示卡的 VRAM 需求。詳見 [OpenGL 原始紀錄](evidence/v10/replay/gl_compatibility.csv)、[Vulkan 原始紀錄](evidence/v10/replay/mobile.csv)和[統計](evidence/v10/replay/summary.txt)。
- 84 個取樣都沒有孤立節點。各次結算的上一個對戰場景都已被釋放，結算與再戰訊號各只有一個連線。角色與兩手只保留當前檔次的資源。低檔和首頁都沒有快取 Lightmap 與兩張法線貼圖。兩次回首頁均剩 23 個節點，之前的對戰與結果畫面已釋放。
- 再戰第 10–40 次，按畫質分組後 Godot 靜態配置量的最大波動不到 0.016 MiB。整個行程的常駐記憶體包括 Wine 及軟體渲染器，OpenGL 範圍為 585.50–598.42 MiB，Vulkan 為 975.99–998.58 MiB。沒有出現每一場疊加一組模型或節點的情況。仍需在原生系統追蹤長時間使用量。
