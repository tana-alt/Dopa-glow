# ドパ-glow 🌈

コマンドが成功するとターミナルが虹色に光る。

- **🌈画面全体が光る🌈**
- **🌈虹の波紋🌈**
- **🌈連続成功で加速🌈**
- **🌈Claude Code 対応🌈**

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

入れたら新しいターミナルを開こう！！

### インストールされるもの

| 場所 | 内容 |
|---|---|
| `~/.local/bin/rainbow-glow` | 本体 |
| `~/.local/share/rainbow-glow/rainbow-glow.zsh` | zsh のフック |
| `~/.zshrc` | 上のフックを読み込む数行（`# >>> rainbow-glow >>>` で囲まれた部分） |
| `~/.claude/settings.json` | `--claude` のときだけ。`PostToolUse` / `PostToolUseFailure` に Bash 用のフックを追加します |

インストール先は `RAINBOW_GLOW_PREFIX` で変えられます（既定は `~/.local`）。

## 

| 状態 | 光り方 |
|---|---|
| 成功 1〜4 回目 | 背景が明るく光り、約 0.6 秒で虹が一周する |
| 5 回連続以降 | 背景が虹色に光り続ける |
| さらに連続 | 色が回る速さと波紋が速くなり、少しずつ明るくなる |
| 失敗 | リセットされます |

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

## 対応環境と制約

- macOS でしか使っていないのでWindowsとLinuxの人は多分無理です。
- 様々なエラーがあると思うので使い終わったらアンインストールしてください。

## アンインストール

```sh
curl -fsSL https://raw.githubusercontent.com/tana-alt/rainbow-glow/main/uninstall.sh | bash
```

本体と zsh のフックを消し、`~/.zshrc` と `~/.claude/settings.json` から rainbow-glow の部分だけを取り除く。

## License

MIT
