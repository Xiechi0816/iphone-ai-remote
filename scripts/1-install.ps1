# Step 1: download agent-iphone from its official GitHub release and verify the checksum.
. "$PSScriptRoot\common.ps1"

$zip = Join-Path $DataDir "$AssetName.zip"
$null = New-Item -ItemType Directory -Force $DataDir
if (-not (Test-Path $zip)) {
    '下載 agent-iphone（約 30 MB）...'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -Uri $AssetUrl -OutFile $zip -UseBasicParsing
}
$hash = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if ($hash -ne $AssetSha256) { throw "SHA256 不符，已停止。請刪除 $zip 後重試。實際值：$hash" }
Expand-Archive -Path $zip -DestinationPath (Join-Path $DataDir 'bin') -Force
if (-not (Test-Path $McpExe)) { throw "解壓後找不到 $McpExe" }
"完成：$(& $CliExe --version)"
