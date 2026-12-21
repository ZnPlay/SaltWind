# 《鹽風》開發報告

[下載與操作](../README.md) · [開發規格](../Saltwind-Plan.md)

此處只列 GitHub Releases 和 Tags 保留的兩個版本。各版的 QA 與效能報告記錄初次發行時的測試。兩批測試分開統計，包含未完成的路線及待實機驗證的項目。

| 版本 | 變更 | 開發與驗證 |
|---|---|---|
| [v1.0.2](https://github.com/ZnPlay/SaltWind/releases/tag/v1.0.2) | 手部接觸、武器外觀、人物姿勢與鹽晶標誌 | [視覺檢查](VISUALS.md) · [QA](QA.md) · [效能](PERFORMANCE.md) |
| [v1.0.1](https://github.com/ZnPlay/SaltWind/releases/tag/v1.0.1) | 第一人稱握姿、換彈、槍機與裝置互動 | [手部報告](HANDS.md) · [QA](V101-QA.md) · [效能](V101-PERFORMANCE.md) |

## v1.0.2

- 重新調整前臂、手腕與袖口。步槍以兩指拉柄，狙擊槍用三指操作槍機，手槍以拇指和食指夾住彈匣底板。換彈時右手食指離開扳機。
- 第三人稱角色會轉肩抵槍，視線對齊瞄具。支撐手跟隨彈匣移動。兩隊使用更新後的制服和裝備。主選單與程式圖示採用岩鹽晶體和兩道風線。
- Linux 與 Windows（Wine）編輯器各通過 896 項檢查，各完成 288 場對戰。略去版本識別碼後，逐場結果與 v1.0.1 一致。低檔固定比例 102 輪皆完成路線，其中 52 輪接近每秒 60 個物理步。

## v1.0.1

- 調整四種武器的握姿與手腕轉動，換匣、拉栓和操作裝置時分別控制手指位置。保留三檔畫質的原有網格預算與命中判定。
- Linux 與 Windows（Wine）編輯器各通過 785 項檢查，各完成 288 場對戰。初版量測中有 10 輪高檔 OpenGL 未達路線要求。

## 兩版玩家包整理

兩版 Release 的下載表改用精簡 ZIP。Windows 保留執行檔、PCK、相容模式啟動器與七個授權及來源檔案。macOS 保留完整 Universal 2 App、相容模式啟動器及相同的授權和來源資料。測試工具留在原始碼裡。操作說明見 [README](../README.md)。

- 整理後在 Linux 以 Godot 4.8 headless 重跑 v1.0.2 的 20 組測試，共 896 項檢查通過。4 個故障情境皆正確回報，另有 5 項 Python 測試通過。
- 逐一核對四個 ZIP 的 CRC、檔案清單、權限與解壓後的內容。保留的項目均和各自初版相同。移除附件後 ZIP 的 SHA-256 已更新，請使用各版 Release 下載表的校驗碼。
- `main` 只保留開發檔案與現行文件，移除歷史測試附件及示範影片。兩個 Tag 的提交未更動。下載精簡原始碼請選 [main ZIP](https://github.com/ZnPlay/SaltWind/archive/refs/heads/main.zip)。
- 兩版的 Windows 和 macOS 原生低、中、高檔效能仍待驗收。Windows 未簽署，macOS 使用 ad hoc 簽章，未經 Apple 公證。
