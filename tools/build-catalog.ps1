# Сборка статичных страниц каталога из js/products.js.
# Запуск из папки сайта:  powershell -ExecutionPolicy Bypass -File tools\build-catalog.ps1 [-Version 12151200]
# Пишет страницы разделов, product-<id>.html для каждого товара и sitemap.html, затем вставляет шапку и подвал.
param([string]$Version = (Get-Date -Format 'MMddHHmm'))

# вывод Chrome — UTF-8 (иначе кириллица читается в кодировке консоли)
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$root = Split-Path -Parent $PSScriptRoot
$chrome = 'C:\Program Files\Google\Chrome\Application\chrome.exe'
$gen = 'file:///' + ($root -replace '\\', '/') + '/tools/build-catalog.html?v=' + $Version

$dom = & $chrome --headless=new --disable-gpu --allow-file-access-from-files --virtual-time-budget=15000 --dump-dom $gen 2>$null | Out-String
$m = [regex]::Match($dom, '<pre id="out">([\s\S]*?)</pre>')
if (-not $m.Success -or -not $m.Groups[1].Value) { throw 'Генератор не вернул данные' }
$data = [System.Net.WebUtility]::HtmlDecode($m.Groups[1].Value) | ConvertFrom-Json

$utf8 = New-Object System.Text.UTF8Encoding($false)
# удалить устаревшие карточки товаров
Get-ChildItem $root -Filter 'product-*.html' | Remove-Item
$n = 0
foreach ($p in $data.files.PSObject.Properties) {
  [IO.File]::WriteAllText((Join-Path $root $p.Name), $p.Value, $utf8)
  $n++
}
"Страниц каталога: $n (v=$Version)"
"Проверка ширины заголовков: " + ($data.check | ConvertTo-Json -Compress)

# шапка, каталог и подвал — статичной разметкой
& (Join-Path $PSScriptRoot 'build-layout.ps1') | Select-Object -Last 1
