[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$p = Join-Path $env:USERPROFILE '.qwenworkcn\workspace\msa1nydb2r8a1c84\outputs\quiz.html'
$c = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
Write-Host "File size: $($c.Length) chars"
Write-Host "Has script tag: $($c.Contains('<script>'))"
Write-Host "Has close script: $($c.Contains('</script>'))"
Write-Host "Has body close: $($c.Contains('</body>'))"
Write-Host "Has html close: $($c.Contains('</html>'))"
Write-Host "Has init: $($c.Contains('init()'))"
Write-Host "Has showJumpDialog: $($c.Contains('function showJumpDialog'))"
Write-Host "Has doJump: $($c.Contains('function doJump'))"
Write-Host "Has getWrongBank: $($c.Contains('function getWrongBank'))"
Write-Host "Has wrong mode: $($c.Contains("mode === 'wrong'"))"
Write-Host "Has updateWrongCount: $($c.Contains('function updateWrongCount'))"
Write-Host "Has jumpDialog div: $($c.Contains('id=""jumpDialog""'))"

# Check end of file
$last200 = $c.Substring([Math]::Max(0, $c.Length - 200))
Write-Host "Last 200 chars: $last200"
