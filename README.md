# Dopa-glow 🌈

**コマンドが成功すると...**

 **🌈画面全体が光る<br>**
 **🌈虹の波紋<br>**
 **🌈連続成功で加速<br>**
 **🌈Claude Code 対応<br>**

| 文字が光る（既定） | 背景が光る（`DOPA_GLOW_TARGET=bg`） |
|---|---|
| ![文字が虹色に光り、虹の波紋が広がるデモ](docs/demo-fg.gif) | ![背景が虹色に光り、虹の波紋が広がるデモ](docs/demo.gif) |

## インストール

```sh
curl -fsSL https://raw.githubusercontent.com/tana-alt/Dopa-glow/main/install.sh | bash
```

Claude Code のコマンドにも反応させる場合（`jq` が必要）:

```sh
curl -fsSL https://raw.githubusercontent.com/tana-alt/Dopa-glow/main/install.sh | bash -s -- --claude
```

clone してから入れることもできます:

```sh
git clone https://github.com/tana-alt/Dopa-glow.git
cd Dopa-glow && ./install.sh          # Claude Code も: ./install.sh --claude
```

入れたら新しいターミナルを開こう！！

### インストールされるもの

| 場所 | 内容 |
|---|---|
| `~/.local/bin/dopa-glow` | 本体 |
| `~/.local/share/dopa-glow/dopa-glow.zsh` | zsh のフック |
| `~/.zshrc` | 上のフックを読み込む数行（`# >>> dopa-glow >>>` で囲まれた部分） |
| `~/.claude/settings.json` | `--claude` のときだけ。`PostToolUse` / `PostToolUseFailure` に Bash 用のフックを追加します |

インストール先は `DOPA_GLOW_PREFIX` で変えられます（既定は `~/.local`）。

## 

| 状態 | 光り方 |
|---|---|
| 成功 1〜4 回目 | 文字（`bg` なら背景）が明るく光り、約 0.6 秒で虹が一周する |
| 5 回連続以降 | 文字（`bg` なら背景）が虹色に光り続ける |
| さらに連続 | 色が回る速さと波紋が速くなり、少しずつ明るくなる |
| 失敗 | リセットされます |

## 設定

設定ファイル `~/.config/dopa-glow/config` に書きます（インストール時にひな形ができます）。zsh でも Claude Code のコマンドでも同じ設定が有効です。

```sh
# ~/.config/dopa-glow/config
DOPA_GLOW_TARGET=bg  # 背景を光らせる設定
```

| 変数 | 既定値 | 意味 |
|---|---|---|
| `DOPA_GLOW_SUCCESS` | `1` | `0` で演出をすべて止める |
| `DOPA_GLOW_TARGET` | `fg` | 虹色にするもの。`fg`（文字）/ `bg`（背景）/ `both`（両方） |
| `DOPA_GLOW_RIPPLE` | `1` | `0` で波紋だけ止める |
| `DOPA_GLOW_ALWAYS_AT` | `5` | 光り続けるモードに入る連続成功数 |
| `DOPA_GLOW_MAX_LEVEL` | `0.38` | 光り続けるときの明るさの上限（0〜1） |
| `DOPA_GLOW_FLASH` | `0.75` | 成功した瞬間の光の強さ（0〜1） |

コマンド:

```sh
dopa-glow status   # 連続数と状態を表示
dopa-glow off      # 今の光を止める
dopa-glow config   # 設定ファイルの場所と、いま効いている設定を表示
```

## 対応環境と制約

- macOS・Linux ともに、本体は `/bin/zsh` を使います。通常のコマンドで自動的に光るのは、フックを読み込んだ対話 zsh です。bash や fish を開いている場合は `zsh` を起動してください。
- 文字・背景の発光には、端末が既定の文字色（OSC 10）・背景色（OSC 11）の変更を受け付ける必要があります。端末や tmux などが制御シーケンスを通さない場合、連続成功数が増えても色は変わりません。
- 波紋にはカーソル位置の応答、代替画面、24 ビットカラーを使います。高さまたは幅が 1 以下のペインでは波紋を省略します。
- Claude Code のフックは書き込み可能な端末を親プロセスから特定できる場合に光ります。Windows ネイティブでの動作は未検証です。

## アンインストール

```sh
curl -fsSL https://raw.githubusercontent.com/tana-alt/Dopa-glow/main/uninstall.sh | bash
```

本体と zsh のフックを消し、`~/.zshrc` と `~/.claude/settings.json` から dopa-glow の部分だけを取り除く。
