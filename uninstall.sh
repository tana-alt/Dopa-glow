#!/usr/bin/env bash
# rainbow-glow uninstaller
#   curl -fsSL https://raw.githubusercontent.com/tana-alt/rainbow-glow/main/uninstall.sh | bash
set -euo pipefail

PREFIX="${RAINBOW_GLOW_PREFIX:-$HOME/.local}"
ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
CLAUDE_SETTINGS="$HOME/.claude/settings.json"

# 光っている最中なら止める
[[ -x "$PREFIX/bin/rainbow-glow" ]] && "$PREFIX/bin/rainbow-glow" off 2>/dev/null || true

rm -f "$PREFIX/bin/rainbow-glow"
rm -rf "$PREFIX/share/rainbow-glow"
rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/rainbow-glow"
echo "removed: $PREFIX/bin/rainbow-glow, $PREFIX/share/rainbow-glow"

if [[ -f "$ZSHRC" ]] && grep -qF '# >>> rainbow-glow >>>' "$ZSHRC"; then
  cp "$ZSHRC" "$ZSHRC.bak-rainbow-glow"
  sed -i.tmp '/# >>> rainbow-glow >>>/,/# <<< rainbow-glow <<</d' "$ZSHRC" && rm -f "$ZSHRC.tmp"
  echo "updated: $ZSHRC (backup: $ZSHRC.bak-rainbow-glow)"
fi

if [[ -f "$CLAUDE_SETTINGS" ]] && command -v jq >/dev/null \
   && jq -e '[.. | .command? // empty | strings | select(test("rainbow-glow"))] | length > 0' "$CLAUDE_SETTINGS" >/dev/null; then
  cp "$CLAUDE_SETTINGS" "$CLAUDE_SETTINGS.bak-rainbow-glow"
  jq '
    def strip: map(.hooks |= map(select((.command // "") | test("rainbow-glow") | not))) | map(select(.hooks | length > 0));
    if .hooks.PostToolUse then .hooks.PostToolUse |= strip else . end
    | if .hooks.PostToolUseFailure then .hooks.PostToolUseFailure |= strip else . end
  ' "$CLAUDE_SETTINGS.bak-rainbow-glow" > "$CLAUDE_SETTINGS"
  echo "updated: $CLAUDE_SETTINGS (backup: $CLAUDE_SETTINGS.bak-rainbow-glow)"
fi

echo "アンインストール完了。開いているターミナルは開き直してください。"
