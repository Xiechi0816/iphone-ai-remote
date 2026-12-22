# Starts the service on 127.0.0.1; Tailscale Serve forwards tailnet traffic to it.
param([switch]$Notify)
. "$PSScriptRoot\common.ps1"

function Show-Note($text, $icon) {
    if ($Notify) { $null = (New-Object -ComObject WScript.Shell).Popup($text, 6, 'iPhone AI 操控', $icon) }
    $text
}

$config = Get-Config
if ((Get-ServiceProcess).Count) { Show-Note '服務已經開著。' 64; exit 0 }
if (Test-LocalPort $config.port) { Show-Note "連接埠 $($config.port) 被別的程式佔用。" 16; exit 1 }

$null = New-Item -ItemType Directory -Force $RuntimeDir
# The password goes through the environment so it does not show up in the process list.
$env:AGENT_IPHONE_MCP_TOKEN = [IO.File]::ReadAllText($TokenFile).Trim()
$env:AGENT_IPHONE_RUNTIME_DIR = $RuntimeDir
$env:AGENT_IPHONE_PAIRING_DIR = $PairingDir
$env:AGENT_IPHONE_ALLOW_CONTROL = $null

$arguments = @(
    '--no-daemon', '--udid', $config.udid, '--transport', 'wifi', '--tailnet-ip', $config.tailnetIp,
    '--schema-profile', 'strict_mcp', '--tools', ($config.tools -join ','),
    # The listener stays on loopback. --allow-non-loopback only lets requests carry the tailnet
    # host name, and agent-iphone refuses to use it without a password.
    '--http', "127.0.0.1:$($config.port)", '--allow-non-loopback'
)
if ($config.allowControl) { $arguments += '--allow-control', '--require-human-approval' }

$p = Start-Process -FilePath $McpExe -ArgumentList $arguments -WindowStyle Hidden -PassThru `
    -RedirectStandardOutput (Join-Path $DataDir 'out.log') -RedirectStandardError (Join-Path $DataDir 'err.log')
$env:AGENT_IPHONE_MCP_TOKEN = $null

foreach ($i in 1..20) {
    Start-Sleep -Milliseconds 500
    if ($p.HasExited) { break }
    if (Test-LocalPort $config.port) { Show-Note '已開啟，AI 現在可以連到你的 iPhone。' 64; exit 0 }
}
Show-Note "開啟失敗，請看 $(Join-Path $DataDir 'err.log')" 16
exit 1
