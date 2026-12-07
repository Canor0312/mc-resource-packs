# 材質包盤點與命名檢查

本目錄統一集中管理各模組材質包與整合輸出包。

## 材質包總覽

| 資料夾 | 壓縮檔 | Namespace（檔案數） | 用途說明 |
| :--- | :--- | :--- | :--- |
| `shiguang-rp` | `ShiguangRP.zip` | `minecraft` (3) | 拾光生存核心覆寫（附魔譯名、沼澤村民） |
| `shiguang-modules-rp` | `ShiguangModulesRP.zip` | 合併下方 7 個獨立模組材質包 | 本服統一推播用整合包（由腳本自動產生） |
| `arcane-enchanting-table-rp` | `ArcaneEnchantingTableRP.zip` | `arcane_enchanting_table` (99) | 奧術附魔台（獨立開源用） |
| `furnace-enchants-rp` | `FurnaceEnchantsRP.zip` | `furnace_enchants` (67) | 紫金熔爐（獨立開源用） |
| `platform-rp` | `PlatformRP.zip` | `platform` (81) | 平台生成器（獨立開源用） |
| `sandbag-rp` | `SandbagRP.zip` | `sandbag` (6) | 測試用稻草人／沙包（獨立開源用） |
| `spirit-orb-rp` | `SpiritOrbRP.zip` | `spirit_orb` (16) | 生靈之球（獨立開源用） |
| `teleport-tablet-rp` | `TeleportTabletRP.zip` | `teleport_tablet` (56) | 傳送石碑（獨立開源用） |
| `wool-display-stand-rp` | `WoolDisplayStandRP.zip` | `wool_display_stand` (65) | 16 色羊毛旋轉展示台（獨立開源用） |

## 檢查與打包指令

在 PowerShell 中執行以下腳本：

- **盤查命名重複、`minecraft` 覆寫與 `sha1.txt` 一致性**：

```powershell
powershell -ExecutionPolicy Bypass -File .\audit-resourcepacks.ps1
```

- **重新合併並壓縮 `ShiguangModulesRP.zip`**：

```powershell
powershell -ExecutionPolicy Bypass -File .\build-shiguang-modules-rp.ps1
```
