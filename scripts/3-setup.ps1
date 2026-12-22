# Step 3: create the password, publish the port inside the tailnet, create shortcuts, start.
# Read-only unless -AllowControl is given. Run this in a normal PowerShell window.
param([switch]$AllowControl, [switch]$Autostart, [int]$Port = 0)
. "$PSScriptRoot\common.ps1"

$config = Get-Config
if ($Port) { $config.port = $Port }
$config.allowControl = [bool]$AllowControl
$config.tools = if ($AllowControl) { $ControlTools } else { $ReadTools }

if (-not (Test-Path $TokenFile)) {
    $bytes = New-Object byte[] 32
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($bytes); $rng.Dispose()
    [IO.File]::WriteAllText($TokenFile, [Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_'))
}
Protect-Path $TokenFile

# Tailnet only. Never use "tailscale funnel": that would publish the phone to the internet.
$target = "http://127.0.0.1:$($config.port)"
$serve = (tailscale serve status --json | Out-String) | ConvertFrom-Json
$used = $serve.TCP -and $serve.TCP.PSObject.Properties[[string]$config.port]
if ($used -and -not (tailscale serve status | Select-String -SimpleMatch $target)) {
    throw "Tailscale 的 $($config.port) 已分享給別的服務，請用 -Port 換一個。"
}
if (-not $used) {
    $null = tailscale serve --bg "--http=$($config.port)" $target
    if ($LASTEXITCODE -ne 0) { throw 'tailscale serve 設定失敗。' }
}
Save-Config $config

$shell = New-Object -ComObject WScript.Shell
function New-Link($folder, $name, $script, $extra) {
    # The shortcut API can mangle non-ANSI names, so save under a plain name and rename.
    $tmp = Join-Path $folder 'iphone-ai-tmp.lnk'
    $link = $shell.CreateShortcut($tmp)
    $link.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $link.Arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSScriptRoot\$script`"$extra"
    $link.WindowStyle = 7
    $link.Save()
    Move-Item -LiteralPath $tmp -Destination (Join-Path $folder "$name.lnk") -Force
}
$desktop = [Environment]::GetFolderPath('Desktop')
New-Link $desktop '開啟 iPhone AI 操控' 'start.ps1' ' -Notify'
New-Link $desktop '關閉 iPhone AI 操控' 'stop.ps1' ' -Notify'
if ($Autostart) { New-Link ([Environment]::GetFolderPath('Startup')) 'iPhone AI remote' 'start.ps1' '' }

& "$PSScriptRoot\stop.ps1"
& "$PSScriptRoot\start.ps1"
"模式：$(if ($AllowControl) { '可操控' } else { '唯讀' })"
