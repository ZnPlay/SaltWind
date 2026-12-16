# 鹽風 0.7.0　M4–M7 驗證紀錄

**Godot 4.8.stable.official.6b1d9928d Standard　｜　whitewell_v1　｜　起始 seed 42001**

## 哪些環境已驗證

M4–M6 的自動驗證已完成，M7 正在重建，兩個玩家包及實際驗收狀態見[進度](PROGRESS.md)。

舊版 M3 另有[原始報告](M3-QA.md)與[灰盒量測](M3-PERFORMANCE.md)。使用者曾親自確認 M3 可玩，未指定機種。下列結果只描述本次版本。

## 乾淨重建與規則

匯出前從乾淨目錄重新匯入，使用下列命令重跑。

```sh
godot --version
godot --headless --path . --import
bash tools/verify.sh all
python3 tools/matches.py --workers 4 --resume
```

`verify.ps1` 與 `verify.sh` 共用 `tools/verify.py`。Windows 建置時請另在 macOS 或 Linux 執行 `package` 封裝 Mac 玩家包。單一測試可使用 `godot --headless --fixed-fps 60 --path . --script res://tests/run.gd -- --suite=demolition --seed=42001`。移動上限測試使用 `--disable-vsync --max-fps 30`、`60`、`120`，不使用固定 FPS。headless 結果只驗證規則與資料。

[M4](evidence/m4) · [M5 與 ADS](evidence/m5) · [M6](evidence/m6)

### 計畫第 10 節

| 編號 | 檢查重點 | 測試 |
|---|---|---|
| R01 | 49 比 49 同步加分，50 比 50 和局，只提交一次 | `rules` |
| R02 | 重複事件與跨越終場的重生，不重複計分且不再重生 | `rules` |
| R03 | 啟動剛好在截止步得到完整 2,100 tick，晚一步則逾時 | `demolition` |
| R04 | 解除準時、晚一步、完成當步出局，只有準時且存活者成功 | `demolition` |
| R05 | 啟動前後雙方同時全員出局，以及已啟動、只有 T 全員出局 | `demolition` |
| R06 | 同時完成 A 和 B、放鍵、離圈、指定成員出局及 Bot 接手 | `demolition` |
| R07 | 第九回合先達五勝，阻止第十回合 | `demolition` |
| R08 | 準備、互動、倒數和重生等待暫停各 600 個模擬步，檢查時鐘、恢復與輸入 | `controller` · `demolition` · `rules` |
| R09 | 四級反應、遮蔽、記憶過期、路徑失效、換目標 | `bots` · `navigation` |
| R10 | 交錯模式、重開、回首頁 20 次，檢查角色、有效訊號、計時器、節點及記憶體 | `transitions` |
| R11 | 105 秒截止步僅 CT 全員出局，全滅判定在超時之前 | `demolition` |

[M4 截止條件](evidence/m4/demolition.txt)與[20 次切換](evidence/m5/transitions.txt)已驗證。待重跑交付候選版。

### 完整對局與難度

正常規則下，每場 1 個玩家欄位與 9 名 Bot。批次測試由程式操作玩家欄位。前 48 場為 2 模式 × 2 陣營 × 4 難度 × 3 個 seed，玩家欄位和 4 名隊友皆為中等。其餘 240 場的兩隊各使用同一難度，每組相鄰難度及模式以相同 20 個 seed 各交換一次陣營。高一級的隊伍勝 1 分、和 0.5 分、負 0 分。

[M5 逐場結果](evidence/m5/matches-42001.jsonl)共 288 筆。正在額外檢查兩邊同級時的表現。

`--resume` 只重用相同遊戲邏輯、地圖、引擎和 seed 的成功紀錄。遊戲輸出的分批 JSONL 在 `user://reports/` 下，整併檔在 `build/reports/matches/`。`--workers` 只控制獨立測試程序數量，遊戲本身仍是單機 5 對 5。針對啟動及解除另有隔離情境，避免只看超時結局。

## ADS、光照、動畫與音效

[ADS](evidence/m5/ads.txt)與[畫面驗收](evidence/m6/shadows.txt)已執行。候選版正在驗證。

## 解壓、離線對局與穩定性

M7 正在重建，原生硬體目前皆待驗。

## 原生實機待驗表

請在沒有安裝 Godot 的乾淨環境測試公開下載的 ZIP，記錄 SHA-256、機型、OS、記憶體、GPU、驅動與螢幕縮放。保留每次測試對應的 `logs/godot.log` 和 `reports/`。表內項目需逐平台實測，Wine、Linux 和靜態檢查不代填。

| 項目 | Windows x64 | Apple Silicon | Intel Mac |
|---|---|---|---|
| 中文含空白路徑、初次啟動、字型和實際聲音 | 待驗 | 待驗 | 待驗 |
| 斷網重開，兩種模式打至結算、各用不同陣營，並再戰 | 待驗 | 待驗 | 待驗 |
| 16:9、16:10、全螢幕、視窗切換、準星和按鈕 | 125% 待驗 | Retina 待驗 | Retina 待驗 |
| ADS 切換與按住、改鍵、重啟、切出暫停、回首頁 | Alt+Tab 待驗 | Command+Tab 待驗 | Command+Tab 待驗 |
| 連玩至少 30 分鐘，無崩潰、持續卡住或輸入遺失 | 待驗 | 待驗 | 待驗 |
| 低、中畫質及兩個 renderer 的陰影、提示、敵我辨識 | 待驗 | 待驗 | 待驗 |
| [參考機效能](PERFORMANCE.md)，每模式至少 3 次 | GTX 1650、Iris Xe 待驗 | M1 待驗 | Iris Plus 待驗 |

macOS 另需在對應架構解壓後核實執行檔。原生 Mac 環境中的 `verify.sh package` 已包含 `lipo` 與 `codesign` 檢查，亦可在玩家包目錄執行下列指令。

```sh
lipo -archs Saltwind.app/Contents/MacOS/Saltwind
codesign --verify --deep --strict --verbose=2 Saltwind.app
spctl --assess --type execute --verbose Saltwind.app
```

前兩項驗證架構及簽章完整性。第三項查詢系統的執行政策。此版本未經 Developer ID 簽署或 Apple 公證，可能遭 Gatekeeper 阻擋。正式公開發行前需由擁有憑證者執行簽署、公證、附加公證票證，最後用乾淨的 Mac 重新下載驗證。
