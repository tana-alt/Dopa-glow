#!/usr/bin/env bash
# dopa-glow uninstaller
#   curl -fsSL https://raw.githubusercontent.com/tana-alt/Dopa-glow/main/uninstall.sh | bash
set -euo pipefail

PREFIX="${DOPA_GLOW_PREFIX:-$HOME/.local}"
ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
CLAUDE_SETTINGS="$HOME/.claude/settings.json"

# 光っている最中なら止める
[[ -x "$PREFIX/bin/dopa-glow" ]] && "$PREFIX/bin/dopa-glow" off 2>/dev/null || true

rm -f "$PREFIX/bin/dopa-glow"
rm -rf "$PREFIX/share/dopa-glow"
rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/dopa-glow"
rm -rf "${XDG_CONFIG_HOME:-$HOME/.config}/dopa-glow"
echo "removed: $PREFIX/bin/dopa-glow, $PREFIX/share/dopa-glow, ${XDG_CONFIG_HOME:-$HOME/.config}/dopa-glow"

if [[ -f "$ZSHRC" ]] && grep -qF '# >>> dopa-glow >>>' "$ZSHRC"; then
  cp "$ZSHRC" "$ZSHRC.bak-dopa-glow"
  sed -i.tmp '/# >>> dopa-glow >>>/,/# <<< dopa-glow <<</d' "$ZSHRC" && rm -f "$ZSHRC.tmp"
  echo "updated: $ZSHRC (backup: $ZSHRC.bak-dopa-glow)"
fi

if [[ -f "$CLAUDE_SETTINGS" ]] && command -v jq >/dev/null \
   && jq -e '[.. | .command? // empty | strings | select(test("dopa-glow"))] | length > 0' "$CLAUDE_SETTINGS" >/dev/null; then
  cp "$CLAUDE_SETTINGS" "$CLAUDE_SETTINGS.bak-dopa-glow"
  jq '
    def strip: map(.hooks |= map(select((.command // "") | test("dopa-glow") | not))) | map(select(.hooks | length > 0));
    if .hooks.PostToolUse then .hooks.PostToolUse |= strip else . end
    | if .hooks.PostToolUseFailure then .hooks.PostToolUseFailure |= strip else . end
  ' "$CLAUDE_SETTINGS.bak-dopa-glow" > "$CLAUDE_SETTINGS"
  echo "updated: $CLAUDE_SETTINGS (backup: $CLAUDE_SETTINGS.bak-dopa-glow)"
fi

echo "アンインストール完了。開いているターミナルは開き直してください。"
