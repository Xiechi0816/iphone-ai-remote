# Stops the service. The AI is disconnected immediately.
param([switch]$Notify)
. "$PSScriptRoot\common.ps1"

Get-ServiceProcess | Stop-Process -Force -Confirm:$false
Start-Sleep -Milliseconds 700
$left = (Get-ServiceProcess).Count
if ($left) { $text = '關閉失敗，請直接關掉 iPhone 的 Tailscale。'; $icon = 16 }
else { $text = '已關閉，AI 不能再連到你的 iPhone。'; $icon = 64 }
if ($Notify) { $null = (New-Object -ComObject WScript.Shell).Popup($text, 6, 'iPhone AI 操控', $icon) }
$text
if ($left) { exit 1 }
