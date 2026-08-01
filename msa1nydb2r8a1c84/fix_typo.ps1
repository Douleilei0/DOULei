$p = Join-Path $env:USERPROFILE '.qwenworkcn\workspace\msa1nydb2r8a1c84\outputs\quiz.html'
$c = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$wrong = [string]([char]0x7ea6) + [char]0x6536 + [char]0x53d1 + [char]0x5668
$right = [string]([char]0x7ea4) + [char]0x6536 + [char]0x53d1 + [char]0x5668
$c = $c.Replace($wrong, $right)
[System.IO.File]::WriteAllText($p, $c, [System.Text.Encoding]::UTF8)
Write-Host "Fixed"
