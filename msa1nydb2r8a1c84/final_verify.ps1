[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$p = Join-Path $env:USERPROFILE '.qwenworkcn\workspace\msa1nydb2r8a1c84\outputs\quiz.html'
$c = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)

# Check the HTML structure
Write-Host "File size: $($c.Length) chars"
Write-Host "Has DOCTYPE: $($c.StartsWith('<!DOCTYPE'))"
Write-Host "Has QUESTIONS: $($c.Contains('const QUESTIONS'))"
Write-Host "Has init(): $($c.Contains('init()'))"
Write-Host "Has startQuiz: $($c.Contains('function startQuiz'))"
Write-Host "Has renderQuestion: $($c.Contains('function renderQuestion'))"
Write-Host "Has submitQuiz: $($c.Contains('function submitQuiz'))"

# Count questions
$m = [regex]::Match($c, 'const QUESTIONS = ({.*?});')
if ($m.Success) {
    $data = $m.Groups[1].Value | ConvertFrom-Json
    Write-Host "Single: $($data.singleChoice.Count)"
    Write-Host "Multi: $($data.multiChoice.Count)"
    Write-Host "Judge: $($data.trueFalse.Count)"
    Write-Host "Total: $($data.singleChoice.Count + $data.multiChoice.Count + $data.trueFalse.Count)"
    
    # Verify Q72
    $q72 = $data.singleChoice | Where-Object { $_.id -eq 72 }
    Write-Host "Q72: $($q72.question)"
    
    # Check a few more
    $q1 = $data.singleChoice | Where-Object { $_.id -eq 1 }
    Write-Host "Q1: $($q1.question)"
    
    $q1m = $data.multiChoice | Where-Object { $_.id -eq 1 }
    Write-Host "MultiQ1: $($q1m.question)"
    Write-Host "MultiQ1 answer: $($q1m.answer)"
    
    $q1t = $data.trueFalse | Where-Object { $_.id -eq 1 }
    Write-Host "JudgeQ1: $($q1t.question)"
    Write-Host "JudgeQ1 answer: $($q1t.answer)"
} else {
    Write-Host "ERROR: Could not find QUESTIONS data"
}
