# 讓雲端 AI 遠端操控自己的 iPhone

用一台 Windows 電腦當中繼，讓雲端上的 AI 透過 Tailscale 看你的 iPhone 畫面，並在你允許時點擊、滑動、打字。

手機的配對鑰匙一直留在你的電腦上，AI 只拿到一組可以隨時作廢的密碼。

```
雲端 AI ──(Tailscale + 密碼)──> Windows 電腦上的服務 ──(Tailscale)──> iPhone
```

實際操控手機的是 [agent-iphone](https://github.com/minpeter/agent-iphone)。這個專案只提供安裝、設定、開關用的 PowerShell 程式和說明，不包含 agent-iphone 本身。

> **只用在你自己的裝置上。** 開放操控後，AI 技術上碰得到手機裡沒有另外上鎖的 App。請先看完[安全須知](#安全須知)。

## 需要準備

| 項目 | 條件 |
|---|---|
| iPhone | 已測試過iOS 27 以上，已開啟「開發者模式」，已安裝 Tailscale |
| 電腦 | Windows 11（x86-64），已安裝 Tailscale 和 Apple Devices |
| 傳輸線 | 只有第一次配對要用 |
| 雲端 AI | 在同一個 Tailscale 網路裡，能連 MCP（Streamable HTTP）或執行 `curl` |

iPhone 必須連著 Wi-Fi，**只用行動網路時連不上**。電腦要開機、不能睡眠。

## 安裝

下載這個專案，在 `scripts` 資料夾開啟**一般的 PowerShell 視窗**，依序執行。

**1. 下載 agent-iphone 並核對檔案**

```powershell
powershell -ExecutionPolicy Bypass -File .\1-install.ps1
```

**2. 配對**：用 USB 接上 iPhone 並解鎖。位址請到 iPhone 的 Tailscale App 查看。

```powershell
powershell -ExecutionPolicy Bypass -File .\2-pair.ps1 -TailnetIp 100.x.x.x
```

**3. 設定並啟動**：預設是唯讀，AI 只能看，不能點。

```powershell
powershell -ExecutionPolicy Bypass -File .\3-setup.ps1
```

**4. 檢查**：確認密碼有效，而且讀得到畫面。

```powershell
powershell -ExecutionPolicy Bypass -File .\check.ps1
```

唯讀測通後，再決定要不要開放操控：

```powershell
powershell -ExecutionPolicy Bypass -File .\3-setup.ps1 -AllowControl
```

加上 `-Autostart` 會在登入 Windows 後自動啟動。`-Port` 可以換連接埠，預設是 8787。每次執行 `3-setup.ps1` 都會重新決定模式，**沒加 `-AllowControl` 就會變回唯讀**。

## 平常使用

- 桌面會有「開啟 iPhone AI 操控」和「關閉 iPhone AI 操控」兩個捷徑。
- 捷徑指向這個資料夾，搬動資料夾後要重跑一次 `3-setup.ps1`。
- 最快的停止方法：按關閉捷徑，或直接關掉 iPhone 上的 Tailscale。

## 讓 AI 連進來

1. 把密碼複製到剪貼簿，私下交給 AI：

   ```powershell
   Get-Content "$env:USERPROFILE\.iphone-ai-remote\token.txt" -Raw | Set-Clipboard
   ```

2. 把 [docs/ai-instructions.md](docs/ai-instructions.md) 裡的指令範本貼給 AI。網址用 `check.ps1` 顯示的那個。

不要把密碼貼在群組、公開頁面或 GitHub issue。

## 安全須知

- **服務只開在 Tailscale 內。** 程式用的是 `tailscale serve`。不要改成 `tailscale funnel`、ngrok 或路由器轉發，那會把手機公開到網路上。
- **先唯讀，再操控。** 唯讀時 AI 還是看得到螢幕上的所有內容，包括訊息和通知。
- **替敏感 App 上鎖。** 長按 App 圖示，選「需要使用 Face ID」。銀行、支付、購物、訊息、郵件、照片都建議鎖。你正看著手機時，Face ID 可能會自動通過。
- **不要依賴內建的核准功能。** v0.4.22 會檢查按鈕文字，但只認得少數英文和韓文，看不懂「付款」「轉帳」「刪除」，也不會擋銀行 App。
- **寫給 AI 的規則不是鎖。** 它要靠 AI 自己遵守，前幾次請看著它操作。
- **傳檔和腳本功能預設不開。** agent-iphone 共有 30 個功能，這裡唯讀開 4 個，操控開 7 個。

### 私人資料放在哪

密碼、配對鑰匙和設定都存在 `%USERPROFILE%\.iphone-ai-remote`，不在這個專案資料夾裡。**絕對不要上傳那個資料夾。** 拿到配對鑰匙，又連得到你的 Tailscale 的人，就可能操控你的手機。

### 完全收回權限

1. 執行 `uninstall.ps1`，移除捷徑和 Tailscale 分享。
2. 在 iPhone「設定 → 隱私權與安全性 → 開發者模式」移除這台電腦。
3. 刪除 `%USERPROFILE%\.iphone-ai-remote`。

只想換密碼的話，刪掉 `token.txt`，再重跑 `3-setup.ps1`。

## 測試狀況

| 項目 | 結果 |
|---|---|
| iPhone 16 Pro Max、iOS 27.3，經 Tailscale 讀畫面 | 約 2 秒 |
| 雲端 AI 經 Tailscale 讀畫面、點開 App、回主畫面 | 成功 |
| `1-install`、`3-setup`、`start`、`stop`、`check`、`uninstall` | 實測通過（1-install 用已下載的檔案測，沒重新下載） |
| `2-pair.ps1` 完整流程 | **尚未實測**，只測過防呆，配對指令本身手動用過 |
| `-Autostart` 後真的重新開機 | **尚未實測**，手動執行過同樣做法的啟動捷徑 |
| iPhone 和電腦在完全不同的網路 | **尚未實測** |
| iPad | 可以操控，但不穩定，見[疑難排解](docs/troubleshooting.md#ipad) |

遇到問題請看 [docs/troubleshooting.md](docs/troubleshooting.md)。

## 授權與致謝

[agent-iphone](https://github.com/minpeter/agent-iphone) 由 minpeter 開發，採 AGPL-3.0 授權，由安裝程式從官方頁面下載，不隨這個專案散布。
