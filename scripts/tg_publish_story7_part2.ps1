# Публикация истории №7 — только часть 2 (sendMessage), после того как sendPhoto (id 24) уже ушёл.
# multipart/form-data через System.Net.Http.HttpClient, PowerShell 5.1, UTF-8 BOM.
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Net.Http

$root    = Split-Path -Parent $PSScriptRoot
$cfg     = Get-Content "$root\config\telegram.secure.json" -Raw | ConvertFrom-Json
$token   = $cfg.bot_token
$chat    = $cfg.channel
$apiBase = "https://api.telegram.org/bot$token"

$part2 = Get-Content "$root\posts\2026-12-16_prodazha-imushchestva_tg_part2.txt" -Raw -Encoding UTF8
if ($part2.Length -gt 4096) { throw "Часть 2 превышает 4096 символов: $($part2.Length)" }

$client = New-Object System.Net.Http.HttpClient
$client.Timeout = [TimeSpan]::FromSeconds(120)
try {
    $mp = New-Object System.Net.Http.MultipartFormDataContent
    $mp.Add((New-Object System.Net.Http.StringContent([string]$chat, [System.Text.Encoding]::UTF8, "text/plain")), "chat_id")
    $mp.Add((New-Object System.Net.Http.StringContent([string]$part2, [System.Text.Encoding]::UTF8, "text/plain")), "text")

    $resp = $client.PostAsync("$apiBase/sendMessage", $mp).GetAwaiter().GetResult()
    if ($null -eq $resp) { throw "HttpClient вернул null вместо ответа (sendMessage)" }
    if ($null -eq $resp.Content) { throw "Ответ без тела, StatusCode: $($resp.StatusCode)" }

    $raw = $resp.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult()
    $json = [System.Text.Encoding]::UTF8.GetString($raw)
    Write-Host "HTTP $([int]$resp.StatusCode)"
    Write-Host "sendMessage (часть 2): $json"

    $obj = $json | ConvertFrom-Json
    if (-not $obj.ok) { throw "sendMessage вернул ok:false. description: $($obj.description)" }
    Write-Output "MESSAGE_ID: $($obj.result.message_id)"
    Write-Output "LINK: https://t.me/fintaxa_explains/$($obj.result.message_id)"
} finally {
    $client.Dispose()
}
