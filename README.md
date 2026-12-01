# ButtRC_iPad — Mashin Butterfly 原生 iPadOS UDP 遙控 App

專為 iPad 橫向全螢幕設計的原生 **UDP Port `4210`** 遙控與 V2 雙向遙測 App（使用 Apple `Network.framework`），完整對齊飛控 `14-byte` 控制封包與 `ACK\x02` 遙測回傳，解決瀏覽器 Safari TCP 遠距卡頓問題。

## 沒有 Mac 如何打包成 `.ipa` 並裝進 iPad？
1. 在 GitHub 建立一個新倉庫（例如 `ButtRC_iPad`），將 `G:\ButtRC_iPad` 裡的所有檔案推上去。
2. 推上去後，打開該 GitHub 倉庫的 **Actions** 分頁，等待 `Build Unsigned iPad IPA` 跑完（約 1~2 分鐘）。
3. 在該次執行頁面下方下載 Artifact **`ButtRC_iPad-ipa`**，解壓取得 **`ButtRC_iPad.ipa`**。
4. 在 Windows 上使用免費工具 **[Sideloadly](https://sideloadly.io/)**（接上 iPad USB + 輸入 Apple ID 免費簽章），把 `ButtRC_iPad.ipa` 直接安裝進 iPad！

## 飛行前連線方式
1. 確保飛控開機後 **10 秒內沒有 ELRS 接收機訊號**。
2. iPad 連上飛控 Wi-Fi 熱點 **`Butterfly-FC`**（密碼：`butterfly123`）。
3. 打開 `ButtRC iPad`（首次會詢問「允許取用區域網路」，請務必按**允許**），頂部顯示綠燈 **`UDP 50Hz`** 即可操控！
