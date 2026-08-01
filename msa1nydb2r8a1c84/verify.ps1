[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$json = Get-Content 'C:\Users\电脑\.qwenworkcn\workspace\msa1nydb2r8a1c84\quiz_template.html' -Raw -Encoding UTF8
$m = [regex]::Match($json, 'const QUESTIONS = ({.*?});')
$data = $m.Groups[1].Value | ConvertFrom-Json

# Check question 44
$q44 = $data.singleChoice | Where-Object { $_.id -eq 44 }
Write-Host "Q44:" 
Write-Host ($q44 | ConvertTo-Json -Depth 3)

# Check question 72
$q72 = $data.singleChoice | Where-Object { $_.id -eq 72 }
Write-Host "Q72:"
Write-Host ($q72 | ConvertTo-Json -Depth 3)

# Check question 133
$q133 = $data.singleChoice | Where-Object { $_.id -eq 133 }
Write-Host "Q133:"
Write-Host ($q133 | ConvertTo-Json -Depth 3)

# Check question 160
$q160 = $data.singleChoice | Where-Object { $_.id -eq 160 }
Write-Host "Q160:"
Write-Host ($q160 | ConvertTo-Json -Depth 3)

# Count
Write-Host "Single: $($data.singleChoice.Count)"
Write-Host "Multi: $($data.multiChoice.Count)"
Write-Host "Judge: $($data.trueFalse.Count)"

# Check Q43 option D (was merged)
$q43 = $data.singleChoice | Where-Object { $_.id -eq 43 }
Write-Host "Q43 D: $($q43.options.D)"

# Check Q200 option D (was merged with section header)
$q200 = $data.singleChoice | Where-Object { $_.id -eq 200 }
Write-Host "Q200 D: $($q200.options.D)"
