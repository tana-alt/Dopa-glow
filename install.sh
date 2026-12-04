#!/usr/bin/env bash
# dopa-glow installer
#   curl -fsSL https://raw.githubusercontent.com/tana-alt/Dopa-glow/main/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/tana-alt/Dopa-glow/main/install.sh | bash -s -- --claude
# Options:
#   --claude     Claude Code のフック（~/.claude/settings.json）も設定する
#   --no-zshrc   ~/.zshrc を変更しない
# Env:
#   DOPA_GLOW_PREFIX  インストール先 (default: ~/.local)
#   DOPA_GLOW_REF     ダウンロードするブランチ/タグ (default: main)
set -euo pipefail

REPO="tana-alt/Dopa-glow"
REF="${DOPA_GLOW_REF:-main}"
PREFIX="${DOPA_GLOW_PREFIX:-$HOME/.local}"
BIN_DIR="$PREFIX/bin"
SHARE_DIR="$PREFIX/share/dopa-glow"
ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
CLAUDE_SETTINGS="$HOME/.claude/settings.json"
CONFIG_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/dopa-glow/config"
MARK_BEGIN="# >>> dopa-glow >>>"
MARK_END="# <<< dopa-glow <<<"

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

command -v zsh >/dev/null || { echo "dopa-glow: zsh が必要です" >&2; exit 1; }

# 取得元: clone したリポジトリ内で実行されたらそのファイル、そうでなければ GitHub から取得
src_dir=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
  here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  [[ -f "$here/bin/dopa-glow" && -f "$here/shell/dopa-glow.zsh" ]] && src_dir="$here"
fi
tmp=""
if [[ -z "$src_dir" ]]; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  base="https://raw.githubusercontent.com/$REPO/$REF"
  mkdir -p "$tmp/bin" "$tmp/shell"
  curl -fsSL "$base/bin/dopa-glow" -o "$tmp/bin/dopa-glow"
  curl -fsSL "$base/shell/dopa-glow.zsh" -o "$tmp/shell/dopa-glow.zsh"
  src_dir="$tmp"
fi

mkdir -p "$BIN_DIR" "$SHARE_DIR"
install -m 0755 "$src_dir/bin/dopa-glow" "$BIN_DIR/dopa-glow"
install -m 0644 "$src_dir/shell/dopa-glow.zsh" "$SHARE_DIR/dopa-glow.zsh"
echo "installed: $BIN_DIR/dopa-glow"
echo "installed: $SHARE_DIR/dopa-glow.zsh"

# 設定ファイルのひな形（すでにあれば触らない）
if [[ -e "$CONFIG_FILE" ]]; then
  echo "skip: $CONFIG_FILE はすでにあります"
else
  mkdir -p "$(dirname "$CONFIG_FILE")"
  cat > "$CONFIG_FILE" <<'EOF'
# dopa-glow の設定ファイル
# 書き方: KEY=value（# 以降はコメント）。zsh からも Claude Code からも読まれます。
# 同じ名前の環境変数があると、そちらが優先されます。
# 変更は次に光ったときから反映されます（光り続けている最中なら、一度失敗するか `dopa-glow off` の後）。

# 虹色にするもの: bg（背景）/ fg（文字）/ both（両方）
DOPA_GLOW_TARGET=bg

# 0 で演出をすべて止める
#DOPA_GLOW_SUCCESS=1
# 0 で波紋だけ止める
#DOPA_GLOW_RIPPLE=1
# この連続成功数から光り続ける。0 で光り続けない
#DOPA_GLOW_ALWAYS_AT=5
# 光り続けるときの明るさの上限 (0-1)
#DOPA_GLOW_MAX_LEVEL=0.38
# 成功した瞬間の光の強さ (0-1)
#DOPA_GLOW_FLASH=0.75
# 色を書き換える回数/秒（フラッシュ中 / 光り続けている間）
#DOPA_GLOW_FPS=20
#DOPA_GLOW_IDLE_FPS=8
EOF
  echo "created: $CONFIG_FILE"
fi

if (( want_zshrc )); then
  touch "$ZSHRC"
  if grep -qF "$MARK_BEGIN" "$ZSHRC"; then
    echo "skip: $ZSHRC には設定済み"
  else
    {
      printf '\n%s\n' "$MARK_BEGIN"
      printf 'export DOPA_GLOW_BIN="%s"\n' "$BIN_DIR/dopa-glow"
      printf '[ -f "%s" ] && source "%s"\n' "$SHARE_DIR/dopa-glow.zsh" "$SHARE_DIR/dopa-glow.zsh"
      printf '%s\n' "$MARK_END"
    } >> "$ZSHRC"
    echo "updated: $ZSHRC"
  fi
fi

if (( want_claude )); then
  command -v jq >/dev/null || { echo "dopa-glow: --claude には jq が必要です (brew install jq)" >&2; exit 1; }
  mkdir -p "$(dirname "$CLAUDE_SETTINGS")"
  [[ -s "$CLAUDE_SETTINGS" ]] || echo '{}' > "$CLAUDE_SETTINGS"
  if jq -e '[.. | .command? // empty | strings | select(test("dopa-glow"))] | length > 0' "$CLAUDE_SETTINGS" >/dev/null; then
    echo "skip: $CLAUDE_SETTINGS には設定済み"
  else
    cp "$CLAUDE_SETTINGS" "$CLAUDE_SETTINGS.bak-dopa-glow"
    jq --arg ok "$BIN_DIR/dopa-glow ok" --arg ng "$BIN_DIR/dopa-glow fail" '
      .hooks.PostToolUse = ((.hooks.PostToolUse // []) + [{"matcher":"Bash","hooks":[{"type":"command","command":$ok,"async":true,"timeout":5}]}])
      | .hooks.PostToolUseFailure = ((.hooks.PostToolUseFailure // []) + [{"matcher":"Bash","hooks":[{"type":"command","command":$ng,"async":true,"timeout":5}]}])
    ' "$CLAUDE_SETTINGS.bak-dopa-glow" > "$CLAUDE_SETTINGS"
    echo "updated: $CLAUDE_SETTINGS (backup: $CLAUDE_SETTINGS.bak-dopa-glow)"
  fi
fi

echo
echo "完了。新しいターミナルを開くか 'source $ZSHRC' で有効になります。"
echo "試す: true を何回か打つ / 止める: false"
echo "設定: $CONFIG_FILE"
