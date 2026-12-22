# Shared settings. Everything private (password, pairing key, config) lives in $DataDir,
# never inside this repository. Do not move $DataDir under AppData: apps installed as MSIX
# packages see a private copy of AppData, so an autostarted service may not find the files.
$ErrorActionPreference = 'Stop'

$Version = '0.4.22'
$AssetName = "agent-iphone-v$Version-windows-x86_64"
$AssetSha256 = '2d4f8fc0d7a06fea084dd44e1e72ed3e22f1252550c2c6c9cdbdfca236bfcc30'
$AssetUrl = "https://github.com/minpeter/agent-iphone/releases/download/v$Version/$AssetName.zip"

$DataDir = if ($env:IPHONE_AI_HOME) { $env:IPHONE_AI_HOME } else { Join-Path $env:USERPROFILE '.iphone-ai-remote' }
$BinDir = Join-Path $DataDir "bin\$AssetName"
$CliExe = Join-Path $BinDir 'agent-iphone.exe'
$McpExe = Join-Path $BinDir 'agent-iphone-mcp.exe'
$ConfigFile = Join-Path $DataDir 'config.json'
$TokenFile = Join-Path $DataDir 'token.txt'
$PairingDir = Join-Path $DataDir 'pairings'
$RuntimeDir = Join-Path $DataDir 'runtime'

$ReadTools = 'phone_status', 'phone_read', 'phone_observe', 'phone_find'
$ControlTools = $ReadTools + @('phone_act', 'phone_wait', 'phone_control_lock')

function Protect-Path($path) {
    # Only the current Windows user may open it.
    $rule = if (Test-Path $path -PathType Container) { "$($env:USERNAME):(OI)(CI)F" } else { "$($env:USERNAME):F" }
    $null = icacls $path /inheritance:r /grant:r $rule
    if ($LASTEXITCODE -ne 0) { throw "無法設定權限：$path" }
}

function Get-Config {
    if (-not (Test-Path $ConfigFile)) { throw '找不到設定，請先執行 2-pair.ps1。' }
    Get-Content $ConfigFile -Raw -Encoding UTF8 | ConvertFrom-Json
}

function Save-Config($config) {
    $null = New-Item -ItemType Directory -Force $DataDir
    [IO.File]::WriteAllText($ConfigFile, ($config | ConvertTo-Json -Depth 5))
}

function Get-ServiceProcess {
    @(Get-Process agent-iphone-mcp -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $McpExe })
}

function Test-LocalPort($port) {
    # Tailscale Serve listens on the same port number on the Tailscale address, so check 127.0.0.1 only.
    [bool](Get-NetTCPConnection -LocalAddress 127.0.0.1 -LocalPort $port -State Listen -ErrorAction SilentlyContinue)
}
