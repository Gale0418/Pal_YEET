# YEET｜Palworld 商隊模組

在據點安排商隊出發，讓路線依設定的時間往返。這裡是開發中的模組原始碼，包含路線排程、貨物管理、終端互動與介面實驗。

## 從哪裡開始

- [商隊核心](UE4SS/Mods/YEETCaravanCore/README.md)說明 UE4SS Lua 如何保存路線、處理抵達與復原。
- [建築與介面](LogicMods/YEET/README.md)記錄終端機和商隊面板的接線進度。正式建築仍在整合。
- [PalSchema](PalSchema/README.md)說明遊戲資料的驗證方式。

在 Windows 專案根目錄用 PowerShell 執行 `./tests/run-yeet-specs.ps1`。遊戲內測試請先備份存檔，開發用快捷鍵須另外啟用。

本專案為非官方模組。遊戲、引擎和其他工具的資產各自適用原有條款。

## 授權

個人可免費自用、建置和私下修改。商用、再散布或對外提供代管服務需另取得書面許可。 [完整條款](LICENSE)
