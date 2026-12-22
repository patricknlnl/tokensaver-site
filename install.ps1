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
# Google Ads can be told the click led to an install. It is also kept in one small file,
# LeanMap\klik, so the plugin can send it along when it asks for the welcome credit.
$g = if ("$env:TS_G" -cmatch '^[A-Za-z0-9_-]{10,200}$') { $env:TS_G } else { '' }
Remove-Item Env:TS_G -ErrorAction SilentlyContinue
if ($c) { try { $lm = Join-Path $env:LOCALAPPDATA 'LeanMap'; New-Item -ItemType Directory -Force -Path $lm | Out-Null; [IO.File]::WriteAllText((Join-Path $lm 'campagne'), $c) } catch {} }
if ($g) { try { $lm = Join-Path $env:LOCALAPPDATA 'LeanMap'; New-Item -ItemType Directory -Force -Path $lm | Out-Null; [IO.File]::WriteAllText((Join-Path $lm 'klik'), $g) } catch {} }
if ($ref) { try { $lm = Join-Path $env:LOCALAPPDATA 'LeanMap'; New-Item -ItemType Directory -Force -Path $lm | Out-Null; [IO.File]::WriteAllText((Join-Path $lm 'ref'), $ref) } catch {} }
$tel = { param($p, $k) try { Invoke-RestMethod -Method Post -Uri 'https://api.tokensaver.ai/tel' -Body ('{"p":"' + $p + '","r":"","c":"' + $c + '","g":"' + "$k" + '"}') -ContentType 'text/plain' -TimeoutSec 3 | Out-Null } catch {} }
& $tel '/install.ps1'

# The claude command, in the places it is always found, the first that exists: on the PATH; where Claude Code's own installer puts
# it (a new PATH only works in a new window); npm's global folder; the Claude desktop app; the VS Code, Cursor or Windsurf extension.
# $plek says which (path, local, npm, scoop, winget, desktop, ext) and goes along with the count; never the path itself.
$nieuwste = { param($lijst) $lijst | Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName }
$extMappen = foreach ($e in '.vscode', '.cursor', '.windsurf') { Join-Path $HOME "$e\extensions" }
# A block, so the offer below (after the official installer ran) can search again the same way.
$zoekClaude = {
  $claude = (Get-Command claude -ErrorAction SilentlyContinue).Source; $plek = 'path'
  if (-not $claude) { $p = Join-Path $HOME '.local\bin\claude.exe'; if (Test-Path $p) { $claude = $p; $plek = 'local' } }
  if (-not $claude -and $env:APPDATA) { $p = Join-Path $env:APPDATA 'npm\claude.cmd'; if (Test-Path $p) { $claude = $p; $plek = 'npm' } }
  if (-not $claude) { $p = Join-Path $HOME 'scoop\shims\claude.exe'; if (Test-Path $p) { $claude = $p; $plek = 'scoop' } }
  if (-not $claude -and $env:LOCALAPPDATA) { $p = "$env:LOCALAPPDATA\Microsoft\WinGet\Links\claude.exe"; if (Test-Path $p) { $claude = $p; $plek = 'winget' } }
  if (-not $claude -and $env:LOCALAPPDATA -and (Test-Path "$env:LOCALAPPDATA\Microsoft\WinGet\Packages")) { $claude = & $nieuwste (Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Recurse -Filter claude.exe -ErrorAction SilentlyContinue); $plek = 'winget' }
  if (-not $claude) { $claude = & $nieuwste (Get-ChildItem "$env:LOCALAPPDATA\Claude-Data\*\claude-code\*\*\claude.exe" -ErrorAction SilentlyContinue); $plek = 'desktop' }
  if (-not $claude) {
    $claude = & $nieuwste $(foreach ($m in $extMappen) { Get-ChildItem (Join-Path $m 'anthropic.claude-code-*') -Directory -ErrorAction SilentlyContinue | ForEach-Object { Get-ChildItem $_.FullName -Recurse -Filter claude.exe -ErrorAction SilentlyContinue } })
    $plek = 'ext'
  }
  # npm puts claude.ps1 and claude.cmd side by side; Windows blocks .ps1 files by default, the .cmd always runs.
  if ("$claude" -like '*.ps1') { $p = [IO.Path]::ChangeExtension($claude, '.cmd'); if (Test-Path -LiteralPath $p) { $claude = $p } }
  @{ claude = $claude; plek = $plek }
}
$gevonden = & $zoekClaude; $claude = $gevonden.claude; $plek = $gevonden.plek
# The Claude desktop app is here (a path is checked, never shown or sent).
$app = @("$env:LOCALAPPDATA\Packages\Claude_*", "$env:LOCALAPPDATA\AnthropicClaude", "$env:LOCALAPPDATA\Claude-Data", "$env:APPDATA\Claude") | Where-Object { Test-Path $_ }

# Which step went wrong, if any, is counted at the end (/install.ps1/stap/...); an error also goes to /meld with the first line
# of claude's own message (the server takes out paths, addresses and long codes; it keeps no IP address). Never stops the install.
$meld = { param($soort, $regel) try {
  $item = [ordered]@{ d = (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd'); t = 'fout'; plek = 'installatie'; soort = $soort; n = 1 }
  $r = ("$regel" -replace '\s+', ' ').Trim(); if ($r.Length -gt 200) { $r = $r.Substring(0, 200) }; if ($r) { $item.regel = $r }
  $body = ConvertTo-Json -Compress -Depth 5 ([ordered]@{ v = 'install.ps1'; os = 'windows'; items = @($item) })
  Invoke-RestMethod -Method Post -Uri 'https://api.tokensaver.ai/meld' -Body $body -ContentType 'application/json' -TimeoutSec 3 | Out-Null } catch {} }
# Runs claude, shows what it says and keeps it; native error output must not stop the script here. When Windows cannot start claude
# at all (blocked or damaged), its reason is the output and the run counts as failed.
$voer = { param([string[]]$a) $ErrorActionPreference = 'Continue'
  try { $o = @(& $claude @a 2>&1 | ForEach-Object { "$_" }); $rc = $LASTEXITCODE } catch { $o = @("$($_.Exception.Message)"); $rc = 1 }
  $o | ForEach-Object { Write-Host $_ }; @{ rc = $rc; uit = $o } }
# The line that says what went wrong, not the progress lines before it; else the first line. The home folder is taken out here already.
$foutregel = { param($uit) $r = @($uit | Where-Object { "$_".Trim() })
  $f = @($r | Where-Object { $_ -match 'failed to|error|cannot|not support|denied|not recognized|invalid' }) + $r | Select-Object -First 1
  "$f".Replace($HOME, '~') }

# Without Claude Code and without the desktop app: offer the official installer from claude.ai. Only in an interactive console;
# only y or yes installs. Anything else, or a failed install, keeps today's messages below. Never stops the install.
$nieuw = $false
if (-not $claude -and -not $app) { try {
  $interactief = [Environment]::UserInteractive -and @([Environment]::GetCommandLineArgs() | Where-Object { $_ -match '^-+non' }).Count -eq 0
  if ($interactief) {
    & $tel '/install.ps1/stap/claude-aangeboden'
    Write-Host ''
    Write-Host 'tokensaver.ai needs Claude Code. Claude Code needs a paid Claude plan (Pro or higher) or an Anthropic Console account; the free plan does not include it.'
    Write-Host 'Install Claude Code now with the official installer from claude.ai? [y/N] ' -NoNewline
    $antwoord = Read-Host
    if ("$antwoord".Trim() -imatch '^(y|yes)$') {
      & $tel '/install.ps1/stap/claude-ja'
      # Its own PowerShell, so an exit in the installer cannot end this script.
      $exe = Join-Path $PSHOME 'powershell.exe'
      $eerder = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
      $ruw = & $exe -NoProfile -ExecutionPolicy Bypass -Command 'irm https://claude.ai/install.ps1 | iex' 2>&1
      $rc = $LASTEXITCODE; $ErrorActionPreference = $eerder
      $uit = @($ruw | ForEach-Object { "$_" }); $uit | ForEach-Object { Write-Host $_ }
      $gevonden = & $zoekClaude; $claude = $gevonden.claude; $plek = $gevonden.plek
      if ($rc -eq 0 -and $claude) { $nieuw = $true; & $tel '/install.ps1/stap/claude-geinstalleerd' }
      else {
        $regel = if ($rc -ne 0) { $uit | Where-Object { "$_".Trim() } | Select-Object -First 1 } else { 'claude not found after the installer' }
        & $tel '/install.ps1/stap/claude-mislukt'
        & $meld 'claude-mislukt' $regel
        $claude = $null
      }
    }
    else { & $tel '/install.ps1/stap/claude-nee' }
  }
} catch {} }

$installed = $false
$stap = 'geen-claude'; $fout = ''; $oud = $false
if ($claude) {
  # In-between steps, so a run that breaks off shows where it stopped.
  & $tel '/install.ps1/stap/claude-gevonden'
  $m = & $voer @('plugin', 'marketplace', 'add', $url)
  if ($m.rc -eq 0) { & $tel '/install.ps1/stap/marketplace-klaar' }
  $i = & $voer @('plugin', 'install', 'tokensaver-ai@tokensaver-ai')
  $installed = $i.rc -eq 0
  if ($installed) { $stap = "ok-$plek" }
  elseif ($m.rc -ne 0) { $stap = 'marketplace-fout'; $fout = & $foutregel $m.uit }
  else { $stap = 'install-fout'; $fout = & $foutregel $i.uit }
  # An older Claude Code does not know the zip source of the plugin (2.1.213 does not, 2.1.226 does).
  $oud = -not $installed -and "$($m.uit) $($i.uit)" -match 'source type your Claude Code version does not support|Invalid marketplace schema'
}
# Without the claude command but with the Claude desktop app, the settings written below are enough:
# the plugin installs itself when the Code tab opens. That is a step of its own (waiting for the Code tab): not done yet, and not a missing Claude Code.
if ($stap -eq 'geen-claude' -and $app) { $stap = 'wacht-desktop-app' }
& $tel "/install.ps1/stap/$stap" $g
# Without Claude Code and without the desktop app (only yes or no is sent, never a path or name).
if ($stap -eq 'geen-claude') { & $tel '/install.ps1/geen-claude/geen-app' }
if ($stap -notlike 'ok-*' -and $stap -ne 'geen-claude' -and $stap -ne 'wacht-desktop-app') { & $meld $stap $fout }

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
# Claude Code's own installer does not put its folder on the PATH, so then the whole path is given (~ works in PowerShell).
if ($installed -and $nieuw -and $plek -eq 'path') { Write-Host 'Claude Code and tokensaver.ai are installed, with automatic updates. Open a new terminal, type claude and press Enter, then sign in.' }
elseif ($installed -and $nieuw) { Write-Host 'Claude Code and tokensaver.ai are installed, with automatic updates.'; Write-Host 'To start Claude Code, type this in PowerShell and press Enter, then sign in:'; Write-Host ('  ' + "$claude".Replace($HOME, '~')); Write-Host 'To start it later with just claude, add its folder to your PATH as shown above.' }
elseif ($installed) { Write-Host 'tokensaver.ai is installed, with automatic updates. Start a new Claude Code session to use it.' }
elseif ($stap -eq 'wacht-desktop-app') { Write-Host 'tokensaver.ai is added, with automatic updates. Open the Code tab in the Claude desktop app and start a chat: that downloads it. Then open a new chat (or restart the app): from then on tokensaver.ai is on.' }
elseif ($stap -eq 'geen-claude') { Write-Host '';Write-Host 'Claude Code was not found on this computer. tokensaver.ai works in Claude Code (in the terminal, the Code tab of the Claude desktop app, or VS Code), not in the regular Claude chat.'; Write-Host 'Install Claude Code first: https://code.claude.com/docs/en/setup - then run this command again.'; Write-Host 'Already use Claude Code in the desktop app? Then tokensaver.ai is added and installs itself in your next Code session.' }
# With npm's claude.cmd the message names that file: plain claude is claude.ps1 in PowerShell, which Windows may block.
elseif ($oud) { Write-Host ''; Write-Host 'tokensaver.ai is not installed yet: your Claude Code is too old for it. Update Claude Code first with:'; Write-Host $(if ("$claude" -like '*.cmd') { '  claude.cmd update' } else { '  claude update' }); Write-Host 'Then run this command again.' }
else { Write-Host 'tokensaver.ai is added, with automatic updates. Restart Claude (or start a new session) and it installs itself.' }
& $tel '/install.ps1/klaar' $g
}
