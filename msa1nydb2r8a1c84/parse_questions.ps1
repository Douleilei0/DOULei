$ErrorActionPreference = "Stop"
$inPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\questions_raw.txt"
$outPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\questions.json"

$lines = Get-Content $inPath -Encoding UTF8
$totalLines = $lines.Count
Write-Host "Total lines: $totalLines"

# Find section markers
$singleStart = -1
$multiStart = -1
$judgeStart = -1

for ($i = 0; $i -lt $totalLines; $i++) {
    if ($lines[$i] -match '一、单项选择题') { $singleStart = $i }
    elseif ($lines[$i] -match '二、多项选择题') { $multiStart = $i }
    elseif ($lines[$i] -match '三、判断题') { $judgeStart = $i }
}

Write-Host "Single: $singleStart, Multi: $multiStart, Judge: $judgeStart"

# Parse single choice questions
function Parse-SingleChoice($lines, $startIdx, $endIdx) {
    $questions = @()
    $i = $startIdx
    while ($i -lt $endIdx) {
        $line = $lines[$i].Trim()
        # Match question number pattern: starts with number followed by "."
        if ($line -match '^(\d+)\.\s*(.*)') {
            $qNum = [int]$Matches[1]
            $rest = $Matches[2]
            
            # Collect all lines until next question or section
            $allText = $rest
            $j = $i + 1
            while ($j -lt $endIdx) {
                $nextLine = $lines[$j].Trim()
                if ($nextLine -match '^\d+\.\s' -and $nextLine -notmatch '^[A-E]\.') {
                    break
                }
                if ($nextLine -eq '') {
                    $j++
                    continue
                }
                $allText += " " + $nextLine
                $j++
            }
            
            # Extract answer from parentheses like （A） or (A) or （B）
            $answer = ""
            if ($allText -match '[（(]\s*([A-E])\s*[）)]') {
                $answer = $Matches[1]
            }
            
            # Remove the answer marker from question text
            $cleanText = $allText -replace '[（(]\s*[A-E]\s*[）)]', '（  ）'
            
            # Extract options - look for A. B. C. D. E. patterns
            $options = @{}
            # Match options like "A.text" or "A. text" 
            $optMatches = [regex]::Matches($allText, '([A-E])\.\s*([^A-E]*?)(?=(?:[A-E]\.)|$)')
            foreach ($m in $optMatches) {
                $letter = $m.Groups[1].Value
                $optText = $m.Groups[2].Value.Trim()
                # Clean up option text
                $optText = $optText -replace '\s+', ' '
                if ($optText -ne '') {
                    $options[$letter] = $optText
                }
            }
            
            # Clean question text - remove options part
            $qText = $cleanText
            # Cut at first option
            $firstOptIdx = $qText.IndexOf('A.')
            if ($firstOptIdx -gt 0) {
                $qText = $qText.Substring(0, $firstOptIdx).Trim()
            }
            # Also cut at B. if no A. found
            if ($qText -match 'B\.' -and $qText -notmatch 'A\.') {
                $idx = $qText.IndexOf('B.')
                if ($idx -gt 0) { $qText = $qText.Substring(0, $idx).Trim() }
            }
            
            # Remove leading/trailing whitespace and multiple spaces
            $qText = $qText -replace '\s+', ' '
            $qText = $qText.Trim()
            
            if ($qText -ne '' -and $options.Count -gt 0 -and $answer -ne '') {
                $questions += @{
                    id = $qNum
                    question = $qText
                    options = $options
                    answer = $answer
                }
            }
            
            $i = $j
        } else {
            $i++
        }
    }
    return $questions
}

# Parse multiple choice questions (similar but answer may have multiple letters)
function Parse-MultiChoice($lines, $startIdx, $endIdx) {
    $questions = @()
    $i = $startIdx
    while ($i -lt $endIdx) {
        $line = $lines[$i].Trim()
        if ($line -match '^(\d+)\.\s*(.*)') {
            $qNum = [int]$Matches[1]
            $rest = $Matches[2]
            
            $allText = $rest
            $j = $i + 1
            while ($j -lt $endIdx) {
                $nextLine = $lines[$j].Trim()
                if ($nextLine -match '^\d+\.\s' -and $nextLine -notmatch '^[A-E]\.') {
                    break
                }
                if ($nextLine -eq '') {
                    $j++
                    continue
                }
                $allText += " " + $nextLine
                $j++
            }
            
            # Extract answer - multiple letters like (A B C D) or (A B C D E)
            $answer = ""
            if ($allText -match '[（(]\s*([A-E](?:\s*[A-E])*)\s*[）)]') {
                $answer = $Matches[1] -replace '\s+', ''
                # Split into array
                $answerArr = $answer.ToCharArray() | ForEach-Object { $_.ToString() }
                $answer = ($answerArr | Sort-Object) -join ''
            }
            
            # Remove the answer marker
            $cleanText = $allText -replace '[（(]\s*[A-E\s]*[）)]', '（  ）'
            
            # Extract options
            $options = @{}
            $optMatches = [regex]::Matches($allText, '([A-E])\.\s*([^A-E]*?)(?=(?:[A-E]\.)|$)')
            foreach ($m in $optMatches) {
                $letter = $m.Groups[1].Value
                $optText = $m.Groups[2].Value.Trim()
                $optText = $optText -replace '\s+', ' '
                if ($optText -ne '') {
                    $options[$letter] = $optText
                }
            }
            
            # Clean question text
            $qText = $cleanText
            $firstOptIdx = $qText.IndexOf('A.')
            if ($firstOptIdx -gt 0) {
                $qText = $qText.Substring(0, $firstOptIdx).Trim()
            }
            if ($qText -match 'B\.' -and $qText -notmatch 'A\.') {
                $idx = $qText.IndexOf('B.')
                if ($idx -gt 0) { $qText = $qText.Substring(0, $idx).Trim() }
            }
            $qText = $qText -replace '\s+', ' '
            $qText = $qText.Trim()
            
            if ($qText -ne '' -and $options.Count -gt 0 -and $answer -ne '') {
                $questions += @{
                    id = $qNum
                    question = $qText
                    options = $options
                    answer = $answer
                }
            }
            
            $i = $j
        } else {
            $i++
        }
    }
    return $questions
}

# Parse true/false questions
function Parse-TrueFalse($lines, $startIdx, $endIdx) {
    $questions = @()
    $i = $startIdx
    while ($i -lt $endIdx) {
        $line = $lines[$i].Trim()
        # Pattern: "N. ( √ ) text" or "N. ( × ) text" or "N.( √ )text"
        if ($line -match '^(\d+)\.\s*[（(]\s*(.)\s*[）)]\s*(.*)') {
            $qNum = [int]$Matches[1]
            $mark = $Matches[2]
            $qText = $Matches[3].Trim()
            
            # Determine answer
            $answer = if ($mark -eq '√' -or $mark -eq '√') { 'true' } else { 'false' }
            
            # Clean question text
            $qText = $qText -replace '\s+', ' '
            $qText = $qText.Trim()
            
            if ($qText -ne '') {
                $questions += @{
                    id = $qNum
                    question = $qText
                    answer = $answer
                }
            }
            $i++
        } else {
            $i++
        }
    }
    return $questions
}

Write-Host "Parsing single choice..."
$singleQuestions = Parse-SingleChoice $lines ($singleStart + 1) ($multiStart - 1)
Write-Host "Single choice questions: $($singleQuestions.Count)"

Write-Host "Parsing multiple choice..."
$multiQuestions = Parse-MultiChoice $lines ($multiStart + 1) ($judgeStart - 1)
Write-Host "Multiple choice questions: $($multiQuestions.Count)"

Write-Host "Parsing true/false..."
$judgeQuestions = Parse-TrueFalse $lines ($judgeStart + 1) ($totalLines - 1)
Write-Host "True/false questions: $($judgeQuestions.Count)"

# Build result object
$result = @{
    singleChoice = $singleQuestions
    multiChoice = $multiQuestions
    trueFalse = $judgeQuestions
}

$json = $result | ConvertTo-Json -Depth 5
[System.IO.File]::WriteAllText($outPath, $json, [System.Text.Encoding]::UTF8)
Write-Host "JSON written to: $outPath"
Write-Host "Done!"
