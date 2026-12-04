#!/usr/bin/env bash
# rainbow-glow installer
#   curl -fsSL https://raw.githubusercontent.com/tana-alt/rainbow-glow/main/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/tana-alt/rainbow-glow/main/install.sh | bash -s -- --claude
# Options:
#   --claude     Claude Code のフック（~/.claude/settings.json）も設定する
#   --no-zshrc   ~/.zshrc を変更しない
# Env:
#   RAINBOW_GLOW_PREFIX  インストール先 (default: ~/.local)
#   RAINBOW_GLOW_REF     ダウンロードするブランチ/タグ (default: main)
set -euo pipefail

REPO="tana-alt/rainbow-glow"
REF="${RAINBOW_GLOW_REF:-main}"
PREFIX="${RAINBOW_GLOW_PREFIX:-$HOME/.local}"
BIN_DIR="$PREFIX/bin"
SHARE_DIR="$PREFIX/share/rainbow-glow"
ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
CLAUDE_SETTINGS="$HOME/.claude/settings.json"
MARK_BEGIN="# >>> rainbow-glow >>>"
MARK_END="# <<< rainbow-glow <<<"

want_claude=0
want_zshrc=1
for arg in "$@"; do
  case "$arg" in
    --claude) want_claude=1 ;;
    --no-zshrc) want_zshrc=0 ;;
    -h|--help) sed -n '2,11p' "$0" 2>/dev/null || true; exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

command -v zsh >/dev/null || { echo "rainbow-glow: zsh が必要です" >&2; exit 1; }

# 取得元: clone したリポジトリ内で実行されたらそのファイル、そうでなければ GitHub から取得
src_dir=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
  here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  [[ -f "$here/bin/rainbow-glow" && -f "$here/shell/rainbow-glow.zsh" ]] && src_dir="$here"
fi
tmp=""
if [[ -z "$src_dir" ]]; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  base="https://raw.githubusercontent.com/$REPO/$REF"
  mkdir -p "$tmp/bin" "$tmp/shell"
  curl -fsSL "$base/bin/rainbow-glow" -o "$tmp/bin/rainbow-glow"
  curl -fsSL "$base/shell/rainbow-glow.zsh" -o "$tmp/shell/rainbow-glow.zsh"
  src_dir="$tmp"
fi

mkdir -p "$BIN_DIR" "$SHARE_DIR"
install -m 0755 "$src_dir/bin/rainbow-glow" "$BIN_DIR/rainbow-glow"
install -m 0644 "$src_dir/shell/rainbow-glow.zsh" "$SHARE_DIR/rainbow-glow.zsh"
echo "installed: $BIN_DIR/rainbow-glow"
echo "installed: $SHARE_DIR/rainbow-glow.zsh"

if (( want_zshrc )); then
  touch "$ZSHRC"
  if grep -qF "$MARK_BEGIN" "$ZSHRC"; then
    echo "skip: $ZSHRC には設定済み"
  else
    {
      printf '\n%s\n' "$MARK_BEGIN"
      printf 'export RAINBOW_GLOW_BIN="%s"\n' "$BIN_DIR/rainbow-glow"
      printf '[ -f "%s" ] && source "%s"\n' "$SHARE_DIR/rainbow-glow.zsh" "$SHARE_DIR/rainbow-glow.zsh"
      printf '%s\n' "$MARK_END"
    } >> "$ZSHRC"
    echo "updated: $ZSHRC"
  fi
fi

if (( want_claude )); then
  command -v jq >/dev/null || { echo "rainbow-glow: --claude には jq が必要です (brew install jq)" >&2; exit 1; }
  mkdir -p "$(dirname "$CLAUDE_SETTINGS")"
  [[ -s "$CLAUDE_SETTINGS" ]] || echo '{}' > "$CLAUDE_SETTINGS"
  if jq -e '[.. | .command? // empty | strings | select(test("rainbow-glow"))] | length > 0' "$CLAUDE_SETTINGS" >/dev/null; then
    echo "skip: $CLAUDE_SETTINGS には設定済み"
  else
    cp "$CLAUDE_SETTINGS" "$CLAUDE_SETTINGS.bak-rainbow-glow"
    jq --arg ok "$BIN_DIR/rainbow-glow ok" --arg ng "$BIN_DIR/rainbow-glow fail" '
      .hooks.PostToolUse = ((.hooks.PostToolUse // []) + [{"matcher":"Bash","hooks":[{"type":"command","command":$ok,"async":true,"timeout":5}]}])
      | .hooks.PostToolUseFailure = ((.hooks.PostToolUseFailure // []) + [{"matcher":"Bash","hooks":[{"type":"command","command":$ng,"async":true,"timeout":5}]}])
    ' "$CLAUDE_SETTINGS.bak-rainbow-glow" > "$CLAUDE_SETTINGS"
    echo "updated: $CLAUDE_SETTINGS (backup: $CLAUDE_SETTINGS.bak-rainbow-glow)"
  fi
fi

echo
echo "完了。新しいターミナルを開くか 'source $ZSHRC' で有効になります。"
echo "試す: true を何回か打つ / 止める: false"
