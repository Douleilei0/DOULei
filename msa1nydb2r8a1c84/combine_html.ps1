$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$templatePath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\quiz_template.html"
$htmlPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\outputs\quiz.html"

# Read the template which contains the JSON data
$template = [System.IO.File]::ReadAllText($templatePath, [System.Text.Encoding]::UTF8)

# Extract the JSON data from the template
$jsonMatch = [regex]::Match($template, "const QUESTIONS = ({.*?});")
if (-not $jsonMatch.Success) {
    Write-Host "ERROR: Could not find QUESTIONS JSON in template"
    exit 1
}
$jsonData = $jsonMatch.Groups[1].Value

# Also extract counts
$singleMatch = [regex]::Match($template, "const TOTAL_SINGLE = (\d+);")
$multiMatch = [regex]::Match($template, "const TOTAL_MULTI = (\d+);")
$judgeMatch = [regex]::Match($template, "const TOTAL_JUDGE = (\d+);")
$allMatch = [regex]::Match($template, "const TOTAL_ALL = (\d+);")

$singleCount = $singleMatch.Groups[1].Value
$multiCount = $multiMatch.Groups[1].Value
$judgeCount = $judgeMatch.Groups[1].Value
$allCount = $allMatch.Groups[1].Value

Write-Host "Extracted data: Single=$singleCount, Multi=$multiCount, Judge=$judgeCount, All=$allCount"
Write-Host "JSON length: $($jsonData.Length) chars"

# Read the HTML body template
$bodyTemplatePath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\quiz_body.html"

if (Test-Path $bodyTemplatePath) {
    $body = [System.IO.File]::ReadAllText($bodyTemplatePath, [System.Text.Encoding]::UTF8)
    $body = $body -replace '__QUESTIONS_JSON__', $jsonData
    $body = $body -replace '__SINGLE_COUNT__', $singleCount
    $body = $body -replace '__MULTI_COUNT__', $multiCount
    $body = $body -replace '__JUDGE_COUNT__', $judgeCount
    $body = $body -replace '__ALL_COUNT__', $allCount
    
    [System.IO.File]::WriteAllText($htmlPath, $body, [System.Text.Encoding]::UTF8)
    Write-Host "HTML written to: $htmlPath"
    Write-Host "File size: $((Get-Item $htmlPath).Length) bytes"
} else {
    Write-Host "Body template not found at: $bodyTemplatePath"
    Write-Host "Please create it first"
}
