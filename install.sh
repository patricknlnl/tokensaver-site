#!/bin/sh
# tokensaver.ai installer for Claude Code (Linux, macOS).
# Usage: curl -fsSL https://tokensaver.ai/install.sh | sh
# Everything is in one function that runs only on the last line, so a half-downloaded script does nothing.
tokensaver_install() {
URL="https://tokensaver.ai/marketplace.json"
DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
SET="$DIR/settings.json"

# Count this run (no personal data); never stops the install. When the command copied from the site carried the label of an ad
# campaign (TS_C), the count says which campaign. The label (a campaign's name, never a person's) is kept in one small file,
# LeanMap/campagne, so the plugin can send it along when it asks for the welcome credit.
C="${TS_C:-}"
# After a click on a Google ad the command also carries Google's click id (TS_G): it is sent once, with the count at the end, so
# Google Ads can be told the click led to an install. It is also kept in one small file,
# LeanMap/klik, so the plugin can send it along when it asks for the welcome credit.
G="${TS_G:-}"
case "$G" in *[!A-Za-z0-9_-]*) G="" ;; esac
{ [ "${#G}" -ge 10 ] && [ "${#G}" -le 200 ]; } || G=""
case "$C" in *[!a-z0-9_-]*|[_-]*) C="" ;; esac
[ "${#C}" -le 24 ] || C=""
# A referral link from the site carries the referrer's code (TS_REF, 8 capitals or digits). It is kept in LeanMap/ref; the plugin
# sends it to the server once, so the referrer gets credit for this user's deposits.
REF="${TS_REF:-}"
case "$REF" in *[!A-Z0-9]*) REF="" ;; esac
[ "${#REF}" -eq 8 ] || REF=""
case "$(uname -s)" in Darwin) LM="$HOME/Library/Application Support/LeanMap" ;; *) LM="$HOME/.local/share/LeanMap" ;; esac
if [ -n "$C" ]; then
  { mkdir -p "$LM" && printf '%s' "$C" > "$LM/campagne"; } 2>/dev/null || true
fi
if [ -n "$G" ]; then
  { mkdir -p "$LM" && printf '%s' "$G" > "$LM/klik"; } 2>/dev/null || true
fi
if [ -n "$REF" ]; then
  { mkdir -p "$LM" && printf '%s' "$REF" > "$LM/ref"; } 2>/dev/null || true
fi
tel() { curl -fsS -m 3 -X POST -H 'Content-Type: text/plain' --data "{\"p\":\"$1\",\"r\":\"\",\"c\":\"$C\",\"g\":\"${2:-}\"}" https://api.tokensaver.ai/tel >/dev/null 2>&1 || true; }
tel /install.sh

# A JSON string of a text for /meld: no quotes or backslashes, one line, 200 characters at most.
js() { printf '%s' "$1" | tr -d '"\\' | tr -c '[:print:]' ' ' | cut -c1-200; }
# One report to /meld per step (see install.ps1): max 3 s, never stops the install and shows nothing. $1 actie or fout, $2 the
# step, $3 the error text (fout only). After one failed request no more are sent, so a server that does not answer costs one wait.
meld() {
  if [ "$MELD_AAN" = 1 ] && [ "$MELD_FOUT" = 0 ]; then
    ITEM="{\"d\":\"$(date -u +%F)\",\"t\":\"$1\",\"plek\":\"installatie\",\"soort\":\"$2\",\"n\":1"
    if [ "$1" = fout ]; then ITEM="$ITEM,\"regel\":\"$(js "$3")\""; fi
    curl -fsS -m 3 -X POST -H 'Content-Type: application/json' --data "{\"v\":\"install.sh\",\"i\":\"$MNR\",\"os\":\"$OS\",\"osv\":\"$(js "$OSV")\",\"sh\":\"$(js "$SHN")\",\"cc\":\"$CC\",\"s\":\"$PLEK\",\"items\":[$ITEM}]}" https://api.tokensaver.ai/meld >/dev/null 2>&1 || MELD_FOUT=1
  fi
  return 0
}
# The installation number (the same as the plugin's meld-id): kept in LeanMap/meld-id once made. With LeanMap/meld-uit there is
# no report and no number.
MELD_AAN=1; MELD_FOUT=0; MNR=""; CC=""; PLEK=""
if [ -e "$LM/meld-uit" ]; then MELD_AAN=0; fi
if [ "$MELD_AAN" = 1 ]; then
  MNR=$(cat "$LM/meld-id" 2>/dev/null | tr -d ' \t\r\n')
  if ! printf '%s' "$MNR" | grep -qxE '[A-Za-z0-9_-]{16,32}'; then
    # 16 random bytes as base64url; kept for the next run when it can be written, else for this run only
    MNR=$(head -c 16 /dev/urandom 2>/dev/null | base64 | tr '+/' '-_' | tr -d '=\n')
    { mkdir -p "$LM" && printf '%s' "$MNR" > "$LM/meld-id"; } 2>/dev/null || true
  fi
  printf '%s' "$MNR" | grep -qxE '[A-Za-z0-9_-]{16,32}' || MELD_AAN=0
fi
OS=$(uname -s | tr 'A-Z' 'a-z' | tr -cd 'a-z0-9-')
OSV=$(uname -r 2>/dev/null)
if [ "$(uname -s)" = Darwin ]; then OSV=$(sw_vers -productVersion 2>/dev/null); fi
SHN=sh
if [ -n "${BASH_VERSION:-}" ]; then SHN="bash $BASH_VERSION"; elif [ -n "${ZSH_VERSION:-}" ]; then SHN="zsh $ZSH_VERSION"; fi
meld actie gestart ""

# Which step went wrong, if any, is counted (/install.sh/stap/...). Each step also goes to /meld (see meld above): the server
# keeps only the step and the cleaned error text, never the chat or the settings.
# First non-empty line of a command's output, which is also shown as it comes.
eerste() { grep -m1 '[^[:space:]]' "$1" 2>/dev/null || true; }
# The line that says what went wrong, not the progress lines before it; else the first non-empty line.
foutregel() {
  L=$(grep -m1 -iE 'failed to|error|cannot|not support|denied|not found|no such file|not permitted|invalid' "$1" 2>/dev/null || true)
  if [ -n "$L" ]; then printf '%s' "$L"; else eerste "$1"; fi
}
# The exit code of a command, from its .rc file (empty when there is none).
rcVan() { sed -n 's/^rc=//p' "$1" 2>/dev/null | head -n 1; }
# The text of a failed command for /meld, in REGEL: $1 the line the script picked, $2 its output file, $3 its exit code. The last
# output line goes after it when it differs, the home folder shows as ~, at most 200 characters, never empty.
regelVan() {
  RG="$1"; RL=""
  [ -f "$2" ] && RL=$(grep -v '^[[:space:]]*$' "$2" 2>/dev/null | tail -n 1)
  if [ -n "$RL" ] && [ "$RL" != "$RG" ]; then if [ -n "$RG" ]; then RG="$RG | $RL"; else RG="$RL"; fi; fi
  [ -n "$RG" ] || RG="exit code ${3:-?}, no output"
  if [ -n "$HOME" ] && [ "$HOME" != / ]; then
    while case "$RG" in *"$HOME"*) true;; *) false;; esac; do RG="${RG%%"$HOME"*}~${RG#*"$HOME"}"; done
  fi
  REGEL=$(printf '%s' "$RG" | cut -c1-200)
}
UIT="${TMPDIR:-/tmp}/tokensaver-install.$$"

# The claude command, in the places it is always found, the first that exists: on the PATH; where Claude Code's own installer puts
# it (a new PATH only works in a new shell); the older local install; npm's global folder; the VS Code, Cursor or Windsurf extension.
# PLEK says which (path, local, oud, npm, brew, pakket, desktop, ext) and goes along with the count; never the path itself.
# Where the exact subfolder is unknown (macOS desktop app, editor extensions), find searches inside the folder.
nieuwste() { E=""; while IFS= read -r f; do [ -x "$f" ] && { [ -z "$E" ] || [ "$f" -nt "$E" ]; } && E="$f"; done; printf '%s' "$E"; }
NPMG=$(npm prefix -g 2>/dev/null || true)
# Looks for the claude command and sets CLAUDE and PLEK, and CC (its version, only the number). Run again after Claude Code's own
# installer, so it is found there too.
zoek() {
  CLAUDE=""; PLEK=""; CC=""
  if command -v claude >/dev/null 2>&1; then CLAUDE=claude; PLEK=path
  elif [ -x "$HOME/.local/bin/claude" ]; then CLAUDE="$HOME/.local/bin/claude"; PLEK=local
  elif [ -x "$HOME/.claude/local/claude" ]; then CLAUDE="$HOME/.claude/local/claude"; PLEK=oud
  elif [ -n "$NPMG" ] && [ -x "$NPMG/bin/claude" ]; then CLAUDE="$NPMG/bin/claude"; PLEK=npm
  elif [ -x /opt/homebrew/bin/claude ]; then CLAUDE=/opt/homebrew/bin/claude; PLEK=brew
  elif [ -x /usr/local/bin/claude ]; then CLAUDE=/usr/local/bin/claude; PLEK=brew
  elif [ -x /home/linuxbrew/.linuxbrew/bin/claude ]; then CLAUDE=/home/linuxbrew/.linuxbrew/bin/claude; PLEK=brew
  elif [ -x "$HOME/.linuxbrew/bin/claude" ]; then CLAUDE="$HOME/.linuxbrew/bin/claude"; PLEK=brew
  elif [ -x /usr/bin/claude ]; then CLAUDE=/usr/bin/claude; PLEK=pakket
  fi
  if [ -z "$CLAUDE" ] && [ "$(uname -s)" = Darwin ] && [ -d "$HOME/Library/Application Support/Claude" ]; then
    E=$(find "$HOME/Library/Application Support/Claude" -maxdepth 6 -type f -name claude 2>/dev/null | nieuwste)
    [ -n "$E" ] && { CLAUDE="$E"; PLEK=desktop; }
  fi
  if [ -z "$CLAUDE" ]; then
    E=$(find "$HOME/.vscode/extensions" "$HOME/.vscode-server/extensions" "$HOME/.cursor/extensions" "$HOME/.windsurf/extensions" -path '*anthropic.claude-code-*' -name claude -type f -perm -u+x 2>/dev/null | nieuwste)
    [ -n "$E" ] && { CLAUDE="$E"; PLEK=ext; }
  fi
  # claude --version once, with its input closed; only the number is kept.
  if [ -n "$CLAUDE" ]; then CC=$("$CLAUDE" --version </dev/null 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n 1); fi
}
zoek
# Whether the Claude desktop app is here (the same places as the count below). Without Claude Code and without the app, the offer is made.
APP=0
if [ -d /Applications/Claude.app ] || [ -d "$HOME/Applications/Claude.app" ] || [ -d "$HOME/Library/Application Support/Claude" ]; then APP=1; fi

# Offer to install Claude Code with its official installer. Asked only when /dev/tty can be opened (never when there is no terminal).
# Returns 0 only when claude is found after the installer; every other outcome keeps today's messages. Never stops the install.
aanbied() {
  ( exec </dev/tty ) 2>/dev/null || return 1
  tel /install.sh/stap/claude-aangeboden
  meld actie claude-aangeboden ""
  echo
  echo "tokensaver.ai needs Claude Code. Claude Code needs a paid Claude plan (Pro or higher) or an Anthropic Console account; the free plan does not include it."
  printf '%s' "Install Claude Code now with the official installer from claude.ai? [y/N] "
  ANS=""
  read -r ANS </dev/tty || ANS=""
  case "$ANS" in
    y|Y|yes|Yes|YES) tel /install.sh/stap/claude-ja; meld actie claude-ja "" ;;
    *) tel /install.sh/stap/claude-nee; meld actie claude-nee ""; return 1 ;;
  esac
  rm -f "$UIT.dl" "$UIT.ci" "$UIT.ci.rc" 2>/dev/null
  { curl -fsSL https://claude.ai/install.sh 2>"$UIT.dl" | bash 2>&1 || echo "rc=$?" > "$UIT.ci.rc"; } | tee "$UIT.ci"
  zoek
  if [ -n "$CLAUDE" ] && [ ! -f "$UIT.ci.rc" ]; then
    NIEUW=1
    tel /install.sh/stap/claude-geinstalleerd
    meld actie claude-geinstalleerd ""
    rm -f "$UIT.dl" "$UIT.ci" "$UIT.ci.rc" 2>/dev/null
    return 0
  fi
  CLAUDE=""; PLEK=""
  FOUT=$(eerste "$UIT.dl"); [ -n "$FOUT" ] || FOUT=$(eerste "$UIT.ci")
  [ -n "$FOUT" ] || FOUT="Claude Code was not found after the installer"
  regelVan "$FOUT" "$UIT.ci" "$(rcVan "$UIT.ci.rc")"
  tel /install.sh/stap/claude-mislukt
  meld fout claude-mislukt "$REGEL"
  rm -f "$UIT.dl" "$UIT.ci" "$UIT.ci.rc" 2>/dev/null
  return 1
}
INSTALLED=0
NIEUW=0
STAP=geen-claude
FOUT=""
OUD=0
# How to start a freshly installed Claude Code. Its installer does not put ~/.local/bin on the PATH, so then the whole path is given.
start() {
  if [ "$PLEK" = path ]; then echo "Open a new terminal, type claude and press Enter, then sign in."; return 0; fi
  echo "To start Claude Code, type this and press Enter, then sign in:"
  case "$CLAUDE" in "$HOME"/*) echo "  ~${CLAUDE#"$HOME"}" ;; *) echo "  $CLAUDE" ;; esac
  echo "To start it later with just claude, add its folder to your PATH as shown above."
}
teoud() {
  echo
  echo "tokensaver.ai is not installed yet: your Claude Code is too old for it. Update Claude Code first with: claude update"
  echo "Then run this command again."
}
if [ -z "$CLAUDE" ] && [ "$APP" = 0 ]; then aanbied || true; fi
if [ -n "$CLAUDE" ]; then
  # In-between steps, so a run that breaks off shows where it stopped.
  tel /install.sh/stap/claude-gevonden
  meld actie claude-gevonden ""
  MRC=0
  { "$CLAUDE" plugin marketplace add "$URL" </dev/null 2>&1 || echo "rc=$?" > "$UIT.m.rc"; } | tee "$UIT.m"
  [ -f "$UIT.m.rc" ] && MRC=1
  if [ "$MRC" = 0 ]; then tel /install.sh/stap/marketplace-klaar; meld actie marketplace-klaar ""; fi
  { "$CLAUDE" plugin install tokensaver-ai@tokensaver-ai </dev/null 2>&1 || echo "rc=$?" > "$UIT.i.rc"; } | tee "$UIT.i"
  if [ ! -f "$UIT.i.rc" ]; then INSTALLED=1; STAP="ok-$PLEK"
  elif [ "$MRC" = 1 ]; then STAP=marketplace-fout; FOUT=$(foutregel "$UIT.m"); regelVan "$FOUT" "$UIT.m" "$(rcVan "$UIT.m.rc")"; FOUT="$REGEL"
  else STAP=install-fout; FOUT=$(foutregel "$UIT.i"); regelVan "$FOUT" "$UIT.i" "$(rcVan "$UIT.i.rc")"; FOUT="$REGEL"; fi
  # An older Claude Code does not know the zip source of the plugin (2.1.213 does not, 2.1.226 does).
  if [ "$INSTALLED" = 0 ] && cat "$UIT.m" "$UIT.i" 2>/dev/null | grep -qE 'source type your Claude Code version does not support|Invalid marketplace schema'; then OUD=1; fi
  rm -f "$UIT.m" "$UIT.i" "$UIT.m.rc" "$UIT.i.rc" 2>/dev/null
fi
# Without the claude command but with the Claude desktop app, the settings written below are enough:
# the plugin installs itself when the Code tab opens. That is a step of its own (waiting for the Code tab), if the settings can be written.
if [ "$STAP" = geen-claude ] && [ "$APP" = 1 ] && { command -v python3 >/dev/null 2>&1 || command -v node >/dev/null 2>&1; }; then STAP=wacht-desktop-app; fi
tel "/install.sh/stap/$STAP" "$G"
# Without Claude Code: only whether the Claude desktop app is here (yes or no), never a path or name.
if [ "$STAP" = geen-claude ]; then
  if [ "$APP" = 1 ]; then tel /install.sh/geen-claude/desktop-app; else tel /install.sh/geen-claude/geen-app; fi
fi
case "$STAP" in
  ok-*|geen-claude|wacht-desktop-app) meld actie "$STAP" "" ;;
  *) meld fout "$STAP" "$FOUT" ;;
esac

# Claude Code's settings: the marketplace with automatic updates on, and the plugin on.
# Without a claude command (for example only the desktop app) Claude Code installs it from this at the start of the next session.
PY='import json, sys
p, url = sys.argv[1], sys.argv[2]
s = json.load(open(p, encoding="utf-8"))
s.setdefault("extraKnownMarketplaces", {})["tokensaver-ai"] = {"source": {"source": "url", "url": url}, "autoUpdate": True}
s.setdefault("enabledPlugins", {})["tokensaver-ai@tokensaver-ai"] = True
open(p, "w", encoding="utf-8").write(json.dumps(s, indent=2) + "\n")'
JS='const fs = require("fs"); const [p, url] = process.argv.slice(1)
const s = JSON.parse(fs.readFileSync(p, "utf8"))
;(s.extraKnownMarketplaces ??= {})["tokensaver-ai"] = { source: { source: "url", url }, autoUpdate: true }
;(s.enabledPlugins ??= {})["tokensaver-ai@tokensaver-ai"] = true
fs.writeFileSync(p, JSON.stringify(s, null, 2) + "\n")'

geenclaude() {
  echo
  echo "Claude Code was not found on this computer. tokensaver.ai works in Claude Code (in the terminal, the Code tab of the Claude desktop app, or VS Code), not in the regular Claude chat."
  echo "Install Claude Code first: https://code.claude.com/docs/en/setup - then run this command again."
  [ -n "$1" ] || echo "Already use Claude Code in the desktop app? Then tokensaver.ai is added and installs itself in your next Code session."
}
# A failed settings step is reported with a fixed text only: the content of settings.json is never sent.
instfout() {
  if ! command -v python3 >/dev/null 2>&1 && ! command -v node >/dev/null 2>&1; then T="needs python3 or node"
  elif [ -f "$SET" ] && ! { python3 -c 'import json,sys; json.load(open(sys.argv[1], encoding="utf-8"))' "$SET" || node -e 'JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"))' "$SET"; } >/dev/null 2>&1; then T="settings.json is not valid JSON"
  else T="settings.json could not be written"; fi
  meld fout instellingen-fout "$T"
}
mkdir -p "$DIR" || { meld fout instellingen-fout "settings.json could not be written"; return 1; }
[ -s "$SET" ] || echo '{}' > "$SET"
cp "$SET" "$SET.bak-tokensaver"
SETOK=0
if python3 -c "$PY" "$SET" "$URL" 2>/dev/null || node -e "$JS" "$SET" "$URL" 2>/dev/null; then
  SETOK=1
  meld actie instellingen-klaar ""
else
  instfout
fi
if [ "$SETOK" = 1 ]; then
  if [ "$INSTALLED" = 1 ] && [ "$NIEUW" = 1 ]; then
    echo "Claude Code and tokensaver.ai are installed, with automatic updates."; start
  elif [ "$INSTALLED" = 1 ]; then
    echo "tokensaver.ai is installed, with automatic updates. Start a new Claude Code session to use it."
  elif [ "$STAP" = wacht-desktop-app ]; then
    echo "tokensaver.ai is added, but not on yet. Two steps are left:"
    echo "  1. Open the Code tab in the Claude desktop app (at the top of the sidebar) and start a chat: that downloads tokensaver.ai."
    echo "  2. Open a new chat there, or restart the app: from then on tokensaver.ai is on, with automatic updates."
    echo "The Code tab needs a paid Claude plan (Pro or higher). If the app asks you to upgrade, your plan does not include it yet."
    echo "tokensaver.ai works in Claude Code only, not in the regular Claude chat."
  elif [ "$STAP" = geen-claude ]; then
    geenclaude
  elif [ "$OUD" = 1 ]; then
    teoud
  else
    echo "tokensaver.ai is added, with automatic updates. Restart Claude (or start a new session) and it installs itself."
  fi
elif [ "$INSTALLED" = 1 ]; then
  if [ "$NIEUW" = 1 ]; then echo "Claude Code and tokensaver.ai are installed."; start
  else echo "tokensaver.ai is installed. Start a new Claude Code session to use it."; fi
  echo "Automatic updates could not be turned on (needs python3 or node): turn them on in /tokensaver settings."
elif [ "$STAP" = geen-claude ]; then
  geenclaude kort
  return 1
elif [ "$OUD" = 1 ]; then
  teoud
  return 1
else
  echo "Could not change $SET (needs python3 or node). In Claude Code, run: /plugin marketplace add $URL" >&2
  return 1
fi
tel /install.sh/klaar "$G"
meld actie klaar ""
}
tokensaver_install
