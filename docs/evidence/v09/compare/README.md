# 鹽風　低畫質對照

兩版都使用 **低畫質、固定 100% 的 1280 × 720**。點圖可查看引擎直接輸出的 PNG。表格左欄是 0.8.0，右欄是 0.9.0。0.9.0 的低檔預設自動比例在相同視窗會以 960 × 540 繪製 3D 場景。此處為了比較相同像素數，手動指定 100%。

## 白井市集的爆破區

| 0.8.0 | 0.9.0 |
|---|---|
| ![A 區原本的空地](v08-north.png) | ![A 區木箱與卸貨平台](v09-north.png) |
| ![B 區原本的空地](v08-south.png) | ![B 區分段窯牆與高台](v09-south.png) |

A、B 兩個互動區都保留半徑 4 m。進入圈內後，可以用較高的箱子或窯牆擋住一側火線。在矮牆後按住 C 蹲下操作，站起來觀察另一邊。防守方可由任一側斜坡上高台，注意來自另一端的繞行。從上方看兩處布局，請見[0.9.0 地形與角色畫面](https://github.com/ZnPlay/saltwind/blob/58f08a0a321c31df0f6e18dfc663e1857a8e937f/docs/ART.md)。

## 西廊朝中庭

| 0.8.0 | 0.9.0 |
|---|---|
| ![原本的 SW-20 與隊友](v08-west.png) | ![AR-30、備彈與蒙皮隊友](v09-west.png) |
| ![原本的開鏡和袖口](v08-ads.png) | ![AR-30 的準星和護木](v09-ads.png) |

腰射時的白線會隨散布移動。兩個版本開鏡的垂直 FOV 均為 48°。新步槍打完 30 發後需從 90 發備彈補充，按 R 也可提前換彈。可以在[固定輸入的操作影片](https://raw.githubusercontent.com/ZnPlay/saltwind/58f08a0a321c31df0f6e18dfc663e1857a8e937f/docs/evidence/v09/play/handling.mp4)查看換匣、槍機、瞄具和後座力的變化。

## 取景方法

以 Godot 4.8 stable Standard 的 Compatibility 模式分別讀取兩版 Windows 玩家包內的 PCK，開局後暫停物理，保留十人、HUD 和第一人稱模型。兩版使用相同的相機位置和朝向。西廊位置為 (37, 1.602, 38)，A 為 (67.8, 1.602, 22.3)，B 為 (63.2, 1.602, 56.3)。一般視角的垂直 FOV 為 75°。截圖沒有納入幀率成績。

[0.8.0 拍攝程式](https://github.com/ZnPlay/saltwind/blob/ddd1a7a868912ef2f56262fc84b2c51f486d4f95/tools/compare_views.gd) · [0.9.0 拍攝程式](../../../../tools/compare_views.gd) · [0.9.0 效能量測](../../../V09-PERFORMANCE.md) · [下載與操作](../../../../README.md)
