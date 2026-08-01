$ErrorActionPreference = "Stop"
$docXmlPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\docx_unpacked\word\document.xml"
$outPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\questions_raw.txt"

[xml]$xml = Get-Content $docXmlPath -Encoding UTF8
$nsmgr = New-Object System.Xml.XmlNamespaceManager($xml.NameTable)
$nsmgr.AddNamespace('w','http://schemas.openxmlformats.org/wordprocessingml/2006/main')

$paragraphs = $xml.SelectNodes('//w:p', $nsmgr)
Write-Host "Total paragraphs: $($paragraphs.Count)"

$result = @()
foreach ($p in $paragraphs) {
    $texts = $p.SelectNodes('.//w:t', $nsmgr)
    $line = ""
    foreach ($t in $texts) {
        $line += $t.InnerText
    }
    $result += $line
}

$result | Out-File -FilePath $outPath -Encoding UTF8
Write-Host "Done. Lines written: $($result.Count)"
