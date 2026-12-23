# tokensaver.ai installer for Claude Code (Windows).
# Usage: irm https://tokensaver.ai/install.ps1 | iex
# In a script block, so nothing (like $ErrorActionPreference) stays set in the PowerShell window that ran it.
& {
$ErrorActionPreference = 'Stop'
# Set when the settings step failed and reported itself, so the outer catch does not count that error again.
$gemeldInst = $false
# /meld state: the installation number, the Claude Code version and place, the OS and shell, and whether reports still go out.
$mld = @{ aan = $false; fout = $false; nummer = ''; cc = ''; s = ''; osv = ''; sh = '' }
# One report to /meld per step: max 3 s, never stops the install, shows nothing. After one failed request none is sent,
# so a server that does not answer costs one wait. Only an error (t fout) carries regel.
$meld = { param($t, $soort, $regel) if (-not $mld.aan -or $mld.fout -or -not $mld.nummer) { return }
  try {
    $item = [ordered]@{ d = (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd'); t = $t; plek = 'installatie'; soort = $soort; n = 1 }
    if ($t -eq 'fout') { $r = "$regel"; if ($r.Length -gt 200) { $r = $r.Substring(0, 200) }; $item['regel'] = $r }
    $body = ConvertTo-Json -Compress -Depth 5 ([ordered]@{ v = 'install.ps1'; i = $mld.nummer; os = 'windows'; osv = $mld.osv; sh = $mld.sh; cc = $mld.cc; s = $mld.s; items = @($item) })
    Invoke-RestMethod -Method Post -Uri 'https://api.tokensaver.ai/meld' -Body ([Text.Encoding]::UTF8.GetBytes($body)) -ContentType 'application/json' -TimeoutSec 3 | Out-Null
  } catch { $mld.fout = $true } }
# The text of an error for /meld: no quote or brace (a message may quote the file it came from), the home folder as ~, 200 characters.
$tekstVan = { param($tekst) $x = [regex]::Replace("$tekst", '(?s)["''{}].*$', ''); $x = ($x -replace '\s+', ' ').Trim(); if ($HOME) { $x = $x.Replace($HOME, '~') }; if ($x.Length -gt 200) { $x = $x.Substring(0, 200) }; $x }
# The text of a failed claude command for /meld: the line the script picked, then the last output line when that differs.
# Never empty: without a message it names the exit code.
$regelVan = { param($gekozen, $uit, $rc)
  $r = "$gekozen".Trim()
  $laatste = @($uit | ForEach-Object { "$_".Trim() } | Where-Object { $_ }) | Select-Object -Last 1
  if ($laatste -and "$laatste" -ne $r) { if ($r) { $r = "$r | $laatste" } else { $r = "$laatste" } }
  if (-not $r) { $r = "exit code $rc, no output" }
  if ($HOME) { $r = $r.Replace($HOME, '~') }
  if ($r.Length -gt 200) { $r = $r.Substring(0, 200) }
  $r }
# claude --version once, with its input closed; only the number is kept. Errors, or no answer within 10 s, give ''.
$versie = { param($c)
  try {
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $c; $psi.Arguments = '--version'; $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($psi)
    $p.StandardInput.Close()
    $uit = $p.StandardOutput.ReadToEndAsync(); $null = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit(10000)) { try { $p.Kill() } catch {}; return '' }
    [regex]::Match($uit.Result, '\d+\.\d+\.\d+').Value
  } catch { '' } }

try {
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

# The LeanMap folder of the plugin (the same rule as hooks/register.tsx): the Claude app's copy when that exists, else the plain one.
$pakket = if ($env:LOCALAPPDATA) { "$env:LOCALAPPDATA\Packages\Claude_pzs8sxrjxfjjc\LocalCache\Local" } else { '' }
$lm = if ($pakket -and (Test-Path -LiteralPath "$pakket\LeanMap" -PathType Container)) { "$pakket\LeanMap" } elseif ($env:LOCALAPPDATA) { "$env:LOCALAPPDATA\LeanMap" } else { '' }
# The installation number (the same as the plugin's meld-id). With meld-uit there is no report and no number.
if ($lm) { $mld.aan = -not (Test-Path -LiteralPath (Join-Path $lm 'meld-uit')) } else { $mld.aan = $true }
if ($mld.aan) {
  $padId = if ($lm) { Join-Path $lm 'meld-id' } else { '' }
  $nummer = ''
  if ($padId) { try { $nummer = [IO.File]::ReadAllText($padId).Trim() } catch {} }
  if ($nummer -cnotmatch '^[A-Za-z0-9_-]{16,32}$') {
    # 16 random bytes as base64url; kept for the next run when it can be written, else for this run only
    $bytes = New-Object byte[] 16
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $nummer = [Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_')
    if ($padId) { try { New-Item -ItemType Directory -Force -Path $lm | Out-Null; [IO.File]::WriteAllText($padId, $nummer, (New-Object Text.UTF8Encoding $false)) } catch {} }
  }
  $mld.nummer = $nummer
}
$mld.osv = try { [Environment]::OSVersion.Version.ToString() } catch { '' }
$mld.sh = "PowerShell $($PSVersionTable.PSVersion) $($PSVersionTable.PSEdition)"
& $meld 'actie' 'gestart' ''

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
if ($claude) { $mld.cc = & $versie $claude; $mld.s = $plek }
# The Claude desktop app is here (a path is checked, never shown or sent).
$app = @("$env:LOCALAPPDATA\Packages\Claude_*", "$env:LOCALAPPDATA\AnthropicClaude", "$env:LOCALAPPDATA\Claude-Data", "$env:APPDATA\Claude") | Where-Object { Test-Path $_ }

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
    & $meld 'actie' 'claude-aangeboden' ''
    Write-Host ''
    Write-Host 'tokensaver.ai needs Claude Code. Claude Code needs a paid Claude plan (Pro or higher) or an Anthropic Console account; the free plan does not include it.'
    Write-Host 'Install Claude Code now with the official installer from claude.ai? [y/N] ' -NoNewline
    $antwoord = Read-Host
    if ("$antwoord".Trim() -imatch '^(y|yes)$') {
      & $tel '/install.ps1/stap/claude-ja'
      & $meld 'actie' 'claude-ja' ''
      # Its own PowerShell, so an exit in the installer cannot end this script.
      $exe = Join-Path $PSHOME 'powershell.exe'
      $eerder = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
      $ruw = & $exe -NoProfile -ExecutionPolicy Bypass -Command 'irm https://claude.ai/install.ps1 | iex' 2>&1
      $rc = $LASTEXITCODE; $ErrorActionPreference = $eerder
      $uit = @($ruw | ForEach-Object { "$_" }); $uit | ForEach-Object { Write-Host $_ }
      $gevonden = & $zoekClaude; $claude = $gevonden.claude; $plek = $gevonden.plek
      if ($claude) { $mld.cc = & $versie $claude; $mld.s = $plek }
      if ($rc -eq 0 -and $claude) { $nieuw = $true; & $tel '/install.ps1/stap/claude-geinstalleerd'; & $meld 'actie' 'claude-geinstalleerd' '' }
      else {
        $regel = if ($rc -ne 0) { $uit | Where-Object { "$_".Trim() } | Select-Object -First 1 } else { 'claude not found after the installer' }
        & $tel '/install.ps1/stap/claude-mislukt'
        & $meld 'fout' 'claude-mislukt' (& $regelVan $regel $uit $rc)
        $claude = $null
      }
    }
    else { & $tel '/install.ps1/stap/claude-nee'; & $meld 'actie' 'claude-nee' '' }
  }
} catch {} }

$installed = $false
$stap = 'geen-claude'; $fout = ''; $oud = $false
if ($claude) {
  # In-between steps, so a run that breaks off shows where it stopped.
  & $tel '/install.ps1/stap/claude-gevonden'
  & $meld 'actie' 'claude-gevonden' ''
  $m = & $voer @('plugin', 'marketplace', 'add', $url)
  if ($m.rc -eq 0) { & $tel '/install.ps1/stap/marketplace-klaar'; & $meld 'actie' 'marketplace-klaar' '' }
  $i = & $voer @('plugin', 'install', 'tokensaver-ai@tokensaver-ai')
  $installed = $i.rc -eq 0
  if ($installed) { $stap = "ok-$plek" }
  elseif ($m.rc -ne 0) { $stap = 'marketplace-fout'; $fout = & $regelVan (& $foutregel $m.uit) $m.uit $m.rc }
  else { $stap = 'install-fout'; $fout = & $regelVan (& $foutregel $i.uit) $i.uit $i.rc }
  # An older Claude Code does not know the zip source of the plugin (2.1.213 does not, 2.1.226 does).
  $oud = -not $installed -and "$($m.uit) $($i.uit)" -match 'source type your Claude Code version does not support|Invalid marketplace schema'
}
# Without the claude command but with the Claude desktop app, the settings written below are enough:
# the plugin installs itself when the Code tab opens. That is a step of its own (waiting for the Code tab): not done yet, and not a missing Claude Code.
if ($stap -eq 'geen-claude' -and $app) { $stap = 'wacht-desktop-app' }
& $tel "/install.ps1/stap/$stap" $g
# Without Claude Code and without the desktop app (only yes or no is sent, never a path or name).
if ($stap -eq 'geen-claude') { & $tel '/install.ps1/geen-claude/geen-app' }
if ($stap -like 'ok-*' -or $stap -eq 'geen-claude' -or $stap -eq 'wacht-desktop-app') { & $meld 'actie' $stap '' } else { & $meld 'fout' $stap $fout }

# Claude Code's settings: the marketplace with automatic updates on, and the plugin on.
# Without a claude command Claude Code installs it from this at the start of the next session.
$jsonFout = $false
try {
$dir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
$file = Join-Path $dir 'settings.json'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$text = if (Test-Path $file) { [IO.File]::ReadAllText($file) } else { '' }
if (-not $text.Trim()) { $text = '{}' }
if (Test-Path $file) { Copy-Item $file "$file.bak-tokensaver" -Force }
# A parse error quotes the content of the file, so for it only a fixed text is reported.
try { $s = $text | ConvertFrom-Json } catch { $jsonFout = $true; throw }
foreach ($k in 'extraKnownMarketplaces', 'enabledPlugins') {
  if (-not $s.PSObject.Properties[$k]) { $s | Add-Member -NotePropertyName $k -NotePropertyValue ([pscustomobject]@{}) }
}
$s.extraKnownMarketplaces | Add-Member -Force -NotePropertyName 'tokensaver-ai' -NotePropertyValue ([pscustomobject]@{ source = [pscustomobject]@{ source = 'url'; url = $url }; autoUpdate = $true })
$s.enabledPlugins | Add-Member -Force -NotePropertyName 'tokensaver-ai@tokensaver-ai' -NotePropertyValue $true
[IO.File]::WriteAllText($file, ($s | ConvertTo-Json -Depth 50), (New-Object Text.UTF8Encoding $false))
} catch {
  # Settings that cannot be read or written: reported here, then the error is shown as before.
  $gemeldInst = $true
  $tekst = if ($jsonFout) { 'settings.json is not valid JSON' } else { & $tekstVan $_.Exception.Message }
  if (-not $tekst) { $tekst = 'no message' }
  & $meld 'fout' 'instellingen-fout' $tekst
  throw
}
& $meld 'actie' 'instellingen-klaar' ''
# Claude Code's own installer does not put its folder on the PATH, so then the whole path is given (~ works in PowerShell).
if ($installed -and $nieuw -and $plek -eq 'path') { Write-Host 'Claude Code and tokensaver.ai are installed, with automatic updates. Open a new terminal, type claude and press Enter, then sign in.' }
elseif ($installed -and $nieuw) { Write-Host 'Claude Code and tokensaver.ai are installed, with automatic updates.'; Write-Host 'To start Claude Code, type this in PowerShell and press Enter, then sign in:'; Write-Host ('  ' + "$claude".Replace($HOME, '~')); Write-Host 'To start it later with just claude, add its folder to your PATH as shown above.' }
elseif ($installed) { Write-Host 'tokensaver.ai is installed, with automatic updates. Start a new Claude Code session to use it.' }
elseif ($stap -eq 'wacht-desktop-app') { Write-Host 'tokensaver.ai is added, but not on yet. Two steps are left:'; Write-Host '  1. Open the Code tab in the Claude desktop app (at the top of the sidebar) and start a chat: that downloads tokensaver.ai.'; Write-Host '  2. Open a new chat there, or restart the app: from then on tokensaver.ai is on, with automatic updates.'; Write-Host 'The Code tab needs a paid Claude plan (Pro or higher). If the app asks you to upgrade, your plan does not include it yet.'; Write-Host 'tokensaver.ai works in Claude Code only, not in the regular Claude chat.' }
elseif ($stap -eq 'geen-claude') { Write-Host '';Write-Host 'Claude Code was not found on this computer. tokensaver.ai works in Claude Code (in the terminal, the Code tab of the Claude desktop app, or VS Code), not in the regular Claude chat.'; Write-Host 'Install Claude Code first: https://code.claude.com/docs/en/setup - then run this command again.'; Write-Host 'Already use Claude Code in the desktop app? Then tokensaver.ai is added and installs itself in your next Code session.' }
# With npm's claude.cmd the message names that file: plain claude is claude.ps1 in PowerShell, which Windows may block.
elseif ($oud) { Write-Host ''; Write-Host 'tokensaver.ai is not installed yet: your Claude Code is too old for it. Update Claude Code first with:'; Write-Host $(if ("$claude" -like '*.cmd') { '  claude.cmd update' } else { '  claude update' }); Write-Host 'Then run this command again.' }
else { Write-Host 'tokensaver.ai is added, with automatic updates. Restart Claude (or start a new session) and it installs itself.' }
& $tel '/install.ps1/klaar' $g
& $meld 'actie' 'klaar' ''
} catch {
  # An error nothing above caught: counted as script-fout (the message cut at the first quote or brace, and the script line),
  # then shown as before. The settings step has counted its own error already.
  $err = $_
  if (-not $gemeldInst) {
    $tekst = & $tekstVan $err.Exception.Message
    if (-not $tekst) { $tekst = 'no message' }
    & $meld 'fout' 'script-fout' "$tekst | line $($err.InvocationInfo.ScriptLineNumber)"
  }
  throw
}
}
