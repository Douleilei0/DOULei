$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$inPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\questions_raw.txt"
$outPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\questions.json"

$lines = Get-Content $inPath -Encoding UTF8
$totalLines = $lines.Count

# Section boundaries
$sec1Start = 35
$sec2Start = 553
$sec3Start = 952

# Use literal fullwidth parens in regex
$fwOpen = [char]0xFF08   # fullwidth (
$fwClose = [char]0xFF09  # fullwidth )

# Regex patterns
$rxQNum = [regex]'^(\d+)\.'
$rxOpt = [regex]'([A-E])\.'                          # no whitespace required
# Answer: match (A) or (A B C) with regular or fullwidth parens
$rxAns = [regex]('[' + [char]0x28 + [char]0xFF08 + ']\s*([A-E](?:\s*[A-E])*)\s*[' + [char]0x29 + [char]0xFF09 + ']')

function Extract-Answer($text) {
    $m = $rxAns.Match($text)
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
        
        # Collect text until next question number
        $allText = $rest
        $j = $i + 1
        while ($j -lt $end) {
            $nl = $lines[$j].Trim()
            if ($nl -eq '') { $j++; continue }
            $nm = $rxQNum.Match($nl)
            if ($nm.Success) {
                # It's a new question if the char after match is not a digit (avoids matching 1.5 etc)
                $afterNum = $nl.Substring($nm.Length)
                if ($afterNum.Length -gt 0 -and -not ($afterNum[0] -ge '0' -and $afterNum[0] -le '9')) {
                    break
                }
            }
            $allText += " " + $nl
            $j++
        }
        
        # Extract answer
        $answer = Extract-Answer $allText
        
        # Remove answer from text for question cleaning
        $cleanText = $allText -replace ('[' + [char]0x28 + [char]0xFF08 + ']\s*[A-E](?:\s*[A-E])*\s*[' + [char]0x29 + [char]0xFF09 + ']'), '(  )'
        
        # Find option positions in allText
        $optMatches = $rxOpt.Matches($allText)
        $positions = [System.Collections.ArrayList]@()
        $seenLetters = @{}
        foreach ($om in $optMatches) {
            $letter = $om.Groups[1].Value
            # Only take the FIRST occurrence of each letter (options come in order A,B,C,D,E)
            if (-not $seenLetters.ContainsKey($letter)) {
                $seenLetters[$letter] = $true
                [void]$positions.Add(@{ letter = $letter; index = $om.Index; endIdx = $om.Index + $om.Length })
            }
        }
        
        # Sort by position
        $sortedPos = $positions | Sort-Object { $_.index }
        
        # Extract option texts
        $options = [ordered]@{}
        for ($k = 0; $k -lt $sortedPos.Count; $k++) {
            $letter = $sortedPos[$k].letter
            $startIdx2 = $sortedPos[$k].endIdx
            $endIdx2 = if ($k -lt ($sortedPos.Count - 1)) { $sortedPos[$k + 1].index } else { $allText.Length }
            $optText = $allText.Substring($startIdx2, $endIdx2 - $startIdx2).Trim()
            $optText = $optText -replace '\s+', ' '
            if ($optText -ne '') {
                $options[$letter] = $optText
            }
        }
        
        # Question text = cleanText before first option marker
        $qText = $cleanText
        $firstOptInClean = $rxOpt.Match($cleanText)
        if ($firstOptInClean.Success) {
            $qText = $cleanText.Substring(0, $firstOptInClean.Index).Trim()
        }
        $qText = $qText -replace '\s+', ' '
        $qText = $qText.Trim()
        
        if ($qText -ne '' -and $options.Count -ge 2 -and $answer -ne '') {
            $questions += [ordered]@{
                id = $qNum
                question = $qText
                options = $options
                answer = $answer
            }
        }
        
        $i = $j
    }
    return $questions
}

function Parse-TrueFalseSection($lines, $start, $end) {
    $questions = @()
    $i = $start
    $check = [char]0x221A   # radical sign
    $cross = [char]0x00D7   # multiplication sign
    
    while ($i -lt $end) {
        $line = $lines[$i].Trim()
        $m = $rxQNum.Match($line)
        if (-not $m.Success) { $i++; continue }
        
        $qNum = [int]$m.Groups[1].Value
        $rest = $line.Substring($m.Length).Trim()
        
        # Match: ( mark ) text  with regular or fullwidth parens
        $markRx = [regex]('[' + [char]0x28 + [char]0xFF08 + ']\s*(.)\s*[' + [char]0x29 + [char]0xFF09 + ']')
        $mm = $markRx.Match($rest)
        if ($mm.Success) {
            $mark = $mm.Groups[1].Value
            $afterParen = $rest.Substring($mm.Index + $mm.Length).Trim()
            $qText = $afterParen -replace '\s+', ' '
            
            $answer = $null
            if ($mark -eq $check.ToString()) { $answer = 'true' }
            elseif ($mark -eq $cross.ToString()) { $answer = 'false' }
            elseif ($mark -ieq 'x' -or $mark -ieq 'X') { $answer = 'false' }
            elseif ($mark -ieq 'v' -or $mark -ieq 'V') { $answer = 'true' }
            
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

$json = $result | ConvertTo-Json -Depth 5 -Compress
[System.IO.File]::WriteAllText($outPath, $json, [System.Text.Encoding]::UTF8)
Write-Host "Done! Total: $($single.Count + $multi.Count + $judge.Count) questions"
