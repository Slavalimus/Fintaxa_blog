# Публикация истории №6 «Куда пропал вычет?» в Telegram тремя сообщениями:
#   1) sendPhoto: картинка + часть 1 (подпись)
#   2) sendMessage: часть 2 (текст)
#   3) sendMessage: часть 3 (текст)
# Все отправки — multipart/form-data через System.Net.Http.HttpClient (PowerShell 5.1).
# parse_mode не задаём: тексты — чистый текст.
# Запуск: powershell -File scripts\tg_publish_story6.ps1
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Net.Http

$root    = Split-Path -Parent $PSScriptRoot
$cfg     = Get-Content "$root\config\telegram.secure.json" -Raw | ConvertFrom-Json
$token   = $cfg.bot_token
$chat    = $cfg.channel          # @fintaxa_explains
$apiBase = "https://api.telegram.org/bot$token"

$imgPath = "$root\images\Финтакса и Лукерья Петровна.png"
$part1   = Get-Content "$root\posts\2026-12-13_standartnye-vychety_tg_part1.txt" -Raw -Encoding UTF8
$part2   = Get-Content "$root\posts\2026-12-13_standartnye-vychety_tg_part2.txt" -Raw -Encoding UTF8
$part3   = Get-Content "$root\posts\2026-12-13_standartnye-vychety_tg_part3.txt" -Raw -Encoding UTF8

if ($part1.Length -gt 1024) { throw "Подпись превышает 1024 символа: $($part1.Length)" }
if ($part2.Length -gt 4096) { throw "Часть 2 превышает 4096 символов: $($part2.Length)" }
if ($part3.Length -gt 4096) { throw "Часть 3 превышает 4096 символов: $($part3.Length)" }
if (-not (Test-Path $imgPath)) { throw "Картинка не найдена: $imgPath" }

function Invoke-TelegramMultipart([string]$method, [hashtable]$fields, [hashtable]$files) {
    $client = New-Object System.Net.Http.HttpClient
    $client.Timeout = [TimeSpan]::FromSeconds(90)
    try {
        $mp = New-Object System.Net.Http.MultipartFormDataContent
        foreach ($k in $fields.Keys) {
            $mp.Add((New-Object System.Net.Http.StringContent([string]$fields[$k], [System.Text.Encoding]::UTF8, "text/plain")), $k)
        }
        foreach ($k in $files.Keys) {
            $bytes = [System.IO.File]::ReadAllBytes($files[$k])
            $bc = New-Object System.Net.Http.ByteArrayContent (,$bytes)
            $bc.Headers.ContentType = New-Object System.Net.Http.Headers.MediaTypeHeaderValue "image/png"
            $mp.Add($bc, $k, [System.IO.Path]::GetFileName($files[$k]))
        }
        $resp = $client.PostAsync("$apiBase/$method", $mp).Result
        $raw  = $resp.Content.ReadAsByteArrayAsync().Result
        return [System.Text.Encoding]::UTF8.GetString($raw)
    } finally {
        $client.Dispose()
    }
}

function Send-TelegramPart([string]$label, [string]$method, [hashtable]$fields, [hashtable]$files) {
    $json = Invoke-TelegramMultipart $method $fields $files
    Write-Host "${label}: $json"
    $obj = $json | ConvertFrom-Json
    if (-not $obj.ok) {
        $desc = $obj.description
        throw "${label} вернул ok:false. description: $desc"
    }
    return $obj.result.message_id
}

# --- сообщение 1: фото + подпись ---
$id1 = Send-TelegramPart "sendPhoto (часть 1)" "sendPhoto" @{
    chat_id = $chat
    caption = $part1
} @{ photo = $imgPath }

# --- сообщение 2: текст (без parse_mode — чистый текст) ---
$id2 = Send-TelegramPart "sendMessage (часть 2)" "sendMessage" @{
    chat_id = $chat
    text    = $part2
} @{}

# --- сообщение 3: текст (без parse_mode — чистый текст) ---
$id3 = Send-TelegramPart "sendMessage (часть 3)" "sendMessage" @{
    chat_id = $chat
    text    = $part3
} @{}

Write-Output "MESSAGE_IDS: $id1,$id2,$id3"
Write-Output "LINKS: https://t.me/fintaxa_explains/$id1 https://t.me/fintaxa_explains/$id2 https://t.me/fintaxa_explains/$id3"
