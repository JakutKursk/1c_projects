[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$Root,
    [switch]$IncludeTemplates,
    [switch]$UseForwardSlash
)

$ErrorActionPreference = 'Stop'

if (-not $Root) {
    $Root = $PSScriptRoot
    if (-not $Root) { $Root = (Get-Location).Path }
}
if (-not (Test-Path -LiteralPath $Root)) {
    throw "Не найден корень: $Root"
}

$rootFull = (Resolve-Path -LiteralPath $Root).Path.TrimEnd('\','/')
$sep = if ($UseForwardSlash) { '/' } else { '\' }

$processed = 0
$skipped   = 0

Get-ChildItem -LiteralPath $rootFull -Recurse -File |
    Where-Object { $_.Extension -in '.txt', '.bsl' } |
    Sort-Object FullName |
    ForEach-Object {
        $file = $_

        $rel       = $file.FullName.Substring($rootFull.Length).TrimStart('\','/')
        $relSlash  = $rel -replace '\\', '/'

        # Шаблоны-данные по умолчанию не трогаем
        if (-not $IncludeTemplates -and $relSlash -match '(^|/)Templates/') {
            $skipped++
            return
        }

        # Путь без расширения — это и есть шапка
        $headerPath = ($relSlash -replace '\.(txt|bsl)$', '') -replace '/', $sep
        $header     = "// $headerPath"

        # Читаем байты, проверяем BOM
        $bytes = [IO.File]::ReadAllBytes($file.FullName)

        if ($bytes.Length -ge 2 -and (($bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) -or ($bytes[0] -eq 0xFE -and $bytes[1] -eq 0xFF))) {
            Write-Warning "Пропускаю UTF-16: $relSlash"
            $skipped++
            return
        }

        $hasBom = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
        $enc    = New-Object System.Text.UTF8Encoding($hasBom)

        $text      = [IO.File]::ReadAllText($file.FullName, $enc)
        $firstLine = ($text -split "`r?`n", 2)[0].Trim()

        # Уже обработан — не дублируем
        if ($firstLine -eq $header) {
            $skipped++
            return
        }

        $newText = $header + "`r`n" + $text

        if ($PSCmdlet.ShouldProcess($file.FullName, "Добавить шапку: $header")) {
            [IO.File]::WriteAllText($file.FullName, $newText, $enc)
            $processed++
            Write-Host "OK    $header"
        }
    }

Write-Host ""
Write-Host "Готово. Обработано: $processed, пропущено: $skipped."