# tokensaver.ai installer for Claude Code (Windows).
# Usage: irm https://tokensaver.ai/install.ps1 | iex
# In a script block, so nothing (like $ErrorActionPreference) stays set in the PowerShell window that ran it.
& {
$ErrorActionPreference = 'Stop'
$url = 'https://tokensaver.ai/marketplace.json'

# Count this run (no personal data); never stops the install.
try { Invoke-RestMethod -Method Post -Uri 'https://api.tokensaver.ai/tel' -Body '{"p":"/install.ps1","r":""}' -ContentType 'text/plain' -TimeoutSec 3 | Out-Null } catch {}

# The claude command: on the PATH, or the copy that comes with the Claude desktop app.
$claude = (Get-Command claude -ErrorAction SilentlyContinue).Source
if (-not $claude) {
  $claude = Get-ChildItem "$env:LOCALAPPDATA\Claude-Data\*\claude-code\*\*\claude.exe" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
}

if ($claude) {
  & $claude plugin marketplace add $url
  & $claude plugin install tokensaver-ai@tokensaver-ai
  if ($LASTEXITCODE -eq 0) { Write-Host 'tokensaver.ai is installed. Start a new Claude Code session to use it.'; return }
}

# No claude command: add it to Claude Code's settings; Claude Code installs it at the start of the next session.
$dir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
$file = Join-Path $dir 'settings.json'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$text = if (Test-Path $file) { [IO.File]::ReadAllText($file) } else { '' }
if (-not $text.Trim()) { $text = '{}' }
if (Test-Path $file) { Copy-Item $file "$file.bak-tokensaver" -Force }
$s = $text | ConvertFrom-Json
foreach ($k in 'extraKnownMarketplaces', 'enabledPlugins') {
  if (-not $s.PSObject.Properties[$k]) { $s | Add-Member -NotePropertyName $k -NotePropertyValue ([pscustomobject]@{}) }
}
$s.extraKnownMarketplaces | Add-Member -Force -NotePropertyName 'tokensaver-ai' -NotePropertyValue ([pscustomobject]@{ source = [pscustomobject]@{ source = 'url'; url = $url } })
$s.enabledPlugins | Add-Member -Force -NotePropertyName 'tokensaver-ai@tokensaver-ai' -NotePropertyValue $true
[IO.File]::WriteAllText($file, ($s | ConvertTo-Json -Depth 50), (New-Object Text.UTF8Encoding $false))
Write-Host 'tokensaver.ai is added. Restart Claude (or start a new session) and it installs itself.'
}
