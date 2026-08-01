[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$templatePath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\quiz_template.html"
$json = [System.IO.File]::ReadAllText($templatePath, [System.Text.Encoding]::UTF8)
$m = [regex]::Match($json, 'const QUESTIONS = ({.*?});')
$data = $m.Groups[1].Value | ConvertFrom-Json

$q44 = $data.singleChoice | Where-Object { $_.id -eq 44 }
Write-Host "Q44: $($q44.question)"

$q72 = $data.singleChoice | Where-Object { $_.id -eq 72 }
Write-Host "Q72: $($q72.question)"

$q133 = $data.singleChoice | Where-Object { $_.id -eq 133 }
Write-Host "Q133: $($q133.question)"

$q160 = $data.singleChoice | Where-Object { $_.id -eq 160 }
Write-Host "Q160: $($q160.question)"

Write-Host "Single: $($data.singleChoice.Count)"
Write-Host "Multi: $($data.multiChoice.Count)"
Write-Host "Judge: $($data.trueFalse.Count)"

$q43 = $data.singleChoice | Where-Object { $_.id -eq 43 }
Write-Host "Q43 D: $($q43.options.D)"

$q200 = $data.singleChoice | Where-Object { $_.id -eq 200 }
Write-Host "Q200 D: $($q200.options.D)"
