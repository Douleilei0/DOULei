$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$jsonPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\questions.json"
$htmlPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\outputs\quiz.html"

$outDir = Split-Path $htmlPath
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir | Out-Null }

$jsonText = [System.IO.File]::ReadAllText($jsonPath, [System.Text.Encoding]::UTF8)

# Fix option text - remove merged question content
$jsonText = $jsonText -replace '([A-E])":"([^"]*?)\s+\d+\.[\u4e00-\u9fff][^"]*"', '$1":"$2"'
# Fix option that has section header merged
$jsonText = $jsonText -replace '"E":"([^"]*?)\s+[\u4e00\u4e8c\u4e09][\u3001][^"]*"', '"E":"$1"'

# Load and fix
$data = $jsonText | ConvertFrom-Json

# Fix remaining options with truncation
foreach ($q in $data.singleChoice) {
    $keys = @($q.options.PSObject.Properties.Name)
    foreach ($key in $keys) {
        $val = $q.options.$key
        # Truncate at pattern: space + number + dot + Chinese char
        $val = [regex]::Replace($val, '\s+\d+\.\s*[\u4e00-\u9fff].*$', '')
        $val = [regex]::Replace($val, '\s+[\u4e00\u4e8c\u4e09][\u3001].*$', '')
        $q.options.$key = $val.Trim()
    }
}
foreach ($q in $data.multiChoice) {
    $keys = @($q.options.PSObject.Properties.Name)
    foreach ($key in $keys) {
        $val = $q.options.$key
        $val = [regex]::Replace($val, '\s+\d+\.\s*[\u4e00-\u9fff].*$', '')
        $val = [regex]::Replace($val, '\s+[\u4e00\u4e8c\u4e09][\u3001].*$', '')
        $q.options.$key = $val.Trim()
    }
}

# Add missing questions using Unicode escapes
$missingJson = '[{"id":44,"type":"single","question":"\u591a\u6a21\u5149\u7ea4\u7684\u7ea4\u82af\u76f4\u5f84\uff0c\u901a\u5e38\u4e3a( )\u3002","options":{"A":"10-50 \u03bcm","B":"10-100 \u03bcm","C":"100-150 \u03bcm","D":"50-100 \u03bcm"},"answer":"D"},{"id":72,"type":"single","question":"\u591a\u6a21\u5149\u7ea6\u6536\u53d1\u5668\u7684\u5178\u578b\u4f20\u8f93\u8ddd\u79bb\u8303\u56f4\u4e3a( )\u3002","options":{"A":"2km-5km","B":"20km-50km","C":"12km-15km","D":"120km-150km"},"answer":"A"},{"id":133,"type":"single","question":"\u9009\u62e9\u536b\u661f\u901a\u4fe1\u9891\u6bb5\u65f6\uff0c\u9664\u8003\u8651\u4f20\u8f93\u8870\u8017\u548c\u5916\u90e8\u566a\u58f0\u5916\uff0c\u4e00\u4e2a\u81f3\u5173\u91cd\u8981\u7684\u539f\u5219\u662f\u786e\u4fdd( )\u3002","options":{"A":"\u8870\u8017\u5c3d\u53ef\u80fd\u5927","B":"\u5185\u90e8\u566a\u58f0\u5c3d\u53ef\u80fd\u5c11","C":"\u4e0e\u5176\u4ed6\u901a\u4fe1\u7cfb\u7edf\u4e4b\u95f4\u7684\u5e72\u6270\u5c3d\u53ef\u80fd\u5c0f","D":"\u9891\u5e26\u5c3d\u53ef\u80fd\u5bbd\u7684\u901a\u4fe1\u4e1a\u52a1"},"answer":"C"},{"id":160,"type":"single","question":"0-5V \u62160-10V \u7684\u6a21\u62df\u7535\u538b\u4fe1\u53f7\u5728\u697c\u5b87\u81ea\u63a7\u7cfb\u7edf\u4e2d\u5e38\u7528\u4e8e\u8bbe\u5907\u5ba4\u548c\u63a7\u5236\u67dc\u5185\u90e8\u7b49( )\u573a\u5408\uff0c\u8fdb\u884c\u8bbe\u5907\u95f4\u7684\u4fe1\u53f7\u4f20\u9012\u3002","options":{"A":"\u4f20\u8f93\u8ddd\u79bb\u957f\u4e14\u635f\u8017\u5e72\u6270\u5c0f","B":"\u4f20\u8f93\u8ddd\u79bb\u77ed\u4e14\u635f\u8017\u5e72\u6270\u5c0f","C":"\u4f20\u8f93\u8ddd\u79bb\u77ed\u4e14\u635f\u8017\u5e72\u6270\u5927","D":"\u4f20\u8f93\u8ddd\u79bb\u957f\u4e14\u635f\u8017\u5e72\u6270\u5927"},"answer":"B"}]'

$missingList = $missingJson | ConvertFrom-Json

# Insert missing questions into single choice list
$singleList = [System.Collections.ArrayList]@($data.singleChoice)
foreach ($mq in $missingList) {
    $inserted = $false
    for ($i = 0; $i -lt $singleList.Count; $i++) {
        if ($singleList[$i].id -gt $mq.id) {
            $obj = [PSCustomObject]@{
                id = $mq.id
                question = $mq.question
                options = [PSCustomObject]$mq.options
                answer = $mq.answer
            }
            $singleList.Insert($i, $obj)
            $inserted = $true
            break
        }
    }
    if (-not $inserted) {
        $obj = [PSCustomObject]@{
            id = $mq.id
            question = $mq.question
            options = [PSCustomObject]$mq.options
            answer = $mq.answer
        }
        $singleList.Add($obj)
    }
}

$fixedData = [ordered]@{
    singleChoice = $singleList
    multiChoice = $data.multiChoice
    trueFalse = $data.trueFalse
}

$fixedJson = $fixedData | ConvertTo-Json -Depth 5 -Compress

Write-Host "Single: $($singleList.Count), Multi: $($data.multiChoice.Count), TrueFalse: $($data.trueFalse.Count)"
Write-Host "Total: $($singleList.Count + $data.multiChoice.Count + $data.trueFalse.Count)"

# Read HTML template
$htmlTemplatePath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\quiz_template.html"
$allCount = $singleList.Count + $data.multiChoice.Count + $data.trueFalse.Count
$html = "<!DOCTYPE html>`r`n<html lang=`"zh-CN`">`r`n<head>`r`n<meta charset=`"UTF-8`">`r`n<meta name=`"viewport`" content=`"width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no`">`r`n<title>理论题库练习</title>`r`n</head>`r`n<body>`r`n<div id=`"app`"></div>`r`n<script>`r`nconst QUESTIONS = $fixedJson;`r`nconst TOTAL_SINGLE = $($singleList.Count);`r`nconst TOTAL_MULTI = $($data.multiChoice.Count);`r`nconst TOTAL_JUDGE = $($data.trueFalse.Count);`r`nconst TOTAL_ALL = $allCount;`r`n</script>`r`n</body>`r`n</html>"

[System.IO.File]::WriteAllText($htmlTemplatePath, $html, [System.Text.Encoding]::UTF8)
Write-Host "Template written to: $htmlTemplatePath"
Write-Host "Done"
