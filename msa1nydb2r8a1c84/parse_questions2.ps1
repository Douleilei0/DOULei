$ErrorActionPreference = "Stop"
$inPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\questions_raw.txt"
$outPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\questions.json"

$lines = Get-Content $inPath -Encoding UTF8
$totalLines = $lines.Count
Write-Host "Total lines: $totalLines"

# Find section markers by matching pattern - look for lines containing section indicators
$singleStart = -1
$multiStart = -1
$judgeStart = -1

for ($i = 0; $i -lt $totalLines; $i++) {
    $line = $lines[$i]
    # Match patterns like "1." at start followed by question text with parenthesized answer
    if ($line -match '^\s*\d+\.\s*\(') {
        # This could be a true/false question
    }
}

# Use known section header line numbers (0-indexed)
# Section headers are at lines containing the section descriptions
# Find them by looking for lines that start with numbers 1-3 followed by period and contain parentheses pattern
for ($i = 0; $i -lt $totalLines; $i++) {
    $line = $lines[$i].Trim()
    # Section 1 starts around line 35 (0-indexed)
    # Look for the first question "1." after a section header
}

# Let's find sections by looking for the specific pattern of section headers
# The headers contain the word patterns we can match on
for ($i = 0; $i -lt $totalLines; $i++) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($lines[$i])
    $lineStr = [System.Text.Encoding]::UTF8.GetString($bytes)
    # Section headers contain unique character sequences
    # Single choice: contains "A-E" pattern in description
    if ($lineStr -match '\(A\)' -or $lineStr -match 'ABCDEF') {
        # Not helpful
    }
}

# Alternative: just scan for known patterns
# The section headers are at these approximate lines (from file reading):
# Line 35 (0-idx 34): single choice section header
# Line 553 (0-idx 552): multi choice section header  
# Line 952 (0-idx 951): true/false section header

# Let's find them by scanning for lines that match "question 1" pattern after a gap
$singleStart = 35  # 0-indexed, first question after header
$multiStart = 553  
$judgeStart = 952  

# But these might be off. Let's verify by checking content
Write-Host "Line 35: $($lines[35])"
Write-Host "Line 553: $($lines[553])"
Write-Host "Line 952: $($lines[952])"

# Find actual section starts - look for lines containing section markers
# We know the file has sections. Let's find them by looking for the header patterns
# Headers contain characters like: single=choice, multi=choice, true=false
# In the raw file, headers are at specific lines. Let's find them:
for ($i = 0; $i -lt $totalLines; $i++) {
    $l = $lines[$i]
    if ($l -match '^\d+\.' -and $i -lt 40) {
        # Found first question
        if ($singleStart -eq -1) { $singleStart = $i }
    }
}

# Actually, let's just scan all lines to find section boundaries
$firstSingleQ = -1
$firstMultiQ = -1
$firstJudgeQ = -1

for ($i = 0; $i -lt $totalLines; $i++) {
    $l = $lines[$i].Trim()
    # True/false questions have pattern like "1. ( x ) text" 
    if ($firstJudgeQ -eq -1 -and $i -gt 900) {
        if ($l -match '^\d+\.\s*[\(\x28]') {
            # Could be a true/false question
            if ($l -match '\)\s') {
                $firstJudgeQ = $i
                Write-Host "Found first judge at line $i`: $l"
            }
        }
    }
}

# Let me take a simpler approach - parse based on content patterns
# I'll find section boundaries by looking for large number resets
$sections = @()
$lastQNum = 0
$sectionStartLine = 0

for ($i = 35; $i -lt $totalLines; $i++) {
    $l = $lines[$i].Trim()
    if ($l -match '^(\d+)\.') {
        $qNum = [int]$Matches[1]
        if ($qNum -eq 1 -and $lastQNum -gt 10) {
            # New section starts
            $sections += @{
                startLine = $sectionStartLine
                endLine = $i
            }
            $sectionStartLine = $i
            Write-Host "Section boundary at line $i (last Q was $lastQNum)"
        }
        $lastQNum = $qNum
    }
}
# Add final section
$sections += @{
    startLine = $sectionStartLine
    endLine = $totalLines
}

Write-Host "Found $($sections.Count) sections"
foreach ($s in $sections) {
    Write-Host "  Section: lines $($s.startLine) to $($s.endLine)"
}

# Now parse each section
function Parse-ChoiceQuestions($lines, $startIdx, $endIdx, $isTrueFalse) {
    $questions = @()
    $i = $startIdx
    while ($i -lt $endIdx) {
        $line = $lines[$i].Trim()
        if ($line -match '^(\d+)\.\s*(.*)') {
            $qNum = [int]$Matches[1]
            $rest = $Matches[2]
            
            if ($isTrueFalse) {
                # Pattern: "N. ( mark ) text" or "N.( mark )text"
                if ($rest -match '\(\s*(.)\s*\)\s*(.*)') {
                    $mark = $Matches[1]
                    $qText = $Matches[2].Trim()
                    $qText = $qText -replace '\s+', ' '
                    
                    # Determine answer: checkmark = true, x = false
                    $answer = $null
                    $byte = [System.Text.Encoding]::UTF8.GetBytes($mark)[0]
                    # Checkmark character
                    if ($mark -eq ([char]0x221A).ToString() -or $mark -eq ([char]0x2713).ToString() -or $mark -eq ([char]0x2714).ToString()) {
                        $answer = 'true'
                    }
                    # X marks  
                    if ($mark -eq 'x' -or $mark -eq 'X' -or $mark -eq ([char]0x00D7).ToString() -or $mark -eq ([char]0x2715).ToString() -or $mark -eq ([char]0x2716).ToString() -or $mark -eq ([char]0x2717).ToString() -or $mark -eq ([char]0x2718).ToString()) {
                        $answer = 'false'
                    }
                    
                    if ($answer -and $qText -ne '') {
                        $questions += @{
                            id = $qNum
                            question = $qText
                            answer = $answer
                        }
                    }
                }
                $i++
            } else {
                # Choice question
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
                
                # Extract answer from parentheses
                $answer = ""
                # Match patterns like (A), (B), (A B C D), etc.
                $ansMatch = [regex]::Match($allText, '\(\s*([A-E](?:\s*[A-E])*)\s*\)')
                if ($ansMatch.Success) {
                    $answer = $ansMatch.Groups[1].Value -replace '\s+', ''
                    # Sort letters
                    $arr = $answer.ToCharArray() | Sort-Object
                    $answer = -join $arr
                }
                
                # Also try fullwidth parentheses
                if ($answer -eq '') {
                    $ansMatch = [regex]::Match($allText, '[\uff08]\s*([A-E](?:\s*[A-E])*)\s*[\uff09]')
                    if ($ansMatch.Success) {
                        $answer = $ansMatch.Groups[1].Value -replace '\s+', ''
                        $arr = $answer.ToCharArray() | Sort-Object
                        $answer = -join $arr
                    }
                }
                
                # Try mixed patterns
                if ($answer -eq '') {
                    $ansMatch = [regex]::Match($allText, '\(\s*([A-E])\s*\)')
                    if ($ansMatch.Success) {
                        $answer = $ansMatch.Groups[1].Value
                    }
                }
                
                # Remove answer marker from text
                $cleanText = $allText
                $cleanText = $cleanText -replace '\(\s*[A-E](?:\s*[A-E])*\s*\)', '(  )'
                $cleanText = $cleanText -replace '[\uff08]\s*[A-E](?:\s*[A-E])*\s*[\uff09]', '(  )'
                
                # Extract options
                $options = @{}
                $optPattern = '([A-E])\.\s*'
                $optMatches = [regex]::Matches($allText, $optPattern)
                $positions = @()
                foreach ($m in $optMatches) {
                    $positions += @{
                        letter = $m.Groups[1].Value
                        index = $m.Index
                    }
                }
                
                for ($k = 0; $k -lt $positions.Count; $k++) {
                    $letter = $positions[$k].letter
                    $startIdx2 = $positions[$k].index + 3  # After "X. "
                    $endIdx2 = if ($k -lt $positions.Count - 1) { $positions[$k + 1].index } else { $allText.Length }
                    $optText = $allText.Substring($startIdx2, $endIdx2 - $startIdx2).Trim()
                    $optText = $optText -replace '\s+', ' '
                    if ($optText -ne '') {
                        $options[$letter] = $optText
                    }
                }
                
                # Clean question text - everything before first option
                $qText = $cleanText
                $firstA = $qText.IndexOf('A.')
                $firstB = $qText.IndexOf('B.')
                
                if ($firstA -gt 0) {
                    $qText = $qText.Substring(0, $firstA).Trim()
                } elseif ($firstB -gt 0) {
                    $qText = $qText.Substring(0, $firstB).Trim()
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
            }
        } else {
            $i++
        }
    }
    return $questions
}

# Parse sections
Write-Host "`nParsing section 1 (single choice)..."
$singleQuestions = Parse-ChoiceQuestions $lines $sections[0].startLine $sections[0].endLine $false
Write-Host "Single choice: $($singleQuestions.Count) questions"

Write-Host "Parsing section 2 (multi choice)..."
$multiQuestions = Parse-ChoiceQuestions $lines $sections[1].startLine $sections[1].endLine $false
Write-Host "Multi choice: $($multiQuestions.Count) questions"

Write-Host "Parsing section 3 (true/false)..."
$judgeQuestions = Parse-ChoiceQuestions $lines $sections[2].startLine $sections[2].endLine $true
Write-Host "True/false: $($judgeQuestions.Count) questions"

# Build result
$result = @{
    singleChoice = $singleQuestions
    multiChoice = $multiQuestions
    trueFalse = $judgeQuestions
}

$json = $result | ConvertTo-Json -Depth 5
[System.IO.File]::WriteAllText($outPath, $json, [System.Text.Encoding]::UTF8)
Write-Host "`nJSON written to: $outPath"
Write-Host "Done!"

# Print some samples for verification
if ($singleQuestions.Count -gt 0) {
    Write-Host "`n--- Sample single choice Q1 ---"
    $singleQuestions[0] | ConvertTo-Json -Depth 3
}
if ($multiQuestions.Count -gt 0) {
    Write-Host "`n--- Sample multi choice Q1 ---"
    $multiQuestions[0] | ConvertTo-Json -Depth 3
}
if ($judgeQuestions.Count -gt 0) {
    Write-Host "`n--- Sample true/false Q1 ---"
    $judgeQuestions[0] | ConvertTo-Json -Depth 3
}
