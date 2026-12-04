# rainbow-glow 🌈

コマンドが成功するとターミナルが虹色に光る、zsh と Claude Code 向けの小さなおもちゃです。

- **画面全体が光る**: 成功した瞬間、ターミナルの背景が虹色にフラッシュします
- **虹の波紋**: 打ったコマンドのあたりから、7色の輪が画面の端まで広がります（zsh）
- **連続成功で加速**: 成功が続くほど速くなり、5連続からは光り続けます
- **失敗で即リセット**: 失敗すると光が止まり、背景が元に戻ります
- **Claude Code 対応**: AI が実行したコマンドの成否でも光ります（任意）

依存は zsh だけです。外部ライブラリは使っていません。

## インストール

```sh
curl -fsSL https://raw.githubusercontent.com/tana-alt/rainbow-glow/main/install.sh | bash
```

Claude Code のコマンドにも反応させる場合（`jq` が必要）:

```sh
curl -fsSL https://raw.githubusercontent.com/tana-alt/rainbow-glow/main/install.sh | bash -s -- --claude
```

clone してから入れることもできます:

```sh
git clone https://github.com/tana-alt/rainbow-glow.git
cd rainbow-glow && ./install.sh          # Claude Code も: ./install.sh --claude
```

入れたら新しいターミナルを開くか、`source ~/.zshrc` を実行してください。`true` を何回か打つと試せます。

### インストールされるもの

| 場所 | 内容 |
|---|---|
| `~/.local/bin/rainbow-glow` | 本体 |
| `~/.local/share/rainbow-glow/rainbow-glow.zsh` | zsh のフック |
| `~/.zshrc` | 上のフックを読み込む数行（`# >>> rainbow-glow >>>` で囲まれた部分） |
| `~/.claude/settings.json` | `--claude` のときだけ。`PostToolUse` / `PostToolUseFailure` に Bash 用のフックを追加します（変更前のファイルはバックアップを取ります） |

インストール先は `RAINBOW_GLOW_PREFIX` で変えられます（既定は `~/.local`）。

## 光り方

| 状態 | 光り方 |
|---|---|
| 成功 1〜4 回目 | 背景が一瞬明るく光り、約 0.6 秒で虹を一周して元の色に戻る。波紋が広がる |
| 5 回連続から | 背景がずっと虹色に光り続ける |
| さらに連続 | 色が回る速さと波紋が速くなり、少しずつ明るくなる |
| 失敗 | すぐに止まり、背景が元に戻る。連続数も 0 に戻る |

Ctrl-C での中断は失敗扱いにしません。連続数は zsh と Claude Code で共通です。

## 設定

環境変数で調整できます。`~/.zshrc` に書いてください。

| 変数 | 既定値 | 意味 |
|---|---|---|
| `RAINBOW_SUCCESS` | `1` | `0` で演出をすべて止める |
| `RAINBOW_RIPPLE` | `1` | `0` で波紋だけ止める |
| `RAINBOW_ALWAYS_AT` | `5` | 光り続けるモードに入る連続成功数 |
| `RAINBOW_MAX_LEVEL` | `0.38` | 光り続けるときの明るさの上限（0〜1） |
| `RAINBOW_FLASH` | `0.75` | 成功した瞬間の光の強さ（0〜1） |

コマンド:

```sh
rainbow-glow status   # 連続数と状態を表示
rainbow-glow off      # 今の光を止める
```

## 仕組み

- **背景の発光**: OSC 11 で端末の背景色を毎秒約 25 回書き換えています。止めるときは OSC 111 で既定の色に戻します。文字は書き換えないので、画面の内容は消えません
- **波紋**: 代替スクリーン（`ESC[?1049h`）に同心円を描きます。終わると元の画面がそのまま戻ります。ちらつきを抑えるため、同期出力（`ESC[?2026h`）を使っています
- **位置**: 波紋の中心は、カーソル位置の問い合わせ（`ESC[6n`）と打ったコマンドの長さから決めています
- **Claude Code**: フックのプロセスから親プロセスをたどって端末を探し、そこへ書き込みます

## 対応環境と制約

- macOS と zsh で動作を確認しています。Linux でも動くはずですが、試していません
- 24bit カラーと OSC 11 に対応した端末が必要です（VS Code のターミナル、iTerm2、WezTerm、kitty、Ghostty など）。macOS 標準の Terminal.app では色が正しく出ないことがあります
- 波紋は zsh で打ったコマンドだけに出ます。Claude Code は画面を自分で描き続けているので、外から画面を切り替えると表示が崩れるおそれがあり、背景の発光だけにしています
- 波紋が終わるまで（約 0.2〜0.5 秒）次のプロンプトは出ません。その間に打ったキーが消えることがあります
- powerlevel10k などのテーマを後から読み込むと、成功・失敗の判定がずれることがあります。その場合は rainbow-glow を最後に読み込んでください

## アンインストール

```sh
curl -fsSL https://raw.githubusercontent.com/tana-alt/rainbow-glow/main/uninstall.sh | bash
```

本体と zsh のフックを消し、`~/.zshrc` と `~/.claude/settings.json` から rainbow-glow の部分だけを取り除きます。どちらもバックアップを取ってから変更します。

## License

MIT
