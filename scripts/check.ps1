# Checks the service through its Tailscale address: password, enabled tools and one screen read.
. "$PSScriptRoot\common.ps1"

$config = Get-Config
$name = ((tailscale status --json | Out-String) | ConvertFrom-Json).Self.DNSName.TrimEnd('.')
$url = "http://${name}:$($config.port)/mcp"
$token = [IO.File]::ReadAllText($TokenFile).Trim()
$session = @{}

function Send-Mcp($body, $password) {
    $headers = @{ Accept = 'application/json, text/event-stream'; Authorization = "Bearer $password" } + $session
    try {
        $r = Invoke-WebRequest -Uri $url -Method Post -UseBasicParsing -TimeoutSec 45 -Headers $headers `
            -ContentType 'application/json' -Body ($body | ConvertTo-Json -Depth 8 -Compress)
    } catch {
        if ($_.Exception.Response) { return @{ code = [int]$_.Exception.Response.StatusCode } }
        throw
    }
    if ($r.Headers['Mcp-Session-Id']) { $session['Mcp-Session-Id'] = [string]$r.Headers['Mcp-Session-Id'] }
    $text = [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray())
    $data = $text -split "`n" | Where-Object { $_ -like 'data:*{*' } | Select-Object -Last 1
    if ($data) { $text = $data.Substring(5) }
    @{ code = [int]$r.StatusCode; json = $(if ($text.Trim()) { $text | ConvertFrom-Json }) }
}

"網址：$url"
$init = @{ jsonrpc = '2.0'; id = 1; method = 'initialize'; params = @{
        protocolVersion = '2025-03-26'; capabilities = @{}; clientInfo = @{ name = 'check'; version = '1' } } }
$bad = (Send-Mcp $init 'wrong-password').code
"錯誤密碼：HTTP $bad $(if ($bad -eq 401) { '（正確，已拒絕）' } else { '（異常，請關閉服務）' })"
$ok = (Send-Mcp $init $token).code
"正確密碼：HTTP $ok"
if ($bad -ne 401 -or $ok -ne 200) { exit 1 }
$null = Send-Mcp @{ jsonrpc = '2.0'; method = 'notifications/initialized' } $token
$tools = (Send-Mcp @{ jsonrpc = '2.0'; id = 2; method = 'tools/list'; params = @{} } $token).json.result.tools
"開放的功能：$($tools.name -join ', ')"
$watch = [Diagnostics.Stopwatch]::StartNew()
$read = Send-Mcp @{ jsonrpc = '2.0'; id = 3; method = 'tools/call'; params = @{ name = 'phone_read'; arguments = @{} } } $token
$screen = ($read.json.result.content | Where-Object type -eq 'text' | Select-Object -First 1).text | ConvertFrom-Json
if (-not $screen.ok) { "讀畫面失敗：$($screen.error) $($screen.message)"; exit 1 }
'讀畫面：成功，{0} 個元素，{1:N1} 秒' -f $screen.element_count, $watch.Elapsed.TotalSeconds
