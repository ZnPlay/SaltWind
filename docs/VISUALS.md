# 《鹽風》1.0.2　握姿與人物比例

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

### 如何檢查

在已由 Godot 4.8 匯入的專案根目錄執行下列命令。前兩項會檢查表面接觸與動作，第三項會逐格比對兩手的三角形，耗時較久。

```shell
godot --headless --fixed-fps 60 --script res://tests/run.gd -- --suite=gloves --seed=42001
godot --headless --script res://docs/evidence/v10/glove_path.gd
godot --headless --script res://docs/evidence/v102/reload_contacts.gd
```

- `gloves` 按手套裁片找出各指末節，用每軸正負 2 mm 的短線段檢查是否觸及指定表面。套筒另設內縮 4 mm 的排除區，避免手指穿入套筒內部也被當成接觸。
- `glove_path` 比對各姿勢的三角形方向、法線與鏡頭距離，涵蓋 16∶9 與 3440 × 1440 視野。
- `reload_contacts` 涵蓋步槍、狙擊槍與手槍，手槍另測空匣時停在後方的套筒。按每秒 60 次的物理更新檢查兩手邊線是否與另一隻手的三角形相交。這項檢查無法排除所有布料、武器與動畫插值間的局部穿插。
