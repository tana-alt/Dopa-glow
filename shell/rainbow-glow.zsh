# rainbow-glow zsh integration
# コマンド成功で画面全体が虹色に光り、成功した場所から虹の波紋が広がる
# 無効化: export RAINBOW_SUCCESS=0   波紋だけ無効: export RAINBOW_RIPPLE=0
autoload -Uz add-zsh-hook
# 本体の場所: $RAINBOW_GLOW_BIN > PATH > ~/.local/bin
typeset -g _rs_bin=${RAINBOW_GLOW_BIN:-${commands[rainbow-glow]:-$HOME/.local/bin/rainbow-glow}}
typeset -g _rs_ran=0 _rs_cmdlen=0
_rs_preexec() { _rs_ran=1; _rs_cmdlen=${#1} }
_rs_precmd() {
  local st=$?
  (( _rs_ran )) || return
  _rs_ran=0
  [[ ${RAINBOW_SUCCESS:-1} == 0 ]] && return
  if (( st == 0 )); then
    "$_rs_bin" ok "$TTY"
    [[ ${RAINBOW_RIPPLE:-1} == 0 || ! -t 0 ]] && return
    # 現在のカーソル行を端末に問い合わせる（ESC[row;colR が返る）
    local pos row col pw
    print -n $'\e[6n' > $TTY
    read -rs -t 0.3 -d R pos < $TTY || return
    row=${${pos##*\[}%%;*}
    [[ $row == <-> ]] || return
    # 波紋の中心: 打ったコマンドの真ん中あたり
    # プロンプトの表示幅（色指定のエスケープと複数行の上の行を除く）
    local p=${(%)PS1}
    p=${p##*$'\n'}
    p=${(S)p//$'\e'\[*m/}
    pw=${#p}
    col=$(( pw + _rs_cmdlen / 2 + 1 ))
    (( col > COLUMNS )) && col=$COLUMNS
    (( row > 1 )) && row=$(( row - 1 ))
    "$_rs_bin" ripple "$TTY" $row $col $LINES $COLUMNS
  elif (( st != 130 )); then   # Ctrl-C は失敗扱いしない
    "$_rs_bin" fail "$TTY"
  fi
}
add-zsh-hook preexec _rs_preexec
# 他のprecmdより先に $? を読むため先頭に登録
precmd_functions=(_rs_precmd ${precmd_functions:#_rs_precmd})
