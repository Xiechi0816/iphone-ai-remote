# Step 2: pair the iPhone once over USB and save its Tailscale address.
param([Parameter(Mandatory)][string]$TailnetIp)
. "$PSScriptRoot\common.ps1"

$ip = $null
if (-not [Net.IPAddress]::TryParse($TailnetIp, [ref]$ip) -or $TailnetIp -notmatch '^100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.') {
    throw 'TailnetIp 要填 iPhone 的 Tailscale 位址（100.64.x.x 到 100.127.x.x）。'
}
foreach ($d in $PairingDir, $RuntimeDir) { $null = New-Item -ItemType Directory -Force $d }
Protect-Path $PairingDir
$env:AGENT_IPHONE_PAIRING_DIR = $PairingDir
$env:AGENT_IPHONE_RUNTIME_DIR = $RuntimeDir

$found = ((& $CliExe --no-daemon devices) -join "`n") | ConvertFrom-Json
$usb = @($found.devices | Where-Object { $_.transport -eq 'usb' })
if ($usb.Count -ne 1) { throw "請只用 USB 接一台裝置並解鎖，目前找到 $($usb.Count) 台。" }
"裝置：$($usb[0].product_type)，系統 $($usb[0].ios_version)"

# The result names the key file; keep it off the screen.
$result = ((& $CliExe --no-daemon --transport usb --udid $usb[0].udid connect pair) -join "`n") | ConvertFrom-Json
if (-not $result.ok) { throw "配對失敗：$($result.error) $($result.message)" }

$port = 8787
if (Test-Path $ConfigFile) { $port = (Get-Config).port }
Save-Config ([ordered]@{ udid = $usb[0].udid; tailnetIp = $TailnetIp; port = $port; allowControl = $false; tools = $ReadTools })
'配對完成，可以拔線了。下一步：3-setup.ps1'
