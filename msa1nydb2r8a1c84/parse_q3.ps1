$ErrorActionPreference = "Stop"
$inPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\questions_raw.txt"
$outPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\questions.json"

$lines = Get-Content $inPath -Encoding UTF8
$totalLines = $lines.Count

# Section boundaries found earlier
$sec1Start = 35   # first single choice Q
$sec2Start = 553  # first multi choice Q
$sec3Start = 952  # first true/false Q

# Regex patterns
$rxQNum = [regex]'^(\d+)\.'
$rxOpt = [regex]'([A-E])\.\s'
$rxAnsParen = [regex]'\(\s*([A-E](?:\s*[A-E])*)\s*\)'
$rxAnsFW = [regex]'\uff08\s*([A-E](?:\s*[A-E])*)\s*\uff09'

function Extract-Answer($text) {
    # Try regular parens
    $m = $rxAnsParen.Match($text)
    if ($m.Success) {
        $ans = $m.Groups[1].Value -replace '\s+', ''
        $arr = $ans.ToCharArray() | Sort-Object
        return -join $arr
    }
    # Try fullwidth parens  
    $m = $rxAnsFW.Match($text)
    if ($m.Success) {
        $ans = $m.Groups[1].Value -replace '\s+', ''
        $arr = $ans.ToCharArray() | Sort-Object
        return -join $arr
    }
    return ""
}

function Parse-ChoiceSection($lines, $start, $end) {
    $questions = @()
    $i = $start
    while ($i -lt $end) {
        $line = $lines[$i].Trim()
        $m = $rxQNum.Match($line)
        if (-not $m.Success) { $i++; continue }
        
        $qNum = [int]$m.Groups[1].Value
        $rest = $line.Substring($m.Length)
        
        # Collect text until next question number or end of section
        $allText = $rest
        $j = $i + 1
        while ($j -lt $end) {
            $nl = $lines[$j].Trim()
            if ($nl -eq '') { $j++; continue }
            # Check if this line starts a new question (number. but not option letter.)
            $nm = $rxQNum.Match($nl)
            if ($nm.Success) {
                # Make sure it's not something like "10.5" (decimal in option text)
                # Question numbers are at start and followed by non-digit
                $afterNum = $nl.Substring($nm.Length)
                if ($afterNum.Length -gt 0 -and $afterNum[0] -ne '.') {
                    break
                }
            }
            $allText += " " + $nl
            $j++
        }
        
        # Extract answer
        $answer = Extract-Answer $allText
        
        # Remove answer from question text
        $cleanText = $allText
        $cleanText = $cleanText -replace '\(\s*[A-E](?:\s*[A-E])*\s*\)', '(  )'
        $cleanText = $cleanText -replace '\uff08\s*[A-E](?:\s*[A-E])*\s*\uff09', '(  )'
        
        # Find option positions
        $optMatches = $rxOpt.Matches($allText)
        $positions = @()
        foreach ($om in $optMatches) {
            $positions += @{ letter = $om.Groups[1].Value; index = $om.Index; endIdx = $om.Index + $om.Length }
        }
        
        # Extract options
        $options = [ordered]@{}
        for ($k = 0; $k -lt $positions.Count; $k++) {
            $letter = $positions[$k].letter
            $startIdx2 = $positions[$k].endIdx
            $endIdx2 = if ($k -lt $positions.Count - 1) { $positions[$k + 1].index } else { $allText.Length }
            $optText = $allText.Substring($startIdx2, $endIdx2 - $startIdx2).Trim()
            $optText = $optText -replace '\s+', ' '
            if ($optText -ne '') {
                $options[$letter] = $optText
            }
        }
        
        # Question text = everything before first option
        $qText = $cleanText
        if ($positions.Count -gt 0) {
            $firstOptIdx = $positions[0].index
            # But we need to find this in cleanText, not allText
            # Since we replaced the answer, positions may be off
            # Let's find first "A." in cleanText
        }
        # Find first option marker in cleanText
        $firstOptInClean = $rxOpt.Match($cleanText)
        if ($firstOptInClean.Success) {
            $qText = $cleanText.Substring(0, $firstOptInClean.Index).Trim()
        }
        $qText = $qText -replace '\s+', ' '
        $qText = $qText.Trim()
        
        if ($qText -ne '' -and $options.Count -ge 2 -and $answer -ne '') {
            $qObj = [ordered]@{
                id = $qNum
                question = $qText
                options = $options
                answer = $answer
            }
            $questions += $qObj
        }
        
        $i = $j
    }
    return $questions
}

function Parse-TrueFalseSection($lines, $start, $end) {
    $questions = @()
    $i = $start
    while ($i -lt $end) {
        $line = $lines[$i].Trim()
        $m = $rxQNum.Match($line)
        if (-not $m.Success) { $i++; continue }
        
        $qNum = [int]$m.Groups[1].Value
        $rest = $line.Substring($m.Length).Trim()
        
        # Pattern: ( mark ) question text
        # Mark could be: checkmark or X
        $markMatch = [regex]::Match($rest, '[\(\uff08]\s*(.)\s*[\)\uff09]')
        if ($markMatch.Success) {
            $mark = $markMatch.Groups[1].Value
            $afterParen = $rest.Substring($markMatch.Index + $markMatch.Length).Trim()
            $qText = $afterParen -replace '\s+', ' '
            
            # Determine answer
            $answer = $null
            $checkMarks = @([char]0x221A, [char]0x2713, [char]0x2714)
            $xMarks = @([char]0x00D7, [char]0x2715, [char]0x2716, [char]0x2717, [char]0x2718)
            
            foreach ($cm in $checkMarks) {
                if ($mark -eq $cm.ToString() -or $mark -eq ([string]$cm)) {
                    $answer = 'true'; break
                }
            }
            if (-not $answer) {
                foreach ($xm in $xMarks) {
                    if ($mark -eq $xm.ToString() -or $mark -eq ([string]$xm)) {
                        $answer = 'false'; break
                    }
                }
            }
            # Also check ASCII x/X
            if (-not $answer) {
                if ($mark -ieq 'x') { $answer = 'false' }
                elseif ($mark -ieq 'v' -or $mark -ieq 'V') { $answer = 'true' }
            }
            
            if ($answer -and $qText -ne '') {
                $questions += [ordered]@{
                    id = $qNum
                    question = $qText
                    answer = $answer
                }
            }
        }
        $i++
    }
    return $questions
}

Write-Host "Parsing single choice..."
$single = Parse-ChoiceSection $lines $sec1Start $sec2Start
Write-Host "Single: $($single.Count)"

Write-Host "Parsing multi choice..."
$multi = Parse-ChoiceSection $lines $sec2Start $sec3Start
Write-Host "Multi: $($multi.Count)"

Write-Host "Parsing true/false..."
$judge = Parse-TrueFalseSection $lines $sec3Start $totalLines
Write-Host "Judge: $($judge.Count)"

$result = [ordered]@{
    singleChoice = $single
    multiChoice = $multi
    trueFalse = $judge
}

$json = $result | ConvertTo-Json -Depth 5
[System.IO.File]::WriteAllText($outPath, $json, [System.Text.Encoding]::UTF8)
Write-Host "Done! Total: $($single.Count + $multi.Count + $judge.Count) questions"
