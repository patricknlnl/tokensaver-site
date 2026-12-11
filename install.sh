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
# Google Ads can be told the click led to an install. It is not kept on this computer.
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
if [ -n "$REF" ]; then
  { mkdir -p "$LM" && printf '%s' "$REF" > "$LM/ref"; } 2>/dev/null || true
fi
tel() { curl -fsS -m 3 -X POST -H 'Content-Type: text/plain' --data "{\"p\":\"$1\",\"r\":\"\",\"c\":\"$C\",\"g\":\"${2:-}\"}" https://api.tokensaver.ai/tel >/dev/null 2>&1 || true; }
tel /install.sh

INSTALLED=0
if command -v claude >/dev/null 2>&1; then
  claude plugin marketplace add "$URL" </dev/null
  claude plugin install tokensaver-ai@tokensaver-ai </dev/null && INSTALLED=1
fi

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

mkdir -p "$DIR" || return 1
[ -s "$SET" ] || echo '{}' > "$SET"
cp "$SET" "$SET.bak-tokensaver"
if python3 -c "$PY" "$SET" "$URL" 2>/dev/null || node -e "$JS" "$SET" "$URL" 2>/dev/null; then
  if [ "$INSTALLED" = 1 ]; then
    echo "tokensaver.ai is installed, with automatic updates. Start a new Claude Code session to use it."
  else
    echo "tokensaver.ai is added, with automatic updates. Restart Claude (or start a new session) and it installs itself."
  fi
elif [ "$INSTALLED" = 1 ]; then
  echo "tokensaver.ai is installed. Start a new Claude Code session to use it."
  echo "Automatic updates could not be turned on (needs python3 or node): turn them on in /tokensaver settings."
else
  echo "Could not change $SET (needs python3 or node). In Claude Code, run: /plugin marketplace add $URL" >&2
  return 1
fi
tel /install.sh/klaar "$G"
}
tokensaver_install
