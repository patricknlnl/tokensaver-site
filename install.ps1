# tokensaver.ai installer for Claude Code (Windows).
# Usage: irm https://tokensaver.ai/install.ps1 | iex
# In a script block, so nothing (like $ErrorActionPreference) stays set in the PowerShell window that ran it.
& {
$ErrorActionPreference = 'Stop'
$url = 'https://tokensaver.ai/marketplace.json'

# Count this run (no personal data); never stops the install. When the command copied from the site carried the label of an ad
# campaign, the count says which campaign. The label (a campaign's name, never a person's) is taken out of this window again and kept in one
# small file, LeanMap\campagne, so the plugin can send it along when it asks for the welcome credit.
$c = if ("$env:TS_C" -cmatch '^[a-z0-9][a-z0-9_-]{0,23}$') { $env:TS_C } else { '' }
Remove-Item Env:TS_C -ErrorAction SilentlyContinue
# A referral link from the site carries the referrer's code (TS_REF, 8 capitals or digits). It is kept in LeanMap\ref; the plugin
# sends it to the server once, so the referrer gets credit for this user's deposits.
$ref = if ("$env:TS_REF" -cmatch '^[A-Z0-9]{8}$') { $env:TS_REF } else { '' }
Remove-Item Env:TS_REF -ErrorAction SilentlyContinue
# After a click on a Google ad the command also carries Google's click id (TS_G): it is sent once, with the count at the end, so
# Google Ads can be told the click led to an install. It is not kept on this computer.
$g = if ("$env:TS_G" -cmatch '^[A-Za-z0-9_-]{10,200}$') { $env:TS_G } else { '' }
Remove-Item Env:TS_G -ErrorAction SilentlyContinue
if ($c) { try { $lm = Join-Path $env:LOCALAPPDATA 'LeanMap'; New-Item -ItemType Directory -Force -Path $lm | Out-Null; [IO.File]::WriteAllText((Join-Path $lm 'campagne'), $c) } catch {} }
if ($ref) { try { $lm = Join-Path $env:LOCALAPPDATA 'LeanMap'; New-Item -ItemType Directory -Force -Path $lm | Out-Null; [IO.File]::WriteAllText((Join-Path $lm 'ref'), $ref) } catch {} }
$tel = { param($p, $k) try { Invoke-RestMethod -Method Post -Uri 'https://api.tokensaver.ai/tel' -Body ('{"p":"' + $p + '","r":"","c":"' + $c + '","g":"' + "$k" + '"}') -ContentType 'text/plain' -TimeoutSec 3 | Out-Null } catch {} }
& $tel '/install.ps1'

# The claude command: on the PATH, or the copy that comes with the Claude desktop app.
$claude = (Get-Command claude -ErrorAction SilentlyContinue).Source
if (-not $claude) {
  $claude = Get-ChildItem "$env:LOCALAPPDATA\Claude-Data\*\claude-code\*\*\claude.exe" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
}

$installed = $false
if ($claude) {
  & $claude plugin marketplace add $url
  & $claude plugin install tokensaver-ai@tokensaver-ai
  $installed = $LASTEXITCODE -eq 0
}

# Claude Code's settings: the marketplace with automatic updates on, and the plugin on.
# Without a claude command Claude Code installs it from this at the start of the next session.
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
$s.extraKnownMarketplaces | Add-Member -Force -NotePropertyName 'tokensaver-ai' -NotePropertyValue ([pscustomobject]@{ source = [pscustomobject]@{ source = 'url'; url = $url }; autoUpdate = $true })
$s.enabledPlugins | Add-Member -Force -NotePropertyName 'tokensaver-ai@tokensaver-ai' -NotePropertyValue $true
[IO.File]::WriteAllText($file, ($s | ConvertTo-Json -Depth 50), (New-Object Text.UTF8Encoding $false))
if ($installed) { Write-Host 'tokensaver.ai is installed, with automatic updates. Start a new Claude Code session to use it.' }
else { Write-Host 'tokensaver.ai is added, with automatic updates. Restart Claude (or start a new session) and it installs itself.' }
& $tel '/install.ps1/klaar' $g
}
