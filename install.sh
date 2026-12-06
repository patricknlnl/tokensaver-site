#!/bin/sh
# tokensaver.ai installer for Claude Code (Linux, macOS).
# Usage: curl -fsSL https://tokensaver.ai/install.sh | sh
# Everything is in one function that runs only on the last line, so a half-downloaded script does nothing.
tokensaver_install() {
URL="https://tokensaver.ai/marketplace.json"
DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
SET="$DIR/settings.json"

# Count this run (no personal data); never stops the install.
curl -fsS -m 3 -X POST -H 'Content-Type: text/plain' --data '{"p":"/install.sh","r":""}' https://api.tokensaver.ai/tel >/dev/null 2>&1 || true

if command -v claude >/dev/null 2>&1; then
  claude plugin marketplace add "$URL" </dev/null
  if claude plugin install tokensaver-ai@tokensaver-ai </dev/null; then
    echo "tokensaver.ai is installed. Start a new Claude Code session to use it."
    return 0
  fi
fi

# No claude command (for example only the desktop app): add it to Claude Code's settings;
# Claude Code installs it at the start of the next session.
PY='import json, sys
p, url = sys.argv[1], sys.argv[2]
s = json.load(open(p, encoding="utf-8"))
s.setdefault("extraKnownMarketplaces", {})["tokensaver-ai"] = {"source": {"source": "url", "url": url}}
s.setdefault("enabledPlugins", {})["tokensaver-ai@tokensaver-ai"] = True
open(p, "w", encoding="utf-8").write(json.dumps(s, indent=2) + "\n")'
JS='const fs = require("fs"); const [p, url] = process.argv.slice(1)
const s = JSON.parse(fs.readFileSync(p, "utf8"))
;(s.extraKnownMarketplaces ??= {})["tokensaver-ai"] = { source: { source: "url", url } }
;(s.enabledPlugins ??= {})["tokensaver-ai@tokensaver-ai"] = true
fs.writeFileSync(p, JSON.stringify(s, null, 2) + "\n")'

mkdir -p "$DIR" || return 1
[ -s "$SET" ] || echo '{}' > "$SET"
cp "$SET" "$SET.bak-tokensaver"
if python3 -c "$PY" "$SET" "$URL" 2>/dev/null || node -e "$JS" "$SET" "$URL" 2>/dev/null; then
  echo "tokensaver.ai is added. Restart Claude (or start a new session) and it installs itself."
else
  echo "Could not change $SET (needs python3 or node). In Claude Code, run: /plugin marketplace add $URL" >&2
  return 1
fi
}
tokensaver_install
