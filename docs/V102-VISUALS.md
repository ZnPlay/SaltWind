# 《鹽風》1.0.2　人物與武器的視覺檢查

[重建美術資源](ART.md) · [命中區與平衡](BALANCE.md) · [測試紀錄](V102-QA.md)

## 第一人稱動作

[FieldView](../game/visual/field_view.gd) 控制武器、手部與袖子的動作。[FieldHand](../game/visual/field_hand.gd) 提供各持握姿勢和換彈時序。修改武器尺寸或手套網格時，先檢查掌心與握把的接觸，再沿著前臂檢查袖口和手肘。

前臂長 30 cm，上臂以 32.5 cm 為軟限制，手腕彎曲限制在 30° 以內。每隻手有四個變形通道。調整指形時，除了靜止的腰射和開鏡姿勢，還要檢查兩個姿勢之間的動作。

| 動作 | 觀察重點 |
|---|---|
| AR-30 換彈 | 支撐手跟隨彈匣進出，隨後以兩指拉柄。 |
| SR-5 操作槍機 | 拇指、食指和中指握住槍機，拉動時手腕與袖口保持連接。 |
| P-12 換彈 | 拇指、食指夾住底板，插入後左手轉向套筒。右手食指在換彈期間離開扳機。 |
| K-1 揮刀 | 刀柄貼掌，另一隻手往外轉。動作結束時檢查腕部是否突然跳回。 |
| 裝置操作 | 食指指尖依次接觸按鍵，中斷操作後手掌順利回到握把。 |

## 第三人稱動作

兩隊人物各使用一張由 13 根骨骼驅動的連續網格。[OperatorGait](../game/visual/operator_gait.gd) 依角色位移推進步伐。從側面觀察起步、急停和換向時腳底是否滑動。蹲下時腰部下沉，頭、手和槍的尺寸保持不變。

[OperatorRig](../game/visual/operator_rig.gd) 在瞄準時轉肩、收下巴，依慣用眼在瞄具平面上的投影調整槍位。檢查時要從右眼沿槍身看向目標，再從側面確認槍托貼肩、槍口火光位於槍管前端。命中區由獨立的膠囊決定，測試模型輪廓時也要檢查頭和軀幹的位置。

三把槍的第三人稱模型各自將彈匣和槍身合在同一張網格上。生成時用 UV2 的 X 分量標記彈匣頂點。[RunnerModel](../game/visual/runner_model.gd) 更新角色的 `magazine_shift`，由 [shader](../game/visual/field_surface.gdshaderinc) 移動彈匣。第一、第三人稱共用抽換時序。若握槍正常、換彈時卻有部分槍身跟著移動，請先檢查 UV2 標記。

## 重跑姿勢檢查

在專案根目錄用 Godot 4.8 Standard 執行。

```sh
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/run.gd -- --suite=gloves --seed=42001
godot --headless --path . --fixed-fps 60 --script res://tests/run.gd -- --suite=presentation --seed=42001
```

- [gloves](../tests/gloves.gd) 抽樣檢查手套、袖口、持握接觸和按鍵位置。姿勢之間仍可能有短暫穿模，需連續播放動作確認。
- [presentation](../tests/presentation.gd) 檢查兩隊站姿、蹲姿與俯仰角 −0.26、0、0.26 弧度。三把槍要求眼睛與瞄具軸線相距小於 5 mm，槍口特效和模型前端的縱向差距小於 3 mm。換彈進度 22% 至 64% 之間，支撐手定位點相對彈匣底板的漂移要小於 0.1 mm。這只衡量骨架跟隨精度，手套表面是否貼住彈匣需另從側面和下方檢查。

## 固定鏡位比對

[擷取工具](../tools/capture.gd) 需要有 3D 渲染裝置的視窗。它會在 `build/screens/` 產生以渲染器名稱開頭的 PNG。重新執行同一組設定前，先將要比較的結果複製到專案外。

```sh
godot --path . --rendering-method mobile --resolution 1920x1080 --fixed-fps 60 --script res://tools/capture.gd
godot --path . --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 60 --script res://tools/capture.gd
```

同一渲染器內依序比較低、中、高畫質的拇指輪廓、袖口接縫、角色辨識度和遮蔽物邊緣。三檔畫質的模型精細度和光影不同，持握位置與換彈時序應一致。檢查主選單時，也要確認[圖示](../assets/ui/icon.svg)中的白色岩鹽晶體、右上角兩粒鹽晶與兩道金色風線在縮小後仍能辨識。

固定幀率只用於重現姿勢。測量幀時間和硬體負載時，請改用[效能測試流程](V102-PERFORMANCE.md)。
