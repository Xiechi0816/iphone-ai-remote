# Stops the service, removes the shortcuts and the Tailscale share. Keeps the private data folder.
. "$PSScriptRoot\common.ps1"

& "$PSScriptRoot\stop.ps1"
$port = (Get-Config).port
if (tailscale serve status | Select-String -SimpleMatch "http://127.0.0.1:$port") {
    $null = tailscale serve "--http=$port" off
}
$links = @(
    (Join-Path ([Environment]::GetFolderPath('Desktop')) '開啟 iPhone AI 操控.lnk'),
    (Join-Path ([Environment]::GetFolderPath('Desktop')) '關閉 iPhone AI 操控.lnk'),
    (Join-Path ([Environment]::GetFolderPath('Startup')) 'iPhone AI remote.lnk')
)
$links | Where-Object { Test-Path $_ } | Remove-Item -Confirm:$false
'已移除捷徑和 Tailscale 分享。'
"密碼和配對檔還在：$DataDir（確定不用了再自己刪除）"
'最後請到 iPhone「設定 → 隱私權與安全性 → 開發者模式」移除這台電腦的配對。'
